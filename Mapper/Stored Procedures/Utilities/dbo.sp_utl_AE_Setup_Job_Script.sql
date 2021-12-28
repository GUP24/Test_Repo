CREATE PROCEDURE stage.sp_utl_AE_Setup_Job_Script
								(
								@intEmployersID 		as int, 
								@intJobsID 				as int,
								@vcLinkServer			as varchar(255) = '[10.25.136.32]',
								@vcLinkDB				as varchar(255) = '[Mapper_50]',
								@iNY					as int = 0,
								@iTest					as int = 1,
								@iSourceServerAddressID as int = 2005,
								@iTestMode				as int = 1,
								@iCleanData				as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will 
			Create script to Truncate Archive tables and copy data from 
			production Mapper to development Mapper

			Set values for
				mapJobsPrefs
					TestMode		== 1
					NextYearMode	== defined

				mapFileCreator
					FileNamePrefix	== defined

				mapProcessOrder
					ActiveProcess	== 0 for FTP & SFTP processes

				mapJobs
					SourceServerAddressID	== defined for Rollover

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		11/14/2003

History:	Thuy Bui		11/14/2003		Created

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_utl_AE_Setup_Job_Script 
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @vcPrefix 		AS varchar(255)
DECLARE @vcSQL 			AS varchar(4000)

/*
DECLARE @vcLinkServer 	AS varchar(255)
DECLARE @vcLinkDB 		AS varchar(255)

DECLARE @intEmployersID			AS int
DECLARE @intJobsID				AS int
DECLARE @iNY					AS int
DECLARE @iTest					AS int
DECLARE @iSourceServerAddressID	AS int
DECLARE @iTestMode				AS int
DECLARE @iCleanData				AS int

SET @vcLinkServer 	= '[10.25.136.32]'
SET @vcLinkDB 		= 'Mapper_50'

SET @intEmployersID = 24
SET @intJobsID 		= 439
SET @iTest 			= 1
SET @iNY   			= 1
SET	@iSourceServerAddressID = 3000
SET @iTestMode   	= 1
SET	@iCleanData 	= 0
*/

IF @iNY = 1 
	SET @vcPrefix 	= 'RO_T_NY'
ELSE
	SET @vcPrefix 	= 'RO_T_CY'


DECLARE Csr CURSOR FOR

SELECT	DISTINCT
		ArchiveTableName,
		HistoryTableName
FROM	mapJobs AS mj
		INNER JOIN mapJobsFileFormats AS mjff
			ON 	mjff.[mapJobsID] = mj.[mapJobsID]
		INNER JOIN mapFieldFormats AS mff
			ON 	mff.[mapFileFormatsID] = mjff.[mapFileFormatsID]
		INNER JOIN mapTables AS mt
			ON	mt.[mapTablesID] = mff.[mapTablesID]
WHERE	mj.[mapEmployersID] = @intEmployersID
AND		mj.[mapJobsID] = @intJobsID

DECLARE	@vcArchiveTableName	varchar(50)
DECLARE	@vcHistoryTableName	varchar(75)

DECLARE	@iCount				int

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @vcArchiveTableName, @vcHistoryTableName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET @vcSQL = 
			'
			DELETE
			FROM 	' + @vcArchiveTableName + '
			WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '

			INSERT	INTO ' + @vcArchiveTableName + '
			SELECT	*
			FROM	' + @vcLinkServer + '.' + @vcLinkDB + '.[dbo].[' + @vcArchiveTableName + ']
			WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar)
			
		IF @iTestMode = 1
			BEGIN
				PRINT @vcSQL
			END
		ELSE
			BEGIN
				IF @iCleanData = 1
					EXEC(@vcSQL)
			END

		SELECT @iCount = COUNT(*) FROM sysobjects WHERE name = @vcHistoryTableName
		
		IF @iCount > 0 
			BEGIN
				SET @vcSQL = 
					'
					DELETE
					FROM	' + @vcHistoryTableName + '
					WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '

					INSERT	INTO ' + @vcHistoryTableName + '
					SELECT	*
					FROM	' + @vcLinkServer + '.' + @vcLinkDB + '.[dbo].[' + @vcHistoryTableName + ']
					WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar)
			END

		IF @iTestMode = 1
			BEGIN
				PRINT @vcSQL
			END
		ELSE
			BEGIN
				IF @iCleanData = 1
					EXEC(@vcSQL)
			END
    END

	FETCH NEXT FROM Csr INTO @vcArchiveTableName, @vcHistoryTableName
END

CLOSE Csr

DEALLOCATE Csr


SET @vcSQL = 
	'
	-- Set TestMode & NextYearMode
	UPDATE	mjp
	SET		TestMode = ' + CAST(@iTest AS varchar) + ',
			NextYearMode = ' + CAST(@iNY AS varchar) + '
	FROM 	mapJobsPrefs AS mjp
			INNER JOIN mapJobs AS mj ON mj.[mapJobsID] = mjp.[mapJobsID]
	WHERE	mj.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		mj.[ActiveJob] = 1

	-- Disable FTP process
	UPDATE	mpo
	SET		[ActiveProcess] = 0
	FROM	mapProcessOrder AS mpo
	WHERE	mpo.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[mapFunctionsID] IN (17, 25)

	-- Set SourceServerAddressID
	UPDATE	mj
	SET		[SourceServerAddressID] = ' + CAST(@iSourceServerAddressID AS varchar) + '
	FROM	mapJobs AS mj
	WHERE	mj.[mapJobsID] = ' + CAST(@intJobsID AS varchar)


If @iTestMode = 1
	PRINT @vcSQL
Else
	EXEC(@vcSQL)


-- Set FileNamePrefix
UPDATE	mfc
SET		[FileNamePrefix] = 
			CASE
				WHEN [FileNamePrefix] IS NULL THEN @vcPrefix + '_'
				ELSE 
					CASE
						WHEN LEFT([FileNamePrefix], 5) = 'RO_T_' 
							THEN @vcPrefix + RIGHT([FileNamePrefix], LEN([FileNamePrefix]) - LEN(@vcPrefix))
						ELSE @vcPrefix + '_' + ISNULL(mfc.[FileNamePrefix], '')
					END
			END
FROM 	mapFileCreator AS mfc
		INNER JOIN mapJobs AS mj ON mj.[mapJobsID] = mfc.[mapJobsID]
WHERE	mj.[mapJobsID] = @intJobsID
AND		mj.[ActiveJob] = 1
AND		mj.[Direction] = 'OUT'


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
