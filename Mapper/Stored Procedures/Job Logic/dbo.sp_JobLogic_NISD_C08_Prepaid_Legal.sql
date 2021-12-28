CREATE PROCEDURE [Stage].[sp_JobLogic_NISD_C08_Prepaid_Legal]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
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

Authors	:	Thuy Bui		06/28/2006

History:	R.Collins			08/24/2005	Removed TRUNC. and replaced with Delete from

			Thuy Bui			02/23/2006	Per Justin Sharp, Electronic Process Consultant, Pre-Paid Legal Services, Inc. 
											The file's trailer total should not include the header or trailer in the count.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 241
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_C08_Prepaid_Legal]	@intEmployersID, 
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

DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 241
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_C08_Prepaid_Legal'


--Move the Data from Campus to ... Tables
exec sp_dt_Out_MapperCampusToMapper	@intEmployersID,
									@intJobsID,
									@intPersons = 1,
									@intPersonCoverage = 1,
									@intDependents = 1,
									@intDependentCoverage = 1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

/*
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
*/
exec sp_DATAOUT_Northside_C8_Prepaid_Legal	@intEmployersID, 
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

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0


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
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		/*
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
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
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE FROM DataOutPLICC011PrepaidLegalHeader
	
--JobType

--Insert the New Header
INSERT INTO DataOutPLICC011PrepaidLegalHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[FileDate],
	[TransmitterName]
	-- [Filler],
	-- [ErrorFlag],
	-- [ActionFlag] 
	)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		GETDATE(),
		'Northside ISD'
		)

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE FROM DataOutPLICC011PrepaidLegalTrailer

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalParticipant
WHERE 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalDependent
WHERE 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

--Insert the new Trailer
INSERT 	INTO DataOutPLICC011PrepaidLegalTrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[FileDate],
		[TransmitterName],
		[CountOfRecords]
		-- [Filler],
		-- [ErrorFlag],
		-- [ActionFlag] 
		)
VALUES	(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		GETDATE(),
		'Northside ISD',
		@intCountParticipant + @intCountDependent	--	 + 2
		)


-- Get Work Phone Extension
UPDATE 	DataOutPLICC011PrepaidLegalParticipant
SET 	WorkPhoneExtension = SUBSTRING(WorkPhone, 
										CHARINDEX(' ', WorkPhone, 1) + 1, 
										Len(WorkPhone) - CHARINDEX(' ', WorkPhone, 1) + 1)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

-- Strip out dashes in fields
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'HomePhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'WorkPhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'MemberNumber', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 	'MemberNumber', '-', NULL

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageEffectiveDate', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalHeader', 'FileDate', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalTrailer', 'FileDate', 20



-- Blank out AgentofRecord field
UPDATE	DO
SET		[AgentOfRecord] = NULL
FROM	DataOutPLICC011PrepaidLegalParticipant AS DO
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		[AgentOfRecord] IS NOT NULL


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Check Required fields

-- Employee
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'Address'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'City'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'State'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'PostalCode'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'HomePhone'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'GroupNumber'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'AgentOfRecord'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'

-- Dependent
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RelationshipID'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)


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
