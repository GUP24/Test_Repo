CREATE PROCEDURE stage.sp_JobLogic_CUTX_C01_UHC
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/23/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 17
SET		@intJobsID 			= 130
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CUTX_C01_UHC]	@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@intTestMode,
											@intAuditMode,
											@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@varTableName			varchar(100)
DECLARE	@intCountRecords		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 17
	SET		@intJobsID 			= 130
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@varTableName = 'DataOutCUTXUHCC01Detail'

SET @varStoredProc = 'sp_JobLogic_CUTX_C01_UHC'


/*************************************************************************
		sp_get_Mapper45_Tables
*************************************************************************/
/*
SET @varLogMsg = 'sp_get_Mapper45_Tables'

exec sp_get_Mapper45_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_CUTX_C01_UHC'

exec sp_DATAOUT_CUTX_C01_UHC	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		exec sp_TrackChanges_CUTX_C01_UHC		@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
/*
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
SET @varLogMsg = 'sp_BAFF_Update_Trailer_40'

exec sp_BAFF_Update_Trailer_40				@intEmployersID, 
											@intJobsID, 
											@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


SELECT	@intCountRecords = Count(*)
FROM	DataOutCUTXUHCC01Detail
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS NULL
-- Added by RWC on 9/8/2004 to match the file creator step
AND 	(
			ActionFlag IS NULL OR
			ISNULL(ActionFlag, '') != 'X'
		) 


INSERT INTO	DataOutCUTXUHCC01Header
	(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[HeaderDetailRecordCount],
	[HeaderFiller3]
	)	
VALUES
	(
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	@intCountRecords,
	'|'
	)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeID'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'MemberSocialSecurityNumber'

/* Add leading zeros to SSN */
UPDATE	DataOutCUTXUHCC01Detail
SET		EmployeeID = '00' + EmployeeID
WHERE	mapJobsID = @intJobsID
AND		ISNULL(EmployeeID, '') != ''

UPDATE	DataOutCUTXUHCC01Detail
SET		MemberSocialSecurityNumber = '00' + MemberSocialSecurityNumber
WHERE	mapJobsID = @intJobsID
AND		ISNULL(MemberSocialSecurityNumber,'') != ''

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'PermanentZipcode', '-', 	NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MailingZipcode', '-', 		NULL

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmploymentDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberBirthDate',		112
--exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'COBDate',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DeathDate',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MedicareAStartDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MedicareAStopDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MedicareBStartDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MedicareBStopDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageStartDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageStartDate2',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate2',		112

exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, '%', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, '''', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, ',', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, '.', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, ';', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, ':', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, '-', 	' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID, '_', 	' '

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, @varTableName, 'HomePhoneNumber', ' ', NULL

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'


UPDATE	DO
SET		VersionIndicator = 'V1.20'
FROM	DataOutCUTXUHCC01Detail DO
WHERE	mapJobsID = @intJobsID




SET @varLogMsg = 'Remove all traces of MemberIndicator'

/* Remove all traces of MemberIndicator */
UPDATE	DataOutCUTXUHCC01Detail
SET		MemberIndicator = ''
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
