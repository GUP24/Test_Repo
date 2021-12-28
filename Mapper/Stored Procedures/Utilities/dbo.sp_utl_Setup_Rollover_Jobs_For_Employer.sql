CREATE PROCEDURE stage.sp_utl_Setup_Rollover_Jobs_For_Employer
								(
									@intEmployersID as 	int,
									@tiServerID 	as 	tinyint,
									@tiCY			as 	tinyint,
									@vcDate			as	varchar(10),
									@vcTime			as 	varchar(8),
									@tiTestRun		as 	int = 1
								)


AS


/******************************************************************
Purpose :	This Proc will set up Rollover testing information
			for OUTBOUND and ACTIVE job ONLY
				1. mapJobs:			set SourceServerAddressID to Rollover server id.
				2. mapJobsPrefs:	set TestMode flag to 1.
									set NextYearMode flag base on @tiCY flag
				3. mapProcessOrder: disable sending file process.
				4. mapJobsEmailTo:	disable all.
				5. mapFileCreator:	prefix with "NY_" or "CY_"

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			11/10/2004

History:	

Notes:		

Sample:

exec 	sp_utl_Setup_Rollover_Jobs_For_Employer @intEmployersID, @iCY
*******************************************************************/


SET NOCOUNT ON

DECLARE	@intError		as int
DECLARE	@varMessage		as varchar(255)
DECLARE	@varSPName		as varchar(50)


DECLARE	@tiTest			as tinyint
DECLARE	@tiNextYear		as tinyint
DECLARE	@cFNPrefix		as char(3)
DECLARE	@cNotFNPrefix	as char(3)


/******************************************************************
DECLARE	@intEmployersID as 	int
DECLARE	@tiServerID		as 	tinyint
DECLARE	@tiCY			as 	tinyint
DECLARE	@vcDate			as	varchar(10)
DECLARE	@vcTime			as 	varchar(8)
DECLARE	@tiTestRun		as	tinyint

SET		@intEmployersID =	xx
SET		@tiServerID		=	97
SET		@tiCY			=	0
SET		@vcDate 		=	''
SET		@vcTime			=	''
SET		@tiTestRun		=	1
*******************************************************************/


IF ISDATE(@vcDate) = 0 OR ISDATE(@vcTime) = 0 RETURN


IF ISNULL(@vcDate, '') = '' OR @vcDate = ''
	SET @vcDate = CONVERT(varchar(10), GETDATE(), 101)

IF ISNULL(@vcTime, '') = '' OR @vcTime = ''
	SET @vcTime = CONVERT(varchar(8), '19:00:00', 108)


SET		@tiTest	= 1		-- always

IF @tiCY = 0 
	BEGIN
		SET @tiNextYear 	= 1
		SET	@cFNPrefix		= 'NY_'
		SET	@cNotFNPrefix	= 'CY_'
	END
ELSE
	BEGIN
		SET @tiNextYear 	= 0
		SET	@cFNPrefix		= 'CY_'
		SET	@cNotFNPrefix	= 'NY_'
	END
	

DECLARE Csr CURSOR FOR

SELECT 	[mapJobsID]
FROM    mapJobs   
WHERE   [mapEmployersID] = @intEmployersID
AND		[ActiveJob] = 1
AND		UPPER([Direction]) = 'OUT'
ORDER BY
		[mapJobsID]

DECLARE
    @intJobsID	as int

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @intJobsID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)
		BEGIN
			IF @tiTestRun = 1
				BEGIN
					SELECT	[JobName]
					FROM	mapJobs
					WHERE	[mapJobsID] = @intJobsID
					
					
					/******************************************************************
							mapJobs
					*******************************************************************/
					SELECT	[SourceServerAddressID]		=	@tiServerID,
							[JobName] = 
								CASE
									-- Prefix we want to use is already exist, do nothing
									WHEN LEFT(ISNULL([JobName], '   '), LEN(@cFNPrefix)) = @cFNPrefix 
											THEN [JobName]
									ELSE
										CASE
											-- JobName prefix already has CY or NY in it, stripped it out and add the
											-- appropriate one
											WHEN LEFT(ISNULL([JobName], '   '), LEN(@cNotFNPrefix)) = @cNotFNPrefix 
												THEN @cFNPrefix + RIGHT([JobName], LEN([JobName]) - LEN(@cFNPrefix))
											-- Prepend the JobName w/ CY or NY
											ELSE @cFNPrefix + ISNULL([JobName], '')
										END
								END
					FROM	mapJobs AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapJobsPrefs
					*******************************************************************/
					SELECT	[TestMode]		=	@tiTest,
							[NextYearMode]	=	@tiNextYear
					FROM	mapJobsPrefs AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapProcessOrder
					*******************************************************************/
					SELECT	[ActiveProcess]	= 	0
					FROM	mapProcessOrder AS tn
					WHERE	[mapJobsID] = @intJobsID
					AND		[mapFunctionsID] IN (7, 17, 25, 29)			--	7	==	This will Change the Cobra Flag in eeCampus
																		--	17	==	Send file(s) to designated FTP server
																		--	25	==	BASFXCL.CBASFXCL
																		--	29	==	BASTClient.STClient
					AND		[ActiveProcess]	= 1


					/******************************************************************
							mapJobsEmailTo
					*******************************************************************/
					SELECT	[Active] = 0
					FROM	mapJobsEmailTo AS tn
					WHERE	[mapJobsID] = @intJobsID
					AND		[Active] = 1


					/******************************************************************
							mapFileCreator
					*******************************************************************/
					SELECT	[FileNamePrefix] = 
								CASE
									-- Prefix we want to use is already exist, do nothing
									WHEN LEFT(ISNULL([FileNamePrefix], '   '), LEN(@cFNPrefix)) = @cFNPrefix 
											THEN [FileNamePrefix]
									ELSE
										CASE
											-- Filename prefix already has CY or NY in it, stripped it out and add the
											-- appropriate one
											WHEN LEFT(ISNULL([FileNamePrefix], '   '), LEN(@cNotFNPrefix)) = @cNotFNPrefix 
												THEN @cFNPrefix + RIGHT([FileNamePrefix], LEN([FileNamePrefix]) - LEN(@cFNPrefix))
											-- Prepend the FileNamePrefix w/ CY or NY
											ELSE @cFNPrefix + ISNULL([FileNamePrefix], '')
										END
								END
					FROM	mapFileCreator AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapJobsQueue
					*******************************************************************/
					SELECT
							@intEmployersID,
							@intJobsID,
							CONVERT(varchar, CAST(@vcDate AS datetime), 101),
							CONVERT(varchar, CAST(@vcTime AS datetime), 108),
							10,
							2,
							0,
							0
				END
			ELSE
				BEGIN
					/******************************************************************
							mapJobs
					*******************************************************************/
					UPDATE	tn
					SET		[SourceServerAddressID]		=	@tiServerID,
							[JobName] = 
								CASE
									-- Prefix we want to use is already exist, do nothing
									WHEN LEFT(ISNULL([JobName], '   '), LEN(@cFNPrefix)) = @cFNPrefix 
											THEN [JobName]
									ELSE
										CASE
											-- JobName prefix already has CY or NY in it, stripped it out and add the
											-- appropriate one
											WHEN LEFT(ISNULL([JobName], '   '), LEN(@cNotFNPrefix)) = @cNotFNPrefix 
												THEN @cFNPrefix + RIGHT([JobName], LEN([JobName]) - LEN(@cFNPrefix))
											-- Prepend the JobName w/ CY or NY
											ELSE @cFNPrefix + ISNULL([JobName], '')
										END
								END
					FROM	mapJobs AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapJobsPrefs
					*******************************************************************/
					UPDATE	tn
					SET		[TestMode]		=	@tiTest,
							[NextYearMode]	=	@tiNextYear
					FROM	mapJobsPrefs AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapProcessOrder
					*******************************************************************/
					UPDATE	tn
					SET		[ActiveProcess]	= 	0
					FROM	mapProcessOrder AS tn
					WHERE	[mapJobsID] = @intJobsID
					AND		[mapFunctionsID] IN (7, 17, 25, 29)			--	7	==	This will Change the Cobra Flag in eeCampus
																		--	17	==	Send file(s) to designated FTP server
																		--	25	==	BASFXCL.CBASFXCL
																		--	29	==	BASTClient.STClient
					AND		[ActiveProcess]	= 1


					/******************************************************************
							mapJobsEmailTo
					*******************************************************************/
					UPDATE	tn
					SET		[Active] = 0
					FROM	mapJobsEmailTo AS tn
					WHERE	[mapJobsID] = @intJobsID
					AND		[Active] = 1


					/******************************************************************
							mapFileCreator
					*******************************************************************/
					UPDATE	tn
					SET		[FileNamePrefix] = 
								CASE
									-- Prefix we want to use is already exist, do nothing
									WHEN LEFT(ISNULL([FileNamePrefix], '   '), LEN(@cFNPrefix)) = @cFNPrefix 
											THEN [FileNamePrefix]
									ELSE
										CASE
											-- Filename prefix already has CY or NY in it, stripped it out and add the
											-- appropriate one
											WHEN LEFT(ISNULL([FileNamePrefix], '   '), LEN(@cNotFNPrefix)) = @cNotFNPrefix 
												THEN @cFNPrefix + RIGHT([FileNamePrefix], LEN([FileNamePrefix]) - LEN(@cFNPrefix))
											-- Prepend the FileNamePrefix w/ CY or NY
											ELSE @cFNPrefix + ISNULL([FileNamePrefix], '')
										END
								END
					FROM	mapFileCreator AS tn
					WHERE	[mapJobsID] = @intJobsID


					/******************************************************************
							mapJobsQueue
					*******************************************************************/
					INSERT	INTO mapJobsQueue
							(
							mapEmployersID,
							mapJobsID,
							ScheduledDate,
							ScheduledTime,
							mapJobsFrequencyTypeID,
							Status,
							ReSchedule,
							TablesID    
							)
					SELECT
							@intEmployersID,
							@intJobsID,
							CONVERT(varchar, CAST(@vcDate AS datetime), 101),
							CONVERT(varchar, CAST(@vcTime AS datetime), 108),
							10,
							1,
							0,
							0
				END
		END

    FETCH NEXT FROM Csr INTO @intJobsID
END

CLOSE Csr
DEALLOCATE Csr


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
