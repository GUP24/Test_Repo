   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_PLIC_C01_UHC]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_PLIC_C01_UHC]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_PLIC_C01_UHC(	@intEmployersID as int, 
													@intJobsID 		as int,
													@intTestMode	as int)


AS


/******************************************************************
Purpose :   	This Proc will Ident People that Have Termd Coverage

Inputs  :   	EmployersID
				JobID
				TestMode
				
Returns :   	None

Authors	:		Christopher Richards		4/30/2002

History:		Thuy Bui					02/02/2004	Modified
														Added "AND		CoverageStopDate1 IS NOT NULL"
				R.Collins					08/24/2005	Modified
														Replaced Trunc. with Delete From per TD #4018										

Notes:		
				
*******************************************************************/

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intTestMode	int
	
	SET 	@intEmployersID = 49
	SET 	@intJobsID 		= 105
	SET		@intTestMode 	= 1
*/


--See if there are people that have already been termd and sent to the carrier
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC01UHCDetail  DO
		INNER JOIN ArchiveDataOutPLICC01UHCDetailHistory ADOH ON DO.mapEmployersID = ADOH.mapEmployersID
													AND DO.mapJobsID = ADOH.mapJobsID
													AND	DO.RecordType = ADOH.RecordType
													AND	DO.MapperID = ADOH.MapperID
													AND	DO.CoverageStopDate1 = ADOH.CoverageStopDate1
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		DO.CoverageStopDate1 IS NOT NULL

--Error the People out who have already already been sent as Termd
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC01UHCDetail  DO
		INNER JOIN ArchiveDataOutPLICC01UHCDetail ADO ON DO.mapEmployersID = ADO.mapEmployersID
													AND DO.mapJobsID = ADO.mapJobsID
													AND	DO.RecordType = ADO.RecordType
													AND	DO.MapperID = ADO.MapperID
													AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		DO.CoverageStopDate1 IS NOT NULL

--Insert the Employees
INSERT INTO DataOutPLICC01UHCDetail  (
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			--[RecordID],
			[PersonsID],
			[PersonsMapperID],
			[DependentsMapperID],
			[MapperID],
			[RecordType],
			[CustomerNumber],
			[EmployeeID],
			[RelationshipCode],
			[MemberSSN],
			[MemberLastName],
			[MemberFirstName],
			[MemberMiddleInitial],
			[MemberBirthDate],
			[FillerA10],
			[MemberSex],
			[MemberMaritalStatus],
			[FormerEEID],
			[PersonnelID],
			[EmployementDate],
			[RetirementDate],
			[DeathDate],
			[BankAccount],
			[RouteNumberSwiftID],
			[AccountType],
			[CountryCode],
			[BankName],
			[BankStreetAddress1],
			[BankStreetAddress2],
			[BankCity],
			[SupplierCode],
			[ChangeCode],
			[LastName],
			[PaySwitch],
			[EFTType],
			[FillerB31],
			[MedicareType],
			[FillerC33],
			[FillerD34],
			[FillerE35],
			[MedicareAStartDate],
			[MedicareAStopDate],
			[MedicareBStartDate],
			[MedicareBStopDate],
			[XREFPayeeInd],
			[XREFPayeeLastName],
			[XREFPayeeFirstName],
			[XREFPayeeSSN],
			[FillerF44],
			[ForiegnAddressInd],
			[StreetAddress1],
			[StreetAddress2],
			[FillerG48],
			[City],
			[State],
			[FillerH51],
			[ZipCode],
			[ZipCodeExtension],
			[HomePhone],
			[AlternatePhone],
			[AlternatePhoneIndicator],
			[CoverageType1],
			[CoverageStartDate1],
			[CoverageStopDate1],
			[CoveragePaidThruDate1],
			[PolicyNumber1],
			[PlanVariation1],
			[ReportingCode1],
			[FillerI64],
			[PlanCode1],
			[StatusCode1],
			[MembersCoveredCode1],
			[FillerJ68],
			[COBRAIndicatorCancelReason1],
			[FillerK70],
			[FillerL71],
			[CoverageType2],
			[CoverageStartDate2],
			[CoverageStopDate2],
			[CoveragePaidThruDate2],
			[PolicyNumber2],
			[PlanVariation2],
			[ReportingCode2],
			[FillerM79],
			[PlanCode2],
			[StatusCode2],
			[MembersCovered2],
			[FillerN83],
			[COBRAIndicatorCancelReason2],
			[FillerO85],
			[CoverageType3],
			[CoverageStartDate3],
			[CoverageStopDate3],
			[CoveragePaidThruDate3],
			[PolicyNumber3],
			[PlanVariation3],
			[ReportingCode3],
			[FillerP93],
			[PlanCode3],
			[StatusCode3],
			[MembersCoveredCode3],
			[FillerQ97],
			[COBRAIndicatorCancelReason3],
			[FillerR99],
			[PrimaryPhysicianMPIN],
			[PrimaryPhysicianStartDate],
			[PrimaryPhysicianStopDate],
			[PrimaryPhysicianIPA],
			[PrimaryPhysicianCurrentPatientInd],
			[EmployersLocationID],
			[ProductsID],
			[OptionsID],
			[CoverageStartDate],
			[OrgField3],
			[eeCoverageLevelsID],
			[Age],
			[eeDependentStatusID],
			[eeDependentRelationID],
			[eePersonStatusID],
			[OrgField4],
			[OrgField5],
			[OrgDate2],
			[OrgDate3],
			[DatePolicyNumber],
			[DatePlanVariation],
			[DateReportingCode],
			[DateStatusCode],
			[DateMembersCoveredCode],
			[DateZipcode],
			[ResolvedOptionsID],
			[ResolvedCoverageStartDate],
			[ResolvedCoverageEndDate],
			[PayCycleID],
			[MemberDOB],
			[DependentOrder],
			[OrgField1],
			[ErrorFlag],
			[ActionFlag])
		(SELECT
			ADO.[mapEmployersID],
			ADO.[mapJobsID],
			ADO.[mapFileLoadLogID],
			--[RecordID],
			ADO.[PersonsID],
			ADO.[PersonsMapperID],
			ADO.[DependentsMapperID],
			ADO.[MapperID],
			ADO.[RecordType],
			ADO.[CustomerNumber],
			ADO.[EmployeeID],
			ADO.[RelationshipCode],
			ADO.[MemberSSN],
			ADO.[MemberLastName],
			ADO.[MemberFirstName],
			ADO.[MemberMiddleInitial],
			ADO.[MemberBirthDate],
			ADO.[FillerA10],
			ADO.[MemberSex],
			ADO.[MemberMaritalStatus],
			ADO.[FormerEEID],
			ADO.[PersonnelID],
			ADO.[EmployementDate],
			ADO.[RetirementDate],
			ADO.[DeathDate],
			ADO.[BankAccount],
			ADO.[RouteNumberSwiftID],
			ADO.[AccountType],
			ADO.[CountryCode],
			ADO.[BankName],
			ADO.[BankStreetAddress1],
			ADO.[BankStreetAddress2],
			ADO.[BankCity],
			ADO.[SupplierCode],
			ADO.[ChangeCode],
			ADO.[LastName],
			ADO.[PaySwitch],
			ADO.[EFTType],
			ADO.[FillerB31],
			ADO.[MedicareType],
			ADO.[FillerC33],
			ADO.[FillerD34],
			ADO.[FillerE35],
			ADO.[MedicareAStartDate],
			ADO.[MedicareAStopDate],
			ADO.[MedicareBStartDate],
			ADO.[MedicareBStopDate],
			ADO.[XREFPayeeInd],
			ADO.[XREFPayeeLastName],
			ADO.[XREFPayeeFirstName],
			ADO.[XREFPayeeSSN],
			ADO.[FillerF44],
			ADO.[ForiegnAddressInd],
			ADO.[StreetAddress1],
			ADO.[StreetAddress2],
			ADO.[FillerG48],
			ADO.[City],
			ADO.[State],
			ADO.[FillerH51],
			ADO.[ZipCode],
			ADO.[ZipCodeExtension],
			ADO.[HomePhone],
			ADO.[AlternatePhone],
			ADO.[AlternatePhoneIndicator],
			ADO.[CoverageType1],
			ADO.[CoverageStartDate1],
			ADO.[CoverageStopDate1],
			ADO.[CoveragePaidThruDate1],
			ADO.[PolicyNumber1],
			ADO.[PlanVariation1],
			ADO.[ReportingCode1],
			ADO.[FillerI64],
			ADO.[PlanCode1],
			ADO.[StatusCode1],
			ADO.[MembersCoveredCode1],
			ADO.[FillerJ68],
			ADO.[COBRAIndicatorCancelReason1],
			ADO.[FillerK70],
			ADO.[FillerL71],
			ADO.[CoverageType2],
			ADO.[CoverageStartDate2],
			ADO.[CoverageStopDate2],
			ADO.[CoveragePaidThruDate2],
			ADO.[PolicyNumber2],
			ADO.[PlanVariation2],
			ADO.[ReportingCode2],
			ADO.[FillerM79],
			ADO.[PlanCode2],
			ADO.[StatusCode2],
			ADO.[MembersCovered2],
			ADO.[FillerN83],
			ADO.[COBRAIndicatorCancelReason2],
			ADO.[FillerO85],
			ADO.[CoverageType3],
			ADO.[CoverageStartDate3],
			ADO.[CoverageStopDate3],
			ADO.[CoveragePaidThruDate3],
			ADO.[PolicyNumber3],
			ADO.[PlanVariation3],
			ADO.[ReportingCode3],
			ADO.[FillerP93],
			ADO.[PlanCode3],
			ADO.[StatusCode3],
			ADO.[MembersCoveredCode3],
			ADO.[FillerQ97],
			ADO.[COBRAIndicatorCancelReason3],
			ADO.[FillerR99],
			ADO.[PrimaryPhysicianMPIN],
			ADO.[PrimaryPhysicianStartDate],
			ADO.[PrimaryPhysicianStopDate],
			ADO.[PrimaryPhysicianIPA],
			ADO.[PrimaryPhysicianCurrentPatientInd],
			ADO.[EmployersLocationID],
			ADO.[ProductsID],
			ADO.[OptionsID],
			ADO.[CoverageStartDate],
			ADO.[OrgField3],
			ADO.[eeCoverageLevelsID],
			ADO.[Age],
			ADO.[eeDependentStatusID],
			ADO.[eeDependentRelationID],
			ADO.[eePersonStatusID],
			ADO.[OrgField4],
			ADO.[OrgField5],
			ADO.[OrgDate2],
			ADO.[OrgDate3],
			ADO.[DatePolicyNumber],
			ADO.[DatePlanVariation],
			ADO.[DateReportingCode],
			ADO.[DateStatusCode],
			ADO.[DateMembersCoveredCode],
			ADO.[DateZipcode],
			ADO.[ResolvedOptionsID],
			ADO.[ResolvedCoverageStartDate],
			ADO.[ResolvedCoverageEndDate],
			ADO.[PayCycleID],
			ADO.[MemberDOB],
			ADO.[DependentOrder],
			ADO.[OrgField1],
			ADO.[ErrorFlag],
			'TERMD' --[ActionFlag]
		FROM	ArchiveDataOutPLICC01UHCDetail ADO
				LEFT JOIN DataOutPLICC01UHCDetail DO ON ADO.mapEmployersID = DO.mapEmployersID
													AND ADO.mapJobsID = DO.mapJobsID
													AND	ADO.RecordType = DO.RecordType
													AND	ADO.MapperID = DO.MapperID
		WHERE	ADO.mapEmployersID = @intEmployersID
		AND		ADO.mapJobsID = @intJobsID
		AND		DO.RecordType IS NULL
		AND		ADO.ActionFlag IS NULL
		)
		

/**************************************************************
-- Log the Archive Table as the Record That was Term'd
**************************************************************/
IF 	@intTestMode = 0
	BEGIN
	
	UPDATE	ADO
	SET		ActionFlag = 'TERMD'
	FROM	ArchiveDataOutPLICC01UHCDetail ADO
			INNER JOIN DataOutPLICC01UHCDetail DO ON ADO.mapEmployersID = DO.mapEmployersID
												AND ADO.mapJobsID = DO.mapJobsID
												AND	ADO.RecordType = DO.RecordType
												AND	ADO.MapperID = DO.MapperID
	WHERE	ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND		DO.ActionFlag = 'TERMD'
	
	END


-- Update the Stop date to 1 Minus the current date
UPDATE	DO
SET		CoverageStopDate1 = ISNULL(PC.CoverageEndDate,DATEADD(d,-1,PC.CoverageChangeDate))
FROM	DataOutPLICC01UHCDetail DO
		INNER JOIN Persons40 P ON DO.PersonsMapperID = P.MapperID
		INNER JOIN PersonCoverage40 PC ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PROD.ProductsID = PC.ProductsID
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		PROD.EmployerKey = '1'

UPDATE	DO
SET		CoverageStopDate1 = ISNULL(PC.CoverageEndDate,DATEADD(d,-1,DC.CoverageChangeDate))
FROM	DataOutPLICC01UHCDetail DO
		INNER JOIN Dependents40 D ON DO.DependentsMapperID = D.MapperID
		INNER JOIN PersonCoverage40 PC ON D.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PROD.ProductsID = PC.ProductsID
		INNER JOIN DependentCoverage DC ON PC.PersonsCoverageID = DC.PersonsCoverageID
										AND D.DependentsID = DC.DependentsID
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		PROD.EmployerKey = '1'

--Update the Straggling Records that have converted CoverageStopDate's back to a real date for comparisons and consistency
UPDATE	DO
SET		CoverageStopDate1 = SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4)
FROM	DataOutPLICC01UHCDetail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		ISDATE(CoverageStopDate1) = 0
AND		CoverageStopDate1 IS NOT NULL

--Update the Records that we have updated here if the date is 1 off
UPDATE	DO
SET		CoverageStopDate1 = SUBSTRING(CoverageStartDate1,1,2) + '/' + SUBSTRING(CoverageStartDate1,3,2) + '/' + SUBSTRING(CoverageStartDate1,5,4)
FROM	DataOutPLICC01UHCDetail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
-- TNB 20040202 CODECHANGE
-- Added "AND		CoverageStopDate1 IS NOT NULL"
AND		CoverageStopDate1 IS NOT NULL
AND		(
			ISDATE(DO.CoverageStopDate1) = 0
		AND	DATEDIFF(d,CAST(SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4) as datetime), CAST(SUBSTRING(CoverageStartDate1,1,2) + '/' + SUBSTRING(CoverageStartDate1,3,2) + '/' + SUBSTRING(CoverageStartDate1,5,4) as datetime)) = 1
		)

--CCR - Update the Records that we have updated here if the date is 1 off
UPDATE	DO
SET		CoverageStopDate1 = SUBSTRING(CoverageStartDate1,1,2) + '/' + SUBSTRING(CoverageStartDate1,3,2) + '/' + SUBSTRING(CoverageStartDate1,5,4)
FROM	DataOutPLICC01UHCDetail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		(	
			ISDATE(DO.CoverageStopDate1) = 1
		AND	DATEDIFF(d,CAST(CoverageStopDate1 as datetime), CAST(SUBSTRING(CoverageStartDate1,1,2) + '/' + SUBSTRING(CoverageStartDate1,3,2) + '/' + SUBSTRING(CoverageStartDate1,5,4) as datetime)) = 1
		)

--Update the date to the correct format
UPDATE	DO
SET		CoverageStopDate1 = 
			SUBSTRING(CONVERT(varchar, CAST(CoverageStopDate1 as datetime),101), 1, 2) + 
			SUBSTRING(CONVERT(varchar, CAST(CoverageStopDate1 as datetime),101), 4, 2) + 
			SUBSTRING(CONVERT(varchar, CAST(CoverageStopDate1 as datetime),101), 7, 4)
FROM	DataOutPLICC01UHCDetail DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		ISDATE(CoverageStopDate1) = 1


/**************************************************************
-- Log the information into the Archive Table
**************************************************************/
IF 	@intTestMode = 0
	BEGIN
	
	INSERT INTO ArchiveDataOutPLICC01UHCDetailHistory
	SELECT	*
	FROM	ArchiveDataOutPLICC01UHCDetail
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'TERMD'
	

	INSERT INTO ArchiveDataOutPLICC01UHCDetailHistory
	SELECT	ADO.*
	FROM	DataOutPLICC01UHCDetail  DO
			INNER JOIN ArchiveDataOutPLICC01UHCDetail ADO ON DO.mapJobsID = ADO.mapJobsID
														AND	DO.RecordType = ADO.RecordType
														AND	DO.MapperID = ADO.MapperID
														AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
	WHERE	ADO.mapJobsID = @intJobsID
	AND		DO.ErrorFlag IS NOT NULL
	AND		DO.CoverageStopDate1 IS NOT NULL	

	
	/*
	DELETE
	FROM	ArchiveDataOutPLICC01UHCDetail
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		(ActionFlag IS NULL OR ActionFlag != 'TERMD')
	*/
	
	DELETE FROM	ArchiveDataOutPLICC01UHCDetail
	
	
	INSERT INTO ArchiveDataOutPLICC01UHCDetail
	SELECT	*
	FROM	DataOutPLICC01UHCDetail
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		(ActionFlag IS NULL OR ActionFlag != 'TERMD')
	AND		ErrorFlag IS NULL
	
	END

GO

