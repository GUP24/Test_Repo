CREATE PROCEDURE [STAGE].[sp_JobLogic_Belcan_C05_FSA_Medical_Mutual]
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

Authors	:	Thuy Bui		06/26/2006

History:	Gopala			07/24/2006		Modified per TD #1473
											Removed Zeropad logic (will be done in Data Processor)
											
			Gopala			08/25/2006		Modified per TD #1473
											Removed logic for updating coverage end dates for opt out products
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 261
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Belcan_C05_FSA_Medical_Mutual]	@intEmployersID, 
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
DECLARE @dtProductPlanStartDate19 datetime    
DECLARE @dtProductPlanStartDate20 datetime    

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 26
	SET		@intJobsID 			= 261
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_TEMPLATE_Proprietary'
SET	@varTableName = 'DataOutBelcanC05FSAMedicalMutual'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Belcan_C05_MedicalMutual_FSA'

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


/************************************************************
		Update coverage change date
************************************************************/

UPDATE	DO
SET		[CoverageBeginDate] 	= 	PC.[CoverageChangeDate],
		[CoverageEndDate] 		= 	PC.[CoverageEndDate],
		[FSAOptionsID] 			= 	PC.[OptionsID],
		[UnReimbursedMedicalFSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100) + 
										ABS(PC.[PayPeriodCostPost] * 100))		-- [DeductionAmount] Both
			END,																-- [UnReimbursedMedicalFSA],
		[MedicalFSAAnnualGoalAmount] = CONVERT(varchar, ABS(PC.[GoalAmount] * 100))
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.ProductsID 	= 	PC.ProductsID
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.ProductsID 		= 	PC.ProductsID
											AND OPT.OptionsID 		= 	PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'														-- 19	==	FSA Medical
AND		OPT.OptOutFlag = 0															-- Only pull non opt out options


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[DependentFSABenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[DependentFSABenefitTerminationDate] 	= 	PC.[CoverageEndDate],
		[DepFSAOptionsID] = PC.[OptionsID],
		[DependentFSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100) + 
										ABS(PC.[PayPeriodCostPost] * 100))		-- [DeductionAmount] Both
			END,																	-- [DependentFSA],
		[DependentFSAAnnualGoalAmount] = CONVERT(varchar, ABS(PC.[GoalAmount] * 100))
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.ProductsID 	= 	PC.ProductsID
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.ProductsID 		= 	PC.ProductsID
											AND OPT.OptionsID 		= 	PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'														-- 20	==	Dep FSA Medical
AND		OPT.OptOutFlag = 0															-- Only pull non opt out options


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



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

EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeNumber'
EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'SSN'

-- CHANGE DATE FORMAT  
/*
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate', 10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  10  

EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',    '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  '-', ''  
*/

		/**************************************
			Update Coverage end dates for opt out of product 19
		*************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] 			= 	ADO.[CoverageBeginDate],
				[CoverageEndDate] 				= 	ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[MedicalFSAAnnualGoalAmount] 	= 	ADO.[MedicalFSAAnnualGoalAmount]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
--																		AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'19'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		

		/**************************************
			Update Coverage end dates for opt out of product 20
		*************************************/
		UPDATE	DO
		SET		[DependentFSABenefitEffectiveDate] 		= 	ADO.[DependentFSABenefitEffectiveDate],
				[DependentFSABenefitTerminationDate] 	= 	ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[DependentFSAAnnualGoalAmount] 			= 	ADO.[DependentFSAAnnualGoalAmount]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
	--																	AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'20'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		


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
											@intAddBackTerm		= 1,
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
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC  sp_TC_StampTermDate   @intEmployersID   		= @intEmployersID,     
									 @intJobsID     		= @intJobsID,    
									 @varTableName   		= 'DataOutBelcanC05FSAMedicalMutual',    
									 @varActionFlag   		= 'T',    
									 @varDOFieldName   		= 'CoverageEndDate',    
									 @intCoverageDate  		= 1,    
									 @varCampusVersionTable = '45',    
									 @varDateMinus1Day  	= 'CoverageBeginDate',    
									 @varProductEmployerKey = '19',    
									 @varDateForNulls  		= @varValue,    
									 @intConvertDateFormat 	= 10    


		EXEC  sp_TC_StampTermDate   @intEmployersID   		= @intEmployersID,     
									 @intJobsID     		= @intJobsID,    
									 @varTableName   		= 'DataOutBelcanC05FSAMedicalMutual',    
									 @varActionFlag   		= 'T',    
									 @varDOFieldName   		= 'DependentFSABenefitTerminationDate',    
									 @intCoverageDate  		= 1,    
									 @varCampusVersionTable = '45',    
									 @varDateMinus1Day  	= 'CoverageBeginDate',    
									 @varProductEmployerKey = '20',    
									 @varDateForNulls  		= @varValue,    
									 @intConvertDateFormat 	= 10    
		*/
		

		/**************************************
			Update Coverage end dates for opt out of product 19
		*************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] 			= 	ADO.[CoverageBeginDate],
				[CoverageEndDate] 				= 	ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[MedicalFSAAnnualGoalAmount] 	= 	ADO.[MedicalFSAAnnualGoalAmount]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
--																		AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'19'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		

		/**************************************
			Update Coverage end dates for opt out of product 20
		*************************************/
		UPDATE	DO
		SET		[DependentFSABenefitEffectiveDate] 		= 	ADO.[DependentFSABenefitEffectiveDate],
				[DependentFSABenefitTerminationDate] 	= 	ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[DependentFSAAnnualGoalAmount] 			= 	ADO.[DependentFSAAnnualGoalAmount]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
	--																	AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'20'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		


		/**************************************
			Update Coverage end dates for term of product 19 
		*************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] 			= 	ADO.[CoverageBeginDate],
				[CoverageEndDate] 				= 	P.[TerminationDate],
				[MedicalFSAAnnualGoalAmount] 	= 	ADO.[MedicalFSAAnnualGoalAmount],
				[TerminationDate]				=	P.[TerminationDate]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
--																		AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN Persons45 AS P								ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND P.[PersonsID] 		= 	DO.[PersonsID]
																		AND P.[TerminationDate] IS NOT NULL
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'19'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		

		/**************************************
			Update Coverage end dates for term of product 20
		*************************************/
		UPDATE	DO
		SET		[DependentFSABenefitEffectiveDate] 		= 	ADO.[DependentFSABenefitEffectiveDate],
				[DependentFSABenefitTerminationDate] 	= 	P.[TerminationDate],
				[DependentFSAAnnualGoalAmount] 			= 	ADO.[DependentFSAAnnualGoalAmount],
				[TerminationDate]						=	P.[TerminationDate]
		FROM	DataOutBelcanC05FSAMedicalMutual DO
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																		AND	ADO.[PersonsID]		=	DO.[PersonsID]
--																		AND	ISNULL(ADO.[FSAOptionsID], '')	=	ISNULL(DO.[FSAOptionsID], '')
				INNER JOIN Persons45 AS P								ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND P.[PersonsID] 		= 	DO.[PersonsID]
																		AND P.[TerminationDate] IS NOT NULL
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD							ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	'20'
				INNER JOIN camOptions AS OPT							ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--																		AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		



		/**************************************
			Error out Termed Coverage records only
			if they have already been sent previously
		*************************************/
/*
		UPDATE	DO
		SET		[ErrorFlag] 		= 	4
		FROM 	DataOutBelcanC05FSAMedicalMutual DO    
		INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO	
				ON  DO.[mapJobsID]=ADO.[mapJobsID]    
				AND DO.[MapperID]   = 	ADO.[MapperID]  
				AND DO.[ActionFlag] = 	ADO.[ActionFlag]   
		WHERE  	DO.[mapJobsID] = 261    
		AND DO.[TerminationDate] is null
		AND DO.[ActionFlag] = 'T'
*/

		/**********************************************************************************************     
		  	If TerminationDate is greater than 60  
		  	then error out (ErrorFlag = 1).  
		**********************************************************************************************/    
/*
		UPDATE  DO    
		SET  	ErrorFlag = 1    
		FROM 	DataOutBelcanC05FSAMedicalMutual DO    
		WHERE  	DO.[mapJobsID] = @intJobsID    
		AND 	DO.[ErrorFlag] IS NULL    
		AND		DO.[ActionFlag] = 'T'
		AND  	DATEDIFF(     
						 d,     
						 DO.[TerminationDate],     
						 GetDate()    
						) >= 60    
*/

		-- CHANGE DATE FORMAT  
		/*
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',   10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate', 10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  10  
		EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  10  

		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',    '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate',  '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  '-', ''  
		EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  '-', ''  
		*/
		
		/**********************************************************************************************     
			Modified 9/30/2005 per TD#247: 
			Included DependentFSABenefitTerminationDate in same query.  
		  	If CoverageEndDateFlag and DependentFSABenefitTerminationDate are BOTH greater than 60  
		  	then error out (ErrorFlag = 1).  
		**********************************************************************************************/    

		UPDATE  DO    
		SET  	ErrorFlag = 1    
		FROM 	DataOutBelcanC05FSAMedicalMutual DO    
				INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutualHistory ADOH	ON  DO.[mapJobsID]	= 	ADOH.[mapJobsID]    
																				AND DO.[MapperID]   = 	ADOH.[MapperID]    
																				AND ISNULL(DO.[CoverageEndDate], '')  = ISNULL(ADOH.[CoverageEndDate], '')   
																				AND ISNULL(DO.[DependentFSABenefitTerminationDate], '')  = ISNULL(ADOH.[DependentFSABenefitTerminationDate], '')   
		WHERE  	DO.[mapJobsID] = @intJobsID    
		AND 	DO.[ErrorFlag] IS NULL    
	  	AND 	DO.CoverageEndDate IS NOT NULL    
	  	AND 	DO.DependentFSABenefitTerminationDate IS NOT NULL    
		AND  	DATEDIFF(     
						 d,     
						 DO.[CoverageEndDate],     
						 GetDate()    
						) >= 60    
		AND  	DATEDIFF(     
						 d,     
						 DO.[DependentFSABenefitTerminationDate],     
						 GetDate()    
						) >= 60     


		/**********************************************************************************************     
		  Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.  
		  Err the records where BOTH CoverageEndDate AND DependentFSABenefitTerminationDate are  
		  before or equal to the coverage begin date  
		**********************************************************************************************/    

		UPDATE DO    
		SET  	ErrorFlag = 2    
		FROM 	DataOutBelcanC05FSAMedicalMutual DO    
		WHERE 	DO.mapJobsID = @intJobsID    
		AND  	DO.ErrorFlag IS NULL    
		AND  	(    
				  DATEDIFF(d, DO.[CoverageEndDate], DO.[CoverageBeginDate]) >= 0    
				  AND DO.CoverageBeginDate IS NOT NULL    
				  AND DO.CoverageEndDate IS NOT NULL    
				  )    
		AND  	(    
				  DATEDIFF(d, DO.[DependentFSABenefitTerminationDate], DO.[CoverageBeginDate]) >= 0    
				  AND DO.[DependentFSABenefitEffectiveDate] IS NOT NULL    
				  AND DO.[DependentFSABenefitTerminationDate] IS NOT NULL    
				  )  


		/**********************************************************************************************     
			Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.   
		  	Err the records that sent as new more than once. How does that happened?    
		**********************************************************************************************/    
/*
		UPDATE  DO    
		SET  	ErrorFlag = 3    
		FROM 	DataOutBelcanC05FSAMedicalMutual DO    
		  		INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutualHistory ADOH    
					ON  DO.[mapJobsID]	= 	ADOH.[mapJobsID]    
					AND DO.[MapperID]   = 	ADOH.[MapperID]    
					AND ISNULL(DO.[CoverageBeginDate], '')  = ISNULL(ADOH.[CoverageBeginDate], '')  
					AND ISNULL(DO.[DependentFSABenefitEffectiveDate], '')  = ISNULL(ADOH.[DependentFSABenefitEffectiveDate], '')    
		WHERE  	DO.[mapJobsID] = @intJobsID    
		AND 	DO.[ErrorFlag] IS NULL    
		AND  	DO.[ActionFlag] = 'N'    
		AND  	ADOH.[ActionFlag] = 'N'    
*/

		/**********************************************************************************************     
		  	Err the records that were termed in 2003    
		**********************************************************************************************/    
		SELECT 	@dtProductPlanStartDate19 = [ProductPlanStartDate]    
		FROM 	camProducts    
		WHERE 	[EmployerKey] = '19'    


		SELECT 	@dtProductPlanStartDate20 = [ProductPlanStartDate]    
		FROM 	camProducts    
		WHERE 	[EmployerKey] = '20'    


		UPDATE  DO    
		SET  	[ErrorFlag] = 4      
		FROM 	DataOutBelcanC05FSAMedicalMutual AS DO    
		WHERE  	DO.[mapJobsID] = @intJobsID    
		AND  	DO.[ErrorFlag] IS NULL    
		AND  	DO.[CoverageEndDate]  < @dtProductPlanStartDate19
		AND  	DO.[DependentFSABenefitTerminationDate] < @dtProductPlanStartDate20


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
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


/************************************************************************
Zero Pad
*************************************************************************/
/*
SET @varLogMsg = 'Zero Pad'

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
/*
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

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
