CREATE PROCEDURE stage.sp_JobLogic_SOM_P02_Payroll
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

Authors	:	Thuy Bui		06/29/2006

History:	
			Thuy Bui		03/03/2006	TD #632, set the NewModePremium to implied decimal 
			
			Thuy Bui		04/03/2006	TD #1198
										Sharon Sneed <ssneed>, 4/3/2006: 
										I found 2 issues with the file. Effective dates for terminations can not be 
										less than the product start date and if the coverage is terminated prior to 
										the record making it to the Person's coverage table and there are no 
										coverage records in the persons coverage table, the effective date should be 
										set to the effective date in the archive. ISD updated to version 2006.07
										
			Thuy Bui		04/18/2006	TD #1243, Use PC.ProductStartDate not PROD.ProductPlanStartDate
			
			Thuy Bui		08/17/2006	TD #1575
										SOM - P02 - Interface Update - Send two records (old coverage & new coverage) when employee changes options

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 86
SET		@intJobsID 			= 842
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_SOM_P02_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 86
	SET		@intJobsID 			= 842
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SOM_P02_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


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
		CoverageEndDate
*************************************************************************/
UPDATE	DO
SET		[CoverageEndDate] 	= 	PC.[CoverageEndDate],
		[EffectiveDate] 	= 	PC.[CoverageEndDate],
		[NewModePremium] 	= 	'0',
		[BenefitAmount] 	= 	'0'
FROM	DataOutSOMP02Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[ProductsID]		=	DO.[CampusProductsID]
											AND	PC.[CoverageEndDate] IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID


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


EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'PolicyNumber'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EmployeeNumber'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EffectiveDate',	110


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID		=	@intEmployersID,  
								@intJobsId 			=	@intJobsID,  
								@varTableName		=	'DataOutSOMP02Payroll',  
								@varFieldName		=	'NewModePremium',  
								@varFindStr			=	'.',  
								@varReplaceStr		=	'',
								@intPrintSQLOnly	=	0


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
											@vcAdditionalClause	= 
												'
												AND A.[ProductBAFFCode]	=	B.[ProductBAFFCode]
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		SET @varLogMsg = 'Adding back term record due to product 14 option changed!'
		
		INSERT 	INTO DataOutSOMP02Payroll
		SELECT 	DISTINCT 
				B.[mapEmployersID], 
				B.[mapJobsID], 
				B.[mapFileLoadLogID], 
				B.[PersonsID], 
				B.[SubscriberMapperID], 
				B.[IsSubscriber], 
				B.[PersonsMapperID], 
				B.[DependentsMapperID], 
				B.[MapperID], 
				B.[EmployeeSSN], 
				B.[ProductPlanCode], 
				B.[PolicyNumber], 
				'0', 
				B.[EmployerPaidPremium], 
				B.[EffectiveDate], 
				B.[EmployeeNumber], 
				B.[BenefitAmount], 
				B.[ProductBAFFCode], 
				B.[OptionBAFFCode], 
				B.[CoverageLevelBAFFCode], 
				B.[AdditionalInformation], 
				B.[CoverageEndDate], 
				B.[CampusProductsID], 
				B.[CampusOptionsID], 
				B.[CampuseeCoverageLevelsID], 
				B.[ProcessOrder], 
				B.[IncludeInFile], 
				B.[ArchiveData], 
				NULL AS [ErrorFlag], 
				'TC' AS [ActionFlag]
		FROM 	DataOutSOMP02Payroll AS A 
				INNER JOIN ArchiveDataOutSOMP02Payroll AS B 	ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
																AND A.[MapperID] 	= 	B.[MapperID] 
																AND ISNULL(A.[ProductBAFFCode], '')		=	ISNULL(B.[ProductBAFFCode], '')
																AND	ISNULL(A.[OptionBAFFCode], '')		!=	ISNULL(B.[OptionBAFFCode], '')
		WHERE 	A.[mapJobsID] = 842
		AND		ISNULL(A.[ProductBAFFCode], '') = '14'
		AND		ISNULL(A.[OptionBAFFCode], '') IN ('10', '11')
		
		
		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		/**********************************************************************************************	
				For termed record, stamp CoverageEndDate w/ archived EffectiveDate if there is not a
				corresponding record in the coverage table
		**********************************************************************************************/
		UPDATE	DO
		SET		[CoverageEndDate] 	= 	ADO.[EffectiveDate]
		FROM	DataOutSOMP02Payroll AS DO
				INNER JOIN ArchiveDataOutSOMP02Payroll AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																AND	ADO.[MapperID]		=	DO.[MapperID]
				LEFT JOIN PersonCoverage50 AS PC 				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																AND	PC.[PersonsID]		=	DO.[PersonsID]
																AND	PC.[ProductsID]		=	DO.[CampusProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		AND		PC.[PersonsID] IS NULL


		/**********************************************************************************************	
				For termed record, stamp AdditionalInformation w/ PC.ProductStartDate
		**********************************************************************************************/
		UPDATE	DO
		SET		[AdditionalInformation] 	= 	PC.[ProductStartDate]
		FROM	DataOutSOMP02Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]	=	DO.[mapJobsID]
													AND	PC.[PersonsID]	=	DO.[PersonsID]
													AND	PC.[ProductsID]	=	DO.[CampusProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		/**********************************************************************************************	
				For termed record, stamp EffectiveDate w/ CoverageEndDate
		**********************************************************************************************/
		UPDATE	DO
		SET		[EffectiveDate] 	= 	[dbo].[mapMaxDate](
															CAST(DO.[CoverageEndDate] AS datetime),
															CAST(DO.[AdditionalInformation] AS datetime)
															)
		FROM	DataOutSOMP02Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		DO.[CoverageEndDate] IS NOT NULL


		UPDATE	DO
		SET		[NewModePremium] 	= 	'0',
				[BenefitAmount] 	= 	'0'
		FROM	DataOutSOMP02Payroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		AND		DO.[CoverageEndDate] IS	NOT NULL


		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EffectiveDate',	110


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSOMP02Payroll',
									@vcColumnName	= 'CoverageEndDate',
									@intTimeOrDays	= 1
		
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
