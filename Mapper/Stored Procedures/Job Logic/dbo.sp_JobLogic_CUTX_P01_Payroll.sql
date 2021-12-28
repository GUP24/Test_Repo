CREATE PROCEDURE stage.sp_JobLogic_CUTX_P01_Payroll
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
Purpose :	This Proc will run Job specific logic for the Payroll data feed 
			from Campus to Credit Union of Texas

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				08/22/2003

History:	Thuy Bui				08/22/2003	Created

			Thuy Bui				10/03/2003	Modified
												Version 2003.5, See 1.6 in the ISD for detail

			Thuy Bui				11/09/2005	TD #448
												The person ID 503179 - has coverage effective 11/1 with an end date of 
												11/30.  Shannon is expecting to see deduction amounts on this file and 
												cancelled deduction code on the 12/5/2005 file.
												Because of running file out of sequence, this person was on the 10/24/2005
												file but was not sent. When we pulled the data on 10/25/2005, this person
												was not on the file. Therefore, the coverage effective record & the 
												coverage terminated record was not receive. According to the current logic,
												only the terminated record will receive by client.
												Nothing has been changed. Will pull files to test first and will 
												implement code change if neccessary.
												
												Err out record with CoverageBeginDate or CoverageEndDate >= 
												PayrollSnapDate. This is because CoverageEndDate = Nov 30 2005. Is this 
												the case where we will have to check to see if an active record has not 
												sent that we send one? --- yes
			
			Richard W Collins		05/22/2006	Converted to DP.NET
			
			Richard W Collins		01/22/2007	Modified per BAEDI TD #2087 and ITG #46912
												Columns G and H should be Y for anyone who does not have product 13 or 
												has product 13 with a CoverageEndDate.  It should only be N for someone 
												who has product 13 active.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 17
SET		@intJobsID 			= 402
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CUTX_P01_Payroll]	@intEmployersID, 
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
DECLARE @intCampusEmployersID	int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 17
	SET		@intJobsID 			= 402
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_CUTX_P01_Payroll'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
		Retrieve Campus EmployersID for use in 
		determining Consolidation Date
*************************************************************************/
SET @varLogMsg = 'Retrieve Campus EmployersID'	

SELECT	@intCampusEmployersID = [EmployersID]
FROM	camEmployers
WHERE	[EmployerKey] = @intEmployersID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/


/*************************************************************************
		Remove DeductionCode 6, 13, and 51
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DeductionCode] IN ('6', '13', '51')

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove DeductionCode 6, 13, and 51', 1


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Custom Updates for CUTX P01
*************************************************************************/
UPDATE	DO
SET		[CompanyCode] = 
			CASE [OrgField1ID]
				WHEN '86' THEN 'QNR'
				ELSE 'QNQ'
			END
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - CompanyCode', 1


UPDATE	DO
SET		[FileNumber] = CAST(CAST([FileNumber] AS int) AS varchar) + '00'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - FileNumber', 1


UPDATE	DO
SET		[DeductionAmount] = 
			CASE [DeductionCode]
				WHEN '81' THEN Null
				ELSE CAST((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) AS varchar)
			END,
		[DeductionFactor] = 
			CASE [DeductionCode]
				WHEN '81' THEN 
					CASE 
						WHEN CAST([Volume] AS float) = 0 THEN Null
						ELSE PC.[Volume]
					END
				ELSE Null
			END
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID] 	= DO.[mapJobsID]
			AND	PC.[PersonsID]	= DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - Deduction Amt', 1


/**********************************************************************************************	
		Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate
		Get Consolidation Date
**********************************************************************************************/
DECLARE	@dteForSP 	AS datetime

EXEC sp_dp_DataMover_ConsolidationDate 	@intEmployersID, 
										@intJobsID,
										@intCampusEmployersID,
										@dteForSP	OUTPUT
	
SET @varLogMsg = 'Consolidation Date :' + Cast(ISNULL(@dteForSP,'') as varchar)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/**********************************************************************************************	
	A tilda prior to the code indicates that this deduction has been canceled
	(coverage end date has a valid value) for this employee
**********************************************************************************************/
UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		DO.[CoverageEndDate] IS NOT NULL
AND		(
			CAST(ISNULL(DO.[CoverageEndDate], '') AS datetime) 		>= 	@dteForSP OR
			CAST(ISNULL(DO.[CoverageBeginDate], '') AS datetime) 	>= 	@dteForSP
		)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #1', 1


UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		DO.[CoverageEndDate] IS NOT NULL
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #2', 1


-- Initialize to 'Y'
UPDATE	DO
SET		[CancelGTLCoverageCalc] = 'Y',
		[CancelGTLInsuranceCalc] = 'Y'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Initialize CancelGTLCoverageCalc, CancelGTLInsuranceCalc to Y', 1


-- If ProductID 13 is in effect, set to N
UPDATE	NotProd13
SET		[CancelGTLCoverageCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLCoverageCalc]
			END,
		[CancelGTLInsuranceCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLInsuranceCalc]
			END
FROM	DataOutCUTXP01Payroll AS NotProd13
		INNER JOIN DataOutCUTXP01Payroll AS Prod13
			ON	Prod13.[mapJobsID] 	= NotProd13.[mapJobsID]
			AND	Prod13.[MapperID]	= NotProd13.[MapperID]
WHERE	NotProd13.[mapJobsID] = @intJobsID
AND		NotProd13.[ProductBAFFCode] != '13'
AND		Prod13.[ProductBAFFCode] = '13'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'If ProductID 13 is in effect, set to N', 1


UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		CAST(ISNULL(DO.[DeductionAmount], 0) AS float) = 0

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #3', 1


UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		CAST(ISNULL(DO.[DeductionFactor], 0) AS float) = 0

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #4', 1


SET @varLogMsg = 'Tilda Logic Completed'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc
*************************************************************************/
SET @varLogMsg = 'Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc to Y for Cancelled GLTC'	

UPDATE	DO
SET		CancelGTLCoverageCalc = 'Y',
		CancelGTLInsuranceCalc = 'Y'
FROM	DataOutCUTXP01Payroll DO
		INNER JOIN PersonCoverage50 PC
			ON PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND	PC.[CoverageEndDate] IS NOT NULL
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions OPT
			ON 	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


SET @varLogMsg = 'Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc to N for Active GLTC'	

UPDATE	DO
SET		CancelGTLCoverageCalc = 'N',
		CancelGTLInsuranceCalc = 'N'
FROM	DataOutCUTXP01Payroll DO
		INNER JOIN PersonCoverage50 PC
			ON PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND	PC.[CoverageEndDate] IS NULL
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions OPT
			ON 	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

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
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												' 
													AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		
		
		SET @varLogMsg = 'TC - Set Coverage End Date for termed records (ActionFlag = T)'
		
		
		UPDATE	DO
		SET		[CoverageEndDate] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			

		SET @varLogMsg = 'TC - Set Coverage End Date for termed records (ActionFlag = T + CED NULL)'

		UPDATE	DO
		SET		[CoverageEndDate] = GETDATE()
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[CoverageEndDate] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Remove deduction codes 6, 13, and 51
				according to an email from Julie Wild
				dated 09/25/2003.
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Remove deduction codes 6,13 and 51 (ErrorFlag 1)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DeductionCode] IN ('6', '13', '51', '~6', '~13', '~51')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/************************************************************
				Sending an active record for a terminated record if 
				that terminated record never sent as active record before.
				It is currently reported as term and there exist a record
				on the current archive as term
		************************************************************/
		SET @varLogMsg = 'TC - Sending an active record for a terminated record if that terminated record never sent as active record before'
		
		UPDATE	DO
		SET		[DeductionCode] 	= 	REPLACE(ADO.[DeductionCode], '~', ''),
				[DeductionAmount]	=	ADO.[DeductionAmount],
				[DeductionFactor]	=	ADO.[DeductionFactor],
				[CoverageEndDate] 	=	NULL,
				[ActionFlag] 		= 	'N'
		FROM 	DataOutCUTXP01Payroll AS DO 
				INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO 			ON	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 			= 	DO.[MapperID]
																		AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
																		AND	ADO.[CoverageEndDate] 	IS 	NOT NULL
																		AND	ADO.[ErrorFlag] 		=	5
				LEFT JOIN ArchiveDataOutCUTXP01PayrollHistory AS ADOH 	ON	ADOH.[mapJobsID] 		= 	DO.[mapJobsID]
																		AND	ADOH.[MapperID] 		= 	DO.[MapperID]
																		AND	ADOH.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
																		AND	ADOH.[CoverageEndDate] 	IS 	NULL
																		AND	ADOH.[ErrorFlag] 		IS	NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[CoverageEndDate] IS NOT NULL
		AND		ADOH.[MapperID] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		-- A tilda prior to the code indicates that this deduction has been canceled
		-- (coverage end date has a valid value or DeductionAmount is null or 0) for this employee
		--	Non 401K products
		SET @varLogMsg = 'TC - non 401k Tilda logic'
		
		UPDATE	DO
		SET		[DeductionCode] = 
					CASE
						WHEN LEFT([DeductionCode], 1) != '~' THEN '~' + [DeductionCode]
						ELSE [DeductionCode]
					END,
				[DeductionAmount] = NULL
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DeductionCode] != '81'
		AND		(
					[CoverageEndDate] IS NOT NULL	OR
					CAST(ISNULL([DeductionAmount], 0) AS float) = CAST(0 AS float)
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		-- (coverage end date has a valid value or DeductionFactor is null or 0) for this employee
		--	401K product
		SET @varLogMsg = 'TC - 401k Tilda logic'
		
		UPDATE	DO
		SET		[DeductionCode] = 
					CASE
						WHEN LEFT([DeductionCode], 1) != '~' THEN '~' + [DeductionCode]
						ELSE [DeductionCode]
					END,
				[DeductionAmount] = Null,
				[DeductionFactor] = Null
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[DeductionCode] = '81'
		AND		[ErrorFlag] IS NULL
		AND		(
					[CoverageEndDate] IS NOT NULL	OR
					CAST(ISNULL([DeductionFactor], 0) AS float) = CAST(0 AS float)
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate (ErrorFlag = 5)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 5
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 			= 	DO.[MapperID]
																AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag]	IS	NULL
		AND		DO.[CoverageEndDate] IS NOT NULL
		AND		(
					CAST(ISNULL(DO.[CoverageEndDate], '') 	AS datetime) 	>= 	@dteForSP OR
					CAST(ISNULL(DO.[CoverageBeginDate], '') AS datetime) 	>= 	@dteForSP
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		-- Change values back to the archived values for future terms,
		-- so that they will register as changed records when the date 
		-- passes.  (see TD #1229).
		SET @varLogMsg = 'TC - Change values back to the archived values for future terms'
		
		UPDATE	DO
		SET		DeductionCode 			= 	ADO.DeductionCode,
				DeductionAmount 		= 	ADO.DeductionAmount,
				CancelGTLCoverageCalc 	= 	ADO.CancelGTLCoverageCalc,
				CancelGTLInsuranceCalc 	= 	ADO.CancelGTLInsuranceCalc,
				DeductionFactor 		= 	ADO.DeductionFactor,
				CoverageEndDate			=	ADO.CoverageEndDate
		FROM	DataOutCUTXP01Payroll DO
				INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 			= 	DO.[MapperID]
																AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag = 5
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*********************************************
				In researching this record, we found out that this employee's dental 
				term record keeps getting sent because the archive has the last name 
				of Schultz and the the current last name is Lao.  This term record 
				has been on every file since 12/20/04.  Thuy is going to change to 
				code to only send terms once which will cause this record to stop being sent.
		**********************************************/
		SET @varLogMsg = 'TC - Send Terms Once (ErrorFlag 6)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 6
		FROM	DataOutCUTXP01Payroll DO
				INNER JOIN ArchiveDataOutCUTXP01PayrollHistory ADO	ON 	ADO.[mapJobsID] 					= 	DO.[mapJobsID]
																	AND ADO.[MapperID] 						= 	DO.[MapperID]
																	AND ISNULL(ADO.[ProductBAFFCode], '') 	= 	ISNULL(DO.[ProductBAFFCode], '')
																	AND ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
																	AND	ADO.[ErrorFlag]						IS	NULL
		WHERE	DO.[mapJobsID] 	= @intJobsID
		AND		DO.[ErrorFlag]	IS	NULL
		AND		DO.[ActionFlag]	LIKE 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*********************************************
				Delete the Term Records from last year - CCR 1/6/2003
		**********************************************/
		SET @varLogMsg = 'TC - Delete the Term Records from last year'
		
		DELETE	DO
		FROM	DataOutCUTXP01Payroll DO
				INNER JOIN ArchiveDataOutCUTXP01Payroll_Term DOT	ON 	DO.mapJobsID 						= 	DOT.mapJobsID
																	AND DO.MapperID 						= 	DOT.MapperID
																	AND ISNULL(DO.CoverageChangeDate,'') 	= 	ISNULL(DOT.CoverageChangeDate,'')
																	AND ISNULL(DO.CoverageEndDate,'') 		= 	ISNULL(DOT.CoverageEndDate,'')
																	AND ISNULL(DO.DeductionCode,'') 		= 	ISNULL(DOT.DeductionCode,'')
																	AND ISNULL(DO.ProductBAFFCode,'') 		= 	ISNULL(DOT.ProductBAFFCode,'')
																	AND ISNULL(DO.OptionBAFFCode,'') 		= 	ISNULL(DOT.OptionBAFFCode,'')
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*********************************************
				Old terms
				Err out new record with CoverageEndDate < ProductPlanStartDate
				or CoverageEndDate < GETDATE()
		**********************************************/
		SET @varLogMsg = 'TC - Err out new record with CoverageEndDate < ProductPlanStartDate or CoverageEndDate < GETDATE() (ErrorFlag = 8)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 8
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]						= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 						= 	DO.[MapperID]
																AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
																AND ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
				INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	Do.[mapJobsID]
													AND	PC.[PersonsID]		=	DO.[PersonsID]
													AND	PC.[ProductsID]		=	DO.[CampusProductsID]
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
													AND	(
															CAST(PROD.[ProductPlanStartDate] AS datetime)	> CAST(DO.[CoverageEndDate] AS datetime)	OR
															GETDATE()										> CAST(DO.[CoverageEndDate] AS datetime)
														)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[CoverageEndDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		/*********************************************
				Old terms
				Err out new record with CoverageEndDate < ProductPlanStartDate
				or CoverageEndDate < GETDATE()
		**********************************************/
		SET @varLogMsg = 'TC - Err out new record with CoverageEndDate < ProductPlanStartDate or CoverageEndDate < GETDATE() (ErrorFlag = 9)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 9
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	Do.[mapJobsID]
													AND	PC.[PersonsID]		=	DO.[PersonsID]
													AND	PC.[ProductsID]		=	DO.[CampusProductsID]
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
													AND	(
															CAST(PROD.[ProductPlanStartDate] AS datetime)	> CAST(DO.[CoverageEndDate] AS datetime)	OR
															GETDATE()										> CAST(DO.[CoverageEndDate] AS datetime)
														)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'N'
		AND		DO.[CoverageEndDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Active coverage w/ null amount or factor
				401K products
		**********************************************************************************************/
		
		SET @varLogMsg = 'TC - Err Active coverage w/ null amount or factor	401K products (ErrorFlag = 10)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 10
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[ActionFlag] IS NULL
		AND		[ProductBAFFCode] = '49'
		AND		[CoverageEndDate] IS NULL
		AND		CAST(ISNULL([DeductionFactor], 0) AS float) = CAST(0 AS float)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Active coverage w/ null amount
				Non 401K products
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Err Active coverage w/ null amount or factor	non 401K products (ErrorFlag = 11)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 11
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[ActionFlag] IS NULL
		AND		[ProductBAFFCode] != '49'
		AND		[CoverageEndDate] IS NULL
		AND		CAST(ISNULL([DeductionAmount], 0) AS float) = CAST(0 AS float)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


		/*********************************************
				Flag the New Records with a N
		*********************************************/
		
		SET @varLogMsg = 'TC - sp_Change_Mark_New_Records (2nd run)'
		
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												' 
													AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
											
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		SET @varLogMsg = 'Track Changes Logic'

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
/*
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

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
