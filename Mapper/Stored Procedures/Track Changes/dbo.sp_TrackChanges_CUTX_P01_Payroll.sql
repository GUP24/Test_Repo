CREATE PROCEDURE stage.sp_TrackChanges_CUTX_P01_Payroll
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				08/22/2003

History:	Thuy Bui				08/22/2003	Created
			Thuy Bui				09/25/2003	Modified
												Remove deduction codes 6, 13, and 51
												according to an email from Julie Wild
												dated 09/25/2003.
												Put the code here since it is already in production.
			Chris Richards	Modified	1/6/2003
												Added code to look at the Term's from 2002
												to make sure not to send those people.

			Thuy Bui				1/15/2005	In researching this record, we found out that this employee's dental 
												term record keeps getting sent because the archive has the last name 
												of Schultz and the the current last name is Lao.  This term record 
												has been on every file since 12/20/04.  Thuy is going to change to 
												code to only send terms once which will cause this record to stop being sent.

			Thuy Bui				3/1/2005	We should use History table instead of the Archive table to check for term
			
			Thuy Bui				09/27/2005	TD #235
												Thuy Bui <tbui>, 9/27/2005:  In reviewing the code, there is a logic to 
												"Err out record with CoverageBeginDate or CoverageEndDate > PayrollSnapDate" 
												in the sp_TrackChanges_CUTX_P01_Payroll. In this case, I think it should be 
												"Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate". 
												So any record w/ either CoverageBeginDate or CoverageEndDate >= 9/30/2005 
												should not send on that feed.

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

			Thuy Bui				12/05/2005	TD #675
												(Per ISD, If the deduction amount is zero, indicated with a ~ prior to the 
												deduction code in Field 5 and leave this field blank)
												This should only be done for non 401K products

			Thuy Bui				12/06/2005	TD #448 & 675
												For a person w/ terminated coverage that never sent, Mapper needs to
												send an active coverage record on one feed and a terminated coverage 
												record on the next feed.
												
			Thuy Bui				01/03/2006	Delete the Term Records from last year - CCR 1/6/2003
												Delete the records instead of marking them w/ ErrorFlag so that they will
												not added back from the Archive.
												
			Thuy Bui				01/16/2006	TD #960
												Remove AND ADO.[ErrorFlag] IS NULL from logic of removing old terms
												because we need to look at all records not just the good ones
												Old terms
												Err out new record with CoverageEndDate < ProductPlanStartDate
												or CoverageEndDate < GETDATE()
												
			Thuy Bui				05/04/2006	TD #1297
												Eric Vaughn <evaughn>, 5/4/2006: Per the ISD, the Deduction Factor field 
												should only be populated for the 401k product so it would be null for all 
												other products. I don't know why we would have code in place to error out 
												non 401k records with a null value in that field. I don't see anything in 
												the ISD to state that, because it would basically prevent any non-401k 
												records from showing up on the file. Looking at recent files it appears 
												to be working correctly except no 'C' records for Dep Care have been sent 
												since February.
	
			Thuy Bui				06/23/2006	TD #1439, 
												CUTX-P01-Payroll: 401k changed to 0% but no record showed up on 6/19 file
												Modified code for ErrorFlag = 10 & 11.
											
Notes:		

Sample:

exec 	sp_TrackChanges_CUTX_P01_Payroll	17, 402, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 17
	SET @intJobsID 				= 402
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


DECLARE	@dteForSP 	AS datetime
DECLARE	@varReturn	AS varchar(50)


--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT

IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(m,CAST(@varReturn as int),GetDate())
		ELSE
			BEGIN
				SET		@intError = 2
				GOTO 	ERRORHANDLER
			END
	END
ELSE
	BEGIN
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT

		IF	@varReturn IS NOT NULL
			BEGIN
				IF	ISNUMERIC(@varReturn) = 1 
					SET	@dteForSP = DATEADD(d,CAST(@varReturn as int),GetDate())
				ELSE
					BEGIN
						SET		@intError = 2
						GOTO 	ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePayroll', @varReturn OUTPUT

				IF	@varReturn IS NOT NULL
					BEGIN
						IF	ISNUMERIC(@varReturn) = 1 
							SELECT	TOP 1 @dteForSP = CAL.[PayrollSnapDate]
							FROM  	camPayCalendar AS CAL
							 		INNER JOIN camPayCycle CYC ON CAL.[PayCycleID] = CYC.[PayCycleID]
							WHERE 	CYC.[EmployerKey] = @varReturn
							AND  	PayrollFeedDate <= GetDate()
							ORDER BY 
									PayrollFeedDate DESC
						ELSE
							BEGIN
								SET		@intError = 2
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					SET	@dteForSP = GetDate()
			END
	END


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


/**********************************************************************************************	
		Remove deduction codes 6, 13, and 51
		according to an email from Julie Wild
		dated 09/25/2003.
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[DeductionCode] IN ('6', '13', '51', '~6', '~13', '~51')


/************************************************************
		Sending an active record for a terminated record if 
		that terminated record never sent as active record before.
		It is currently reported as term and there exist a record
		on the current archive as term
************************************************************/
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


-- A tilda prior to the code indicates that this deduction has been canceled
-- (coverage end date has a valid value or DeductionAmount is null or 0) for this employee
--	Non 401K products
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


-- (coverage end date has a valid value or DeductionFactor is null or 0) for this employee
--	401K product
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


/**********************************************************************************************	
		Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate
**********************************************************************************************/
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
		
		
-- Change values back to the archived values for future terms,
-- so that they will register as changed records when the date 
-- passes.  (see TD #1229).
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


/*********************************************
		In researching this record, we found out that this employee's dental 
		term record keeps getting sent because the archive has the last name 
		of Schultz and the the current last name is Lao.  This term record 
		has been on every file since 12/20/04.  Thuy is going to change to 
		code to only send terms once which will cause this record to stop being sent.
**********************************************/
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


/*********************************************
		Delete the Term Records from last year - CCR 1/6/2003
**********************************************/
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


/*********************************************
		Old terms
		Err out new record with CoverageEndDate < ProductPlanStartDate
		or CoverageEndDate < GETDATE()
**********************************************/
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


/*********************************************
		Old terms
		Err out new record with CoverageEndDate < ProductPlanStartDate
		or CoverageEndDate < GETDATE()
**********************************************/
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


/**********************************************************************************************	
		Active coverage w/ null amount or factor
		401K products
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 10
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NULL
AND		[ProductBAFFCode] = '49'
AND		[CoverageEndDate] IS NULL
AND		CAST(ISNULL([DeductionFactor], 0) AS float) = CAST(0 AS float)


/**********************************************************************************************	
		Active coverage w/ null amount
		Non 401K products
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 11
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NULL
AND		[ProductBAFFCode] != '49'
AND		[CoverageEndDate] IS NULL
AND		CAST(ISNULL([DeductionAmount], 0) AS float) = CAST(0 AS float)


/*********************************************
		Flag the New Records with a N and change records w/ C
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= 
										' 
											AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
										',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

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
			WHEN 2 	THEN 'Encountered Problem when trying to get consolidation date.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
