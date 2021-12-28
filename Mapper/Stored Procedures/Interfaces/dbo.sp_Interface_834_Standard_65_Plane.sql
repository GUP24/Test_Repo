CREATE PROCEDURE stage.sp_Interface_834_Standard_65_Plane
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a standard 834 Pull for all employers

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			11/10/2005

History:	Richard W Collins	02/27/2006
			Added call to delete all DOSingleBAFFxxx tables prior to transferring data from BAFFIn to DOSingleBAFF

Notes:		

Sample:

exec 		sp_Interface_834_Standard_65_Plane	xx, xxx 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE	@intAuditMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE	@varStaticFileName		varchar(255)
DECLARE	@varStaticErrorFileName	varchar(255)
DECLARE	@varDataOutSP			varchar(255)
DECLARE	@intADOHFileLoadLogID	int
DECLARE	@varOverrideFileLoadID	varchar (10)
DECLARE	@varPreserveArchives	varchar (10)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_ANSI_Job_Prefs	@intEmployersID, 
							@intJobsID,
							@intTestMode 		OUTPUT,
							@intNextYearMode	OUTPUT,
							@intTrackChanges	OUTPUT,
							@intAuditMode		OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Clear all DO BAFF Tables
*************************************************************************/
exec sp_br_DeleteDataOutBAFFTables	@intEmployersID, 
					@intJobsID

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_dt_BAFFIN_DATAOUTSINGLE		@intEmployersID, 
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/**********************************
	Clean the DataOut and Archive DataOut Tables
	Unless Job Registry Key Preserve834Archive = 1 is present for testing
**********************************/
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Preserve834Archive', @varPreserveArchives OUTPUT

IF 	ISNULL(@varPreserveArchives,0) = 0
	BEGIN
	-- Clean out DataOut and ArchiveData Out tables.
		EXEC	sp_br_Clean834Tables_65		@intJobsID
		
	/**********************************
		Look up the most recent mapFileLoadLogID 
		OR
		Use the Job Registry Key RestoreArchiveFromLoadLogID to look up mapFileLoadLogID
	**********************************/
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', @varOverrideFileLoadID OUTPUT
	
	IF 	ISNULL(@varOverrideFileLoadID,0) = 0
		BEGIN
			-- Retrieve the most recent mapFileLoadLogID
			SELECT 	TOP 1 	
					@intADOHFileLoadLogID = FLL.mapFileLoadLogID
			FROM 	mapFileLoadLog FLL
					JOIN 	ArchiveDataOut834ISAHistory ADOH	ON 	FLL.mapJobsID 			= 	ADOH.mapJobsID
																AND FLL.mapFileLoadLogID 	= 	ADOH.mapFileLoadLogID
			WHERE	FLL.mapJobsID = @intJobsID
			ORDER BY FLL.LoadDateTime DESC
	
			-- Restore the archives from history
			EXEC	sp_br_Restore834ArchiveFromHistory_65	@intJobsID,	
															@intADOHFileLoadLogID
		END
	ELSE
		BEGIN
			-- Raise error if the mapFileLoadLogID does not exist in the 834 History
			IF(NOT EXISTS(SELECT mapFileLoadLogID from ArchiveDataOut834ISAHistory WHERE mapJobsID = @intJobsID and mapFileLoadLogID = @varOverrideFileLoadID))
				BEGIN
					-- Added to allow a minus one value to not restore any history
					-- from the 834 History (runs the file as if no history exists)
					IF(Cast(@varOverrideFileLoadID as int) != -1)
						BEGIN
							SET @intError = 14
							GOTO ERRORHANDLER		
						END
				END
			ELSE
				-- Restore the archives from history using the regkey.
				EXEC	sp_br_Restore834ArchiveFromHistory_65	@intJobsID,	
																@varOverrideFileLoadID
		END	
	END	
ELSE
-- Clean Data Out only Tables (testing purposes only)
	EXEC	sp_br_Clean834DataOut_65		@intJobsID	
										
										
/*************************************************************************
CLIENT SPECIFIC TABLES
Get the Data into the 834 Tables
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'sp_DataOut',  	
							@varDataOutSP OUTPUT

IF		@varDataOutSP IS NULL
		BEGIN
			SET	@intError = 12
			GOTO ERRORHANDLER
		END
IF		@varDataOutSP IS NOT NULL
		BEGIN
SET	@varDataOutSP = 'EXEC ' + @varDataOutSP + ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar)
			EXEC 	(@varDataOutSP)

			IF @@ERROR !=0
				BEGIN
					SET @intError = 13
					GOTO ERRORHANDLER
				END
		END


--Update ErrorTableName
--UPDATE FILENAME
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticErrorFileName', @varStaticErrorFileName OUTPUT

IF 	ISNULL(@varStaticErrorFileName,0) != 1
	BEGIN
		UPDATE 	mapErrorReport
		SET 	[FileName] = CONVERT(varchar,GetDate(),CAST(@varStaticErrorFileName as int))
		WHERE 	mapJobsID = @intJobsID
	END

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticFileName', @varStaticFileName OUTPUT

IF 	ISNULL(@varStaticFileName,0) != 1
	BEGIN
		DECLARE @intDateFormat int
		
		SET 	@intDateFormat = CAST(@varStaticFileName as int)
		-- Stamp the date
		UPDATE 	mapFileCreator
		SET 	FileName = CONVERT(varchar,GetDate(), 101)
		WHERE 	mapJobsID = @intJobsID
		
		-- Convert the date
		EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', @intDateFormat
	END



---------------------------------------------------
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
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			WHEN 12 THEN 'Invalid DataOut SP Name'
			WHEN 13 THEN 'Could not Execute the DataOut sp'
			WHEN 14 THEN 'RestoreArchiveFromLoadLogID Job registry key specifies a mapFileLoadLogID that does not exist in the history'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
