CREATE PROCEDURE stage.sp_JobLogic_Pitney_Bowes_P01_Payroll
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
Purpose :	This Proc will run Job specific logic for the Payroll feed
			from Campus to Pitney Bowes

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/16/2007		TD #2183 (BAEDI) and ITG #49850

History:	Gopala					05/07/2007		TD #2183 (BAEDI)
			Updated Deduction Amount to use PayPeriodCostPost instead of MonthlyPremium.
									
			Richard W Collins		11/15/2007		TD #2662 (BAEDI) and ITG #67960
			Modified for 2008 Plan year (Product 14 terminates, Product 15 used instead)
									

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 101
SET		@intJobsID 			= 1024
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Pitney_Bowes_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 101
	SET		@intJobsID 			= 1024
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Pitney_Bowes_P01_Payroll'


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
SET @varLogMsg = 'Add Deduction Amount for EE Life'

UPDATE	DO
--TD #2183
--SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[MonthlyPremium]
SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[PayPeriodCostPost]
FROM 	DataOutPitneyBowesP01Payroll DO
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
		INNER JOIN camOptions AS OPT	
			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
			AND	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
-- TD #2662 (Changed from '14' to '15')
AND		PROD.[EmployerKey] = '15'
AND		OPT.[OptOutFlag] = 0
AND		PC.[CoverageEndDate] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		
SET @varLogMsg = 'Add Deduction Amount for SP Life'

UPDATE	DO
--TD #2183
--SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[MonthlyPremium]
SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[PayPeriodCostPost]
FROM 	DataOutPitneyBowesP01Payroll DO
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
		INNER JOIN camOptions AS OPT	
			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
			AND	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '16'
AND		OPT.[OptOutFlag] = 0
AND		PC.[CoverageEndDate] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'Add Deduction Amount for CH Life'

UPDATE	DO
--TD #2183
--SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[MonthlyPremium]
SET		[DeductionAmount] = ISNULL(DO.[DeductionAmount],0) + PC.[PayPeriodCostPost]
FROM 	DataOutPitneyBowesP01Payroll DO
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
		INNER JOIN camOptions AS OPT	
			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
			AND	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '18'
AND		OPT.[OptOutFlag] = 0
AND		PC.[CoverageEndDate] IS NULL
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPitneyBowesP01Payroll', 'DeductionAmount', '.', '', 0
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
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set the Change Code field
		**********************************************************************************************/
		SET @varLogMsg = 'Update Termination records added back to set Deduction Amount to zero'
	
	
		UPDATE	DO
		SET		[ChangeCode] = CASE WHEN [ActionFlag] in ('N','C') THEN [ActionFlag] 
									WHEN [ActionFlag] = 'T' THEN 'D'
								END
		FROM	DataOutPitneyBowesP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Set Billing Month field for those records added back from Archive
		**********************************************************************************************/
		SET @varLogMsg = 'Set Billing Month field for those records added back from Archive'
	
	
		UPDATE	DO
		SET		[BillingMonth] = LEFT(Convert(varchar,getdate(),101),2)
		FROM	DataOutPitneyBowesP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
		/**********************************************************************************************	
				Update Termination records added back to set Deduction Amount to zero
		**********************************************************************************************/
		SET @varLogMsg = 'Update Termination records added back to set Deduction Amount to zero'
	
	
		UPDATE	DO
		SET		[DeductionAmount] = '0000000'
		FROM	DataOutPitneyBowesP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		SET @varLogMsg = 'Sent Terms Once'			
		

		UPDATE	DO
		SET		[ErrorFlag] = '99'
		FROM	DataOutPitneyBowesP01Payroll DO
				INNER JOIN ArchiveDataOutPitneyBowesP01Payroll ADO
					ON		DO.[mapJobsID]	=	ADO.[mapJobsID]
					AND		DO.[PersonsID] 	=	ADO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[DeductionAmount] = '0000000'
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
