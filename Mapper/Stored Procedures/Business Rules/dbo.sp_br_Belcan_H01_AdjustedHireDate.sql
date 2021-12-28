CREATE PROCEDURE stage.sp_br_Belcan_H01_AdjustedHireDate
								(
								@intEmployersID as int, 
								@intJobsID		as int
								)

AS


/******************************************************************
Purpose :	This Proc will insert statements to update Campus AdjustedHireDate
			with what is sent on the inbound file.

Inputs  :   intEmployersID	- Employer ID
		
Returns :   None

Authors	:	Thuy Bui				11/11/2003

History:	Thuy Bui				11/11/2003		Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 26
SET	@intJobsID 			= 268

EXEC	sp_br_Belcan_H01_AdjustedHireDate 	
			@intEmployersID, 
			@intJobsID
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(8000)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(500)


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	DECLARE	@varSSN					varchar(11)
	DECLARE	@sdtAdjustedHireDate	smalldatetime

	BEGIN
		DECLARE AHD CURSOR FOR

		SELECT 	[SSN], 
				[AdjustedHireDate]
		FROM 	Persons50 
		WHERE 	[mapJobsID] = @intJobsID
		AND		[AdjustedHireDate] IS NOT NULL

		OPEN AHD
			FETCH NEXT FROM AHD INTO @varSSN, @sdtAdjustedHireDate

			WHILE @@FETCH_STATUS = 0
				BEGIN
					SET @vcSQL = 
						'
						UPDATE	P
						SET 	[AdjustedHireDate] = ''' + CONVERT(varchar, @sdtAdjustedHireDate, 101) + ''',
								[AuditLogonID] = -99
						FROM	[Persons] AS P
						WHERE 	[SSN] = ''' + @varSSN + '''
						AND		DATEDIFF(d, P.[AdjustedHireDate], CAST(''' + CONVERT(varchar, @sdtAdjustedHireDate, 101) + ''' AS smalldatetime)) != 0
						'

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES
						(@intEmployersID, @intJobsID, @intLSServerAddressesID, @vcSQL, 0)

					FETCH NEXT FROM AHD INTO @varSSN, @sdtAdjustedHireDate
				END
		CLOSE AHD

		DEALLOCATE AHD
	END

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
			WHEN 1 THEN 'Error executing ' + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
