CREATE PROCEDURE stage.sp_dt_BAFFIN_DATAOUTSINGLE
						(
							@intEmployersID int, 
							@intJobsID 		int
						)

AS


/******************************************************************
Purpose :	This Proc will transfer data from BAFFIN tables to DATAOUTSingle tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					02/11/2005	Created

Notes:		

Sample:
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varArchiveHTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

/*
DECLARE @intEmployersID 	int, 
		@intJobsID 			int

SELECT	@intEmployersID 	= XXX, 
		@intJobsID 			= XXX
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/**********************************************************************************************	
--		Start the Transaction
**********************************************************************************************/
BEGIN TRANSACTION 


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFBeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFBeneficiaryCoveragePercents --
************************************************************/
INSERT	INTO DataOutSingleBAFFBeneficiaryCoveragePercents(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				P.[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[PersonsMapperID],                                              -- [MapperID]
				P.[RecordType],                                                   -- [RecordType]
				P.[DependentsID],                                                 -- [DependentsID]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[PrimaryFlag],                                                  -- [PrimaryFlag]
				P.[Percentage],                                                   -- [Percentage]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				NULL,                                               			-- [AssignmentDate]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	BAFFInBeneficiaryPercentage AS  P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFCOBCoverage
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFCOBCoverage --
************************************************************/
INSERT	INTO DataOutSingleBAFFCOBCoverage(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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

		FROM 	DataInBAFFCOBCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFCOBCoverageAssignment
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFCOBCoverageAssignment --
************************************************************/
INSERT	INTO DataOutSingleBAFFCOBCoverageAssignment(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
		FROM 	DataInBAFFCOBCoverageAssignment AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependentAdditionalInfo
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutSingleBAFFDependentAdditionalInfo --
************************************************************/
INSERT	INTO DataOutSingleBAFFDependentAdditionalInfo(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
				P.[SchoolPhone],                          -- [SchoolPhone]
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
		FROM 	DataInBAFFDependentAdditionalInformation AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependentCoverage
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutSingleBAFFDependentCoverage --
************************************************************/
INSERT	INTO DataOutSingleBAFFDependentCoverage(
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
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
				P.[COBRABegin],                                               -- [COBRABeginDate]
				P.[COBRAEnd],                                                 -- [COBRAEndDate]
				P.[COBRAPaidThru],                                            -- [COBRAPaidThruDate]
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
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	BAFFInDependentCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFDependents
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFDependents --
************************************************************/
INSERT	INTO DataOutSingleBAFFDependents(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				P.[RecordID],       -- [RecordID]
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
				P.[SSN],                                                 -- [DependentSSN]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[MaritalStatusID],                                              -- [MaritalStatusID]
				P.[Title],                                                     -- [JobTitle]
				P.[Email],                                                        -- [Email]
				P.[SameAddressAsPerson],                                        -- [SameAddressAsEmployee]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                      -- [ZipCode]
				P.[ZipExt],                                             -- [ZipCodeExtension]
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
				P.[DeathDate],                                             -- [DeathDate]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	BAFFInDependents AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeeAdditionalInformation
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the  Data into  -- DataOutSingleBAFFEmployeeAdditionalInformation --
************************************************************/
INSERT	INTO DataOutSingleBAFFEmployeeAdditionalInformation(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
		FROM 	DataInBAFFEmployeeAdditionalInformation AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeeCoverage
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFEmployeeCoverage --
************************************************************/
INSERT	INTO DataOutSingleBAFFEmployeeCoverage(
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
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
				P.[COBRABegin],                                               -- [COBRABeginDate]
				P.[COBRAEnd],                                                 -- [COBRAEndDate]
				P.[COBRAPaidThru],                                            -- [COBRAPaidThruDate]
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
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	BAFFInEmployeeCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployeePendingCoverage
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFEmployeePendingCoverage --
************************************************************/
INSERT	INTO DataOutSingleBAFFEmployeePendingCoverage(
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
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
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
				P.[COBRABegin],                                               -- [COBRABeginDate]
				P.[COBRAEnd],                                                 -- [COBRAEndDate]
				P.[COBRAPaidThru],                                            -- [COBRAPaidThruDate]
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
				P.[CoverageCobraFlag],        -- [CoverageCobraFlag]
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
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	BAFFInPendingEmployeeCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutSingleBAFFEmployees
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutSingleBAFFEmployees --
************************************************************/
INSERT	INTO DataOutSingleBAFFEmployees(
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				P.[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[PersonsMapperID],                                                     -- [MapperID]
				P.[RecordType],                                                   -- [RecordType]
				P.[EmployersLocationName],                                                 -- [LocationName]
				P.[SalutationID],                                                 -- [SalutationID]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				P.[LastName],                                                     -- [LastName]
				P.[GenderID],                                                       -- [Gender]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[MaritalStatusID],                                              -- [MaritalStatusID]
				P.[Title],                                                     -- [JobTitle]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                      -- [ZipCode]
				P.[ZipExt],                                             -- [ZipCodeExtension]
				P.[HomePhone],                                                    -- [HomePhone]
				P.[WorkPhone],                                                    -- [WorkPhone]
				P.[CellularPhone],                                                -- [CellularPhone]
				P.[Fax],                                                          -- [Fax]
				P.[Email],                                                        -- [Email]
				P.[ClassID],                                                      -- [ClassID]
				P.[PersonStatusID],                                               -- [PersonStatusID]
				P.[PayCycleID],                                               -- [PayCycleID]
				P.[HireDate],                                                     -- [HireDate]
				P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
				P.[TerminationDate],                                              -- [TerminationDate]
				P.[RetirementDate],                                               -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                                      -- [LOADate]
				P.[DeathDate],                                                    -- [DeathDate]
				P.[ClassDate],                                                    -- [ClassDate]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[OrgField1ID],                                                    -- [OrgField1]
				P.[OrgField2ID],                                                    -- [OrgField2]
				P.[OrgField3ID],                                                    -- [OrgField3]
				P.[OrgField4ID],                                                    -- [OrgField4]
				P.[OrgField5ID],                                                    -- [OrgField5]
				P.[OrgField6ID],                                                    -- [OrgField6]
				P.[OrgField7ID],                                                    -- [OrgField7]
				P.[OrgField8ID],                                                    -- [OrgField8]
				P.[OrgField9ID],                                                    -- [OrgField9]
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
				P.[LeaveOfAbsenceReason],                                                    -- [LOAReason]
				P.[LeaveOfAbsenceReturnDate],                                                -- [LOAReturnDate]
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
		FROM 	BAFFInEmployees AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Commit the Transaction
**********************************************************************************************/
COMMIT TRANSACTION


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	CLOSE FileFormatsCursor
	DEALLOCATE FileFormatsCursor

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFBeneficiaryCoveragePercents.'
			WHEN 2 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFCOBCoverage.'
			WHEN 3 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFCOBCoverageAssignment.'
			WHEN 4 	THEN 'Error! There was a Problem transferring data to DataInBAFFDependentAdditionalInformation.'
			WHEN 5 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFDependentCoverage.'
			WHEN 6 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFDependents.'
			WHEN 7 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeeAdditionalInformation.'
			WHEN 8 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeeCoverage.'
			WHEN 9 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeePendingCoverage.'
			WHEN 10 THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployees.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
