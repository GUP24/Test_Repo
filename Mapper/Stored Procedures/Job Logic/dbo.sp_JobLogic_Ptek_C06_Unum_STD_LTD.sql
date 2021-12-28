CREATE PROCEDURE [Stage].[sp_JobLogic_Ptek_C06_Unum_STD_LTD]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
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

Authors	:	Christopher Richards	11/20/2002

History:	Christopher Richards 	11/20/2002	Created
			Thuy Bui				08/11/2003	Modified
												Don't send terms after 3 mos.
												
			Richard W Collins		08/01/2006	Modified
												Converted to DP.NET
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_C06_Unum_STD_LTD]	@intEmployersID, 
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


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_C06_Unum_STD_LTD'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Ptek_C06_Unum_Std_Ltd'

exec sp_DATAOUT_Ptek_C06_Unum_Std_Ltd	@intEmployersID, 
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

EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage'
							
	

							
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

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutPtekC06UnumHeader', 'ProcessDateTime', ' ','-'
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutPtekC06UnumHeader', 'ProcessDateTime', ':','.'

EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'

EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData', 'TaxPayerID'
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData', 'EmployeeID'
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage', 'EmployeeID'

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','DateOfBirth',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','HireDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','EmploymentTerminationDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','DateOfLastSalaryChange',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','OriginalHireDate',101

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage','EffectiveDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage','CoverageTerminationDate',101

EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage', 'Earnings'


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
				exec sp_TrackChanges_Ptek_C06_Unum		@intEmployersID, 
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
INSERT	INTO DataOutPtekC06UnumHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProcessDateTime],
		[CustomerNumber],
		[CustomerName],
		[EnrollmentType],
		[Filler6],
		[ErrorFlag],
		[ActionFlag]
	)
	(SELECT
			@intEmployersID,                             -- [mapEmployersID]
			@intJobsID,                                  -- [mapJobsID]
			-1,                                          -- [mapFileLoadLogID]
			--[RecordID],                                -- [RecordID]
			NULL,                                        -- [PersonsID]
			NULL,                                        -- [PersonsMapperID]
			NULL,                                        -- [DependentsMapperID]
			NULL,                                        -- [MapperID]
			'01',                                        -- [RecordType]
			CONVERT(varchar, GetDate(),121) + '000',             -- [ProcessDateTime]
			'330948957',                                 -- [CustomerNumber]
			'PTEK Holdings, Inc.',                       -- [CustomerName]
			'1',                                         -- [EnrollmentType]
			NULL,                                        -- [Filler6]
			NULL,                                        -- [ErrorFlag]
			NULL                                         -- [ActionFlag]
	)


INSERT	INTO DataOutPtekC06UnumTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[CustomerNumber],
		[TotalIndividualBasicDataRecords],
		[TotalCoverageRecords],
		[TotalPaymentDeductionRecords],
		[TotalFMLA1DataRecords],
		[TotalFMLA2DataRecords],
		[Filler8],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT
			@intEmployersID,                     		-- [mapEmployersID]
			@intJobsID,                          		-- [mapJobsID]
			-1,                                  		-- [mapFileLoadLogID]
			--[RecordID],                        		-- [RecordID]
			NULL,                                		-- [PersonsID]
			NULL,                                		-- [PersonsMapperID]
			NULL,                                		-- [DependentsMapperID]
			NULL,                                		-- [MapperID]
			'99',                                		-- [RecordType]
			'330948957',                         		-- [CustomerNumber]
			(
				SELECT 	Count(*) 
				FROM 	DataOutPtekC06UnumEmployeeData 
				WHERE 	mapJobsID = @intJobsID
				AND		ErrorFlag IS NULL
			),											-- [TotalIndividualBasicDataRecords]
			(
				SELECT 	Count(*) 
				FROM 	DataOutPtekC06UnumCoverage 
				WHERE 	mapJobsID = @intJobsID
				AND		ErrorFlag IS NULL
			),     										-- [TotalCoverageRecords]
			'0',                                 		-- [TotalPaymentDeductionRecords]
			'0',                                 		-- [TotalFMLA1DataRecords]
			'0',                                 		-- [TotalFMLA2DataRecords]
			NULL,                                		-- [Filler8]
			NULL,		                         		-- [ErrorFlag]
			NULL		                         		-- [ActionFlag]
	)



SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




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
