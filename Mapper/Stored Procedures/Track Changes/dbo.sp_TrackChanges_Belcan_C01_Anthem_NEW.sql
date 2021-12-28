create procedure stage.sp_TrackChanges_Belcan_C01_Anthem_NEW
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Anthem Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/11/2002

History:	Hung Bui		01/08/2002	Modified
										Added code according to revision 1.7
										Updated the effective date and coverage tiers logic in record layout 
										(field # 10 and # 20)

			Hung Bui		02/25/2003	Modified
										More code changes according to revision 1.11
										Field 7, 10, 20, 23, 47

			Hung Bui		02/26/2003	Created from scratch

			Hung Bui		04/02/2003	Added code for MemberIsAStudent

			Thuy Bui		10/22/2003	Modified
										Added code per Nuchada email

										1)If employee changes from B to A or D to A and the coverage end date of the dependent(s) is present, then add back the term record of the terminated dependent, else do nothing.

										For example:

										Employee currently having D (EE+Child(ren))- he has dependent a and dependent b, then change to A (EE+Family) - he add dependent c and terminate dependent b. 
										In this case, employee changes from D to A, however, we still want to add back the termination record of dependent b.

										2)If employee changes from A to B or A to D, then add back the termination record of the terminated dependent(s)

										3)If emploee is termed, then add back the term record(s) of the whole family.
										
			Thuy Bui		01/15/2004	Modified
										Version 2004.1
										Section 6.2.4, 6.2.5, and 6.2.6

6.2.4.	Employee Changes Coverage:
	
		Case # 1: 
		If employee changes from EE+Spouse (B) to EE+Child (D) or changes from EE+child (D) to EE+spouse (B). 
		However, the coverage level in Campus remains Two Persons (BAFF = 15). 
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to D or B). 
		Field # 20 of the whole family should be set to coverage change date of the active dependent. 
		Field # 47 of the terminated dependent(s) should be set to Coverage End Date of the terminated dependent. 
		Field # 47 of the active dependent(s) and the employee should be set to individual coverage change date

		Case # 2: 
		If employee changes from EE+Spouse (B) to EE+Child (D). 
		And the coverage level in Campus changes from Two Persons (BAFF = 15) to Family (BAFF = 5). 
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to D). 
		OLD Field # 20 of the whole family should be set to coverage change date. 
		NEW Field # 20 of the whole family should be set to coverage change date of the employee. 
		Field # 47 of the terminated dependent(s) should be set to Coverage End Date of the terminated dependent. 
		Field # 47 of the active dependent(s) and the employee should be set to each individual coverage change date

		Case # 3: 
		If employee terminates dependent(s) and changes coverage from EE+family (A) to EE only (C).  
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to C). 
		Field # 20 of the whole family should be set to employee coverage change date. 
		Field # 47 of terminated dependent(s) set to coverage end date of the terminated dependent(s). 
		Field # 47 of the employee set to employee coverage change date

		Case # 4: 
		If employee terminates spouse and changes coverage from EE+family (A) to EE+child (D). 
		However, coverage level id in Campus remains the same (BAFF = 5). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to D). 
		Field # 20 of the whole family should be set to spouse coverage end date. 
		Field # 47 of the terminated spouse should be set to spouse coverage end date. 
		Field # 47 of the employee and active dependent(s) should be set to individual coverage change date.

		Case # 5: 
		If employee changes from EE only (C) to EE+family (A). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
		Field # 20 of the whole family set to employee coverage change date. 
		Field # 47 set to each individual coverage change date.

		Case # 6: 
		If employee changes from EE+ Children (D) to EE+family (A). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
		Field # 20 of the whole family set to spouse coverage change date. 
		Field # 47 set to each individual coverage change date
	
		Case # 10: 
		If employee changes from EE only (C) to EE + Spouse (B). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to B). 
		field# 20 of the whole family set to employee coverage change date. 
		Field # 47 set to each individual coverage change date.
		
			Thuy Bui		09/30/2004	Modified
		Case # 11: 
		If employee changes from EE + Spouse (B) to EE+Family (A). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
		Field # 20 of the whole family set to employee coverage change date. 
		Field # 47 set to each individual coverage change date.

		Case # 12: 
		If employee changes from EE + Family (A) to EE+ spouse (B). 
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to B). 
		Field # 20 of the whole family set to employee coverage change date. 
		Field # 47 of terminated dependent(s) set to coverage end date of the terminated dependent(s). 
		Field # 47 of the employee set to employee coverage change date

		Case # 13: 
		If employee changes from EE + Spouse (B) to EE Only (C). 
		Field # 10 should be set to subscriber current family indicator (in this case set to C). 
		Field # 20 set to employee coverage change date. 
		Field # 47 of terminated dependent(s) set to coverage end date of the terminated dependent(s). 
		Field # 47 of the employee set to employee coverage change date.

6.2.5.	Employee Terminates Coverage
		
		Case # 7: 
		If employee is terminated. 
		Filed # 7 set to TERM. 
		Field # 10 should be set to subscriber family indicator prior to termination. 
		Field # 20 set to employee coverage end date. 
		Field # 47 set to each individual coverage end date.
		
6.2.6.	Employee changes coverage to Opt-out
		Case # 8: 
		If employee changes coverage from A to Opt-out. 
		Filed # 7 set to TERM. 
		Field # 10 set to subscriber family indicator prior to opt-out (in this case set to A). 
		OLD Field # 20 set to coverage change date. 
		NEW Field # 20 set to coverage end date. 
		OLD Field # 47 of the employee should be set to dependent coverage change date. 
		NEW Field # 47 of the employee should be set to employee coverage change date. 
		Field # 47 of the terminated dependent(s) should be set to dependent coverage end date
		
		Case # 9: 
		If employee changes coverage from C to Opt-out. 
		Filed # 7 set to TERM. 
		Field # 10 set to subscriber family indicator prior to opt-out (in this case set to C). 
		OLD Field # 20 set to coverage change date. 
		NEW Field # 20 set to coverage end date. 
		OLD Field # 47 set to coverage change date
		NEW Field # 47 set to coverage end date

			Thuy Bui		06/16/2004	Modified
										Version 2004.3
		Case # 1: If employee changes from EE+Spouse (B) to EE+Child (D) or changes from EE+child (D) to EE+spouse (B). 
		However, the coverage level in Campus remains Two Persons (BAFF = 15). 
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to D or B). 
		Field # 20 of the whole family should be set to coverage change date of the active dependent. 
		Field # 47 of the whole family should be set to equal to field # 20
 
        Case # 6: If employee changes from EE+ Children (D) to EE+family (A). 
        Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
        Field # 20 of the whole family set to spouse coverage change date. 
        Field # 47 of the whole family should be set to equal filed # 20

			Thuy Bui		10/20/2004	Corrected code for Case #8 & #9
			
			Thuy Bui		10/22/2004	Corrected code for Case #8
										If employee changes coverage from A or B or D to Opt-out.

			Thuy Bui		02/14/2005	Thuy Bui <tbui>, 2/14/2005:  Term records created for those people. However they 
										err out due to logic of  "Err the records that have the coverage end date 
										(02/01/2005) before or equal the coverage begin date (02/02/2005)".
										Nuchada Prypriroonrojn <nprypiroonrojn>, 2/14/2005:  The logic sounds correct, 
										however, it conflicts to the case if the employees changes the option to opt-out 
										during the grace period. Is this logic a global logic? If not, can we remove it? 
										Please refer to further explanation in TD 3082										

			Thuy Bui		02/15/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 2/14/2005:  
										Did you remove the logic? According to Sharon, If we pull the term record from 
										the archive, we should set to Cov End Date to equal Cov Begin Date if the Cov End 
										Date is prior to Cov Begin Date. We should not error the record out if the Cov End 
										Date is equal to Cov Begin Date.

Notes:		

Sample:

exec 	sp_TrackChanges_Belcan_C01_Anthem_NEW 26, 260, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int

DECLARE @dteCurrentDate			datetime
DECLARE @dteTempDate			datetime

DECLARE	@intRecordID			int
DECLARE	@inteeDependentStatusID	int
DECLARE	@intAge					int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 26
	SET @intJobsID 				= 260
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

DECLARE	@varOpenEnrollmentFile	varchar(255)
DECLARE	@intOpenEnrollmentFile	int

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
									@vcAdditionalClause = '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Subscriber
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

IF @intOpenEnrollmentFile = 1
	BEGIN
		SELECT	@varValue = CONVERT(varchar, DATEADD(d, -1, PROD.[ProductPlanStartDate]), 101)
		FROM	camProducts AS PROD
		
				INNER JOIN camEmployers AS E	ON	E.[EmployersID]		=	PROD.[EmployersID]
												AND	E.[EmployerKey] 	= CAST(@intEmployersID AS varchar)
		WHERE	PROD.[EmployerKey] = '1'
	END

EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'TC',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'TC',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Thuy Bui		02/15/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 2/14/2005:  
									Did you remove the logic? According to Sharon, If we pull the term record from 
									the archive, we should set to Cov End Date to equal Cov Begin Date if the Cov End 
									Date is prior to Cov Begin Date. We should not error the record out if the Cov End 
									Date is equal to Cov Begin Date.
**********************************************************************************************/
UPDATE	DO
SET		[CoverageEndDate] = DO.[CoverageBeginDate]
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		(
			DO.[CoverageBeginDate] IS NOT NULL AND
			DO.[CoverageEndDate] IS NOT NULL AND
			DATEDIFF(d, CAST(DO.[CoverageEndDate] as datetime), CAST(DO.[CoverageBeginDate] as datetime)) > 0
		)


/**********************************************************************************************	
		Set Status to 'TERM' for term records
**********************************************************************************************/
UPDATE	DO
SET		[Status] = 'TERM'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ActionFlag] LIKE 'T%'


/**********************************************************************************************	
		Update data for termed changed records
**********************************************************************************************/
UPDATE	DO
SET		[EligibilityType] =
			CASE
				WHEN [MemberRelationship] = 'M' THEN 'TM'
				ELSE NULL
			END,
		[MemberStatus] = NULL,
		[MemberEligibilityType] = 'TM'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%'


/**********************************************************************************************	
		If employee carrier start date = coverage begin date and employee had Anthem coverage 
		in the past set to RI
**********************************************************************************************/
UPDATE	DOS
SET		[EligibilityType] = 'RI'
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADOS
			ON	ADOS.[MapperID] = DOS.[MapperID]
			AND	ADOS.[Status]	= 'TERM'											-- Active
		INNER JOIN PersonCoverage45 PC	
			ON 	PC.[PersonsID] 		= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) = 1									-- Medical
		INNER JOIN camOptions OPT 
			ON	OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND	OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'ACTI'														-- Active
AND		DOS.[ActionFlag] IS NULL


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 1: 
		If employee changes from EE+Spouse (B) to EE+Child (D) or changes from EE+child (D) to EE+spouse (B). 
		However, the coverage level in Campus remains Two Persons (BAFF = 15). 
**********************************************************************************************/
/**********************************************************************************************	
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to D or B). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		IN 	('B', 'D')							-- Used to be'B' or 'D'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		IN ('B', 'D')									-- Currently 'B' or 'D'
AND		DOS.[eeCoverageLevelsID] 	= 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family should be set to the latest coverage change date of 
		the active dependent(s). 
**********************************************************************************************/
UPDATE	DOSA
SET		[EligibilityDate] = 
			(
				SELECT	MAX(DODA.[CoverageChangeDate])
				FROM	DataOutBelcanC01AnthemSubscriber AS DODA
				WHERE	DODA.[mapJobsID] = @intJobsID
				AND		DODA.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
				AND		DODA.[MemberRelationShip] 	!= 	'M'								-- Dependent
				AND		DODA.[MemberStatus] 		= 'ACTI'							-- Active
				AND		DODA.[CoverageChangeDate] 	IS NOT NULL
			),
		[MemberEligibilityDate] = 
			(
				SELECT	MAX(DODA.[CoverageChangeDate])
				FROM	DataOutBelcanC01AnthemSubscriber AS DODA
				WHERE	DODA.[mapJobsID] = @intJobsID
				AND		DODA.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
				AND		DODA.[MemberRelationShip] 	!= 	'M'								-- Dependent
				AND		DODA.[MemberStatus] 		= 'ACTI'							-- Active
				AND		DODA.[CoverageChangeDate] 	IS NOT NULL
			)
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		IN ('B', 'D')							-- Used to be'B' or 'D'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODA.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODA.[MemberStatus] 		= 'ACTI'								-- Active
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOSA
			ON 	DOSA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		IN ('B', 'D')									-- Currently 'B' or 'D'
AND		DOS.[eeCoverageLevelsID] 	= 15


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 2: 
		If employee changes from EE+Spouse (B) to EE+Child (D). 
		And the coverage level in Campus changes from Two Persons (BAFF = 15) to Family (BAFF = 5). 
**********************************************************************************************/
/**********************************************************************************************	
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to D). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family should be set to coverage change date of the employee. 
**********************************************************************************************/
UPDATE	DOS
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberRelationShip] 	!= 	'M'									-- Dependent
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the terminated dependent(s) should be set to Coverage End Date of the terminated dependent(s). 
**********************************************************************************************/
UPDATE	DOST
SET		[MemberEligibilityDate] = DOST.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOST
			ON 	DOST.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DOST.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	DOST.[Status] 				= 	'TERM'								-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


UPDATE	DODT
SET		[MemberEligibilityDate] = DODT.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODT
			ON 	DODT.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODT.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODT.[MemberStatus] 		IS NULL									-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the active dependent(s) and the employee should be set to each individual coverage change date
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the active dependent(s) and the employee should be set to each individual coverage change date
**********************************************************************************************/
UPDATE	DODA
SET		[MemberEligibilityDate] = DODA.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODA.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODA.[MemberStatus] 		= 'ACTI'								-- Active
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'D'											-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 3: 
		If employee terminates dependent(s) and changes coverage from EE+family (A) to EE only (C).  
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to C). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family should be set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of terminated dependent(s) set to coverage end date of the terminated dependent(s). 
**********************************************************************************************/
UPDATE	DOST
SET		[MemberEligibilityDate] = DOST.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOST
			ON 	DOST.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DOST.[MemberRelationShip] 	= 	'M'									-- Dependent
			AND	DOST.[Status] 				= 	'TERM'								-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


UPDATE	DODT
SET		[MemberEligibilityDate] = DODT.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODT
			ON 	DODT.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODT.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODT.[MemberStatus] 		IS NULL									-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the employee set to employee coverage change date
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 4: 
		If employee terminates spouse and changes coverage from EE+family (A) to EE+child (D). 
		However, coverage level id in Campus remains the same (BAFF = 15). 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to D). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family should be set to spouse coverage end date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DODST.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODST
			ON 	DODST.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
			AND	DODST.[MemberRelationShip] 	IN 	('H', 'W')							-- Spouse
			AND	DODST.[MemberStatus] 		IS NULL									-- Terminate
			AND	DODST.[ActionFlag]			= 	'C'									-- Change record
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DODST.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the terminated spouse should be set to spouse coverage end date. 	
**********************************************************************************************/
UPDATE	DODTS
SET		[MemberEligibilityDate] = DODTS.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODTS
			ON 	DODTS.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
			AND	DODTS.[MemberRelationShip] 	IN 	('H', 'W')							-- Dependent
			AND	DODTS.[MemberStatus] 		IS NULL									-- Terminate
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the employee and active dependent(s) should be set to individual coverage change date.
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


UPDATE	DODA
SET		[MemberEligibilityDate] = DODA.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODA.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODA.[MemberStatus] 		= 	'ACTI'								-- Active
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 4: (B)
		If employee terminates spouse and changes coverage from EE+family (A) to EE+child (B). 
		However, coverage level id in Campus remains the same (BAFF = 15). 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to B). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family should be set to spouse coverage end date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DODST.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODST
			ON 	DODST.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
			AND	DODST.[MemberRelationShip] 	IN 	('H', 'W')							-- Spouse
			AND	DODST.[MemberStatus] 		IS NULL									-- Terminate
			AND	DODST.[ActionFlag]			= 	'C'									-- Change record
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DODST.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the terminated spouse should be set to spouse coverage end date. 	
**********************************************************************************************/
UPDATE	DODTS
SET		[MemberEligibilityDate] = DODTS.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODTS
			ON 	DODTS.[PersonsMapperID] 	= 	DOS.[PersonsMapperID]
			AND	DODTS.[MemberRelationShip] 	IN 	('H', 'W')							-- Dependent
			AND	DODTS.[MemberStatus] 		IS NULL									-- Terminate
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the employee and active dependent(s) should be set to individual coverage change date.
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


UPDATE	DODA
SET		[MemberEligibilityDate] = DODA.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODA.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODA.[MemberStatus] 		= 	'ACTI'								-- Active
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 5: 
		If employee changes from EE only (C) to EE+family (A). 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 set to each individual coverage change date.
**********************************************************************************************/
UPDATE	DODA
SET		[MemberEligibilityDate] = DODA.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 6: 
		If employee changes from EE+ Children (D) to EE+family (A). 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'D'									-- Used to be 'D'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 20 of the whole family set to spouse coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DODS.[CoverageChangeDate],
		[MemberEligibilityDate] = DODS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'D'									-- Used to be 'D'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODS
			ON 	DODS.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODS.[MemberRelationShip] 	IN 	('H', 'W')							-- Spouse
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 10: 
		If employee changes from EE only (C) to EE + Spouse (B). 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 of the whole family should be set to subscriber current family indicator (in this case set to B). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field #20 of the whole family set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
		Field # 47 set to each individual coverage change date.
**********************************************************************************************/
UPDATE	DOD
SET		[MemberEligibilityDate] = DOD.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'C'									-- Used to be 'C'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 11: 
		If employee changes from EE + Spouse (B) to EE+Family (A). 
**********************************************************************************************/
/**********************************************************************************************	
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to A). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field #20 of the whole family set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
		Field # 47 set to each individual coverage change date.
**********************************************************************************************/
UPDATE	DOD
SET		[MemberEligibilityDate] = DOD.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'A'													-- Currently 'A'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 12: 
		If employee changes from EE + Family (A) to EE+ spouse (B). 
		Field # 47 of the employee set to employee coverage change date
**********************************************************************************************/
/**********************************************************************************************	
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to B). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field #20 of the whole family set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'B'													-- Currently 'B'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
		Field #47 of the terminated dependent(s) should be set to Coverage End Date of the terminated dependent(s). 
**********************************************************************************************/
UPDATE	DODT
SET		[MemberEligibilityDate] = DODT.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be'A'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODT
			ON 	DODT.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODT.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODT.[MemberStatus] 		IS NULL									-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'B'											-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field # 47 of the employee set to employee coverage change date
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be'A'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'B'											-- Currently 'B'
AND		DOS.[eeCoverageLevelsID] 	= 5
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.4.	Employee Changes Coverage:
		Case # 13: 
		If employee changes from EE + Spouse (B) to EE Only (C). 
**********************************************************************************************/
/**********************************************************************************************	
		Field #10 of the whole family should be set to subscriber current family indicator (in this case set to C). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = DOS.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field #20 of the whole family set to employee coverage change date. 
**********************************************************************************************/
UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'C'													-- Currently 'C'
AND		DOS.[Status] = 'ACTI'														-- Active


/**********************************************************************************************	
		Field #47 of the terminated dependent(s) should be set to Coverage End Date of the terminated dependent(s). 
**********************************************************************************************/
UPDATE	DODT
SET		[MemberEligibilityDate] = DODT.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be 'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODT
			ON 	DODT.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODT.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODT.[MemberStatus] 		IS NULL									-- Term
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'C'											-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
		Field #47 of the employee set to employee coverage change date.
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = DOS.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'B'									-- Used to be'B'
			AND	ADO.[eeCoverageLevelsID]	!=	DOS.[eeCoverageLevelsID]
			AND	ADO.[eeCoverageLevelsID] 	= 15
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] 	= 'M'											-- Employee
AND		DOS.[FamilyIndicator] 		= 'C'											-- Currently 'C'
AND		DOS.[Status] = 'ACTI'


/**********************************************************************************************	
6.2.5.	Employee Terminates Coverage
		
		Case # 7: 
		If employee is terminated.
		Filed # 7 set to TERM. 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 should be set to subscriber family indicator prior to termination. 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = ADO.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
-- AND		(DOS.[ActionFlag] = 'C'														-- Change


/**********************************************************************************************	
		Field # 20 set to employee coverage end date. 
**********************************************************************************************/
UPDATE	DOS
SET		[CoverageEndDate] = ISNULL(DOS.[CoverageEndDate], PC.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] 					= 	PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
-- AND		DOS.[ActionFlag] = 'C'														-- Change


UPDATE	DOD
SET		[EligibilityDate] = DOS.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
-- AND		DOS.[ActionFlag] = 'C'														-- Change


/**********************************************************************************************	
		Field # 47 set to each individual coverage end date.
**********************************************************************************************/
UPDATE	DOD
SET		[MemberEligibilityDate] = DOD.[CoverageEndDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
-- AND		DOS.[ActionFlag] = 'C'														-- Change


/**********************************************************************************************	
6.2.6.	Employee changes coverage to Opt-out
		Case # 8: 
		TNB 20041022 CODECHANGE
		OLD If employee changes coverage from A to Opt-out. 
		NEW If employee changes coverage from A or B or D to Opt-out
		Filed # 7 set to TERM. 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 set to subscriber family indicator prior to opt-out (in this case set to A). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = ADO.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] IN ('A', 'B', 'D')											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 20 set to coverage end date. 
**********************************************************************************************/
UPDATE	DOS
SET		[EligibilityDate] = ISNULL(PC.[CoverageEndDate], DOS.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] IN ('A', 'B', 'D')											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


UPDATE	DOD
SET		[EligibilityDate] = ISNULL(DC.[CoverageEndDate], DOD.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberStatus] 					IS 	NULL						-- Term
			AND	DOD.[MemberRelationShip] 			!= 	'M'							-- Dependent
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
		INNER JOIN Dependents45 AS D
			ON	D.[MapperID]						=	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON 	DC.[DependentsID]					=	D.[DependentsID]
			AND	DC.[PersonsCoverageID]				=	PC.[PersonsCoverageID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] IN ('A', 'B', 'D')											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 47 of the employee should be set to employee coverage end date.
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = ISNULL(PC.[CoverageEndDate], DOS.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] IN ('A', 'B', 'D')											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 47 of the terminated dependent(s) should be set to dependent coverage end date
**********************************************************************************************/
UPDATE	DOD
SET		[MemberEligibilityDate] = ISNULL(DC.[CoverageEndDate], DOD.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberStatus] 					IS 	NULL						-- Term
			AND	DOD.[MemberRelationShip] 			!= 	'M'							-- Dependent
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
		INNER JOIN Dependents45 AS D
			ON	D.[MapperID]						=	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON 	DC.[DependentsID]					=	D.[DependentsID]
			AND	DC.[PersonsCoverageID]				=	PC.[PersonsCoverageID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] IN ('A', 'B', 'D')											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
6.2.6.	Employee changes coverage to Opt-out
		Case # 9: 
		If employee changes coverage from C to Opt-out. 
		Filed # 7 set to TERM. 
**********************************************************************************************/
/**********************************************************************************************	
		Field # 10 set to subscriber family indicator prior to opt-out (in this case set to C). 
**********************************************************************************************/
UPDATE	DOD
SET		[FamilyIndicator] = ADO.[FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] = 'C'											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 20 set to coverage end date. 
**********************************************************************************************/
UPDATE	DOS
SET		[EligibilityDate] = ISNULL(PC.[CoverageEndDate], DOS.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] = 'C'											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


UPDATE	DOD
SET		[EligibilityDate] = ISNULL(DC.[CoverageEndDate], DOD.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberStatus] 					IS 	NULL						-- Term
			AND	DOD.[MemberRelationShip] 			!= 	'M'							-- Dependent
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
		INNER JOIN Dependents45 AS D
			ON	D.[MapperID]						=	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON 	DC.[DependentsID]					=	D.[DependentsID]
			AND	DC.[PersonsCoverageID]				=	PC.[PersonsCoverageID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] = 'C'											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 47 of the employee should be set to employee coverage end date.
**********************************************************************************************/
UPDATE	DOS
SET		[MemberEligibilityDate] = ISNULL(PC.[CoverageEndDate], DOS.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] = 'C'											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Field # 47 of the terminated dependent(s) should be set to dependent coverage end date
**********************************************************************************************/
UPDATE	DOD
SET		[MemberEligibilityDate] = ISNULL(DC.[CoverageEndDate], DOD.[CoverageEndDate])
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ADO.[FamilyIndicator] 				= 	DOS.[FamilyIndicator]
--			AND	ADO.[Status] 						= 	'ACTI'						-- Active
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberStatus] 					IS 	NULL						-- Term
			AND	DOD.[MemberRelationShip] 			!= 	'M'							-- Dependent
		INNER JOIN PersonCoverage45 AS PC
			ON 	PC.[PersonsID] 						= 	DOS.[PersonsID]
		INNER JOIN camProducts PROD 
			ON 	PC.[ProductsID] = PROD.[ProductsID]
			AND CAST(PROD.[EmployerKey] AS int) 	= 	1							-- Medical
		INNER JOIN camOptions OPT 
			ON 	PC.[ProductsID] 					= 	OPT.[ProductsID]
			AND	PC.[OptionsID] 						= 	OPT.[OptionsID]
			AND	OPT.[OptOutFlag]					= 	1
		INNER JOIN Dependents45 AS D
			ON	D.[MapperID]						=	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON 	DC.[DependentsID]					=	D.[DependentsID]
			AND	DC.[PersonsCoverageID]				=	PC.[PersonsCoverageID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[Status] = 'TERM'														-- Term
AND		DOS.[FamilyIndicator] = 'C'											
AND		DOS.[ActionFlag] = 'T'														-- Terminate


/**********************************************************************************************	
		Set MedicalCoverageLevel to FamilyIndicator
**********************************************************************************************/
UPDATE	DO
SET		[MedicalCoverageLevel] = [FamilyIndicator]
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/**********************************************************************************************	
		IF subscriber active then coverage change date of the active subscriber.
		If the subscriber termed then coverage end date of the termed subscriber.
		Either case, the EligibilityDate contains that information.
**********************************************************************************************/
UPDATE	DO2
SET		[EligibilityDate] = DO1.[EligibilityDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON 	DO2.[MapperID] 				= DO1.[MapperID]
			AND	DO2.[ErrorFlag] 			IS NULL
			AND	DO2.[MemberRelationship] 	!= 'M'
WHERE	DO1.[mapJobsID] 			= @intJobsID
AND		DO1.[ErrorFlag] 			IS NULL
AND		DO1.[MemberRelationship] 	= 'M'


-- Update MemberCOBIndicator
UPDATE	DO
SET		[MemberCOBIndicator] = 'Y'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
		INNER JOIN PersonCOBCoverage45 AS COB
			ON COB.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[MemberRelationship] = 'M'


/**********************************************************************************************	
		Err the records that do not have a valid member's relationship code
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
		DO.MemberRelationship IS NULL OR 
		DO.MemberRelationship NOT IN ('M', 'H', 'W', 'S', 'D')
		)


/**********************************************************************************************	
		Err the records that have the coverage end date before or equal the coverage begin date
		Thuy Bui		02/15/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 2/14/2005:  
									Did you remove the logic? According to Sharon, If we pull the term record from 
									the archive, we should set to Cov End Date to equal Cov Begin Date if the Cov End 
									Date is prior to Cov Begin Date. We should not error the record out if the Cov End 
									Date is equal to Cov Begin Date.
**********************************************************************************************/
/*
-- TNB 20050214 CODECHANGE
-- Remove per Nuchada
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
			DO.[CoverageBeginDate] IS NOT NULL AND
			DO.[CoverageEndDate] IS NOT NULL AND
			DATEDIFF(d, CAST(DO.[CoverageEndDate] as datetime), CAST(DO.[CoverageBeginDate] as datetime)) >= 0
		)
*/


/**********************************************************************************************	
		Err the records that is term due to coverage end date present but having another
		term record due to coverage level change
**********************************************************************************************/
UPDATE	DO1
SET		[ErrorFlag] = 4
FROM	DataOutBelcanC01AnthemSubscriber DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber DO2
			ON DO2.[MapperID] = DO1.[MapperID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[EligibilityType] = 'TM'
AND		(
		DO1.[ActionFlag] IS NULL OR
		DO1.[ActionFlag] != 'TC'
		)
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[EligibilityType] = 'TM'
AND		DO2.[ActionFlag] = 'TC'


/**********************************************************************************************	
		Err the records that have eligibility date older than 70 days
		**can you screen out the coverage end date that is older than 70 days
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 5
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[CoverageEndDate] AS datetime), 
					GetDate()
				) >= 70


/*
UPDATE	DO
SET		[ErrorFlag] = 7
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[EligibilityDate] AS datetime), 
					GetDate()
				) >= 70
*/


/**********************************************************************************************	
		Case #7
		Do not send Change record. Only send TC record.
**********************************************************************************************/
UPDATE	DOS
SET		[ErrorFlag] = 6
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[ActionFlag] = 'C'														-- Change


UPDATE	DOD
SET		[ErrorFlag] = 7
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 						= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 			= 	'M'							-- Employee
			AND	ISNULL(ADO.[CoverageEndDate], '') 	!= 	ISNULL(DOS.[CoverageEndDate], '')
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 				= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberRelationShip] 			!= 	'M'							-- Dependent
			AND	DOD.[ActionFlag] = 'C'												-- Change
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[ActionFlag] = 'C'														-- Change


/**********************************************************************************************	
		Case #4
		Do not send Change record. Only send TC record.
**********************************************************************************************/
/*
UPDATE	DOS
SET		[ErrorFlag] = 8
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'
AND		DOS.[ActionFlag] = 'C'														-- Change


UPDATE	DODA
SET		[ErrorFlag] = 9
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
			ON 	ADO.[MapperID] 				= 	DOS.[MapperID]
			AND	ADO.[MemberRelationShip] 	= 	'M'									-- Employee
			AND	ADO.[FamilyIndicator]		!=	DOS.[FamilyIndicator]
			AND	ADO.[FamilyIndicator] 		= 	'A'									-- Used to be 'A'
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DODA
			ON 	DODA.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DODA.[MemberRelationShip] 	!= 	'M'									-- Dependent
			AND	DODA.[MemberStatus] 		= 	'ACTI'								-- Active
			AND	DODA.[ActionFlag] 			= 	'C'									-- Change
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'												-- Employee
AND		DOS.[FamilyIndicator] = 'D'													-- Currently 'D'
AND		DOS.[eeCoverageLevelsID] = 15
AND		DOS.[Status] = 'ACTI'
*/


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'EligibilityDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'MemberEligibilityDate',	101


/**********************************************************************************************	
		Error the records that we have already sent as Termd 2 months ago
**********************************************************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 8
FROM	DataOutBelcanC01AnthemSubscriber DO
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriberHistory ADOH
			ON 	DO.[MapperID] 						= 	ADOH.[MapperID]
			AND ISNULL(DO.[EligibilityDate], '') 	= 	ISNULL(ADOH.[EligibilityDate], '')
			AND	ADOH.[Status] = 'TERM'
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[Status] = 'TERM'
AND		DATEDIFF(	
					d, 
					CAST(DO.[EligibilityDate] AS datetime), 
					GetDate()
				) >= 60


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	

--Change the Student Status
SET @dteCurrentDate = GetDate()

DECLARE StudentCursor CURSOR FOR

SELECT 	DO.[RecordID], 
		CAST(DO.[MemberDateOfBirth] AS datetime),
		D.[eeDependentStatusID]
FROM 	DataOutBelcanC01AnthemSubscriber AS DO
		INNER JOIN DependentsCampus AS D
			ON D.[MapperID] = DO.[DependentsMapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[MemberDateOfBirth] IS NOT NULL
	
OPEN StudentCursor

FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate, @inteeDependentStatusID

WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @intAge = 0
		
		EXEC sp_br_CalculateAge  @dteTempDate, @dteCurrentDate, @intAge OUTPUT
		
		BEGIN
			UPDATE 	DataOutBelcanC01AnthemSubscriber
			SET 	[MemberIsAStudent] = 
						CASE
							WHEN @intAge >= 19 THEN
								CASE 
									WHEN @inteeDependentStatusID IN (3, 4) THEN 'Y'
									ELSE 'N'
								END
							ELSE 'N'
						END
			WHERE 	[RecordID] = @intRecordID
		END

		FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate, @inteeDependentStatusID
	END

CLOSE StudentCursor
DEALLOCATE StudentCursor


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								1,
								1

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
		
	--Get the SP Name 
	SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with tracking the changes process'
			WHEN 3 THEN 'Error There was a Problem Insert the New Record into the History Table.'
			WHEN 4 THEN 'Error There was a Problem Delete the Old Record from the Table.'
			WHEN 5 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table.'
			WHEN 6 THEN 'Error There was a Problem Updating the CoverageEndDate.'
			WHEN 7 THEN 'Error There was a Problem Error The Records that did not get converted to the CoverageEndDate.'
			WHEN 8 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
			WHEN 9 THEN 'Error There was a Problem Set TerminationDate for termed records.'
			WHEN 10 THEN 'Error There was a Problem Set EligibilityDate for termed records.'
			WHEN 11 THEN 'Error There was a Problem Set ErrorFlag for Dependent TC records.'
			WHEN 12 THEN 'Error There was a Problem Set ErrorFlag for Non Spouse Dependent TC records.'
			WHEN 13 THEN 'Error There was a Problem Set ErrorFlag for Spouse Dependent TC records.'
			WHEN 14 THEN 'Error There was a Problem Set ErrorFlag for Duplicate Dependent TC records.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
