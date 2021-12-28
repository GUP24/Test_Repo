CREATE PROCEDURE [STAGE].[sp_JobLogic_Orion_P01_Payroll_Paylocity]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from **Unum** to **Paylocity**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala						06/05/2008		Created TD #3019

History:	Richard W Collins			10/25/2008		TD #3106
			Termination records not showing Effective Date
			
			Richard W Collins			11/25/2008		TD #3231 
			Fixed bug with send terms once logic

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 1213
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_Orion_P01_Payroll_Paylocity]	@intEmployersID, 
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

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 1213
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Orion_P01_Payroll_Paylocity'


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
		Insert the Data into  DataOutOrionP01PayrollADP
		for people w/ Prod 37 and/or 40
************************************************************/
INSERT	INTO DataOutOrionP01PayrollPaylocity
		(
				mapEmployersID,
				mapJobsID,
				mapFileLoadLogID,
				PersonsID,
				SubscriberMapperID,
				IsSubscriber,
				PersonsMapperID,
				DependentsMapperID,
				MapperID,
				Sender,
				SenderID,
				SentDate,
				PaylocityCompanyNo,
				SSN,
				PaylocityEmployeeID,
				DeductionorEarningsIndicator,
				DeductionCode,
				EffectiveDate,
				EndDate,
--				Amount,
				Percentage,
				Frequency,
				Goal,
				PaidToDate,
				PPMax,
				YTDMax,
				AdditionalInfo,
				CalcCode,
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
				ActionFlag		)
		(
		SELECT 	DISTINCT
				mapEmployersID,
				mapJobsID,
				mapFileLoadLogID,
				PersonsID,
				SubscriberMapperID,
				IsSubscriber,
				PersonsMapperID,
				DependentsMapperID,
				MapperID,
				Sender,
				SenderID,
				SentDate,
				PaylocityCompanyNo,
				SSN,
				PaylocityEmployeeID,
				DeductionorEarningsIndicator,
				'VLIFE',			--DeductionCode
				EffectiveDate,
				EndDate,
--				Amount,
				Percentage,
				Frequency,
				Goal,
				PaidToDate,
				PPMax,
				YTDMax,
				AdditionalInfo,
				CalcCode,
				'3740',				--ProductBAFFCode
				'1',				--OptionBAFFCode
				CoverageLevelBAFFCode,
				AdditionalInformation,
				CampusProductsID,
				CampusOptionsID,
				CampuseeCoverageLevelsID,
				ProcessOrder,
				IncludeInFile,
				ArchiveData,
				ErrorFlag,
				ActionFlag		
		FROM 	DataOutOrionP01PayrollPaylocity AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		AND		P.[ProductBAFFCode] IN ('37', '40')
		AND		P.[OptionBAFFCode] != '99'
		)


/************************************************************
		Populate Amount for Product 37
************************************************************/
UPDATE	DO3740
SET		[Amount]	=	DO37.[Amount]
FROM	DataOutOrionP01PayrollPaylocity AS DO3740
		INNER JOIN DataOutOrionP01PayrollPaylocity AS DO37	ON	DO37.[mapJobsID]	=	DO3740.[mapJobsID]
														AND	DO37.[MapperID]		=	DO3740.[MapperID]
														AND	DO37.[ProductBAFFCode] 	= 	'37'
WHERE	DO3740.[mapJobsID] = @intJobsID
AND		DO3740.[ErrorFlag] IS NULL
AND		DO3740.[ProductBAFFCode] = '3740'


/************************************************************
		Populate Amount for Product 40
************************************************************/
UPDATE	DO3740
SET		[Amount]	=	CAST(ISNULL(DO3740.[Amount], 0) AS decimal(18, 2)) + CAST(ISNULL(DO40.[Amount], 0) AS decimal(18, 2))
FROM	DataOutOrionP01PayrollPaylocity AS DO3740
		INNER JOIN DataOutOrionP01PayrollPaylocity AS DO40	ON	DO40.[mapJobsID]	=	DO3740.[mapJobsID]
														AND	DO40.[MapperID]		=	DO3740.[MapperID]
														AND	DO40.[ProductBAFFCode] 	= 	'40'
WHERE	DO3740.[mapJobsID] = @intJobsID
AND		DO3740.[ErrorFlag] IS NULL
AND		DO3740.[ProductBAFFCode] = '3740'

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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollPaylocity', 'SSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollPaylocity', 'EffectiveDate',101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollPaylocity', 'EndDate',101, 	0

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
												AND	ISNULL(A.[ProductBAFFCode], '''')	=	ISNULL(B.[ProductBAFFCode], '''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 1



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Effective Date - New Elections
		**********************************************************************************************/

		UPDATE	DO
		SET		[EffectiveDate]	=	Convert(Varchar, PC.CoverageBeginDate,101),
				[EndDate]		=	NULL

		FROM	DataOutOrionP01PayrollPaylocity AS DO
			INNER JOIN Persons50 AS P
				ON 	DO.[mapJobsID]				=	P.[mapJobsID]
				AND	DO.[PersonsID]				=	P.[PersonsID]
			INNER JOIN PersonCoverage50 AS PC
				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
				AND	PC.[EmployersID] 			= 	P.[EmployersID]
				AND	PC.[PersonsID] 				= 	P.[PersonsID]
			INNER JOIN camProducts AS PROD			
				ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
				AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
				AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			INNER JOIN camOptions AS OPT	
				ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
				AND	OPT.[ProductsID]			= 	PC.[ProductsID]
				AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				AND OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[ErrorFlag] IS NULL

		/************************************************************
				Set EffectiveDate for 3740 (products 37 and 40) -  New elections 
		************************************************************/
		UPDATE	DO3740
--		SET		[EffectiveDate]	=	CASE 
--										WHEN DO37.[EffectiveDate] IS NULL THEN  Convert(Varchar, DO40.[EffectiveDate],101)
--										ELSE Convert(Varchar, DO37.[EffectiveDate],101)
--									END
		SET		[EffectiveDate]	=	CONVERT(varchar, dbo.mapMaxDate(CAST(DO37.[EffectiveDate] as datetime), CAST(DO40.[EffectiveDate] as datetime)), 101)
		FROM	DataOutOrionP01PayrollPaylocity AS DO3740
				LEFT JOIN DataOutOrionP01PayrollPaylocity AS DO37	ON	DO37.[mapJobsID]	=	DO3740.[mapJobsID]
																	AND	DO37.[MapperID]		=	DO3740.[MapperID]
																	AND	DO37.[ProductBAFFCode] 	= 	'37'
				LEFT JOIN DataOutOrionP01PayrollPaylocity AS DO40	ON	DO40.[mapJobsID]	=	DO3740.[mapJobsID]
																	AND	DO40.[MapperID]		=	DO3740.[MapperID]
																	AND	DO40.[ProductBAFFCode] 	= 	'40'
		WHERE	DO3740.[mapJobsID] = @intJobsID
		AND		DO3740.[ActionFlag] = 'N'
		AND		DO3740.[ErrorFlag] IS NULL
		AND		DO3740.[ProductBAFFCode] = '3740'

		/************************************************************
				Products 1 and 2 
				One record will be sent for each Election/Deduction Code 
				type with an amount change with an effective date equal to 
				the previous CoverageBeginDate for that Election that was 
				sent to carrier. There will be an end date on this record 
				that should be equal to the coverage end date for the original 
				Election that was sent to carrier. An additional record will be 
				sent with the new effective date equal to the CoverageChangeDate 
				and the end date on this record should be blank.
		************************************************************/
		UPDATE	DO
		SET		[EffectiveDate]	=	ADO.[EffectiveDate],
				[EndDate]		=	ISNULL(CONVERT(varchar, PC.[CoverageEndDate], 101),
									CONVERT(varchar,DateAdd(d,-1,PC.[CoverageChangeDate]),101))
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				LEFT JOIN ArchiveDataOutOrionP01PayrollPaylocity AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]			=	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 	= DO.[ProductBAFFCode]
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'TC'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('1','2')
		
		UPDATE	DO
		SET		[EffectiveDate]	=	CONVERT(varchar, PC.[CoverageChangeDate], 101),
				[EndDate]		=	NULL
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('1','2')

		/************************************************************
				Products 19, 20, 26 and 52
			 	One record will be sent for each Election/Deduction Code 
				type that has an amount change with an effective date equal 
				to the previous effective date for that Election that was sent 
				to carrier. There will be an end date on this record equal that 
				should be equal to the CoverageCostChangeDate minus one day. 
				An additional record will be sent with the new effective date 
				equal to the CoverageCostChangeDate and the end date on this 
				record should be blank.
		************************************************************/
		UPDATE	DO
		SET		[EffectiveDate]	=	ADO.[EffectiveDate],
				[EndDate]		=	CONVERT(varchar, DATEADD(dd, -1, PC.[CoverageCostChangeDate]), 101)
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				LEFT JOIN ArchiveDataOutOrionP01PayrollPaylocity AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]			=	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 	= DO.[ProductBAFFCode]
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'TC'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('19', '20', '26', '52')
		
		UPDATE	DO
		SET		[EffectiveDate]	=	CONVERT(varchar, PC.[CoverageCostChangeDate], 101),
				[EndDate]		=	NULL
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('19', '20', '26', '52')

		/************************************************************
				Products 37, 40
			 	One record will be sent for each Election/Deduction Code 
				type that has an amount change with an effective date equal 
				to the previous effective date for that Election that was sent 
				to carrier. There will be an end date on this record equal that 
				should be equal to the CoverageCostChangeDate minus one day. 
				An additional record will be sent with the new effective date 
				equal to the CoverageCostChangeDate and the end date on this 
				record should be blank.
		************************************************************/
		UPDATE	DO
		SET		[EffectiveDate]	=	ADO.[EffectiveDate],
				[EndDate]		=	CONVERT(varchar, DATEADD(dd, -1, PC.[CoverageCostChangeDate]), 101)
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				LEFT JOIN ArchiveDataOutOrionP01PayrollPaylocity AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]			=	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 	= DO.[ProductBAFFCode]
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'TC'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('37', '40')
		
		UPDATE	DO
		SET		[EffectiveDate]	=	CONVERT(varchar, PC.[CoverageCostChangeDate], 101),
				[EndDate]		=	NULL
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('37', '40')

		/************************************************************
		  		For each election type to be stopped send one record 
		  		with the effective date equal to what was previously 
		  		reported to carrier and the end date should equal the 
		  		CoverageEndDate for each applicable election type. 
		  		This will be if someone opts out of something or their 
		  		eligibility changes. 
		  		Terminations are not being sent on this file.		
		 ************************************************************/

		UPDATE	DO
		SET		[EndDate]		=	ISNULL(CONVERT(varchar, PC.[CoverageEndDate], 101),
									CONVERT(varchar,DateAdd(d,-1,PC.[CoverageChangeDate]),101)),
				-- TD #3106
				[EffectiveDate] =	ADO.[EffectiveDate]
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				--TD #3106 (Added join to ArchiveDataOut table)
				INNER JOIN ArchiveDataOutOrionP01PayrollPaylocity ADO
					ON	DO.[mapJobsID]				=	ADO.[mapJobsID]
					AND	DO.[PersonsID]				=	ADO.[PersonsID]
					AND	DO.[ProductBAFFCode]		=	ADO.[ProductBAFFCode]
				INNER JOIN Persons50 AS P
					ON 	DO.[mapJobsID]				=	P.[mapJobsID]
					AND	DO.[PersonsID]				=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
					AND	PC.[EmployersID] 			= 	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ErrorFlag] IS NULL


		/**********************************************************************************************	
				Update SentDate = Run date
		**********************************************************************************************/
		UPDATE	DO
		SET		[SentDate]		=	CONVERT(varchar, GETDATE(), 101)
		FROM	DataOutOrionP01PayrollPaylocity AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL

		
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		/*
		UPDATE	DO
		SET		[CoCode]	=	COrg.[],
				[FileNo]	=	P.[EmployerKey]
				[LastName] 	= 	P.[LastName]
		FROM	DataOutOrionP01PayrollPaylocity AS DO
				INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	P.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Do not send term'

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
	

/************************************************************
		Do not send records for product 37 and 40
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 1
FROM	DataOutOrionP01PayrollPaylocity AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ProductBAFFCode] IN ('37', '40')



/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollPaylocity', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/************************************************************
		Do not send records for product 37 and 40
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 1
FROM	DataOutOrionP01PayrollPaylocity AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ProductBAFFCode] IN ('37', '40')


/************************************************************
		If Already termed in archive, do not resend
		
		TD #3231 - Modified Archive dataout table = ArchiveDataOutOrionP01PayrollPaylocity
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 6
FROM	DataOutOrionP01PayrollPaylocity AS DO
		INNER JOIN ArchiveDataOutOrionP01PayrollPaylocity AS ADO	
			ON	DO.[mapJobsID]	=	ADO.[mapJobsID]
			AND	DO.[MapperID]		=	ADO.[MapperID]
			AND	DO.[ProductBAFFCode] 	= 	ADO.[ProductBAFFCode] 
			AND DO.[OptionBAFFCode]	=	ADO.[OptionBAFFCode]
			AND ADO.[ActionFlag]	= 'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'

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