CREATE PROCEDURE stage.sp_TrackChanges_Belcan_P01_Payroll_NEW
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/03/2003

History:	Thuy Bui				11/03/2003	Created
			Thuy Bui				02/04/2004	Modified
									These people terminated, the effective dates should be updated to Termination Date
									If the employee change to Opt-out the effective date should be updated to Event Date
			Thuy Bui				04/29/2004	Modified
									Version 2004.6
									2) Please fix to pull the Coverage Change Date, Coverage Cost Change Date and Event Date 
									from the current election table when send the TRX record
			Thuy Bui				06/10/2004	Modified
									Version 2004.7
									6)       Else check if employee status has changed. 
									If status has changed from terminated (1) to active (14), then send active records 
									for the current elections.
			Thuy Bui				06/15/2004	Modified
									Nuchada Prypriroonrojn <nprypiroonrojn>, 6/15/2004: 
									Please add the logic to not send any records if Coverage End Date is EQ to 
									Coverage Change Date
			Thuy Bui				11/12/2004	Added [DateTerminated] to the join to determine if we already sent term
			Thuy Bui				11/17/2004	6)	Else check if Effective Date has changed. 
												If Effective Date has changed, then send active records for the current 
												elections.
			Thuy Bui				For OE 
										set DateEffective 	= ProductPlantStartDate
										set DateTerminated 	= ProductPlantStartDate - 1 day
			Thuy Bui				04/07/2005	td #3562. Added constraint regarding "Only send termination record once"
			Thuy Bui				04/11/2005	td #3348
												Nuchada Prypriroonrojn <nprypiroonrojn>, 4/8/2005:  
												Spoke to Thuy, this is what we are going to do:
												1) Thuy will update Archive and Archive History table to change the status of the employee whose termination date is not null from Active to Terminated.
												2) Then add a logic to update the status of the employee whose termination date is not null from Active to Terminated. 
												3) After updating the Archive table, Thuy will pull the base file.
												4) Nuchada will enter test cases.			
			Thuy Bui				08/04/2005	Change ErrorFlag = 8 logic to use 
												AND		ISNULL(DO.[StatusCode], '') LIKE 'T%'
												AND		ISNULL(ADO.[StatusCode], '') LIKE 'T%'
			Thuy Bui				08/05/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 8/4/2005: 
												Please error out product 36. This product is no longer used. We should not be sending any 
												records for product id 36
												
			Thuy Bui				12/15/2005	TD #366
												h.	If the status change from termination to active, or if the employee 
												changes the elections form Opt-out to non opt-out, then active elections 
												must be included in the file.

Notes:		

Sample:

exec 	sp_TrackChanges_Belcan_P01_Payroll_NEW	26, 427, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

DECLARE	@varOpenEnrollmentFile	varchar(255)
DECLARE	@intOpenEnrollmentFile	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 26
	SET @intJobsID 				= 427
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OpenEnrollmentFile', 	@varOpenEnrollmentFile OUTPUT

IF	@varOpenEnrollmentFile IS NULL OR @varOpenEnrollmentFile = '0'
	SET	@intOpenEnrollmentFile = 0
ELSE
	SET	@intOpenEnrollmentFile = 1


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND A.[ProductBAFFCode] = B.[ProductBAFFCode] ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- StatusCode
UPDATE	DO
SET		[StatusCode] = 
			CASE
				WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

				ELSE 'TRX'
			END
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- ActionCode
UPDATE	DO
SET		[ActionCode] = 
			CASE 
				WHEN [StatusCode] LIKE 'A%' THEN '2'
				WHEN [StatusCode] LIKE 'T%' THEN '1'
				ELSE Null
			END
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/**********************************************************************************************	
		Set DateEffective of termination record to DateEffective of Active record
**********************************************************************************************/
UPDATE	DOT
SET		[DateEffective] = DOA.[DateEffective]
FROM	DataOutBelcanP01Payroll1 AS DOA
		INNER JOIN DataOutBelcanP01Payroll1 AS DOT
			ON 	DOT.[MapperID] 						= DOA.[MapperID]
			AND	ISNULL(DOT.[ProductBAFFCode], '') 	= ISNULL(DOA.[ProductBAFFCode], '')
WHERE 	DOA.[mapJobsID] = @intJobsID
AND		DOA.[StatusCode] LIKE 'A%'
AND		DOT.[StatusCode] LIKE 'T%'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/**********************************************************************************************	
		These people terminated, the effective dates should be updated to Termination Date
**********************************************************************************************/
UPDATE	DOT
SET		[DateEffective] = P.[TerminationDate]
FROM	DataOutBelcanP01Payroll1 AS DOT
		INNER JOIN Persons50 AS P
			ON 	P.[MapperID] = DOT.[MapperID]
			AND	P.[TerminationDate] IS NOT NULL
WHERE 	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ActionFlag] LIKE 'T%'
AND		DOT.[TerminationDate] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/**********************************************************************************************	
		If the employee change to Opt-out the effective date should be updated to Event Date
**********************************************************************************************/
UPDATE	DOT
SET		[DateEffective] = PC.[EventDate]
FROM	DataOutBelcanP01Payroll1 AS DOT
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[PersonsID] 		= 	DOT.[PersonsID]
			AND	PC.[ProductsID] 	= 	DOT.[CampusProductsID]
			AND	PC.[OptionsID] 		!= 	DOT.[CampusOptionsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID]	= 	PC.[ProductsID]
			AND	OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	1
WHERE 	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ActionFlag] LIKE 'T%'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


-- DateTerminated
UPDATE	DO
SET		[DateTerminated] = DATEADD(dd, -1, CAST([DateEffective] AS datetime))
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[DateEffective] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


SET	@varTableName = 'DataOutBelcanP01Payroll1'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateEffective', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateTerminated',	112


/**********************************************************************************************	
		Per Nuchada, 20040205
		Give Term record the same trailing Status Code as Active record
**********************************************************************************************/
UPDATE	DOT
SET		DOT.[StatusCode] = LEFT(DOT.[StatusCode], 3) + RIGHT(DONT.[StatusCode], 1)
FROM	DataOutBelcanP01Payroll1 AS DONT
		INNER JOIN DataOutBelcanP01Payroll1 AS DOT
			ON 	DOT.[mapJobsID] 			= 	DONT.[mapJobsID]
			AND DOT.[MapperID] 				= 	DONT.[MapperID]
			AND DOT.[ProductBAFFCode] 		= 	DONT.[ProductBAFFCode]
			AND DOT.[ActionFlag] 			LIKE 'T%'
			AND LEN(DOT.[StatusCode]) 		> 	3
			AND RIGHT(DOT.[StatusCode], 1) 	!= 	RIGHT(DONT.[StatusCode], 1)
WHERE	DONT.[mapJobsID] = @intJobsID
AND		DONT.[ErrorFlag] IS NULL
AND 	LEN(DONT.[StatusCode]) > 3
AND 	(
			DONT.[ActionFlag] IS NULL OR
			DONT.[ActionFlag] NOT LIKE 'T%'
		)


/**********************************************************************************************	
		Per Nuchada, 20040205
		Set status code of a Term record, which has a corresponding Active record with status code 
		of 'ACT', to 'TRX'
**********************************************************************************************/
UPDATE	DOT
SET		DOT.[StatusCode] = 'TRX'
FROM	DataOutBelcanP01Payroll1 AS DONT
		INNER JOIN DataOutBelcanP01Payroll1 AS DOT
			ON 	DOT.[mapJobsID] 		= 	DONT.[mapJobsID]
			AND DOT.[MapperID] 			= 	DONT.[MapperID]
			AND DOT.[ProductBAFFCode] 	= 	DONT.[ProductBAFFCode]
			AND DOT.[ActionFlag] 		LIKE 'T%'
			AND LEN(DOT.[StatusCode]) 	> 	3
WHERE	DONT.[mapJobsID] = @intJobsID
AND		DONT.[ErrorFlag] IS NULL
AND 	DONT.[StatusCode] = 'ACT'
AND 	(
			DONT.[ActionFlag] IS NULL OR
			DONT.[ActionFlag] NOT LIKE 'T%'
		)


/**********************************************************************************************	
		Per Nuchada, 20040205
		Give Orphan Term record Status Code of 'TRX'
**********************************************************************************************/
UPDATE	DOT
SET		DOT.[StatusCode] = 'TRX'
FROM	DataOutBelcanP01Payroll1 AS DOT
		LEFT JOIN DataOutBelcanP01Payroll1 AS DONT
			ON  DONT.[MapperID] 			= 	DOT.[MapperID]
			AND DONT.[ProductBAFFCode] 		= 	DOT.[ProductBAFFCode]
			AND DONT.[ErrorFlag] IS NULL
			AND DONT.[ActionFlag] IN ('C', 'I', 'N')
WHERE	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ErrorFlag] IS NULL
AND		DOT.[ActionFlag] IN ('T', 'TC')
AND		DOT.[StatusCode] != 'TRX'
AND		DONT.[ProductBAFFCode] IS NULL


/**********************************************************************************************	
		Version 2004.6
		2) Please fix to pull the Coverage Change Date, Coverage Cost Change Date and Event Date 
		from the current election table when send the TRX record
**********************************************************************************************/
UPDATE	DOT
SET		[CoverageChangeDate] 		= 	PC.[CoverageChangeDate],
		[CoverageCostChangeDate]	=	PC.[CoverageCostChangeDate],
		[EventDate]					=	PC.[EventDate]
FROM	DataOutBelcanP01Payroll1 AS DOT
		INNER JOIN PersonCoverage50 AS PC
			ON  PC.[mapJobsID] 		= 	DOT.[mapJobsID]
			AND	PC.[PersonsID]		=	DOT.[PersonsID]
			AND	PC.[ProductsID]		=	DOT.[CampusProductsID]
WHERE	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ErrorFlag] IS NULL
AND		ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
AND		DOT.[StatusCode] LIKE 'T%'


/**********************************************************************************************	
		6)       Else check if employee status has changed. 
		If status has changed from terminated (1) to active (14), then send active records 
		for the current elections.
		TNB 20040610		
**********************************************************************************************/
UPDATE	DOT
SET		[ErrorFlag] = 9
FROM	DataOutBelcanP01Payroll1 AS DOA
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADOT
			ON	ADOT.[mapJobsID]				=	DOA.[mapJobsID]
			AND ADOT.[MapperID] 				= 	DOA.[MapperID]
			AND ADOT.[ProductBAFFCode] 			= 	DOA.[ProductBAFFCode]
			AND ADOT.[eePersonStatusID] 		!= 	14
			AND	ISNULL(ADOT.[StatusCode], '') 	LIKE 'T%'
		INNER JOIN DataOutBelcanP01Payroll1 AS DOT
			ON	DOT.[mapJobsID]					=	DOA.[mapJobsID]
			AND DOT.[MapperID] 					= 	DOA.[MapperID]
			AND DOT.[ProductBAFFCode] 			= 	DOA.[ProductBAFFCode]
			AND	ISNULL(DOT.[StatusCode], '') 	LIKE 'T%'
WHERE 	DOA.[mapJobsID] = @intJobsID
AND 	DOA.[eePersonStatusID] = 14
AND		ISNULL(DOA.[StatusCode], '') LIKE 'A%'


UPDATE	DOA
SET		[ActionFlag] = 'C'
FROM	DataOutBelcanP01Payroll1 AS DOA
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS DOT
			ON	DOT.[mapJobsID]					=	DOA.[mapJobsID]
			AND DOT.[MapperID] 					= 	DOA.[MapperID]
			AND DOT.[ProductBAFFCode] 			= 	DOA.[ProductBAFFCode]
			AND DOT.[eePersonStatusID] 			!= 	14
			AND	ISNULL(DOT.[StatusCode], '') 	LIKE 'T%'
WHERE 	DOA.[mapJobsID] = @intJobsID
AND 	DOA.[eePersonStatusID] =	14
AND		ISNULL(DOA.[StatusCode], '') LIKE 'A%'
AND		DOA.[ActionFlag] IS NULL


/**********************************************************************************************	
		6)	Else check if Effective Date has changed. 
		If Effective Date has changed, then send active records for the current 
		elections.
**********************************************************************************************/
/*
UPDATE	DOT
SET		[ErrorFlag] = 11
FROM	DataOutBelcanP01Payroll1 AS DOT
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON	ADO.[mapJobsID]					=	DOT.[mapJobsID]
			AND ADO.[MapperID] 					= 	DOT.[MapperID]
			AND ADO.[ProductBAFFCode] 			= 	DOT.[ProductBAFFCode]
			AND ADO.[DateEffective] 			!= 	DOT.[DateEffective]
WHERE 	DOT.[mapJobsID] = @intJobsID
AND		ISNULL(DOT.[ActionFlag], '') LIKE 'T%'


UPDATE	DOA
SET		[ActionFlag] = 'C'
FROM	DataOutBelcanP01Payroll1 AS DOA
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON	ADO.[mapJobsID]					=	DOA.[mapJobsID]
			AND ADO.[MapperID] 					= 	DOA.[MapperID]
			AND ADO.[ProductBAFFCode] 			= 	DOA.[ProductBAFFCode]
			AND ADO.[DateEffective] 			!= 	DOA.[DateEffective]
WHERE 	DOA.[mapJobsID] = @intJobsID
AND		DOA.[ActionFlag] IS NULL
*/

/**********************************************************************************************	
		Nuchada Prypriroonrojn <nprypiroonrojn>, 6/15/2004: 
		Please add the logic to not send any records if Coverage End Date is EQ to 
		Coverage Change Date
		TNB 20040615 CODECHANGE
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 10
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(d, CAST(DO.[CoverageEndDate] AS datetime), CAST(DO.[CoverageChangeDate] AS datetime)) = 0


/**********************************************************************************************	
		Nuchada Prypriroonrojn <nprypiroonrojn>, 4/8/2005:  
		Spoke to Thuy, this is what we are going to do:
		1) Thuy will update Archive and Archive History table to change the status of the employee whose termination date is not null from Active to Terminated.
		2) Then add a logic to update the status of the employee whose termination date is not null from Active to Terminated. 
		3) After updating the Archive table, Thuy will pull the base file.
		4) Nuchada will enter test cases.			
**********************************************************************************************/
UPDATE	DO
SET		[StatusCode] = REPLACE([StatusCode], 'ACT', 'TRX')
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[StatusCode] NOT LIKE 'T%'
AND		DO.[TerminationDate] IS NOT NULL


SET	@varTableName = 'DataOutBelcanP01Payroll1'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageChangeDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageCostChangeDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EventDate', 				112


/*********************************************
		7)	For the open enrollment P01 file, the only Changes to include are:
		a.	Field # 7 (Belcan Plan ID) changes.
		b.	Field # 16 (Volume) changes for product ID’s 7, 8, 10, 13, 14, 16, 23, 54.
		c.	Field # 13 (Employee P/R Deduction Amount) changes for product ID’s 16 and 18.
		d.	All product ID 19 and 20 (FSA) current enrollments.  Product ID 19 and 20 (FSA) terminations do not need to be sent. 
		e.	For Open Enrollment file only. Status Code (field # 2) for the Active Record will be set to “ACTO”, 
			Status Code for the Termination Record will be set to “TRXO”.
		f.	The production files that are sent after the Open Enrollment file shall not include the Status Code “ACTO” 
			and “TRXO”.
		g.	If the election was approved from the Open Enrollment election, then the Status Code shall be set to “ACT” 
			and “TRX”.
		h.	If the status change from termination to active, or if the employee changes the elections form Opt-out to non 
			opt-out, then active elections must be included in the file.
*********************************************/
IF @intOpenEnrollmentFile = 1
	BEGIN
		-- a.
		-- Turn off all track changes except for field #7, 13, and 16 for OE file
		
		
		-- b.
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutBelcanP01Payroll1 AS DO
				INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
					ON 	ADO.[MapperID] 						= 	DO.[MapperID]
					AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
					AND	ISNULL(ADO.[BelcanPlanID], '') 		= 	ISNULL(DO.[BelcanPlanID], '')
					AND	ISNULL(ADO.[InsuranceVolume], 0) 	!= 	ISNULL(DO.[InsuranceVolume], 0)
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] NOT IN ('7', '8', '10', '13', '14', '16', '23', '54')
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		UPDATE	DOT
		SET		[ErrorFlag] = 3
		FROM	DataOutBelcanP01Payroll1 AS DOC
				INNER JOIN DataOutBelcanP01Payroll1 AS DOT
					ON 	DOT.[MapperID] 			= 	DOC.[MapperID]
					AND	DOT.[ProductBAFFCode] 	= 	DOC.[ProductBAFFCode]
					AND	ISNULL(DOC.[ActionFlag], '') = 'C'
					AND	DOC.[ErrorFlag] = 2
		WHERE 	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[ErrorFlag] IS NULL
		AND		DOT.[ProductBAFFCode] NOT IN ('7', '8', '10', '13', '14', '16', '23', '54')
		AND		ISNULL(DOT.[ActionFlag], '') = 'TC'


		-- c.
		UPDATE	DO
		SET		[ErrorFlag] = 4
		FROM	DataOutBelcanP01Payroll1 AS DO
				INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
					ON 	ADO.[MapperID] 								= 	DO.[MapperID]
					AND	ADO.[ProductBAFFCode] 						= 	DO.[ProductBAFFCode]
					AND	ISNULL(ADO.[EmployeePRDeductionAmount], 0) 	!=	ISNULL(DO.[EmployeePRDeductionAmount], 0)
					AND	ISNULL(ADO.[InsuranceVolume], 0) 			= 	ISNULL(DO.[InsuranceVolume], 0)
					AND	ISNULL(ADO.[BelcanPlanID], '') 				= 	ISNULL(DO.[BelcanPlanID], '')
					AND	ISNULL(ADO.[ActionFlag], '') NOT LIKE 'T%'
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] NOT IN ('16', '18')
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		UPDATE	DOT
		SET		[ErrorFlag] = 5
		FROM	DataOutBelcanP01Payroll1 AS DOC
				INNER JOIN DataOutBelcanP01Payroll1 AS DOT
					ON 	DOT.[MapperID] 			= 	DOC.[MapperID]
					AND	DOT.[ProductBAFFCode] 	= 	DOC.[ProductBAFFCode]
					AND	ISNULL(DOC.[ActionFlag], '') = 'C'
					AND	DOC.[ErrorFlag] = 4
		WHERE 	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[ErrorFlag] IS NULL
		AND		DOT.[ProductBAFFCode] NOT IN ('16', '18')
		AND		ISNULL(DOT.[ActionFlag], '') = 'TC'


		-- d.
		UPDATE	DO
		SET		[ErrorFlag] = 6
		FROM	DataOutBelcanP01Payroll1 AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ProductBAFFCode] IN ('19', '20')
				
				
		-- 3) error out the enrollment record that has coverage change date > ProductPlanStartDate
		UPDATE	DO
		SET		[ErrorFlag] = 7
		FROM	DataOutBelcanP01Payroll1 AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'N'
		AND		CAST([CoverageChangeDate] AS datetime) > CAST([ProductPlanStartDate] AS datetime)


		UPDATE	DO
		SET		[ErrorFlag] = 12
		FROM	DataOutBelcanP01Payroll1 AS DO
				INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
					ON 	ADO.[MapperID] 								= 	DO.[MapperID]
					AND	ADO.[ProductBAFFCode] 						= 	DO.[ProductBAFFCode]
					AND	ISNULL(ADO.[BelcanPlanID], '') 				= 	ISNULL(DO.[BelcanPlanID], '')
					AND	ISNULL(ADO.[InsuranceVolume], 0) 			= 	ISNULL(DO.[InsuranceVolume], 0)
					AND	ISNULL(ADO.[EmployeePRDeductionAmount], 0) 	= 	ISNULL(DO.[EmployeePRDeductionAmount], 0)
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		UPDATE	DOT
		SET		[ErrorFlag] = 13
		FROM	DataOutBelcanP01Payroll1 AS DOC
				INNER JOIN DataOutBelcanP01Payroll1 AS DOT
					ON 	DOT.[MapperID] 					= 	DOC.[MapperID]
					AND	DOT.[ProductBAFFCode] 			= 	DOC.[ProductBAFFCode]
					AND	ISNULL(DOC.[ActionFlag], '') 	= 	'C'
					AND	DOC.[ErrorFlag] 				= 	12
		WHERE 	DOT.[mapJobsID] = @intJobsID
		AND		DOT.[ErrorFlag] IS NULL
		AND		ISNULL(DOT.[ActionFlag], '') = 'TC'


		-- 4) change all the status code to "ACTO" and "TRXO"
		UPDATE	DO
		SET		[StatusCode] = 
					CASE
						WHEN [StatusCode] LIKE 'A%' THEN 'ACTO'
						WHEN [StatusCode] LIKE 'T%' THEN 'TRXO'
					END
		FROM	DataOutBelcanP01Payroll1 AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID

		-- TNB CODECHANGE 20041230 
		-- Per Nuchada, stamp all DateEffective of ACTO record to ProductPlanStartDate
		UPDATE	DO
		SET		[DateEffective] 	= 	CONVERT(varchar, CAST([ProductPlanStartDate] AS datetime), 112),
				[DateTerminated] 	= 	CONVERT(varchar, DATEADD(d, -1, CAST([ProductPlanStartDate] AS datetime)), 112)
		FROM	DataOutBelcanP01Payroll1 AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		[StatusCode] = 'ACTO'
	END


/**********************************************************************************************	
		Only send termination record once
		Thuy suggest that We might want to add constraint of: 
		AND Archive ErrorFlag IS NULL 
		AND Archive ActionFlag IS NOT NULL 
		AND Archive DateTerminated = DataOut DateTerminated
		
		TNB 20050505
		Per conversation w/ Nuchada, we need to take out the ErrorFlag condition so that we will
		not send old term. We might still have some problem w/ open enrollment file(?) by
		sending 2 consecutive termination records w/ different DateTerminated date (?)
		
		TNB 20050524
		Per conversation w/ Nuchada, we only should compare against Archive table and using
		Status Code field
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 8
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 			= 	DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[StatusCode], '') LIKE 'T%'
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS 	NULL
AND		ISNULL(DO.[StatusCode], '') LIKE 'T%'


/**********************************************************************************************	
		Nuchada Prypriroonrojn <nprypiroonrojn>, 8/4/2005: 
		Please error out product 36. This product is no longer used. We should not be sending any 
		records for product id 36
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 14
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS 	NULL
AND		ISNULL(DO.[ProductBAFFCode], '') = '36'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN





go
dba.stagetodbo
go
