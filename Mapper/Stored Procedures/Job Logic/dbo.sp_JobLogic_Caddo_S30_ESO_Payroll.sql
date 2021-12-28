CREATE PROCEDURE stage.sp_JobLogic_Caddo_S30_ESO_Payroll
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

Authors	:	Bobby Viall			10/18/2007

History:	Richard W Collins	03/04/2008
			TD #2891 - Modified joins for SQL 2005 performance

			Richard W Collins	03/11/2008
			TD #2902 - Corrected bug introduced on TD #2891 (formatting PayPeriodCost)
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


EXEC 	[dbo].[sp_JobLogic_Caddo_S30_ESO_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 100
	SET		@intJobsID 			= 1115
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Caddo_S30_ESO_Payroll'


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
			Field #3 - Benefit
			Field #4 - Option
			Field #6 - CoverageEffectiveDate
			Field #8 - CostChangeDate
	*************************************************************************/
	SET @varLogMsg = 'Fields #3, 4, 6 - Benefit, Option, CoverageEffectiveDate'

	UPDATE	DO
	SET		[ProductBAFFCode]		=	PROD.[EmployerKey],
			[OptionBAFFCode]		=	OPT.[EmployerKey],
			[CampusProductsID]		=	PROD.[ProductsID],
			[CampusOptionsID]		=	OPT.[OptionsID],
			[Benefit]				=	PROD.[EmployerKey],																	-- #3
			[Option]				=	OPT.[EmployerKey],																	-- #4
			[CoverageEffectiveDate]	=	CAST(dbo.mapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate]) AS datetime)	-- #6
	FROM	DataOutCaddoS30ESOPayroll DO
	INNER JOIN Persons50 AS P
		ON		P.[mapJobsID] 		=	DO.[mapJobsID]
		AND		P.[PersonsID]		=	DO.[PersonsID]
	INNER JOIN PersonCoverage50 AS PC		
		ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
		AND		PC.[PersonsID] 		= 	P.[PersonsID]
	INNER JOIN camProducts AS PROD			
		ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
	INNER JOIN camOptions AS OPT			
		ON 		OPT.[ProductsID]	= 	PC.[ProductsID]
		AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
	WHERE	DO.[mapJobsID] = @intJobsID
		AND		PROD.[EmployerKey] IN ('56','60','61','64')
		AND		OPT.[EmployerKey] <> '99'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	SET @varLogMsg = 'Fields #8 - CostChangeDate'
	
	UPDATE	DO
	SET		[CostChangeDate]		=	CAST(dbo.mapMaxDate([CoverageEffectiveDate],[CoverageEndDate]) AS datetime)			-- #8
	FROM	DataOutCaddoS30ESOPayroll DO
	WHERE	DO.[mapJobsID] = @intJobsID

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
			Field #5 - PerPayPeriodCost
	*************************************************************************/

	SET @varLogMsg = 'Field #5 - PerPayPeriodCost'

	CREATE TABLE #Deductions
	(
		PersonsID	int,
		Deduction	varchar(15)
	)

/*
	-- TD #2891 Removed
	INSERT INTO #Deductions
		SELECT	DO.[PersonsID], SUM(PC.[PayPeriodCostPost])
		FROM	DataOutCaddoS30ESOPayroll DO
		INNER JOIN Persons50 AS P
			ON		P.[mapJobsID] 		=	DO.[mapJobsID]
			AND		P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND		PROD.[EmployerKey] IN ('56','60','61','64')
		GROUP BY DO.PersonsID


*/	

	-- TD #2891 Added
	INSERT INTO #Deductions
		SELECT	DO.[PersonsID], '0'
		FROM	DataOutCaddoS30ESOPayroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
	
	
	UPDATE 	D
	SET 	Deduction = CAST(Deduction as decimal(18,2)) + PC.[PayPeriodCostPost]
	FROM	#Deductions D
			INNER JOIN PersonCoverage50 AS PC		
				ON 		PC.[PersonsID] 		= 	D.[PersonsID]
			INNER JOIN camProducts AS PROD			
				ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
	WHERE	PROD.[EmployerKey] IN ('56')
	AND		PC.[PayPeriodCostPost] > 0
	
	UPDATE 	D
		SET 	Deduction = CAST(Deduction as decimal(18,2)) + PC.[PayPeriodCostPost]
		FROM	#Deductions D
				INNER JOIN PersonCoverage50 AS PC		
					ON 		PC.[PersonsID] 		= 	D.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
		WHERE	PROD.[EmployerKey] IN ('60')
	AND		PC.[PayPeriodCostPost] > 0
	
	UPDATE 	D
		SET 	Deduction = CAST(Deduction as decimal(18,2)) + PC.[PayPeriodCostPost]
		FROM	#Deductions D
				INNER JOIN PersonCoverage50 AS PC		
					ON 		PC.[PersonsID] 		= 	D.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
		WHERE	PROD.[EmployerKey] IN ('61')
	AND		PC.[PayPeriodCostPost] > 0	
	
	UPDATE 	D
		SET 	Deduction = CAST(Deduction as decimal(18,2)) + PC.[PayPeriodCostPost]
		FROM	#Deductions D
				INNER JOIN PersonCoverage50 AS PC		
					ON 		PC.[PersonsID] 		= 	D.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
		WHERE	PROD.[EmployerKey] IN ('64')
	AND		PC.[PayPeriodCostPost] > 0	
	
	-- TD #2902
	UPDATE	DO
	--SET		DO.[PerPayPeriodCost] = '$' + D.[Deduction]
	SET		DO.[PerPayPeriodCost] = '$' + CAST(CAST(ISNULL(D.[Deduction],0) as decimal(18,2)) as varchar)
	FROM	DataOutCaddoS30ESOPayroll DO
		INNER JOIN	#Deductions as D
			ON	DO.[PersonsID] = D.[PersonsID]
	WHERE	DO.[mapJobsID] = @intJobsID

	Drop Table #Deductions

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

-- EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'PerPayPeriodCost', 10, 1
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CoverageEffectiveDate', 996, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CoverageEndDate', 996, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CostChangeDate', 996, 0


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


		--		Set Coverage End Date for termed records
		DECLARE	@varValue	varchar(255)
		SET	@varValue = CONVERT(VARCHAR, GETDATE(), 101)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutCaddoS30ESOPayroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '56',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 996

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutCaddoS30ESOPayroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '60',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 996

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutCaddoS30ESOPayroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '61',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 996

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutCaddoS30ESOPayroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '64',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 996


		
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
		
		/*************************************************************************
			Send Terms Once
		*************************************************************************/

		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutCaddoS30ESOPayroll AS DO
		INNER JOIN ArchiveDataOutCaddoS30ESOPayroll AS ADO	
			ON 	ADO.[mapJobsID]						=	DO.[mapJobsID]
			AND	ADO.[MapperID] 						= 	DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[CoverageEndDate]	IS NOT NULL
			AND		DO.[ErrorFlag] 			IS NULL
			AND 	ADO.[ActionFlag] 		= 'T'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Send Terms Once', 1


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[EEName]	=	P.[LastName] + ', ' + P.[FirstName],
				[Status]	=	CASE P.[eePersonStatusID]
									WHEN 1 THEN 'Termination'
									WHEN 2 THEN 'Death'
									WHEN 4 THEN 'Leave of Absence with Pay'
									WHEN 14 THEN 'Active'
								END
		FROM	DataOutCaddoS30ESOPayroll DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND	DO.[ActionFlag]	= 'T'
			
			
		/**********************************************************************************************	
				Send zeros for PerPayPeriodCost and set CostChangeDate to the greater of Field 6 & 7
				when there is a CoverageEndDate
		**********************************************************************************************/

		UPDATE	DO
		SET		[PerPayPeriodCost]	=	'$0.00',
				[CostChangeDate]	=	CAST(dbo.mapMaxDate(DO.[CoverageEffectiveDate],DO.[CoverageEndDate]) AS datetime)
		FROM	DataOutCaddoS30ESOPayroll DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND DO.[CoverageEndDate] IS NOT NULL
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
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
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'

-- EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'PerPayPeriodCost', 10, 1
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CoverageEffectiveDate', 996, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CoverageEndDate', 996, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS30ESOPayroll', 'CostChangeDate', 996, 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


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
