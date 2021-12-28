CREATE PROCEDURE stage.sp_JobLogic_CUTX_C02_Delta_Dental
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
SET		@intJobsID 			= 131
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CUTX_C02_Delta_Dental]	@intEmployersID, 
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

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 17
	SET		@intJobsID 			= 131
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@varTableName = 'DataOutCuTxC02DeltaDental'

SET @varStoredProc = 'sp_JobLogic_CUTX_C02_Delta_Dental'

SET @varLogMsg = 'sp_get_Mapper40_Tables'

--Move the Data from Campus to ...40 Tables
exec sp_get_Mapper40_Tables			@intEmployersID,
									@intJobsID
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_CUTX_C02_DeltaDental'

exec sp_DATAOUT_CUTX_C02_DeltaDental		@intEmployersID, 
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
UPDATE	DataOutCuTxC02DeltaDental
SET		ErrorFlag = 1
WHERE	mapJobsID = @intJobsID
AND		GroupNumber = '99'


IF @intTrackChanges = 1 
	BEGIN
		exec sp_TrackChanges_Cutx_C02_DeltaDental		@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID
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



/*************************************************************************
Zero Pad
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSocialSecurityNumber'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'DependentSocialSecurity'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BirthDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate',	112

exec sp_br_JobReplaceField		@intEmployersID, @intJobsID,',',' '

exec [dbo].[sp_br_ReplaceField]	@intEmployersId 	= 	@intEmployersID,
								@intJobsId 			=	@intJobsID,
								@varTableName 		=	@varTableName,
								@varFieldName 		= 	'PhoneNumber',
								@varFindStr 		=	'-',
								@varReplaceStr 		=	''
								
UPDATE	DO
SET		[PhoneNumber] =
			CASE
				WHEN LEN(LTRIM(RTRIM([PhoneNumber]))) >= 10 THEN 
					RIGHT(LTRIM(RTRIM([PhoneNumber])), LEN(LTRIM(RTRIM([PhoneNumber]))) - 3)
				ELSE [PhoneNumber]
			END
FROM	DataOutCuTxC02DeltaDental AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PhoneNumber] IS NOT NULL

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'

--Update the SortFlag
UPDATE	DataOutCuTxC02DeltaDental
SET		SortFlag = 
		CASE RelationshipCode
			WHEN 'SU' 	THEN 1
			WHEN 'H'	THEN 2
			WHEN 'W'	THEN 3
			WHEN 'DP'	THEN 4
			WHEN 'S'	THEN 5
			WHEN 'D'	THEN 6
			ELSE NULL
		END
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
