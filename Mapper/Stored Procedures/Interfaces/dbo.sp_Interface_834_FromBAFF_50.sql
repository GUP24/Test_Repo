create procedure stage.sp_Interface_834_FromBAFF_50
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :   This Proc will create an 834 file from the DataOutBAFF 
	    tables.  This proc does not go to Campus for any data,
	    so the data should already be in the DataOutBAFF tables
	    (via an object or some other code).

Inputs  :   EmployersID, JobID
		
Returns :   None


History:	
Nathan Johnson		04/19/2004	Created.


Notes:		

Sample:

exec 	sp_Interface_834_FromBAFF_50	54, 211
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


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 54
	SET 	@intJobsID 			= 211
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
/*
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

*/
/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
/*
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END

*/
/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
/*
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END
*/

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
/*
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
*/

/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
/*
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

*/
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_BAFF_Standard_50	@intEmployersID, 
									@intJobsID,
									@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

*/
/*************************************************************************
CONVERSION
*************************************************************************/
--exec sp_Conversion_BAFF_Out_50		@intEmployersID, @intJobsID
exec sp_Conversion_BAFF_DataOut_to_834		@intEmployersID, @intJobsID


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
--			SET	@varDataOutSP = 'EXEC ' + @varDataOutSP + ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar)
			SET	@varDataOutSP = 'EXEC ' + @varDataOutSP + ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', -1, ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar)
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
/*                 -- njohnson
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	
*/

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
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
