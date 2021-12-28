create procedure stage.sp_Interface_834_Standard_65_DEBUG
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard 834 Pull for all employers

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		2/25/2005

History:	Richard W Collins		06/07/2005	
			Changed RestoreArchiveFromLoadLogID logic to not restore
			834 data from history to archive if the value passed is -1.
			This will allow the flexibility to run an 834 file with no 
			data in the archive.
			
			Richard W Collins		07/07/2005
			Added new logic for job registry key "Preserve834Archive" which
			will leave the archive tables intact when running an 834 file.
			
			Richard W Collins		11/02/2005
			Added logic at the end of the interface to save the most recently archived
			mapFileLoadLogID to the RestoreArchiveFromLoadLogID job registry key.  This allows 
			a user to override the archive restore to a different point in history and the job 
			automatically sets the key to the correct value for subsequent jobs.
			
			Richard W Collins		01/16/2006
			Added Debug Inserts to MapJobMonitor to determine where job has executed.
			
Notes:		

Sample:

exec 		sp_Interface_834_Standard_65	xx, xxx 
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
DECLARE @varTruncateTables		varchar (10)

DECLARE @varDB                  varchar(150)
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
*/

SET NOCOUNT ON

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Start'

exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'TruncateTables', @varTruncateTables OUTPUT
IF ISNULL(@varTruncateTables,0) = 1
	BEGIN
		exec sp_br_TruncateTables @intEmployersID, @intJobsID
		exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'TRUNCATED Tables'	
		
	END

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
							
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'ANSI Job Prefs'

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
											
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'LoadLogID'
											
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

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Clear map Error Table'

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

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Linked Server'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
									
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'camTables'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'xxxCampus Tables + Consolidation'
/*************************************************************************
Move the Data from Campus to ...50 Tables
*************************************************************************/									
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'xxx50 Tables'
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_br_DeleteDataOutBAFFTables	@intEmployersID, 
					@intJobsID

					
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Clear DataOutBAFF Tables'


exec sp_DATAOUT_BAFF_Standard_50	@intEmployersID, 
					@intJobsID,
					@intLogLoadID
					
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Load DataOutBAFF Tables'
					
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion_BAFF_Out_50		@intEmployersID, 
									@intJobsID

									
exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'BAFF Coversions'									
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/**********************************
	Update BAFF Defaults
**********************************/
--Move the records into the DataOutSingleBAFF Tables
EXEC sp_br_CopyBAFFtoSingleBAFFTables	@intJobsID 				= @intJobsID,
										@intUpdateCore834Values = 1


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Copy BAFF to Single'									

/**********************************
	Clean the DataOut and Archive DataOut Tables
	Unless Job Registry Key Preserve834Archive = 1 is present for testing
**********************************/
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Preserve834Archive', @varPreserveArchives OUTPUT

						

IF 	ISNULL(@varPreserveArchives,0) = 0
	BEGIN
		exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Preserve Archives? NO'									
	-- Clean out DataOut and ArchiveData Out tables.
		EXEC	sp_br_Clean834Tables_65		@intJobsID
		exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Clean DO and ADO 834 tables'											
		
	/**********************************
		Look up the most recent mapFileLoadLogID 
		OR
		Use the Job Registry Key RestoreArchiveFromLoadLogID to look up mapFileLoadLogID
	**********************************/
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', @varOverrideFileLoadID OUTPUT
	
	SET @varDB = 'Get MapFileLoadLogID = ' + 	@varOverrideFileLoadID	
	
	exec sp_br_DebugPoint @intEmployersID, @intJobsID,	@varDB					 
	
	IF 	ISNULL(@varOverrideFileLoadID,0) = 0
		BEGIN
			-- Retrieve the most recent mapFileLoadLogID
			SELECT TOP 1 	@intADOHFileLoadLogID = FLL.mapFileLoadLogID
			FROM 	mapFileLoadLog FLL
			JOIN 	ArchiveDataOut834ISAHistory ADOH
				ON FLL.mapJobsID = ADOH.mapJobsID
				AND FLL.mapFileLoadLogID = ADOH.mapFileLoadLogID
			WHERE	FLL.mapJobsID = @intJobsID
			ORDER BY FLL.LoadDateTime DESC
	
			-- Restore the archives from history
			EXEC	sp_br_Restore834ArchiveFromHistory_65	@intJobsID,	
									@intADOHFileLoadLogID
									
			SET @varDB = 'Restored Archvives = ' + 	@intADOHFileLoadLogID	
			
			exec sp_br_DebugPoint @intEmployersID, @intJobsID, 	@varDB						 						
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
										
				SET @varDB = 'Restored Archvives = ' + 	@varOverrideFileLoadID	
				
				exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB							 																		
		END	
	END	
ELSE
BEGIN
-- Clean Data Out only Tables (testing purposes only)
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Preserve Archives? YES'		
	
	EXEC	sp_br_Clean834DataOut_65		@intJobsID	

			exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Clean only DO 834 '
END									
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
			SET @varDB = 'Execute '		+ @varDataOutSP
			
			exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
			
			EXEC 	(@varDataOutSP)
			SET 	@varDB =  'Completed '		+ @varDataOutSP
			exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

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
		EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator',
					    'FileName', @intDateFormat
	END



---------------------------------------------------
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/****************************************************	
	If we are not Preserving the 834 archive:
	
	Retrieve the most recent mapFileLoadLogID
	and save it to the RestoreArchiveFromLoadLogID Registry Key
****************************************************/
IF 	ISNULL(@varPreserveArchives,0) = 0
	BEGIN

		SELECT TOP 1 	@intADOHFileLoadLogID = FLL.mapFileLoadLogID
		FROM 	mapFileLoadLog FLL
		JOIN 	ArchiveDataOut834ISAHistory ADOH
			ON FLL.mapJobsID = ADOH.mapJobsID
			AND FLL.mapFileLoadLogID = ADOH.mapFileLoadLogID
		WHERE	FLL.mapJobsID = @intJobsID
		ORDER BY FLL.LoadDateTime DESC
		
		-- Check to see if any Archives are found
		IF (ISNULL(@intADOHFileLoadLogID,'') != '')
			BEGIN
			
				-- If so then insert new Job registry key OR Update existing one.
				IF exists (Select * from mapJobsRegistry Where mapJobsID = @intJobsID and KeyValue ='RestoreArchiveFromLoadLogID')
					BEGIN
						-- Update Job Registry key
						UPDATE	MJR
						SET		MJR.[Value] = Cast(@intADOHFileLoadLogID as varchar)
						FROM	mapJobsRegistry MJR
						WHERE	MJR.[mapJobsID] = @intJobsID
						AND		KeyValue = 'RestoreArchiveFromLoadLogID'
					END
				ELSE
					BEGIN
						-- Insert Job Registry key if none exists.
						Insert Into mapJobsRegistry (mapEmployersID, mapJobsID, KeyValue, Value)
						SELECT	@intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', Cast(@intADOHFileLoadLogID as varchar)
					END
					
			END	-- File Load LogID 
			
	END	-- Preserve 834 Archive
	
	
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 15
		GOTO ERRORHANDLER
	END

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Completed Interface SP '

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
			WHEN 15 THEN 'Problem Setting new RestoreArchiveFromLoadLogID Job registry key at the end of the job.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
