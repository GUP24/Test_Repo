CREATE PROCEDURE [Stage].[sp_JobLogic_Brevard_County_C04_Aflac_FSA]        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Brevard County to Aflac **QUACK!!** FSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				12/02/2003

History:	Thuy Bui				12/02/2003	Created

			Thuy Bui				01/16/2004	Modified
												Remove filename for mapFileCreator

			Thuy Bui				05/26/2004	Modified
												Calculate YearToDateAmountDeducted for terminated record

			Thuy Bui				06/09/2004	Modified
												There should only be one record for both FSA products

			Richard W Collins		08/04/2004	Modified	Added code to filter Products to 840,841 as well as 
												deleting the DataOutFSAActive Table for prior jobs.

			Richard W Collins / Thuy Bui		08/09/2004	Modified	Rearraged code to allow for adding back terms as the only
												data source for populating the DataOutFSATerm table.
												
			Richard W Collins		06/27/2006	Modified
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 43
SET		@intJobsID 			= 447
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C04_Aflac_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 43
	SET		@intJobsID 			= 447
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE	@varTableName			varchar(100)
DECLARE	@varTableNameTerm		varchar(100)



SET NOCOUNT ON

SET	@varTableName = 'DataOutBrevardC04AflacFSAActive'
SET	@varTableNameTerm = 'DataOutBrevardC04AflacFSATerminate'

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C04_Aflac_FSA'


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

/************************************************************
		TNB 20040526
		Calculate YearToDateAmountDeducted for terminated record
************************************************************/
UPDATE	DOA
SET		[AdditionalInformation] = 
			CASE
				WHEN DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) > 0 
					THEN CAST(PC.[MonthlyCostPre] * DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) AS varchar(20))
				ELSE NULL				
			END
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN camProducts 		AS PROD ON	PROD.[EmployerKey] 	IN 	('19', '20')
											AND PROD.[EmployerKey] 	= 	DOA.[ProductBAFFCode]
		INNER JOIN camOptions 		AS OPT	ON	OPT.[ProductsID] 	= 	PROD.[ProductsID]
											AND OPT.[OptOutFlag]	=	0
		INNER JOIN PersonCoverage50 AS PC	ON 	PC.[mapJobsID] 		=	DOA.[mapJobsID]
											AND	PC.[ProductsID]		=	PROD.[ProductsID]
WHERE	DOA.[mapJobsID] = @intJobsID
AND		DOA.[CoverageEndDate] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Calculate YearToDateAmountDeducted for terminated record', 1, -1 , @@ERROR


/*************************************************************************
		URM Election Amt (Per Paycheck and Annual)
*************************************************************************/
UPDATE	DOA
SET		[URMElectionAmtPerPaycheck] = 	PC.[PayPeriodCostPre],
		[URMElectionAmtAnnual] 		= 	PC.[GoalAmount],
		[NumberOfDeductions]		= 	CAST((PC.[GoalAmount] / [PayPeriodCostPre]) AS int)
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID]		=	DOA.[mapJobsID]
			AND	PC.[PersonsID] 		= 	DOA.[PersonsID]
			AND	PC.[ProductsID] 	= 	DOA.[CampusProductsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey] 	= 	'19'
			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey] 	=	DOA.[ProductBAFFCode]
WHERE	DOA.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'URM Election Amt (Per Paycheck and Annual)', 1, -1 , @@ERROR

/*************************************************************************
		DDC Election Amt (Per Paycheck and Annual)
*************************************************************************/
UPDATE	DOA
SET		[DDCElectionAmtPerPaycheck] = 	PC.[PayPeriodCostPre],
		[DDCElectionAmtAnnual] 		= 	PC.[GoalAmount],
		[NumberOfDeductions]		= 	
			CASE
				WHEN [NumberOfDeductions] IS NULL THEN CAST((PC.[GoalAmount] / [PayPeriodCostPre]) AS int)
				ELSE [NumberOfDeductions]
			END
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID]		=	DOA.[mapJobsID]
			AND	PC.[PersonsID] 		= 	DOA.[PersonsID]
			AND	PC.[ProductsID] 	= 	DOA.[CampusProductsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey] 	= 	'20'
			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey] 	=	DOA.[ProductBAFFCode]
WHERE	DOA.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'DDC Election Amt (Per Paycheck and Annual)', 1, -1 , @@ERROR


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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'EffectiveDate', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameTerm, 'TermDate', 		101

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

		/*************************************************************************
			Err records in DataOutBrevardC04AflacFSATerminate with 
			ActionFlag = 'T' due to sp_Change_Mark_New_Records adding back
			term record
		*************************************************************************/
		UPDATE	DOT
		SET		[ErrorFlag] = 2
		FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
		WHERE	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error termed records in DataOutBrevardC04AflacFSATerminate', 1, -1 , @@ERROR								

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBrevardC04AflacFSAActive',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records, Product 19', 1, -1 , @@ERROR								
			

		EXEC 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBrevardC04AflacFSAActive',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records, Product 20', 1, -1 , @@ERROR								

		/************************************************************
				TNB 20040526
				Calculate YearToDateAmountDeducted for terminated record
		************************************************************/
		UPDATE	DOA
		SET		[AdditionalInformation] = 
					CASE
						WHEN DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) > 0 
							THEN CAST(PC.[MonthlyCostPre] * DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) AS varchar(20))
						ELSE NULL				
					END
		FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
				INNER JOIN camProducts 		AS PROD ON	PROD.[EmployerKey] 	IN 	('19', '20')
													AND PROD.[EmployerKey] 	= 	DOA.[ProductBAFFCode]
				INNER JOIN camOptions 		AS OPT	ON	OPT.[ProductsID] 	= 	PROD.[ProductsID]
													AND OPT.[OptOutFlag]	=	0
				INNER JOIN PersonCoverage50 AS PC	ON 	PC.[mapJobsID] 		=	DOA.[mapJobsID]
													AND	PC.[ProductsID]		=	PROD.[ProductsID]
		WHERE	DOA.[mapJobsID] = @intJobsID
		AND		DOA.[ActionFlag] = 'T'
		AND		DOA.[CoverageEndDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Calculate YearToDateAmountDeducted for terminated record', 1, -1 , @@ERROR								
		
		
		/************************************************************
				Insert the PERSON Data into  -- DataOutBrevardC04AflacFSATerminate
				Move records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
				to DataOutBrevardC04AflacFSATerminate
		************************************************************/
		INSERT	INTO DataOutBrevardC04AflacFSATerminate(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[SubscriberMapperID],
				[IsSubscriber],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[SocialSecurityNumber],
				[LastName],
				[FirstName],
				[MiddleInitial],
				[TypeOfAccount],
				[TermDate],
				[DateOfLastPayrollDeduction],
				[YearToDateAmountDeducted],
				[ProductBAFFCode],
				[OptionBAFFCode],
				[CoverageLevelBAFFCode],
				[AdditionalInformation],
				[CampusProductsID],
				[CampusOptionsID],
				[CampuseeCoverageLevelsID],
				[ProcessOrder],
				[IncludeInFile],
				[ArchiveData],
				[ErrorFlag],
				[ActionFlag]
				)
				(
				SELECT DISTINCT
						@intEmployersID,                                               		-- [mapEmployersID]
						@intJobsID,                                                    		-- [mapJobsID]
						DOA.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						--RecordID,                                                    		-- [RecordID]
						DOA.[PersonsID],                                                    -- [PersonsID]
						DOA.[SubscriberMapperID],                                           -- [SubscriberMapperID]
						DOA.[IsSubscriber],                                                 -- [IsSubscriber]
						DOA.[PersonsMapperID],                                              -- [PersonsMapperID]
						DOA.[DependentsMapperID],                                           -- [DependentsMapperID]
						DOA.[MapperID],                                                     -- [MapperID]
						DOA.[SocialSecurityNumber],                                         -- [SocialSecurityNumber]
						DOA.[LastName],                                                     -- [LastName]
						DOA.[FirstName],                                                    -- [FirstName]
						DOA.[MiddleInitial],                                                -- [MiddleInitial]
						DOA.[ProductBAFFCode],                                              -- [TypeOfAccount]
						DOA.[CoverageEndDate],                                              -- [TermDate]
						Null,                                   							-- [DateOfLastPayrollDeduction]
						Null,                                     							-- [YearToDateAmountDeducted]
						DOA.[ProductBAFFCode],                                              -- [ProductBAFFCode]
						DOA.[OptionBAFFCode],                                               -- [OptionBAFFCode]
						DOA.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
						DOA.[AdditionalInformation],                                        -- [AdditionalInformation]
						DOA.[CampusProductsID],                                             -- [CampusProductsID]
						DOA.[CampusOptionsID],                                              -- [CampusOptionsID]
						DOA.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
						DOA.[ProcessOrder],                                                 -- [ProcessOrder]
						DOA.[IncludeInFile],                                                -- [IncludeInFile]
						DOA.[ArchiveData],                                                  -- [ArchiveData]
						NULL,                                                           	-- [ErrorFlag]
						'T'                                                            		-- [ActionFlag]
		
				FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
				WHERE	DOA.[mapJobsID] = @intJobsID
				AND	DOA.[CoverageEndDate] IS NOT NULL
		)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert PERSON data into DataOutBrevardC04AflacFSATerminate', 1, -1 , @@ERROR								

		/*************************************************************************
				TNB 20040526
				YearToDateAmountDeducted
		*************************************************************************/
		UPDATE	DOT
		SET		[YearToDateAmountDeducted] = LEFT([AdditionalInformation], 20)
		FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
		WHERE	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[AdditionalInformation] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update YearToDateAmountDeducted in DataOutBrevardC04AflacFSATerminate', 1, -1 , @@ERROR								

		/*************************************************************************
				Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
		*************************************************************************/
		UPDATE	DOA
		SET		[ErrorFlag] = 3
		FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		WHERE	DOA.[mapJobsID] = @intJobsID
		AND		DOA.[CoverageEndDate] IS NOT NULL
		AND		DOA.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate', 1, -1 , @@ERROR								


		/*************************************************************************
				Err records in DataOutBrevardC04AflacFSATerminate with 
				CoverageEndDate greater than 30 days from today date
		*************************************************************************/
		UPDATE	DOT
		SET		[ErrorFlag] = 4
		FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
		WHERE	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[ActionFlag] = 'T'
		AND		DOT.[ErrorFlag] IS NULL
		AND		DATEDIFF(dd, DOT.[TermDate], GETDATE()) >= 30
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Err records in DataOutBrevardC04AflacFSATerminate with CoverageEndDate greater than 30 days from today date', 1, -1 , @@ERROR
			


		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	


/*************************************************************************
		Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
*************************************************************************/
UPDATE	DOA
SET	[ErrorFlag] = 1
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
WHERE	DOA.[mapJobsID] = @intJobsID
AND	DOA.[CoverageEndDate] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate', 1, -1 , @@ERROR								


/************************************************************
		TNB 20040609
		Putting Product 20 information in Product 19 record
************************************************************/
UPDATE	DO19
SET	[DDCElectionAmtPerPaycheck]	= 	DO20.[DDCElectionAmtPerPaycheck],
	[DDCElectionAmtAnnual] 		= 	DO20.[DDCElectionAmtAnnual]
FROM 	DataOutBrevardC04AflacFSAActive	AS DO19
	INNER JOIN DataOutBrevardC04AflacFSAActive	AS DO20
		ON	DO20.[mapJobsID]		=	DO19.[mapJobsID]
		AND	DO20.[MapperID]			=	DO19.[MapperID]
		AND	DO20.[ProductBAFFCode]	=	'20'
WHERE	DO19.[mapJobsID] = @intJobsID
AND	DO19.[ProductBAFFCode] = '19'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Putting Product 20 information in Product 19 record', 1, -1 , @@ERROR								


/************************************************************
		TNB 20040609
		Do not send Product 20 record
************************************************************/
UPDATE	DO20
SET	[ErrorFlag]	= 2
FROM 	DataOutBrevardC04AflacFSAActive	AS DO19
	INNER JOIN DataOutBrevardC04AflacFSAActive	AS DO20
		ON	DO20.[mapJobsID]		=	DO19.[mapJobsID]
		AND	DO20.[MapperID]			=	DO19.[MapperID]
		AND	DO20.[ProductBAFFCode]	=	'20'
WHERE	DO19.[mapJobsID] = @intJobsID
AND	DO19.[ProductBAFFCode] = '19'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send Product 20 record', 1, -1 , @@ERROR								


/*************************************************************************
	Convert TypeOfAcount from 19,20 to URM,DCC respectively
*************************************************************************/

UPDATE	DataOutBrevardC04AflacFSATerminate
SET	TypeOfAccount = 'URM'
Where	TypeOfAccount = '19'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Convert TypeOfAcount from 19', 1, -1 , @@ERROR								


UPDATE	DataOutBrevardC04AflacFSATerminate
SET	TypeOfAccount = 'DDC'
Where	TypeOfAccount = '20'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Convert TypeOfAcount from 20', 1, -1 , @@ERROR								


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