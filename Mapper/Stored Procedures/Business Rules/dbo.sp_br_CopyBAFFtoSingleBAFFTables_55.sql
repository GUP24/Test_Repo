   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_CopyBAFFtoSingleBAFFTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_CopyBAFFtoSingleBAFFTables]
GO



CREATE PROCEDURE dbo.sp_br_CopyBAFFtoSingleBAFFTables
								(
								@intJobsID 				as int,
								@intUpdateCore834Values	as int,
								@intFileLoadLogID 		as int = -1
								)


AS


/******************************************************************
Purpose :	This Proc will copy data from DataOutBAFF to DataOutSingleBAFF

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		11/11/2003

History:	Richard W Collins	Modified 	7/12/2004
			Removed Update to dependent records Home Phone #
			when SameAddressAsEmployee is = 1.  This is to allow
			PER records to be displayed for subscriber and dependent
			when home phone #s are different.  Required per Sharon Sneed 
			TD #976
			
			Richard W Collins	Modified	6/7/2005
			Changed code to explicitly state columns to be inserted during 
			the transfer of data from the DataOutBAFF tables to the DataOutSingleBAFF tables.
			
			Richard W Collins	Modified	6/22/2005
			Replaced TRUNCATE with DELETE FROM per TD #4018
			
			Richard W Collins	Modified	08/01/2005
			Commented 6.6 fields out until 6.6 goes live.
			
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @intConsolidate		int
DECLARE @dteConsolidateDate	datetime
DECLARE	@intEmployersID		int

SELECT	@intEmployersID = mapEmployersID from mapJobs
where mapJobsID = @intJobsID

/********************************
Truncate the Table with old data
*********************************/
DELETE FROM DataOutSingleBAFFBeneficiaryCoveragePercents
DELETE FROM DataOutSingleBAFFCOBCoverage
DELETE FROM DataOutSingleBAFFCOBCoverageAssignment
DELETE FROM DataOutSingleBAFFDependentAdditionalInfo
DELETE FROM DataOutSingleBAFFDependentCoverage
DELETE FROM DataOutSingleBAFFDependents
DELETE FROM DataOutSingleBAFFDependentTerminationCoverage
DELETE FROM DataOutSingleBAFFEmployeeAdditionalInformation
DELETE FROM DataOutSingleBAFFEmployeeCoverage
DELETE FROM DataOutSingleBAFFEmployeePendingCoverage
DELETE FROM DataOutSingleBAFFEmployees
DELETE FROM DataOutSingleBAFFEmployeeTerminationCoverage
DELETE FROM DataOutSingleBAFFHeader
DELETE FROM DataOutSingleBAFFNextYearSalaries
DELETE FROM DataOutSingleBAFFOrgField
DELETE FROM DataOutSingleBAFFSalaryIllustration
DELETE FROM DataOutSingleBAFFTrailer

/***************************************************
Insert the new data in the DataOutSingleBAFF Table
****************************************************/



/***************************************************
	DataOutSingleBAFFBeneficiaryCoveragePercents
****************************************************/

DELETE
FROM	DataOutSingleBAFFBeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFBeneficiaryCoveragePercents(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[DependentsID],
	[ProductsID],
	[OptionsID],
	[PrimaryFlag],
	[Percentage],
	[DataChangeDate],
	[AssignmentDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
 ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[DependentsID],                                                 -- [DependentsID]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[PrimaryFlag],                                                  -- [PrimaryFlag]
	P.[Percentage],                                                   -- [Percentage]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFBeneficiaryCoveragePercents P
	)
	
/***************************************************
	DataOutSingleBAFFCOBCoverage
****************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFCOBCoverage
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFCOBCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[PHLastName],
	[PHFirstName],
	[PHMiddleName],
	[PHSSN],
	[OICompanyName],
	[OIInsuranceTypeID],
	[OIPlanName],
	[OIPolicyNumber],
	[OIRefQualifierID],
	[OICoverageLevel],
	[OIEffectiveDate],
	[OITerminationDate],
	[OtherEmpProdInsurance],
	[ResponsiblePayerSequenceID],
	[EmployerKey],
	[DataChangeDate],
	[EmployeeGUID],
	[COB_ID],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[PHLastName],                                                   -- [PHLastName]
	P.[PHFirstName],                                                  -- [PHFirstName]
	P.[PHMiddleName],                                                 -- [PHMiddleName]
	P.[PHSSN],                                                        -- [PHSSN]
	P.[OICompanyName],                                                -- [OICompanyName]
	P.[OIInsuranceTypeID],                                            -- [OIInsuranceTypeID]
	P.[OIPlanName],                                                   -- [OIPlanName]
	P.[OIPolicyNumber],                                               -- [OIPolicyNumber]
	P.[OIRefQualifierID],                                             -- [OIRefQualifierID]
	P.[OICoverageLevel],                                              -- [OICoverageLevel]
	P.[OIEffectiveDate],                                              -- [OIEffectiveDate]
	P.[OITerminationDate],                                            -- [OITerminationDate]
	P.[OtherEmpProdInsurance],                                        -- [OtherEmpProdInsurance]
	P.[ResponsiblePayerSequenceID],                                   -- [ResponsiblePayerSequenceID]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[COB_ID],                                                       -- [COB_ID]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOutBAFFCOBCoverage P 
	)

	
/************************************************************
	DataOutSingleBAFFCOBCoverageAssignment 
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFCOBCoverageAssignment
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFCOBCoverageAssignment(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[DependentID],
	[COB_ID],
	[CoverageBeginDate],
	[CoverageEndDate],
	[EmployerKey],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[DependentID],                                                  -- [DependentID]
	P.[COB_ID],                                                       -- [COB_ID]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[EmployerKey],                                                  -- [EmployerKey]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutSingleBAFFCOBCoverageAssignment P 
	)

/************************************************************
	DataOutSingleBAFFDependentAdditionalInfo 
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependentAdditionalInfo
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFDependentAdditionalInfo(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[DependentsID],
	[BirthState],
	[GrossAnnualPay],
	[HoursWorkedPerWeek],
	[JobTitle],
	[HireDate],
	[EmpName],
	[EmpAddress],
	[EmpAddress2],
	[EmpCity],
	[EmpState],
	[EmpZip],
	[EmpZipCodeExtension],
	[CurrentlyWorking],
	[OccupationCode],
	[EmployerKey],
	[DataChangeDate],
	[EmployeeGUID],
	[DependentGUID],
	[EmpPhone],
	[EmpFTIN],
	[HealthRelatedCode],
	[Height],
	[Weight],
	[SameMailingAddressFlag],
	[MailAddress],
	[MailAddress1],
	[MailCity],
	[MailState],
	[MailZip],
	[MailZipExt],
	[MailCounty],
	[MailCountry],
	[SchoolName],
	[SchoolAddress],
	[SchoolAddress1],
	[SchoolCity],
	[SchoolState],
	[SchoolZip],
	[SchoolZipExt],
	[SchoolPhone],
	[CustodialFlag],
	[ResponsiblePersonCode],
	[CustodialFirstName],
	[CustodialLastName],
	[CustodialAddress],
	[CustodialAddress1],
	[CustodialCity],
	[CustodialState],
	[CustodialZip],
	[CustodialZipExt],
	[CustodialPhone],
	[NamePrefix],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[DependentsID],                                                 -- [DependentsID]
	P.[BirthState],                                                   -- [BirthState]
	P.[GrossAnnualPay],                                               -- [GrossAnnualPay]
	P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
	P.[JobTitle],                                                     -- [JobTitle]
	P.[HireDate],                                                     -- [HireDate]
	P.[EmpName],                                                      -- [EmpName]
	P.[EmpAddress],                                                   -- [EmpAddress]
	P.[EmpAddress2],                                                  -- [EmpAddress2]
	P.[EmpCity],                                                      -- [EmpCity]
	P.[EmpState],                                                     -- [EmpState]
	P.[EmpZip],                                                       -- [EmpZip]
	P.[EmpZipCodeExtension],                                          -- [EmpZipCodeExtension]
	P.[CurrentlyWorking],                                             -- [CurrentlyWorking]
	P.[OccupationCode],                                               -- [OccupationCode]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[DependentGUID],                                                -- [DependentGUID]
	P.[EmpPhone],                                                     -- [EmpPhone]
	P.[EmpFTIN],                                                      -- [EmpFTIN]
	P.[HealthRelatedCode],                                            -- [HealthRelatedCode]
	P.[Height],                                                       -- [Height]
	P.[Weight],                                                       -- [Weight]
	P.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
	P.[MailAddress],                                                  -- [MailAddress]
	P.[MailAddress1],                                                 -- [MailAddress1]
	P.[MailCity],                                                     -- [MailCity]
	P.[MailState],                                                    -- [MailState]
	P.[MailZip],                                                      -- [MailZip]
	P.[MailZipExt],                                                   -- [MailZipExt]
	P.[MailCounty],                                                   -- [MailCounty]
	P.[MailCountry],                                                  -- [MailCountry]
	P.[SchoolName],                                                   -- [SchoolName]
	P.[SchoolAddress],                                                -- [SchoolAddress]
	P.[SchoolAddress1],                                               -- [SchoolAddress1]
	P.[SchoolCity],                                                   -- [SchoolCity]
	P.[SchoolState],                                                  -- [SchoolState]
	P.[SchoolZip],                                                    -- [SchoolZip]
	P.[SchoolZipExt],                                                 -- [SchoolZipExt]
	P.[SchoolPhone],                                                  -- [SchoolPhone]
	P.[CustodialFlag],                                                -- [CustodialFlag]
	P.[ResponsiblePersonCode],                                        -- [ResponsiblePersonCode]
	P.[CustodialFirstName],                                           -- [CustodialFirstName]
	P.[CustodialLastName],                                            -- [CustodialLastName]
	P.[CustodialAddress],                                             -- [CustodialAddress]
	P.[CustodialAddress1],                                            -- [CustodialAddress1]
	P.[CustodialCity],                                                -- [CustodialCity]
	P.[CustodialState],                                               -- [CustodialState]
	P.[CustodialZip],                                                 -- [CustodialZip]
	P.[CustodialZipExt],                                              -- [CustodialZipExt]
	P.[CustodialPhone],                                               -- [CustodialPhone]
	P.[NamePrefix],                                                   -- [NamePrefix]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFDependentAdditionalInfo P 
	)
	
/************************************************************
	DataOutSingleBAFFDependentCoverage
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependentCoverage
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFDependentCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[ProductsID],
	[OptionsID],
	[DependentsID],
	[HasCOB],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[PCPName1],
	[PCPName2],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[EventDate],
	[CoverageCOBRAFlag],
	[OverageFlag],
	[DataChangeDate],
	[PseudoSSN],
	[ProductStartDate],
	[EmployeeGUID],
	[DependentGUID],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[PriorMonthCoverage],
	[TerminationAssignmentDate],
	--[eeCoverageLevelsID],
	--[CarrierStartDate],
	--[CarrierTerminationDate],
	--[ProdOptCovTerminationDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[DependentsID],                                                 -- [DependentsID]
	P.[HasCOB],                                                       -- [HasCOB]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[COBRABeginDate],                                               -- [COBRABeginDate]
	P.[COBRAEndDate],                                                 -- [COBRAEndDate]
	P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
	P.[PCPName1],                                                     -- [PCPName1]
	P.[PCPName2],                                                     -- [PCPName2]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[ElectionTypeName],                                             -- [ElectionTypeName]
	P.[EventName],                                                    -- [EventName]
	P.[EventDate],                                                    -- [EventDate]
	P.[CoverageCOBRAFlag],                                            -- [CoverageCOBRAFlag]
	P.[OverageFlag],                                                  -- [OverageFlag]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[PseudoSSN],                                                    -- [PseudoSSN]
	P.[ProductStartDate],                                             -- [ProductStartDate]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[DependentGUID],                                                -- [DependentGUID]
	P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
--	P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
--	P.[CarrierStartDate],                                             -- [CarrierStartDate]
--	P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
--	P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFDependentCoverage P 
	)

/************************************************************
	DataOutSingleBAFFDependents
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependents
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFDependents(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[EmployeeSSN],
	[DependentsID],
	[DependentOrder],
	[IsBeneficiary],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[DependentSSN],
	[DateOfBirth],
	[MaritalStatusID],
	[JobTitle],
	[Email],
	[SameAddressAsEmployee],
	[Address],
	[Address2],
	[City],
	[State],
	[ZipCode],
	[ZipCodeExtension],
	[HomePhone],
	[WorkPhone],
	[DependentRelationID],
	[DependentStatusID],
	[EmployerKey],
	[COBRAFlag],
	[County],
	[Country],
	[MedicareABeginDate],
	[MedicareAEndDate],
	[MedicareBBeginDate],
	[MedicareBEndDate],
	[MedicareNumber],
	[MedicareReason],
	[SchoolName],
	[DataChangeDate],
	[NameSuffix],
	[SalutationID],
	[EmployeeGUID],
	[DependentGUID],
	[DeathDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[EmployeeSSN],                                                  -- [EmployeeSSN]
	P.[DependentsID],                                                 -- [DependentsID]
	P.[DependentOrder],                                               -- [DependentOrder]
	P.[IsBeneficiary],                                                -- [IsBeneficiary]
	P.[FirstName],                                                    -- [FirstName]
	P.[MiddleName],                                                   -- [MiddleName]
	P.[LastName],                                                     -- [LastName]
	P.[Gender],                                                       -- [Gender]
	P.[DependentSSN],                                                 -- [DependentSSN]
	P.[DateOfBirth],                                                  -- [DateOfBirth]
	P.[MaritalStatusID],                                              -- [MaritalStatusID]
	P.[JobTitle],                                                     -- [JobTitle]
	P.[Email],                                                        -- [Email]
	P.[SameAddressAsEmployee],                                        -- [SameAddressAsEmployee]
	P.[Address],                                                      -- [Address]
	P.[Address2],                                                     -- [Address2]
	P.[City],                                                         -- [City]
	P.[State],                                                        -- [State]
	P.[ZipCode],                                                      -- [ZipCode]
	P.[ZipCodeExtension],                                             -- [ZipCodeExtension]
	P.[HomePhone],                                                    -- [HomePhone]
	P.[WorkPhone],                                                    -- [WorkPhone]
	P.[DependentRelationID],                                          -- [DependentRelationID]
	P.[DependentStatusID],                                            -- [DependentStatusID]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[COBRAFlag],                                                    -- [COBRAFlag]
	P.[County],                                                       -- [County]
	P.[Country],                                                      -- [Country]
	P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
	P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
	P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
	P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
	P.[MedicareNumber],                                               -- [MedicareNumber]
	P.[MedicareReason],                                               -- [MedicareReason]
	P.[SchoolName],                                                   -- [SchoolName]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[NameSuffix],                                                   -- [NameSuffix]
	P.[SalutationID],                                                 -- [SalutationID]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[DependentGUID],                                                -- [DependentGUID]
	P.[DeathDate],                                                    -- [DeathDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOutBAFFDependents P 
	)

		
/************************************************************
	DataOutSingleBAFFDependentTerminationCoverage
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependentTerminationCoverage
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFDependentTerminationCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[ProductsID],
	[OptionsID],
	[DependentsID],
	[HasCOB],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[PCPName1],
	[PCPName2],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[EventDate],
	[CoverageCOBRAFlag],
	[OverageFlag],
	[DataChangeDate],
	[PseudoSSN],
	[ProductStartDate],
	[EmployeeGUID],
	[DependentGUID],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[PriorMonthCoverage],
	[TerminationAssignmentDate],
--	[eeCoverageLevelsID],
--	[CarrierStartDate],
--	[CarrierTerminationDate],
--	[ProdOptCovTerminationDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[DependentsID],                                                 -- [DependentsID]
	P.[HasCOB],                                                       -- [HasCOB]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[COBRABeginDate],                                               -- [COBRABeginDate]
	P.[COBRAEndDate],                                                 -- [COBRAEndDate]
	P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
	P.[PCPName1],                                                     -- [PCPName1]
	P.[PCPName2],                                                     -- [PCPName2]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[ElectionTypeName],                                             -- [ElectionTypeName]
	P.[EventName],                                                    -- [EventName]
	P.[EventDate],                                                    -- [EventDate]
	P.[CoverageCOBRAFlag],                                            -- [CoverageCOBRAFlag]
	P.[OverageFlag],                                                  -- [OverageFlag]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[PseudoSSN],                                                    -- [PseudoSSN]
	P.[ProductStartDate],                                             -- [ProductStartDate]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[DependentGUID],                                                -- [DependentGUID]
	P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
--	P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
--	P.[CarrierStartDate],                                             -- [CarrierStartDate]
--	P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
--	P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFDependentTerminationCoverage P 
	)

/************************************************************
	DataOutSingleBAFFEmployeeAdditionalInformation
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeeAdditionalInformation
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFEmployeeAdditionalInformation(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[EthnicCode],
	[CitizenshipStatus],
	[HealthRelatedCode],
	[Height],
	[Weight],
	[SameMailingAddressFlag],
	[MailingAddress],
	[MailingAddress1],
	[MailingCity],
	[MailingState],
	[MailingZip],
	[MailingZipExt],
	[MailingCounty],
	[MailingCountry],
	[EmployerKey],
	[DataChangeDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[EthnicCode],                                                   -- [EthnicCode]
	P.[CitizenshipStatus],                                            -- [CitizenshipStatus]
	P.[HealthRelatedCode],                                            -- [HealthRelatedCode]
	P.[Height],                                                       -- [Height]
	P.[Weight],                                                       -- [Weight]
	P.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
	P.[MailingAddress],                                               -- [MailingAddress]
	P.[MailingAddress1],                                              -- [MailingAddress1]
	P.[MailingCity],                                                  -- [MailingCity]
	P.[MailingState],                                                 -- [MailingState]
	P.[MailingZip],                                                   -- [MailingZip]
	P.[MailingZipExt],                                                -- [MailingZipExt]
	P.[MailingCounty],                                                -- [MailingCounty]
	P.[MailingCountry],                                               -- [MailingCountry]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFEmployeeAdditionalInformation P 
	)
	
/************************************************************
	DataOutSingleBAFFEmployeeCoverage
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeeCoverage
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFEmployeeCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[CoverageCobraFlag],
	[DataChangeDate],
	[ProductStartDate],
	[CarrierStartDate],
	[CarrierTerminationDate],
	[ProdOptCovTerminationDate],
	[CoverageCostChangeDate],
	[PayPeriodCostPosttax],
	[MonthlyCostPosttax],
	[TaxFlag],
	[ConfirmationFlag],
	[ConfirmationDateTime],
	[PseudoSSN],
	[EmployeeGUID],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[BillingCode],
	[PriorMonthCoverage],
	[OptionComponent1],
	[OptionComponent2],
	[OptionComponent3],
	[OptionComponent4],
	[OptionComponent5],
	[OptionComponent6],
	[OptionComponent7],
	[OptionComponent8],
	[OptionComponent9],
	[TerminationAssignmentDate],
	[OriginalVolume],
	[VolumeAge],
	[Credits],
	[PaidThroughDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[HasCOB],                                                       -- [HasCOB]
	P.[CoverageLevelsID],                                             -- [CoverageLevelsID]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[COBRABeginDate],                                               -- [COBRABeginDate]
	P.[COBRAEndDate],                                                 -- [COBRAEndDate]
	P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
	P.[EventDate],                                                    -- [EventDate]
	P.[PCPName1],                                                     -- [PCPName1]
	P.[PCPName2],                                                     -- [PCPName2]
	P.[PayPeriodCost],                                                -- [PayPeriodCost]
	P.[GoalAmount],                                                   -- [GoalAmount]
	P.[MonthlyCost],                                                  -- [MonthlyCost]
	P.[MonthlyPremium],                                               -- [MonthlyPremium]
	P.[Volume],                                                       -- [Volume]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[ElectionTypeName],                                             -- [ElectionTypeName]
	P.[EventName],                                                    -- [EventName]
	P.[CoverageCobraFlag],                                            -- [CoverageCobraFlag]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[ProductStartDate],                                             -- [ProductStartDate]
	P.[CarrierStartDate],                                             -- [CarrierStartDate]
	P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
	P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
	P.[PayPeriodCostPosttax],                                         -- [PayPeriodCostPosttax]
	P.[MonthlyCostPosttax],                                           -- [MonthlyCostPosttax]
	P.[TaxFlag],                                                      -- [TaxFlag]
	P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
	P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
	P.[PseudoSSN],                                                    -- [PseudoSSN]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	P.[BillingCode],                                                  -- [BillingCode]
	P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	P.[OptionComponent1],                                             -- [OptionComponent1]
	P.[OptionComponent2],                                             -- [OptionComponent2]
	P.[OptionComponent3],                                             -- [OptionComponent3]
	P.[OptionComponent4],                                             -- [OptionComponent4]
	P.[OptionComponent5],                                             -- [OptionComponent5]
	P.[OptionComponent6],                                             -- [OptionComponent6]
	P.[OptionComponent7],                                             -- [OptionComponent7]
	P.[OptionComponent8],                                             -- [OptionComponent8]
	P.[OptionComponent9],                                             -- [OptionComponent9]
	P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
	P.[OriginalVolume],                                               -- [OriginalVolume]
	P.[VolumeAge],                                                    -- [VolumeAge]
	P.[Credits],                                                      -- [Credits]
	P.[PaidThroughDate],                                              -- [PaidThroughDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFEmployeeCoverage P 
	)

/************************************************************
	DataOutSingleBAFFEmployeePendingCoverage
************************************************************/
	
--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeePendingCoverage
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFEmployeePendingCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[CoverageCobraFlag],
	[DataChangeDate],
	[ProductStartDate],
	[CarrierStartDate],
	[CarrierTerminationDate],
	[ProdOptCovTerminationDate],
	[CoverageCostChangeDate],
	[PayPeriodCostPosttax],
	[MonthlyCostPosttax],
	[TaxFlag],
	[ConfirmationFlag],
	[ConfirmationDateTime],
	[PseudoSSN],
	[EmployeeGUID],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[BillingCode],
	[PriorMonthCoverage],
	[OptionComponent1],
	[OptionComponent2],
	[OptionComponent3],
	[OptionComponent4],
	[OptionComponent5],
	[OptionComponent6],
	[OptionComponent7],
	[OptionComponent8],
	[OptionComponent9],
	[TerminationAssignmentDate],
	[OriginalVolume],
	[VolumeAge],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[HasCOB],                                                       -- [HasCOB]
	P.[CoverageLevelsID],                                             -- [CoverageLevelsID]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[COBRABeginDate],                                               -- [COBRABeginDate]
	P.[COBRAEndDate],                                                 -- [COBRAEndDate]
	P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
	P.[EventDate],                                                    -- [EventDate]
	P.[PCPName1],                                                     -- [PCPName1]
	P.[PCPName2],                                                     -- [PCPName2]
	P.[PayPeriodCost],                                                -- [PayPeriodCost]
	P.[GoalAmount],                                                   -- [GoalAmount]
	P.[MonthlyCost],                                                  -- [MonthlyCost]
	P.[MonthlyPremium],                                               -- [MonthlyPremium]
	P.[Volume],                                                       -- [Volume]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[ElectionTypeName],                                             -- [ElectionTypeName]
	P.[EventName],                                                    -- [EventName]
	P.[CoverageCobraFlag],                                            -- [CoverageCobraFlag]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[ProductStartDate],                                             -- [ProductStartDate]
	P.[CarrierStartDate],                                             -- [CarrierStartDate]
	P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
	P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
	P.[PayPeriodCostPosttax],                                         -- [PayPeriodCostPosttax]
	P.[MonthlyCostPosttax],                                           -- [MonthlyCostPosttax]
	P.[TaxFlag],                                                      -- [TaxFlag]
	P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
	P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
	P.[PseudoSSN],                                                    -- [PseudoSSN]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	P.[BillingCode],                                                  -- [BillingCode]
	P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	P.[OptionComponent1],                                             -- [OptionComponent1]
	P.[OptionComponent2],                                             -- [OptionComponent2]
	P.[OptionComponent3],                                             -- [OptionComponent3]
	P.[OptionComponent4],                                             -- [OptionComponent4]
	P.[OptionComponent5],                                             -- [OptionComponent5]
	P.[OptionComponent6],                                             -- [OptionComponent6]
	P.[OptionComponent7],                                             -- [OptionComponent7]
	P.[OptionComponent8],                                             -- [OptionComponent8]
	P.[OptionComponent9],                                             -- [OptionComponent9]
	P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
	P.[OriginalVolume],                                               -- [OriginalVolume]
	P.[VolumeAge],                                                    -- [VolumeAge]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFEmployeePendingCoverage P 
	)

/************************************************************
	DataOutSingleBAFFEmployees
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployees
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFEmployees(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[LocationName],
	[SalutationID],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[JobTitle],
	[Address],
	[Address2],
	[City],
	[State],
	[ZipCode],
	[ZipCodeExtension],
	[HomePhone],
	[WorkPhone],
	[CellularPhone],
	[Fax],
	[Email],
	[ClassID],
	[PersonStatusID],
	[PayCycleID],
	[HireDate],
	[AdjustedHireDate],
	[TerminationDate],
	[RetirementDate],
	[LOADate],
	[DeathDate],
	[ClassDate],
	[EmployerKey],
	[OrgField1],
	[OrgField2],
	[OrgField3],
	[OrgField4],
	[OrgField5],
	[OrgField6],
	[OrgField7],
	[OrgField8],
	[OrgField9],
	[Salary1Value],
	[Salary2Value],
	[Salary3Value],
	[OrgDate1],
	[OrgDate2],
	[OrgDate3],
	[OrgDate4],
	[OrgDate5],
	[COBRAFlag],
	[County],
	[Country],
	[HCEFlag],
	[TerminationReason],
	[HandicapStatus],
	[AddressChangeDate],
	[LOAReason],
	[LOAReturnDate],
	[MedicareABeginDate],
	[MedicareAEndDate],
	[MedicareBBeginDate],
	[MedicareBEndDate],
	[MedicareNumber],
	[MedicareReason],
	[InfoField1],
	[InfoField2],
	[InfoField3],
	[InfoField4],
	[InfoField5],
	[InfoField6],
	[InfoField7],
	[InfoField8],
	[IVRPin],
	[LocationChangeDate],
	[LTDDate],
	[LTDReturnDate],
	[OverrideEligibilityFlag],
	[OverrideZip],
	[OverrideState],
	[DataChangeDate],
	[InitialUserName],
	[InitialPassword],
	[NameSuffix],
	[BirthState],
	[Department],
	[OccupationCode],
	[HoursWorkedPerWeek],
	[PayCheckFreq],
	[Salary4Value],
	[Salary5Value],
	[Salary6Value],
	[Salary7Value],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[LocationName],                                                 -- [LocationName]
	P.[SalutationID],                                                 -- [SalutationID]
	P.[FirstName],                                                    -- [FirstName]
	P.[MiddleName],                                                   -- [MiddleName]
	P.[LastName],                                                     -- [LastName]
	P.[Gender],                                                       -- [Gender]
	P.[SSN],                                                          -- [SSN]
	P.[DateOfBirth],                                                  -- [DateOfBirth]
	P.[MaritalStatusID],                                              -- [MaritalStatusID]
	P.[JobTitle],                                                     -- [JobTitle]
	P.[Address],                                                      -- [Address]
	P.[Address2],                                                     -- [Address2]
	P.[City],                                                         -- [City]
	P.[State],                                                        -- [State]
	P.[ZipCode],                                                      -- [ZipCode]
	P.[ZipCodeExtension],                                             -- [ZipCodeExtension]
	P.[HomePhone],                                                    -- [HomePhone]
	P.[WorkPhone],                                                    -- [WorkPhone]
	P.[CellularPhone],                                                -- [CellularPhone]
	P.[Fax],                                                          -- [Fax]
	P.[Email],                                                        -- [Email]
	P.[ClassID],                                                      -- [ClassID]
	P.[PersonStatusID],                                               -- [PersonStatusID]
	P.[PayCycleID],                                                   -- [PayCycleID]
	P.[HireDate],                                                     -- [HireDate]
	P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
	P.[TerminationDate],                                              -- [TerminationDate]
	P.[RetirementDate],                                               -- [RetirementDate]
	P.[LOADate],                                                      -- [LOADate]
	P.[DeathDate],                                                    -- [DeathDate]
	P.[ClassDate],                                                    -- [ClassDate]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[OrgField1],                                                    -- [OrgField1]
	P.[OrgField2],                                                    -- [OrgField2]
	P.[OrgField3],                                                    -- [OrgField3]
	P.[OrgField4],                                                    -- [OrgField4]
	P.[OrgField5],                                                    -- [OrgField5]
	P.[OrgField6],                                                    -- [OrgField6]
	P.[OrgField7],                                                    -- [OrgField7]
	P.[OrgField8],                                                    -- [OrgField8]
	P.[OrgField9],                                                    -- [OrgField9]
	P.[Salary1Value],                                                 -- [Salary1Value]
	P.[Salary2Value],                                                 -- [Salary2Value]
	P.[Salary3Value],                                                 -- [Salary3Value]
	P.[OrgDate1],                                                     -- [OrgDate1]
	P.[OrgDate2],                                                     -- [OrgDate2]
	P.[OrgDate3],                                                     -- [OrgDate3]
	P.[OrgDate4],                                                     -- [OrgDate4]
	P.[OrgDate5],                                                     -- [OrgDate5]
	P.[COBRAFlag],                                                    -- [COBRAFlag]
	P.[County],                                                       -- [County]
	P.[Country],                                                      -- [Country]
	P.[HCEFlag],                                                      -- [HCEFlag]
	P.[TerminationReason],                                            -- [TerminationReason]
	P.[HandicapStatus],                                               -- [HandicapStatus]
	P.[AddressChangeDate],                                            -- [AddressChangeDate]
	P.[LOAReason],                                                    -- [LOAReason]
	P.[LOAReturnDate],                                                -- [LOAReturnDate]
	P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
	P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
	P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
	P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
	P.[MedicareNumber],                                               -- [MedicareNumber]
	P.[MedicareReason],                                               -- [MedicareReason]
	P.[InfoField1],                                                   -- [InfoField1]
	P.[InfoField2],                                                   -- [InfoField2]
	P.[InfoField3],                                                   -- [InfoField3]
	P.[InfoField4],                                                   -- [InfoField4]
	P.[InfoField5],                                                   -- [InfoField5]
	P.[InfoField6],                                                   -- [InfoField6]
	P.[InfoField7],                                                   -- [InfoField7]
	P.[InfoField8],                                                   -- [InfoField8]
	P.[IVRPin],                                                       -- [IVRPin]
	P.[LocationChangeDate],                                           -- [LocationChangeDate]
	P.[LTDDate],                                                      -- [LTDDate]
	P.[LTDReturnDate],                                                -- [LTDReturnDate]
	P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
	P.[OverrideZip],                                                  -- [OverrideZip]
	P.[OverrideState],                                                -- [OverrideState]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[InitialUserName],                                              -- [InitialUserName]
	P.[InitialPassword],                                              -- [InitialPassword]
	P.[NameSuffix],                                                   -- [NameSuffix]
	P.[BirthState],                                                   -- [BirthState]
	P.[Department],                                                   -- [Department]
	P.[OccupationCode],                                               -- [OccupationCode]
	P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
	P.[PayCheckFreq],                                                 -- [PayCheckFreq]
	P.[Salary4Value],                                                 -- [Salary4Value]
	P.[Salary5Value],                                                 -- [Salary5Value]
	P.[Salary6Value],                                                 -- [Salary6Value]
	P.[Salary7Value],                                                 -- [Salary7Value]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFEmployees P 
	)

	
/************************************************************
	DataOutSingleBAFFEmployeeTerminationCoverage
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeeTerminationCoverage
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFEmployeeTerminationCoverage(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[CoverageCobraFlag],
	[DataChangeDate],
	[ProductStartDate],
	[CarrierStartDate],
	[CarrierTerminationDate],
	[ProdOptCovTerminationDate],
	[CoverageCostChangeDate],
	[PayPeriodCostPosttax],
	[MonthlyCostPosttax],
	[TaxFlag],
	[ConfirmationFlag],
	[ConfirmationDateTime],
	[PseudoSSN],
	[EmployeeGUID],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[BillingCode],
	[PriorMonthCoverage],
	[OptionComponent1],
	[OptionComponent2],
	[OptionComponent3],
	[OptionComponent4],
	[OptionComponent5],
	[OptionComponent6],
	[OptionComponent7],
	[OptionComponent8],
	[OptionComponent9],
	[TerminationAssignmentDate],
	[OriginalVolume],
	[VolumeAge],
	[Credits],
	[PaidThroughDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[ProductsID],                                                   -- [ProductsID]
	P.[OptionsID],                                                    -- [OptionsID]
	P.[HasCOB],                                                       -- [HasCOB]
	P.[CoverageLevelsID],                                             -- [CoverageLevelsID]
	P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	P.[CoverageEndDate],                                              -- [CoverageEndDate]
	P.[COBRABeginDate],                                               -- [COBRABeginDate]
	P.[COBRAEndDate],                                                 -- [COBRAEndDate]
	P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
	P.[EventDate],                                                    -- [EventDate]
	P.[PCPName1],                                                     -- [PCPName1]
	P.[PCPName2],                                                     -- [PCPName2]
	P.[PayPeriodCost],                                                -- [PayPeriodCost]
	P.[GoalAmount],                                                   -- [GoalAmount]
	P.[MonthlyCost],                                                  -- [MonthlyCost]
	P.[MonthlyPremium],                                               -- [MonthlyPremium]
	P.[Volume],                                                       -- [Volume]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[ElectionTypeName],                                             -- [ElectionTypeName]
	P.[EventName],                                                    -- [EventName]
	P.[CoverageCobraFlag],                                            -- [CoverageCobraFlag]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	P.[ProductStartDate],                                             -- [ProductStartDate]
	P.[CarrierStartDate],                                             -- [CarrierStartDate]
	P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
	P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
	P.[PayPeriodCostPosttax],                                         -- [PayPeriodCostPosttax]
	P.[MonthlyCostPosttax],                                           -- [MonthlyCostPosttax]
	P.[TaxFlag],                                                      -- [TaxFlag]
	P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
	P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
	P.[PseudoSSN],                                                    -- [PseudoSSN]
	P.[EmployeeGUID],                                                 -- [EmployeeGUID]
	P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	P.[AssignmentDate],                                               -- [AssignmentDate]
	P.[BillingCode],                                                  -- [BillingCode]
	P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	P.[OptionComponent1],                                             -- [OptionComponent1]
	P.[OptionComponent2],                                             -- [OptionComponent2]
	P.[OptionComponent3],                                             -- [OptionComponent3]
	P.[OptionComponent4],                                             -- [OptionComponent4]
	P.[OptionComponent5],                                             -- [OptionComponent5]
	P.[OptionComponent6],                                             -- [OptionComponent6]
	P.[OptionComponent7],                                             -- [OptionComponent7]
	P.[OptionComponent8],                                             -- [OptionComponent8]
	P.[OptionComponent9],                                             -- [OptionComponent9]
	P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
	P.[OriginalVolume],                                               -- [OriginalVolume]
	P.[VolumeAge],                                                    -- [VolumeAge]
	P.[Credits],                                                      -- [Credits]
	P.[PaidThroughDate],                                              -- [PaidThroughDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFEmployeeTerminationCoverage P 
	)

/************************************************************
	DataOutSingleBAFFHeader
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFHeader
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFHeader(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SenderID],
	[ReceiverID],
	[ControlID],
	[FileCreationDateTime],
	[DataAsOfDate],
	[VersionNumber],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
                                                                                                                                                                                                                                                                 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SenderID],                                                     -- [SenderID]
	P.[ReceiverID],                                                   -- [ReceiverID]
	P.[ControlID],                                                    -- [ControlID]
	P.[FileCreationDateTime],                                         -- [FileCreationDateTime]
	P.[DataAsOfDate],                                                 -- [DataAsOfDate]
	P.[VersionNumber],                                                -- [VersionNumber]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFHeader P 
	)

/************************************************************
	DataOutSingleBAFFNextYearSalaries
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFNextYearSalaries
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFNextYearSalaries(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[PayCycleID],
	[Salary1Value],
	[Salary2Value],
	[Salary3Value],
	[Salary4Value],
	[Salary5Value],
	[Salary6Value],
	[Salary7Value],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[PayCycleID],                                                   -- [PayCycleID]
	P.[Salary1Value],                                                 -- [Salary1Value]
	P.[Salary2Value],                                                 -- [Salary2Value]
	P.[Salary3Value],                                                 -- [Salary3Value]
	P.[Salary4Value],                                                 -- [Salary4Value]
	P.[Salary5Value],                                                 -- [Salary5Value]
	P.[Salary6Value],                                                 -- [Salary6Value]
	P.[Salary7Value],                                                 -- [Salary7Value]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOutBAFFNextYearSalaries P 
	)

/************************************************************
	DataOutSingleBAFFOrgField
************************************************************/
--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFOrgField
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFOrgField(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[DataChangeDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[OrgFieldCode],                                                 -- [OrgFieldCode]
	P.[OgrFieldCodeDesc],                                             -- [OgrFieldCodeDesc]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFOrgField P 
	)


/************************************************************
	DataOutSingleBAFFSalaryIllustration
************************************************************/

--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFSalaryIllustration
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutSingleBAFFSalaryIllustration(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[SSN],
	[WithHoldingStateCode],
	[StateMaritalStatusID],
	[GrossAnnualPay],
	[LocalTaxPercent],
	[LocalTaxDollarAmount],
	[FederalExemptions],
	[StateExemptions],
	[OtherDeductions],
	[BenefitBankAmount],
	[FICAMedicareFlag],
	[FederalMaritalStatusID],
	[GrossPayPerPayPeriod],
	[StateExceptions],
	[StateExceptions1],
	[StateExceptions2],
	[StateExceptions3],
	[EmployerKey],
	[DataChangeDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[SSN],                                                          -- [SSN]
	P.[WithHoldingStateCode],                                         -- [WithHoldingStateCode]
	P.[StateMaritalStatusID],                                         -- [StateMaritalStatusID]
	P.[GrossAnnualPay],                                               -- [GrossAnnualPay]
	P.[LocalTaxPercent],                                              -- [LocalTaxPercent]
	P.[LocalTaxDollarAmount],                                         -- [LocalTaxDollarAmount]
	P.[FederalExemptions],                                            -- [FederalExemptions]
	P.[StateExemptions],                                              -- [StateExemptions]
	P.[OtherDeductions],                                              -- [OtherDeductions]
	P.[BenefitBankAmount],                                            -- [BenefitBankAmount]
	P.[FICAMedicareFlag],                                             -- [FICAMedicareFlag]
	P.[FederalMaritalStatusID],                                       -- [FederalMaritalStatusID]
	P.[GrossPayPerPayPeriod],                                         -- [GrossPayPerPayPeriod]
	P.[StateExceptions],                                              -- [StateExceptions]
	P.[StateExceptions1],                                             -- [StateExceptions1]
	P.[StateExceptions2],                                             -- [StateExceptions2]
	P.[StateExceptions3],                                             -- [StateExceptions3]
	P.[EmployerKey],                                                  -- [EmployerKey]
	P.[DataChangeDate],                                               -- [DataChangeDate]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFSalaryIllustration P 
	)

/************************************************************
	DataOutSingleBAFFTrailer
************************************************************/
--Purge the data for the load
DELETE
FROM	DataOutSingleBAFFTrailer
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutSingleBAFFTrailer(
-------------------------------------------------------------------------------------------------------------------------------------- 
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[EmpRecordType],
	[EmpRecordCount],
	[EmpCovgRecordType],
	[EmpCovgRecordCount],
	[DepRecordType],
	[DepRecordCount],
	[DepCovgRecordType],
	[DepCovgRecordCount],
	[BenCovgPctRecordType],
	[BenCovgPctRecordCount],
	[OrgField1Type],
	[OrgField1Count],
	[OrgField2Type],
	[OrgField2Count],
	[OrgField3Type],
	[OrgField3Count],
	[OrgField4Type],
	[OrgField4Count],
	[OrgField5Type],
	[OrgField5Count],
	[OrgField6Type],
	[OrgField6Count],
	[OrgField7Type],
	[OrgField7Count],
	[OrgField8Type],
	[OrgField8Count],
	[OrgField9Type],
	[OrgField9Count],
	[EmpPendCovgRecordType],
	[EmpPendCovgRecordCount],
	[EmpTermCovgRecordType],
	[EmpTermCovgRecordCount],
	[DepTermCovgRecordType],
	[DepTermCovgRecordCount],
	[SalIllRecordType],
	[SalIllRecordCount],
	[COBRecordType],
	[COBRecordCount],
	[DepAddInfoRecordType],
	[DepAddInfoRecordCount],
	[EmpAddInfoRecordType],
	[EmpAddInfoRecordCount],
	[COBAssgntRecordType],
	[COBAssgntRecordCount],
	[NYSalRecordType],
	[NYSalRecordCount],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- 
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	P.[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[RecordType],                                                   -- [RecordType]
	P.[EmpRecordType],                                                -- [EmpRecordType]
	P.[EmpRecordCount],                                               -- [EmpRecordCount]
	P.[EmpCovgRecordType],                                            -- [EmpCovgRecordType]
	P.[EmpCovgRecordCount],                                           -- [EmpCovgRecordCount]
	P.[DepRecordType],                                                -- [DepRecordType]
	P.[DepRecordCount],                                               -- [DepRecordCount]
	P.[DepCovgRecordType],                                            -- [DepCovgRecordType]
	P.[DepCovgRecordCount],                                           -- [DepCovgRecordCount]
	P.[BenCovgPctRecordType],                                         -- [BenCovgPctRecordType]
	P.[BenCovgPctRecordCount],                                        -- [BenCovgPctRecordCount]
	P.[OrgField1Type],                                                -- [OrgField1Type]
	P.[OrgField1Count],                                               -- [OrgField1Count]
	P.[OrgField2Type],                                                -- [OrgField2Type]
	P.[OrgField2Count],                                               -- [OrgField2Count]
	P.[OrgField3Type],                                                -- [OrgField3Type]
	P.[OrgField3Count],                                               -- [OrgField3Count]
	P.[OrgField4Type],                                                -- [OrgField4Type]
	P.[OrgField4Count],                                               -- [OrgField4Count]
	P.[OrgField5Type],                                                -- [OrgField5Type]
	P.[OrgField5Count],                                               -- [OrgField5Count]
	P.[OrgField6Type],                                                -- [OrgField6Type]
	P.[OrgField6Count],                                               -- [OrgField6Count]
	P.[OrgField7Type],                                                -- [OrgField7Type]
	P.[OrgField7Count],                                               -- [OrgField7Count]
	P.[OrgField8Type],                                                -- [OrgField8Type]
	P.[OrgField8Count],                                               -- [OrgField8Count]
	P.[OrgField9Type],                                                -- [OrgField9Type]
	P.[OrgField9Count],                                               -- [OrgField9Count]
	P.[EmpPendCovgRecordType],                                        -- [EmpPendCovgRecordType]
	P.[EmpPendCovgRecordCount],                                       -- [EmpPendCovgRecordCount]
	P.[EmpTermCovgRecordType],                                        -- [EmpTermCovgRecordType]
	P.[EmpTermCovgRecordCount],                                       -- [EmpTermCovgRecordCount]
	P.[DepTermCovgRecordType],                                        -- [DepTermCovgRecordType]
	P.[DepTermCovgRecordCount],                                       -- [DepTermCovgRecordCount]
	P.[SalIllRecordType],                                             -- [SalIllRecordType]
	P.[SalIllRecordCount],                                            -- [SalIllRecordCount]
	P.[COBRecordType],                                                -- [COBRecordType]
	P.[COBRecordCount],                                               -- [COBRecordCount]
	P.[DepAddInfoRecordType],                                         -- [DepAddInfoRecordType]
	P.[DepAddInfoRecordCount],                                        -- [DepAddInfoRecordCount]
	P.[EmpAddInfoRecordType],                                         -- [EmpAddInfoRecordType]
	P.[EmpAddInfoRecordCount],                                        -- [EmpAddInfoRecordCount]
	P.[COBAssgntRecordType],                                          -- [COBAssgntRecordType]
	P.[COBAssgntRecordCount],                                         -- [COBAssgntRecordCount]
	P.[NYSalRecordType],                                              -- [NYSalRecordType]
	P.[NYSalRecordCount],                                             -- [NYSalRecordCount]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	DataOutBAFFTrailer P 
	)

	
--INSERT INTO DataOutSingleBAFFBeneficiaryCoveragePercents	SELECT * FROM DataOutBAFFBeneficiaryCoveragePercents 	WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFCOBCoverage 					SELECT * FROM DataOutBAFFCOBCoverage 					WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFCOBCoverageAssignment 			SELECT * FROM DataOutBAFFCOBCoverageAssignment 			WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFDependentAdditionalInfo 		SELECT * FROM DataOutBAFFDependentAdditionalInfo 		WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFDependentCoverage 				SELECT * FROM DataOutBAFFDependentCoverage 				WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFDependents 					SELECT * FROM DataOutBAFFDependents 					WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFDependentTerminationCoverage 	SELECT * FROM DataOutBAFFDependentTerminationCoverage 	WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFEmployeeAdditionalInformation 	SELECT * FROM DataOutBAFFEmployeeAdditionalInformation 	WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFEmployeeCoverage 				SELECT * FROM DataOutBAFFEmployeeCoverage 				WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFEmployeePendingCoverage 		SELECT * FROM DataOutBAFFEmployeePendingCoverage 		WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFEmployees 						SELECT * FROM DataOutBAFFEmployees 						WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFEmployeeTerminationCoverage 	SELECT * FROM DataOutBAFFEmployeeTerminationCoverage 	WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFHeader 						SELECT * FROM DataOutBAFFHeader 						WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFNextYearSalaries 				SELECT * FROM DataOutBAFFNextYearSalaries 				WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFOrgField 						SELECT * FROM DataOutBAFFOrgField 						WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFSalaryIllustration 			SELECT * FROM DataOutBAFFSalaryIllustration 			WHERE mapJobsID = @intJobsID
--INSERT INTO DataOutSingleBAFFTrailer 						SELECT * FROM DataOutBAFFTrailer 						WHERE mapJobsID = @intJobsID

/*****************************
See if we should consolidate the Pending Table with the EC Table
*****************************/

-- Set parameter values
EXEC @intConsolidate = sp_UtilGetPendingDate	@intEmployersID, 
												@intJobsID, 
												@dteConsolidateDate OUTPUT 
IF @intConsolidate = 1
	BEGIN
		--Get the EmployersID 
		SELECT	@intEmployersID = mapEmployersID
		FROM	mapJobs
		WHERE	mapJobsID = @intJobsID
		
		--Delete the Records from the EC where they are in the CP
		DELETE 	EC
		FROM	DataOutSingleBAFFEmployeeCoverage EC
				INNER JOIN DataOutSingleBAFFEmployeePendingCoverage CP
					ON EC.mapJobsID = CP.mapJobsID
					AND EC.MapperID = CP.MapperID
					AND EC.ProductsID = CP.ProductsID
		WHERE 	EC.mapJobsID = @intJobsID
		AND		CAST(CP.CoverageChangeDate as datetime) <= @dteConsolidateDate
		
	
		--Insert the Pending Records into the EC Table.
		INSERT	INTO DataOutSingleBAFFEmployeeCoverage
		SELECT 	DISTINCT *
		FROM 	DataOutSingleBAFFEmployeePendingCoverage
		WHERE	mapJobsID = @intJobsID
		AND		CAST(CoverageChangeDate as datetime) <= @dteConsolidateDate

	END



IF	@intUpdateCore834Values = 1
	BEGIN
	
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','FirstName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','MiddleName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','LastName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','Address','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','Address2','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','City','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFEmployees','State','>',''

		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','FirstName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','MiddleName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','LastName','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','Address','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','Address2','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','City','>',''
		EXEC sp_br_ReplaceField_For_Job	@intJobsID, 'DataOutSingleBAFFDependents','State','>',''


		--Convert the Psuedo SSN to NULL if it does not exist
		UPDATE	DO
		SET		JobTitle = CASE WHEN LEN(LTRIM(RTRIM(JobTitle))) = 0 THEN NULL
							ELSE LTRIM(RTRIM(JobTitle))
							END
		FROM	DataOutBAFFEmployees DO
		WHERE	mapJobsID = @intJobsID

		UPDATE	DO
		SET		PseudoSSN = CASE WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PseudoSSN))
								END,
				PCPName1 = CASE WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PCPName1))
								END,
				PCPName2 = CASE WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PCPName2))
								END
		FROM	DataOutSingleBAFFEmployeeCoverage DO
		WHERE	mapJobsID = @intJobsID


		--Update the Address for the Dependent Records
		UPDATE	D
		SET		DependentSSN		= CASE WHEN LEN(LTRIM(RTRIM(DependentSSN))) = 0 THEN NULL
										ELSE LTRIM(RTRIM(DependentSSN))
										END,
				Address				= E.Address,
				Address2			= E.Address2,
				City				= E.City,
				State				= E.State,
				ZipCode				= E.ZipCode,
				ZipCodeExtension	= E.ZipCodeExtension
--				HomePhone			= E.HomePhone
		FROM	DataOutSingleBAFFDependents D
				INNER JOIN DataOutSingleBAFFEmployees E
					ON D.mapJobsID = E.mapJobsID
					AND	D.PersonsMapperID = E.PersonsMapperID
		WHERE	D.mapJobsID = @intJobsID
		AND		D.SameAddressAsEmployee = '1'
	
		
		UPDATE	DO
		SET		PseudoSSN = CASE WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PseudoSSN))
								END,
				PCPName1 = CASE WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PCPName1))
								END,
				PCPName2 = CASE WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
								ELSE LTRIM(RTRIM(PCPName2))
								END
		FROM	DataOutSingleBAFFDependentCoverage DO
		WHERE	mapJobsID = @intJobsID
		
		/*************
		Update Salutations
		**************/
		UPDATE	DO
		SET		SalutationID = CASE S.eeSalutationID WHEN 0 THEN NULL
								ELSE S.Description
								END
		FROM	DataOutSingleBAFFEmployees DO
				INNER JOIN cameeSalutation S
					ON DO.SalutationID = S.eeSalutationID
		
		
		UPDATE	DO
		SET		SalutationID = CASE S.eeSalutationID WHEN 0 THEN NULL
								ELSE S.Description
								END
		FROM	DataOutSingleBAFFDependents DO
				INNER JOIN cameeSalutation S
					ON DO.SalutationID = S.eeSalutationID
		
		
	END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Coppying the data from DataOutBAFF to DataOutSingleBAFF'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

