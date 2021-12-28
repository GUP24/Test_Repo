CREATE PROCEDURE [STAGE].[sp_JobLogic_Caseys_P01_Payroll]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from Campus to Caseys

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala						07/15/2006	Created 	QC# 3506

History:	Richard W Collins			08/06/2009	Modified	TD #3506
			Removed combination records per ISD 2009.06
			
			Richard W Collins			08/26/2009	Modified	TD #3573
			Added new logic for DeductionAmount for product 68 & 13
			
			Richard W Collins			09/14/2009	Modified	TD #3587
			Added logic to zero DeductionAmount out Casey's Action Flag = S
			
			Sean Macklin				09-Feb-2011	Modified	QC# 115890
			Updated logic for handling Action Flags.
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 133
SET		@intJobsID 			= 1320
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Caseys_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 133
	SET		@intJobsID 			= 1320
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Caseys_P01_Payroll'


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
		 Deduction Amount mapping
	*************************************************************************/		
	SET @varLogMsg = 'Deduction Amount mapping' 

	UPDATE	DO
	SET		[DeductionAmount] 	= 	PC.[PayPeriodCostPost]
			/*
				CASE PC.[TaxFlag]
						WHEN 1 THEN PC.[PayPeriodCostPre]
						ELSE		PC.[PayPeriodCostPost]
				END
			*/
	FROM	DataOutCaseysP01Payroll AS DO
			INNER JOIN PersonCoverage50 PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[EmployerKey]  			=	DO.[OptionBAFFCode] WHERE	DO.[mapJobsID] 			= @intJobsID
	AND		DO.[ProductBAFFCode] NOT IN ('13','68')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCaseysP01Payroll', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCaseysP01Payroll', 'DeductionAmount', '.', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaseysP01Payroll', 'EffectiveDate', 101, 	0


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


		/**********************************************************************************************	
				Set Change Flag for Deduction Amount changes (due to zero pad logic)
		**********************************************************************************************/
		SET @varLogMsg = 'Set Change Flag for Deduction Amount changes (due to zero pad logic)' 
		
		UPDATE	DO
		SET		ActionFlag = 'C'
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN ArchiveDataOutCaseysP01Payroll ADO
					ON	DO.[mapJobsID]			=	ADO.[mapJobsID]
					AND	DO.[PersonsID]			=	ADO.[PersonsID]
					AND	DO.[ProductBAFFCode]	=	ADO.[ProductBAFFCode]
					AND	CAST(DO.[DeductionAmount] as decimal(18,2)) != CAST(ADO.[DeductionAmount] as decimal(18,2))
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[ActionFlag] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
											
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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '5',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101



		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '13',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCaseysP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '68',
									@varDateForNulls		= @varValue,
							        @TermOnly				= 0,  
									@intConvertDateFormat	= 101											
		
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back' 
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/**********************************************************************************************	
				Casey's Action Flag Logic (A)
				-- PersonsStatusID stored in CampuseeCoverageLevelsID
		**********************************************************************************************/
		
		SET @varLogMsg = 'Caseys Action Flag Logic (A)' 
		
		UPDATE	DO
		SET		[CaseysActionFlag] = 'A'
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[CampuseeCoverageLevelsID] in (4,5,14,20)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
				Casey's Action Flag Logic (C) - DeductionAmount Change
				-- PersonsStatusID stored in CampuseeCoverageLevelsID
		**********************************************************************************************/
		
		SET @varLogMsg = 'Caseys Action Flag Logic (C) - Deduction Amount Change' 
		
		UPDATE	DO
		SET		[CaseysActionFlag] = Case
										When CAST(ISNULL(ADO.[DeductionAmount],0) as decimal(18,2)) = 0 Then 'A'
										Else 'C'
									 End
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN ArchiveDataOutCaseysP01Payroll ADO
						ON 	DO.[mapJobsID] 			= 	ADO.[mapJobsID]
						AND	DO.[PersonsID] 			= 	ADO.[PersonsID]
						AND DO.[ProductBAFFCode] 	= 	ADO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		CAST(ISNULL(DO.[DeductionAmount],0) as decimal(18,2)) != CAST(ISNULL(ADO.[DeductionAmount],0) as decimal(18,2))
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
				Casey's Action Flag Logic (A) - ProductPlanCode Change
				-- PersonsStatusID stored in CampuseeCoverageLevelsID
		**********************************************************************************************/
		
		SET @varLogMsg = 'Caseys Action Flag Logic (C) - Deduction Amount Change' 
		
		UPDATE	DO
		SET		[CaseysActionFlag] = 'A'
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN ArchiveDataOutCaseysP01Payroll ADO
						ON 	DO.[mapJobsID] 			= 	ADO.[mapJobsID]
						AND	DO.[PersonsID] 			= 	ADO.[PersonsID]
						AND DO.[ProductBAFFCode] 	= 	ADO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[ProductPlan],'') != ISNULL(ADO.[ProductPlan],'')

		Insert Into DataOutCaseysP01Payroll (
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsID,
			SubscriberMapperID,
			IsSubscriber,
			PersonsMapperID,
			DependentsMapperID,
			MapperID,
			SSN,
			FirstName,
			LastName,
			ProductPlan,
			CaseysActionFlag,
			DeductionAmount,
			Filler,
			EffectiveDate,
			ProductBAFFCode,
			OptionBAFFCode,
			CoverageLevelBAFFCode,
			AdditionalInformation,
			CampusProductsID,
			CampusOptionsID,
			CampuseeCoverageLevelsID,
			ProcessOrder,
			IncludeInFile,
			ArchiveData,
			ErrorFlag,
			ActionFlag)
		Select
			ADO.mapEmployersID,
			ADO.mapJobsID,
			ADO.mapFileLoadLogID,
			ADO.PersonsID,
			ADO.SubscriberMapperID,
			ADO.IsSubscriber,
			ADO.PersonsMapperID,
			ADO.DependentsMapperID,
			ADO.MapperID,
			ADO.SSN,
			ADO.FirstName,
			ADO.LastName,
			ADO.ProductPlan,
			'S',
			ADO.DeductionAmount,
			ADO.Filler,
			Convert (Char, Cast (DO.EffectiveDate As DateTime) - 1,101),
			ADO.ProductBAFFCode,
			ADO.OptionBAFFCode,
			ADO.CoverageLevelBAFFCode,
			ADO.AdditionalInformation,
			ADO.CampusProductsID,
			ADO.CampusOptionsID,
			ADO.CampuseeCoverageLevelsID,
			ADO.ProcessOrder,
			ADO.IncludeInFile,
			ADO.ArchiveData,
			ADO.ErrorFlag,
			'C'
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN ArchiveDataOutCaseysP01Payroll ADO
						ON 	DO.[mapJobsID] 			= 	ADO.[mapJobsID]
						AND	DO.[PersonsID] 			= 	ADO.[PersonsID]
						AND DO.[ProductBAFFCode] 	= 	ADO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[ProductPlan],'') != ISNULL(ADO.[ProductPlan],'')

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/**********************************************************************************************	
				Casey's Action Flag Logic (S) - Termination
				-- PersonsStatusID stored in CampuseeCoverageLevelsID
		**********************************************************************************************/
		
		SET @varLogMsg = 'Caseys Action Flag Logic (S) - Termination' 
		
		UPDATE	DO
		SET		[CaseysActionFlag] = 'S'
		FROM	DataOutCaseysP01Payroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] in (1,3,13,14,4,5,20)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
				Casey's Action Flag Logic (S) - Termination
				-- PersonsStatusID stored in CampuseeCoverageLevelsID
				
				TD #3587 - Set Deduction Amount to zero when Casey's action flag = S
		**********************************************************************************************/
		
		SET @varLogMsg = 'Set Deduction Amount to zero when Caseys action flag = S' 
		
		UPDATE	DO
		SET		[DeductionAmount] = '0'
		FROM	DataOutCaseysP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		[CaseysActionFlag] = 'S'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

										
		/**********************************************************************************************	
				Do not send terms more than once
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send terms more than once' 
		
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutCaseysP01Payroll AS DO
				INNER JOIN ArchiveDataOutCaseysP01Payroll AS ADO
					ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 		= 	DO.[MapperID]
					AND	ISNULL(ADO.[ProductBAFFCode], '') 		= 	ISNULL(DO.[ProductBAFFCode], '')
					AND	ISNULL(ADO.[EffectiveDate], '') 	= 	ISNULL(DO.[EffectiveDate], '')
					AND	DO.[ActionFlag] 	=	ADO.[ActionFlag]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EffectiveDate] IS NOT NULL
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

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
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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