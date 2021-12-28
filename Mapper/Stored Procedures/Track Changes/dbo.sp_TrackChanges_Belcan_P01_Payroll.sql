   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_Belcan_P01_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_Belcan_P01_Payroll]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_Belcan_P01_Payroll
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/19/2002

History:	Hung Bui			11/19/2002		Created
			Hung Bui			01/06/2003		Modified
												Added code to implement 6.2.3 spec.
			Hung Bui			01/21/2003		Modified
												more changes
			Hung Bui			01/22/2003		Modified
												Status code for termed record due to Plan ID change
												will be replacing the first 3 character of status code
												for add/change record w/ a 'TRX'
			Hung Bui			03/18/2003		Modified
												Version 1.11
			Hung Bui			04/07/2003		Modified
												Version 1.12
												TRXE & ACTE status codes are no longer used
			Hung Bui			05/14/2003		Modified
												Add back records that were on previous pull but are not
												on the current pull
			Hung Bui			05/16/2003		Modified
												In field 2, added the STD and LTD Products to the table of Volume 
												products.
			Hung Bui			06/10/2003		Modified
												Version 1.16
			Thuy Bui			08/15/2003		Modified
												Version 1.19
												Status Code logic modification
			Thuy Bui			08/26/2003		Modified
												Err out record with 01/01/2003 coverage end date
			Thuy Bui			10/07/2003		Modified
												Version 1.9.5
												Date Effective is the max of
													CoverageChangeDate
													ClassDate
													EventDate
			Thuy Bui			10/21/2003		Modified
												Version 1.19.1
												New Date Effective logic
			Thuy Bui			10/27/2003		Modified
												We have to put in the logic:
												if field # 7,13,15,16,17 have not changed and Coverage End Date is present then send the termination record for the old Belcan Plan ID. Set the effective date = Event Date.
												This logic will be included in the updated ISD.
			Thuy Bui			11/13/2003		Modified
												We have to put in the logic:
												if field # 7,13,15,16,17 have not changed and Coverage End Date is present then send the termination record for the old Belcan Plan ID. Set the effective date = Event Date.
												This logic will be included in the updated ISD.
												Modified code to "AND ISNULL(DO.[ActionFlag], '') NOT LIKE 'T%'"

Notes:		

Sample:

exec 	sp_TrackChanges_Belcan_P01_Payroll 26, 266, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		int
	DECLARE @intFileLoadLogID	int
	SET 	@intEmployersID 	= 26
	SET 	@intJobsID 			= 266
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N, Change Records with a C
*********************************************/
-- EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID, ' AND	ADO.[ProductsID] = DO.[ProductsID]  AND	ADO.[InsuranceVolume] = DO.[InsuranceVolume] '

UPDATE 	DO
SET 	[ActionFlag] = 'N'
FROM	DataOutBelcanP01Payroll AS DO
		LEFT JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], '') = ISNULL(DO.[ProductsID], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ADO.[MapperID] IS NULL
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


UPDATE	DO
SET		[ActionFlag] = 'C'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[PlanID], '') != ISNULL(DO.[PlanID], '')
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


UPDATE	DO
SET		[ActionFlag] = 'C1'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[PlanID], '') != ISNULL(DO.[PlanID], '')
AND		(
			ISNULL(ADO.[Salary1Value], 0) 		!= ISNULL(DO.[Salary1Value], 0) OR
			ISNULL(ADO.[DateOfBirth], 0) 		!= ISNULL(DO.[DateOfBirth], 0) OR
			ISNULL(ADO.[SpouseDateOfBirth], 0) 	!= ISNULL(DO.[SpouseDateOfBirth], 0) OR
			ISNULL(ADO.[NumberOfPaychecks], 0)	!= ISNULL(DO.[NumberOfPaychecks], 0) OR
			ISNULL(ADO.[AdjustedHireDate], '')	!= ISNULL(DO.[AdjustedHireDate], '') OR
			ISNULL(ADO.[HireDate], '')			!= ISNULL(DO.[HireDate], '') OR
			ISNULL(ADO.[FSAGoalAmount], 0)		!= ISNULL(DO.[FSAGoalAmount], 0) 
		)


UPDATE	DO
SET		[ActionFlag] = 'C2'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[PlanID], '') = ISNULL(DO.[PlanID], '')
AND		(
			ISNULL(ADO.[Salary1Value], 0) 		!= ISNULL(DO.[Salary1Value], 0) OR
			ISNULL(ADO.[DateOfBirth], 0) 		!= ISNULL(DO.[DateOfBirth], 0) OR
			ISNULL(ADO.[SpouseDateOfBirth], 0) 	!= ISNULL(DO.[SpouseDateOfBirth], 0) OR
			ISNULL(ADO.[NumberOfPaychecks], 0)	!= ISNULL(DO.[NumberOfPaychecks], 0) OR
			ISNULL(ADO.[AdjustedHireDate], '')	!= ISNULL(DO.[AdjustedHireDate], '') OR
			ISNULL(ADO.[HireDate], '')			!= ISNULL(DO.[HireDate], '') OR
			ISNULL(ADO.[FSAGoalAmount], 0)		!= ISNULL(DO.[FSAGoalAmount], 0) 
		)


UPDATE	DO
SET		[PC_EventDate] = PC.[EventDate]
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] = DO.[PersonsID] 
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] = PC.[ProductsID]
			AND	CAST(ISNULL(PROD.[EmployerKey], 0) AS int) = CAST(ISNULL(DO.[ProductsID], 0) AS int)
WHERE	DO.[mapJobsID] = @intJobsID


-- Date Effective (EventDate)
-- TNB CODECHANGE 20031030
-- Changed to CoverageChangeDate per Nuchada
UPDATE	DO
SET		[EventDate] = [CoverageChangeDate]
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'N'


UPDATE	DO
SET		[EventDate] = [dbo].[mapMaxDate](
											CAST([CoverageChangeDate] AS datetime),
											CAST([ClassDate] AS datetime)
											)
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C'


UPDATE	DO
SET		[EventDate] = [dbo].[mapMax3Date](
											CAST([EventDate] AS datetime),
											CAST([ClassDate] AS datetime),
											CAST([PC_EventDate] AS datetime)
											)
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C1'


UPDATE	DO
SET		[EventDate] = [PC_EventDate]
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C2'


UPDATE	DO
SET		[EventDate] = [CoverageChangeDate]
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NOT NULL
AND		CAST([CoverageChangeDate] AS datetime) > GETDATE()


UPDATE	DO
SET		[ActionFlag] = 'V',
		[StatusCode] = 'ACTV'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[InsuranceVolume], 0) != ISNULL(DO.[InsuranceVolume], 0)
AND		DO.[PlanID] IN 
		(
			'3YR1-GTL', 
			'3YR2-ADD', 
			'AAC LIFE', 
			'BSS GTL', 
			'BSS AD&D', 
			'MGR2-ADD', 
			'OP AD&D1', 
			'OP AD&D2', 
			'OP AD&D3', 
			'OP-AD&D1', 
			'OP-AD&D2', 
			'OPLIFE 1', 
			'OPTERM1',
			'OPTERM1A', 
			'OPTERM3',
			'REC GTL', 
			'REC AD&D',
			'STD  2',
			'STD $200',
			'STD  3',
			'STD $300',
			'STD  4',
			'STD $400',
			'STD  60%',
			'STD 60%',
			'STD PT',
			'LTD 60%',
			'LTD-60%',
			'LTD PT'
		)
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


UPDATE	DO
SET		[ActionFlag] = 'D',
		[StatusCode] = 'ACTV'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[EmployeeDeductionAmount], 0) != ISNULL(DO.[EmployeeDeductionAmount], 0)
AND		DO.[PlanID] IN 
		(
			'3YR1-GTL', 
			'3YR2-ADD', 
			'AAC LIFE', 
			'BSS GTL', 
			'BSS AD&D', 
			'MGR2-ADD', 
			'OP AD&D1', 
			'OP AD&D2', 
			'OP AD&D3', 
			'OP-AD&D1', 
			'OP-AD&D2', 
			'OPLIFE 1', 
			'OPTERM1',
			'OPTERM1A', 
			'OPTERM3',
			'REC GTL', 
			'REC AD&D',
			'STD  2',
			'STD $200',
			'STD  3',
			'STD $300',
			'STD  4',
			'STD $400',
			'STD  60%',
			'STD 60%',
			'STD PT',
			'LTD 60%',
			'LTD-60%',
			'LTD PT'
		)


UPDATE	DO
SET		[ActionFlag] = 'G'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[GoalAmount], 0) != ISNULL(DO.[GoalAmount], 0)


/*********************************************
--Flag the NY FSA Records with a 'N' if it is null
--HTB We are doing this only once for OE
--Take it out after that!!!!!
*********************************************/
/*
UPDATE	DO
SET		[ActionFlag] = 'N'
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('19', '20')
AND		[ActionFlag] IS NULL
*/


/**********************************************************************************************	
--		Status Code
**********************************************************************************************/
/*
UPDATE	DO
SET		[StatusCode] = 
			CASE
				WHEN [ActionFlag] = 'T' THEN
					CASE
						WHEN CAST([StatusCode] AS int) IN (29,36,52) THEN 'TRX'
						WHEN CAST([StatusCode] AS int) IN (1,34,40) THEN 'ACT'
						WHEN CAST([StatusCode] AS int) IN (2,31) THEN 'TRXO'
						WHEN CAST([StatusCode] AS int) = 22 THEN 'TRXC'
						WHEN CAST([StatusCode] AS int) = 56 THEN 'TRXV'
						WHEN CAST([StatusCode] AS int) IN (8,10,11,14,15,16,28) THEN 'TRXL'
						--ELSE 'TRXO'
						ELSE [StatusCode]
					END
				WHEN [ActionFlag] IN ('I', 'C', 'N') THEN
					CASE
						WHEN CAST([StatusCode] AS int) = 36 THEN 'TRX'
						WHEN CAST([StatusCode] AS int) IN (1,29,34,40,52) THEN 'ACT'
						WHEN CAST([StatusCode] AS int) IN (2,31) THEN 'ACTO'
						WHEN CAST([StatusCode] AS int) = 22 THEN 'ACTC'
						WHEN CAST([StatusCode] AS int) = 56 THEN 'ACTV'
						WHEN CAST([StatusCode] AS int) IN (8,10,11,14,15,16,28) THEN 'ACTL'
						--ELSE 'ACTO'
						ELSE [StatusCode]
					END
				ELSE [StatusCode]
			END
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.mapJobsID = @intJobsID
AND		ISNUMERIC([StatusCode]) = 1
*/
UPDATE	DO
SET		[StatusCode] = 
			CASE
				/*
				WHEN [ActionFlag] = 'T' THEN
					CASE
						WHEN [StatusCode] IN ('1', '29', '36', '52') THEN 'TRX'
						WHEN [StatusCode] IN ('2' ,'31') 							THEN 'TRXO'
						WHEN [StatusCode] = '22' 									THEN 'TRXC'
						WHEN [StatusCode] IN ('8', '10', '11', '14', '15', '16') 	THEN 'TRXL'
						ELSE [StatusCode]
					END
				*/
				WHEN [ActionFlag] IN ('I', 'C', 'C1', 'C2', 'G', 'N') THEN
					CASE
						WHEN [StatusCode] IN ('1', '29', '34', '40', '52', '56') 						THEN 'ACT'
						WHEN [StatusCode] IN ('22') 													THEN 'ACTC'
						WHEN [StatusCode] IN ('2', '31') 												THEN 'ACTO'
						WHEN [StatusCode] IN ('8', '9', '10', '11', '14', '15', '16', '28', '68', '77') THEN 'ACTL'
						WHEN [StatusCode] IN ('67') 													THEN 'ACTV'
						ELSE [StatusCode]
					END

				WHEN [ActionFlag] IN ('D', 'V') THEN
					CASE
						WHEN [StatusCode] IN ('22') 													THEN 'ACTC'
						WHEN [StatusCode] IN ('8', '9', '10', '11', '14', '15', '16', '28', '68', '77') THEN 'ACTL'
						ELSE [StatusCode]
					END

				ELSE [StatusCode]
			END
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.mapJobsID = @intJobsID


/*********************************************
		Version 1.19
*********************************************/
-- Plan ID
UPDATE	DO
SET		[StatusCode] = 'ACTC'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('7', '8', '10', '13', '14', '16', '23', '54', '12', '18')
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') != ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		ISNULL(DO.[PlanID], '') = ISNULL(ADO.[PlanID], '')
AND		DO.[eeClassID] != ADO.[eeClassID]


UPDATE	DO
SET		[StatusCode] = 'ACTL'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('7', '8', '10', '13', '14', '16', '23', '54', '12', '18')
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') != ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		ISNULL(DO.[PlanID], '') = ISNULL(ADO.[PlanID], '')
AND		DO.[eeClassID] = ADO.[eeClassID]
AND		DO.[eeEventsID] IN (8, 9, 10, 11, 14, 15, 16, 28, 29, 52)


UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('7', '8', '10', '13', '14', '16', '23', '54', '12', '18')
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') != ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		ISNULL(DO.[PlanID], '') != ISNULL(ADO.[PlanID], '')


-- InsuranceVolume & GoalAmount
UPDATE	DO
SET		[StatusCode] = 'ACTO'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[InsuranceVolume], '0') 			!= ISNULL(ADO.[InsuranceVolume], '0')
AND		ISNULL(DO.[GoalAmount], '0') 				!= ISNULL(ADO.[GoalAmount], '0')
AND		ISNULL(DO.[PlanID], '') 					= ISNULL(ADO.[PlanID], '')
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') 	= ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		DO.[eeEventsID] IN (2, 31)


UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[InsuranceVolume], '0') 			!= ISNULL(ADO.[InsuranceVolume], '0')
AND		ISNULL(DO.[GoalAmount], '0') 				!= ISNULL(ADO.[GoalAmount], '0')
AND		ISNULL(DO.[PlanID], '') 					= ISNULL(ADO.[PlanID], '')
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') 	= ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		DO.[eeEventsID] NOT IN (2, 31)


/*
-- ACTE & TRXE status codes are no longer used
UPDATE	DO
SET		[StatusCode] = 'ACTE'
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN camProducts PROD 
			ON PROD.[EmployerKey] = DO.[ProductsID]
WHERE	DO.mapJobsID = @intJobsID
AND		[StatusCode] = 'ACTO'
AND		CAST(ISNULL(DO.[CoverageChangeDate], '') AS datetime) > CAST(ISNULL(PROD.[ProductPlanStartDate], '') AS datetime)
*/


-- HTB Take this out after OE
/*
UPDATE	DO
SET		[StatusCode] = 
			CASE
				WHEN [ActionFlag] = 'T' THEN 'TRXO'
				WHEN [ActionFlag] IN ('I', 'C', 'N') THEN 'ACTO'
				ELSE [StatusCode]
			END
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.mapJobsID = @intJobsID
AND		ISNUMERIC([StatusCode]) = 0
*/


/*********************************************
--Flag the Termed Records with a T
*********************************************/
-- Add termed records to this pull
/*
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[ActionCode],
		ADO.[StatusCode],
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		Null,
		'T'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		LEFT JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND ADO.[ProductsID] = DO.[ProductsID]
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[MapperID] IS NULL
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')
*/


/*********************************************
		Add a Termed record back where PlanID has changed
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TC'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C'
AND		ISNULL(DO.[PlanID], 0) != ISNULL(ADO.[PlanID], 0)
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


/*********************************************
		Add a Termed record back where PlanID has changed 2
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TC1'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C1'
AND		ISNULL(DO.[PlanID], 0) != ISNULL(ADO.[PlanID], 0)
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


/*********************************************
		Add a Termed record back where Volume has changed
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		-- 'TRXV',
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TV'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'V'
AND		ISNULL(DO.[InsuranceVolume], '0') != ISNULL(ADO.[InsuranceVolume], '0')
AND		DO.[PlanID] IN (
		'3YR1-GTL', 
		'3YR2-ADD', 
		'AAC LIFE', 
		'BSS GTL', 
		'BSS AD&D', 
		'MGR2-ADD', 
		'OP AD&D1', 
		'OP AD&D2', 
		'OP AD&D3', 
		'OP-AD&D1', 
		'OP-AD&D2', 
		'OPLIFE 1', 
		'OPTERM1',
		'OPTERM1A', 
		'OPTERM3',
		'REC GTL', 
		'REC AD&D',
		'STD  2',
		'STD $200',
		'STD  3',
		'STD $300',
		'STD  4',
		'STD $400',
		'STD  60%',
		'STD 60%',
		'STD PT',
		'LTD 60%',
		'LTD-60%',
		'LTD PT'
		)
-- HTB Take this out after OE
-- AND		DO.[ProductsID] NOT IN ('19', '20')


/*********************************************
--Add a Termed record back where FOR CY FSA
--HTB We are doing this only once for OE
--Take it out after that!!!!!
*********************************************/
/*
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[ActionCode],
		ADO.[StatusCode],
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		ADO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		NULL,
		'T'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
WHERE	ADO.[mapJobsID] = @intJobsID
AND		ADO.[ProductsID] IN ('19', '20')

UPDATE	DO
SET		[ActionFlag] = 'N'
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('19', '20')
AND		[ActionFlag] IS NULL
*/


/*********************************************
	Add a Termed record back if it was on previous
	pull and now is not on the current pull
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 PC.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TP'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		LEFT JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
		INNER JOIN PersonCoverage45 PC	
			ON PC.PersonsID = ADO.PersonsID
		INNER JOIN camProducts PROD 
			ON PROD.ProductsID = PC.ProductsID
			AND CAST(PROD.EmployerKey AS int) = CAST(ISNULL(ADO.ProductsID, '0') AS int)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[MapperID] IS NULL


/*********************************************
		Add a Termed record back where EmployeeDeductionAmount has changed
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TD'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'D'
AND		ISNULL(DO.[EmployeeDeductionAmount], '0') != ISNULL(ADO.[EmployeeDeductionAmount], '0')
AND		DO.[PlanID] IN (
		'3YR1-GTL', 
		'3YR2-ADD', 
		'AAC LIFE', 
		'BSS GTL', 
		'BSS AD&D', 
		'MGR2-ADD', 
		'OP AD&D1', 
		'OP AD&D2', 
		'OP AD&D3', 
		'OP-AD&D1', 
		'OP-AD&D2', 
		'OPLIFE 1', 
		'OPTERM1',
		'OPTERM1A', 
		'OPTERM3',
		'REC GTL', 
		'REC AD&D',
		'STD  2',
		'STD $200',
		'STD  3',
		'STD $300',
		'STD  4',
		'STD $400',
		'STD  60%',
		'STD 60%',
		'STD PT',
		'LTD 60%',
		'LTD-60%',
		'LTD PT'
		)


/*********************************************
		Add a Termed record back where GoalAmount has changed
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL, --ADO.[ErrorFlag],
		'TG'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'G'
AND		ISNULL(DO.[GoalAmount], '0') != ISNULL(ADO.[GoalAmount], '0')


/*********************************************
		if field # 7,13,15,16,17 have not changed and Coverage End Date is present 
		then send the termination record for the old Belcan Plan ID. 
		Set the effective date = Event Date.
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBelcanP01Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[NumberOfPaychecks],
		ADO.[MonthlyPremium],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[AuditLogonID],
		ADO.[CoverageChangeDate],
		ADO.[eeEventsID],
		ADO.[ActionCode],
		CASE
			WHEN LEN(LTRIM(RTRIM(DO.[StatusCode]))) > 3 THEN 'TRX' + SUBSTRING(DO.[StatusCode], 4, LEN(DO.[StatusCode]) - 3)

			ELSE 'TRX'
		END,
		ADO.[EmployerKey],
		ADO.[BenefitGroup],
		 DO.[PC_EventDate],
		ADO.[TerminationDate],
		ADO.[PlanID],
		ADO.[eeClassID],
		ADO.[ProductsID],
		ADO.[OptionsID],
		ADO.[eeCoverageLevelsID],
		ADO.[PayrollDeductionNumber],
		ADO.[EmployeeDeductionAmount],
		ADO.[BenefitNumber],
		ADO.[EmployerBenefitAmount],
		ADO.[InsuranceVolume],
		ADO.[GoalAmount],
		ADO.[EmployeeMonthlyCost],
		ADO.[EmployerMonthlyCost],
		ADO.[DateChanged],
		ADO.[TimeChanged],
		ADO.[ChangeBy],
		ADO.[ChangedEvent],
		ADO.[DateRecordCreated],
		ADO.[TimeRecordCreated],
		ADO.[Misc1],
		ADO.[Misc2],
		ADO.[Misc3],
		ADO.[Misc4],
		ADO.[ClassDate],
		ADO.[PC_EventDate],
		ADO.[Salary1Value],
		ADO.[DateOfBirth],
		ADO.[SpouseDateOfBirth],
		ADO.[AdjustedHireDate],
		ADO.[HireDate],
		ADO.[FSAGoalAmount],
		NULL,
		'TE'
FROM	ArchiveDataOutBelcanP01Payroll AS ADO
		INNER JOIN DataOutBelcanP01Payroll AS DO
			ON ADO.[mapJobsID] = DO.[mapJobsID] 
			AND ADO.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADO.[ProductsID], 0) = ISNULL(DO.[ProductsID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') NOT LIKE 'T%'
AND		DO.[CoverageEndDate] IS NOT NULL
AND		ISNULL(DO.[PlanID], '') 					= ISNULL(ADO.[PlanID], '')
AND		ISNULL(DO.[EmployeeDeductionAmount], '') 	= ISNULL(ADO.[EmployeeDeductionAmount], '')
AND		ISNULL(DO.[EmployerBenefitAmount], '') 		= ISNULL(ADO.[EmployerBenefitAmount], '')
AND		ISNULL(DO.[InsuranceVolume], '') 			= ISNULL(ADO.[InsuranceVolume], '')
AND		ISNULL(DO.[GoalAmount], '') 				= ISNULL(ADO.[GoalAmount], '')


/**********************************************************************************************	
		Action Code
**********************************************************************************************/
UPDATE	DO
SET		[ActionCode] = 
			CASE
				WHEN [ActionFlag] LIKE 'T%' THEN '1'
				WHEN [ActionFlag] IN ('I', 'C', 'C1', 'C2', 'D', 'G', 'N', 'V') THEN '2'
				ELSE NULL
			END
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.mapJobsID = @intJobsID


/**********************************************************************************************	
		Update EventDate to [CoverageChangeDate] if [StatusCode] is 'TRXE' or 'ACTE'
**********************************************************************************************/
/*
UPDATE 	DO
SET 	[EventDate] = [CoverageChangeDate]
FROM	DataOutBelcanP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID
AND		[StatusCode] = 'ACTE'


UPDATE 	DO2
SET 	[EventDate] = DO1.[CoverageChangeDate]
FROM	DataOutBelcanP01Payroll DO1
		INNER JOIN DataOutBelcanP01Payroll DO2
			ON DO2.[mapJobsID] = DO1.[mapJobsID]
			AND DO2.[MapperID] = DO1.[MapperID]
			AND	DO2.[MapperID] = DO1.[MapperID]
			AND	DO2.[ProductsID] = DO1.[ProductsID]
WHERE 	DO2.mapJobsID = @intJobsID
AND		DO1.[StatusCode] = 'ACTE'
AND		DO2.[StatusCode] = 'TRXE'
*/


/**********************************************************************************************	
--		Update CoverageEndDate
**********************************************************************************************/
UPDATE 	DO
SET 	[CoverageEndDate] = DATEADD(dd, -1, [EventDate]),
		[TerminationDate] = DATEADD(dd, -1, [EventDate])
FROM	DataOutBelcanP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%'


UPDATE	DO1
SET 	[TerminationDate] = DO2.[TerminationDate]
FROM	DataOutBelcanP01Payroll DO1
		INNER JOIN DataOutBelcanP01Payroll DO2
			ON DO2.[mapJobsID] = DO1.[mapJobsID]
			AND DO2.[MapperID] = DO1.[MapperID]
WHERE 	DO1.mapJobsID = @intJobsID
AND		DO1.[ActionFlag] IN ('C', 'C1', 'C2', 'G')
AND		DO2.[ActionFlag] LIKE 'T%'


UPDATE	DO
SET 	[TerminationDate] = DATEADD(dd, -1, DO.[EventDate])
FROM	DataOutBelcanP01Payroll DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[TerminationDate] IS NULL
AND		(
			DO.[ActionFlag] IS NOT NULL AND
			DO.[ActionFlag] NOT LIKE 'T%'
		)
		

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanP01Payroll', 'CoverageEndDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanP01Payroll', 'TerminationDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanP01Payroll', 'EventDate', 		112


/**********************************************************************************************	
--		Err the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBelcanP01Payroll DO
		INNER JOIN ArchiveDataOutBelcanP01PayrollHistory ADOH 
			ON 	DO.[MapperID] = ADOH.[MapperID]
			AND	ISNULL(DO.[PlanID], '') = ISNULL(ADOH.[PlanID], '')
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag LIKE 'T%'
AND		DO.ErrorFlag IS NULL
AND		(
			DO.CoverageEndDate IS NOT NULL AND
			ADOH.CoverageEndDate IS NOT NULL AND
			DATEDIFF(d, CAST(ISNULL(DO.[CoverageEndDate], '') as datetime), CAST(ISNULL(ADOH.[CoverageEndDate], '') as datetime)) = 0
		)


/**********************************************************************************************	
--		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/
/*
-- This is the bug that we talked the week before. I've asked you to remove the logic that error out 
-- if the coverage end date is before the coverage |begin date.

UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutBelcanP01Payroll DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d, CAST(ISNULL(DO.[CoverageEndDate], '') as datetime), CAST(ISNULL(DO.[CoverageBeginDate], '') as datetime)) >= 0
		AND	DO.CoverageBeginDate IS NOT NULL
		AND	DO.CoverageEndDate IS NOT NULL
		)
*/


/**********************************************************************************************	
		Err the records that have ActionFlag = 'N' and coverage end date <= 01/01/2003, 
		Per Nuchada 08/26/2003
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 3
FROM	DataOutBelcanP01Payroll DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'N'
AND		DO.[TerminationDate] IS NOT NULL
AND		CAST(DO.[TerminationDate] AS datetime) <= CAST('01/01/2003' AS datetime)


/**********************************************************************************************	
		Err the records that have blank Plan ID but not term
		Per Nuchada 10/21/2003
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutBelcanP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[PlanID] IS NULL
AND		DO.[StatusCode] LIKE 'A%'


/**********************************************************************************************	
		Err the termination record with ActionFlag = 'TE' but already has other termination
		record exist
**********************************************************************************************/
UPDATE	DOTE
SET		ErrorFlag = 5
FROM	DataOutBelcanP01Payroll DOTE
		INNER JOIN DataOutBelcanP01Payroll DOTNE
			ON 	DOTNE.[MapperID] 				= DOTE.[MapperID]
			AND	ISNULL(DOTNE.[PlanID], '') 		= ISNULL(DOTE.[PlanID], '')
			AND	ISNULL(DOTNE.[ProductsID], '') 	= ISNULL(DOTE.[ProductsID], '')
WHERE	DOTE.[mapJobsID] = @intJobsID
AND		DOTE.[ErrorFlag] IS NULL
AND		DOTE.[ActionFlag] = 'TE'
AND		(
			DOTNE.[ActionFlag] LIKE 'T%' AND
			DOTNE.[ActionFlag] != 'TE'
		)


/**********************************************************************************************	
		Version 1.12
		TRXE & ACTE status codes are no longer used
		Convert TRXE to TRXV
**********************************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'TRXV'
FROM	DataOutBelcanP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[StatusCode] = 'TRXE'


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								@intLogHistory = 1,
								@intLogErrorsToArchive = 1

	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanP01PayrollHistory Tables'
			WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutBelcanP01Payroll Tables'
			WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanP01Payroll Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

