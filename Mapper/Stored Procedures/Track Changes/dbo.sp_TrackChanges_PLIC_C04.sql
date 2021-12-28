CREATE PROCEDURE stage.sp_TrackChanges_PLIC_C04
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the PLIC C04 GE Files

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		8/28/2002

History:	Chris Richards				11/25/2002
										Added Exclusion where only detect AcctChange when Current DO ActionFlag IS NULL
										Removed section to delete records in DO table while in production mode
			Thuy Bui					07/20/2004
										Sharon Sneed <ssneed>, 7/20/2004: 
										Yes, the effective date of the record can never be earlier than the ProductPlanStart date.
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int
DECLARE	@dteTempDate  		datetime

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT




/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 1

INSERT 	INTO DataOutPLICC04GECapital 
SELECT 	DISTINCT 
		DO.[mapEmployersID],
		DO.[mapJobsID],
		DO.[mapFileLoadLogID],
		--[RecordID],
		DO.[PersonsID],
		DO.[PersonsMapperID],
		D.MapperID 											AS [DependentsMapperID],
		D.MapperID											AS [MapperID],
		DO.[LocationName],
		DO.[eeClassID],
		DO.[PayrollCode],
		DO.[Account],
		D.LastName											AS [LastName],
		D.FirstName 										AS [FirstName],
		D.MiddleName										AS [MiddleInitial],
		Gender = CASE D.eeGenderID	WHEN 1 THEN 'M'
										ELSE 'F'
										END,			--	AS [Sex],
		D.DateOfBirth										AS [DOB],
		D.SSN												AS [SSN],
		DO.[EffectiveDate],
		NULL,
		DO.[RehireDate],
		DO.[CostCode],
		DO.[LocationCode],
		NULL												AS [LBChangeDate],
		NULL												AS [LBClass],
		ISNULL(DC.CoverageEndDate, DC.CoverageChangeDate) 	AS [DNChangeDate],
		DO.[DNClass],
		DO.[DNOC],
		NULL												AS [WIChangeDate],
		NULL												AS [WIClass],
		NULL												AS [DPChangeDate],
		NULL												AS [DPClass],
		DO.[ArrearsDate],
		DO.[ClassDate],
		DO.[LocationChangeDate],
		DO.[DeathDate],
		DO.[TerminationDate],
		DO.[LB13ChangeDate],
		DO.[LB13EndDate],
		DO.[LB13Option],
		DO.[LB23ChangeDate],
		DO.[LB23EndDate],
		DO.[LB23Option],
		DO.[Use13Or23],
		DC.CoverageChangeDate,--								AS [DN2ChangeDate],
		DC.CoverageEndDate, --									AS [DN2EndDate],
		DO.[DN2Option],
		DO.[WI5ChangeDate],
		DO.[WI5EndDate],
		DO.[WI5Option],
		DO.[DP14ChangeDate],
		DO.[DP14EndDate],
		DO.[DP14Option],
		DO.[RetirementDate],
		DO.[HireDate],
		DO.[ErrorFlag],
		'SurvS' 											AS [ActionFlag]
FROM	DataOutPLICC04GECapital AS DO
			INNER JOIN Persons40 AS P ON DO.PersonsMapperID = P.MapperID
			INNER JOIN PersonCoverage40 AS PC on P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
			INNER JOIN Dependents40 AS D ON D.PersonsID = P.PersonsID
			INNER JOIN DependentCoverage40 AS DC ON D.DependentsID = DC.DependentsID
										AND PC.PersonsCoverageID = DC.PersonsCoverageID
WHERE	DO.mapJobsID = @intJobsID
AND		D.eeDependentRelationID = 2
AND		PROD.EmployerKey = '2'
AND		OPT.OptOutFlag = 0
AND		PC.eeCoverageLevelsID IN (4,19,28)
AND		DC.CoverageEndDate IS NULL
AND		P.DeathDate IS NOT NULL
AND		(
			DO.ActionFlag IS NULL
		OR	DO.ActionFlag NOT IN ('T','TC')
		)
		
/*
UPDATE	DO
SET		[DNChangeDate]	= ISNULL(DC.CoverageEndDate, DC.CoverageChangeDate),
		[DN2ChangeDate] = DC.CoverageChangeDate
		[DN2EndDate] 	= DC.CoverageEndDate
FROM	DataOutPLICC04GECapital AS DO
			INNER JOIN Persons40 AS P ON DO.PersonsMapperID = P.MapperID
			INNER JOIN Dependents40 AS D ON D.PersonsID = P.PersonsID
			INNER JOIN PersonCoverage40 AS PC on P.PersonsID = PC.PersonsID
			INNER JOIN DependentCoverage40 AS DC ON D.DependentsID = DC.DependentsID
										AND DC.PersonsCoverageID = DC.PersonsCoverageID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
WHERE	DO.mapJobsID = @intJobsID
AND		D.eeDependentRelationID = 2
AND		PROD.EmployerKey = '2'
AND		OPT.OptOutFlag = 0
AND		PC.eeCoverageLevelsID IN (4,19,28)
AND		DC.CoverageEndDate IS NULL
AND		P.DeathDate IS NOT NULL
*/

--Error out the records of the dead people we are replacing with Surving Spouses
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC04GECapital AS DO
		INNER JOIN DataOutPLICC04GECapital AS DO1 ON DO.PersonsMapperID = DO1.PersonsMapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
AND		DO1.ActionFlag = 'SurvS'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

UPDATE	DO
SET		TermDate = ISNULL(P.DeathDate, P.TerminationDate)
FROM	DataOutPLICC04GECapital DO
		INNER JOIN Persons40 P ON DO.MapperID = P.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'


UPDATE	DO
SET		TermDate = P.ClassDate
FROM	DataOutPLICC04GECapital DO
		INNER JOIN Persons40 P ON DO.MapperID = P.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		DO.TermDate IS NULL
AND		P.eeClassID = 2


--Get the Current EffectiveDate
/*
UPDATE	DO
SET		EffectiveDate = CASE
							WHEN DO.ClassDate > DO.LocationChangeDate THEN DO.ClassDate
							ELSE DO.LocationChangeDate
							END
FROM	DataOutPLICC04GECapital DO
		INNER JOIN DataOutPLICC04GECapital DOT ON DO.MapperID = DOT.MapperID
WHERE	DO.ActionFlag = 'C'
AND		DOT.ActionFlag = 'TC'
AND		(
			CAST(DO.EffectiveDate as datetime) < DO.ClassDate
		OR	CAST(DO.EffectiveDate as datetime) < DO.LocationChangeDate
		)
*/

/**********************************************************
See if the Employee is a ReHire
**********************************************************/
UPDATE	DO
SET		EffectiveDate = ADOH.EffectiveDate,
		TermDate = ADOH.TermDate,
		RehireDate = DO.HireDate
FROM	DataOutPLICC04GECapital DO
		INNER JOIN ArchiveDataOutPLICC04GECapitalHistory ADOH ON DO.MapperID = ADOH.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADOH.ErrorFlag IS NULL
AND		DO.Account = ADOH.Account
AND		DO.HireDate != ADOH.HireDate



/******************************************************
Delete the Employee's that should not go on the file
******************************************************/
	--We already sent this person as a Term
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC04GECapital DO
		INNER JOIN ArchiveDataOutPLICC04GECapitalHistory ADOH ON DO.MapperID = ADOH.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.MapperID = ADOH.MapperID
AND		DO.Account = ADOH.Account
AND		DO.TermDate = ADOH.TermDate
AND		DO.TermDate IS NOT NULL


/******************************************************************
--	Update the Term Date for the Old Accounting Code
******************************************************************/
UPDATE	DO
SET		TermDate = NULL
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		TermDate = '00000000'
AND		ActionFlag = 'TC'

UPDATE	DOT
SET		TermDate = CASE
					WHEN CAST(DOT.EffectiveDate as datetime) = CAST(DO.EffectiveDate as datetime) THEN DO.EffectiveDate
					ELSE DATEADD(d,-1,CAST(DO.EffectiveDate as datetime))
					END
FROM	DataOutPLICC04GECapital DOT
		INNER JOIN DataOutPLICC04GECapital DO ON DOT.MapperID = DO.MapperID
											AND DOT.mapJobsID = DO.mapJobsID
WHERE	DOT.mapJobsID = @intJobsID
AND		DOT.ActionFlag = 'TC'
AND		DO.ActionFlag = 'C'
AND		CAST(DO.EffectiveDate as datetime) >= CAST(ISNULL(DOT.TermDate,DO.EffectiveDate) AS datetime)



/*************************************************************************
--Delete the dead Employees out of the DataOut Table that don't have Deps
*************************************************************************/
/*
DELETE	O
FROM	DataOutPLICC04GECapital AS O
			INNER JOIN Persons40 AS P ON P.MapperID = O.MapperID
WHERE	O.mapEmployersID = @intEmployersID
AND		O.mapJobsID = @intJobsID
AND		P.DeathDate IS NOT NULL
AND		P.PersonsID NOT IN 
			(
			SELECT	D.PersonsID
			FROM	Dependents40 D
					INNER JOIN Persons40 DP on D.PersonsID = DP.PersonsID
					INNER JOIN PersonCoverage40 DPC on DP.PersonsID = DPC.PersonsID
					INNER JOIN DependentCoverage40 DDC on DPC.PersonsCoverageID = DDC.PersonsCoverageID
													AND D.DependentsID = DDC.DependentsID
					INNER JOIN camProducts PROD ON DPC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON DPC.ProductsID = OPT.ProductsID
											AND DPC.OptionsID = OPT.OptionsID
			WHERE	D.PersonsID = P.PersonsID
			AND		D.eeDependentRelationID = 2
			AND		PROD.EmployerKey = '2'
			AND		OPT.OptOutFlag = 0
			AND		DDC.CoverageEndDate IS NULL
			AND		DP.DeathDate IS NOT NULL
			)
*/
/*	Just added - 4/10/2003 --
AND		P.PersonsID IN
			(
			SELECT	ADOH.PersonsID
			FROM	ArcvhieDataOutPLICC04GECapitalHistory
			WHERE	mapJobsID = @intJobsID
			)
*/
			





/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
/*	--Moved down below on 4/10/2003 --
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
							@intLogErrorsToArchive 	= 1
*/

	
/************************************************************************
Update the 'N''s for Items that have Waived Coverage
************************************************************************/
UPDATE	DO
SET		LBClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 13
AND		(	LB13Option = 1
		OR	LB13EndDate IS NOT NULL
		)

UPDATE	DO
SET		LBClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 23
AND		(
			LB23Option = 1
		OR	LB23EndDate IS NOT NULL
		)
			

UPDATE	DO
SET		DNClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		(
			DN2Option = 1
		OR	DN2EndDate IS NOT NULL
		)

UPDATE	DO
SET		WIClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		(
			WI5Option = 1
		OR	WI5EndDate IS NOT NULL
		)

UPDATE	DO
SET		DPClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		(
			DP14Option = 1
		OR	DP14EndDate IS NOT NULL
		)

UPDATE	DO
SET		TermDate = (
					SELECT 	MAX(PC.CoverageEndDate)
					FROM	PersonCoverage40 AS PC
							INNER JOIN camProducts PROD on PC.ProductsID = PROD.ProductsID
					WHERE	PROD.EmployerKey IN ('13','23','2','5','14')
					AND		PC.CoverageEndDate IS NOT NULL
					AND		PC.PersonsID = DO.PersonsID
					)
FROM	DataOutPLICC04GECapital DO
WHERE	DO.mapJobsID = @intJobsID
AND		LBClass = 'N'
AND		DNClass = 'N'
AND		WIClass = 'N'
AND		DPClass = 'N'
AND		(	TermDate IS NULL
		OR	CAST(TermDate as datetime) < (
					SELECT 	MAX(PC.CoverageEndDate)
					FROM	PersonCoverage40 AS PC
							INNER JOIN camProducts PROD on PC.ProductsID = PROD.ProductsID
					WHERE	PROD.EmployerKey IN ('13','23','2','5','14')
					AND		PC.CoverageEndDate IS NOT NULL
					AND		PC.PersonsID = DO.PersonsID
					)
		)


/******************************
Update Termd Recrds that don't have a date
******************************/
UPDATE	DO
SET		TermDate = (
					SELECT 	MAX(PC.CoverageEndDate)
					FROM	PersonCoverage40 AS PC
							INNER JOIN camProducts PROD on PC.ProductsID = PROD.ProductsID
					WHERE	PROD.EmployerKey IN ('13','23','2','5','14')
					AND		PC.CoverageEndDate IS NOT NULL
					AND		PC.PersonsID = DO.PersonsID
					)
FROM	DataOutPLICC04GECapital DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		TermDate IS NULL


/******************************
Update Termd Recrds that Still don't have a date with 1-CBD
******************************/
UPDATE	DO
SET		TermDate = (
					SELECT 	DATEADD(d,-1,MAX(PC.CoverageBeginDate))
					FROM	PersonCoverage40 AS PC
							INNER JOIN camProducts PROD on PC.ProductsID = PROD.ProductsID
					WHERE	PROD.EmployerKey IN ('13','23','2','5','14')
					AND		PC.PersonsID = DO.PersonsID
					)
FROM	DataOutPLICC04GECapital DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		TermDate IS NULL


--Update the TermDate to 1/1/2002 for all people < 1/1/2002
SELECT 	@dteTempDate = ProductPlanStartDate 
FROM 	camProducts 
WHERE 	EmployerKey = '2'


UPDATE 	GE
SET		[TermDate] = @dteTempDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapJobsID = @intJobSID
AND		TermDate IS NOT NULL
AND		CAST([TermDate] AS datetime) < @dteTempDate


/**********************************************************************************************	
		Sharon Sneed <ssneed>, 7/20/2004: 
		Yes, the effective date of the record can never be earlier than the ProductPlanStart date.
**********************************************************************************************/
UPDATE 	GE
SET		[EffectiveDate] = @dteTempDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	[mapJobsID] = @intJobsID
AND		[EffectiveDate] IS NOT NULL
AND		CAST([EffectiveDate] AS datetime) < @dteTempDate


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
							@intLogErrorsToArchive 	= 1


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
