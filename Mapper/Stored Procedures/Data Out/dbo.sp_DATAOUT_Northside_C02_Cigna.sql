create procedure stage.sp_DATAOUT_Northside_C02_Cigna
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideC02Cigna table

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
			intFileLoadLogID	@intFileLoadLogID
		
Returns :   None

Authors :	Hung Bui	Created		09/24/2002
			Hung Bui	Modified	01/30/2003
									Added MapperID column
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@cDentalAcctNo		char(7)
DECLARE	@cDentalBranchCode	char(6)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 237
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON

SET	@cDentalAcctNo = '3187008'
SET	@cDentalBranchCode = 'Active'

-- Delete the DataOutNorthsideC02Cigna Tables
DELETE
FROM	DataOutNorthsideC02CignaParticipant
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutNorthsideC02CignaDependent
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideC02CignaParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeKeyType],
		[EmployeeKeyValue],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Suffix],
		[DateOfBirth],
		[Sex],
		[SSN],
		[OriginalEmployeeKeyType],
		[OriginalEmployeeKeyValue],
		[MedicalAccountNumber],
		[MedicalBranchCode],
		[MedicalBenefitOptionCode],
		[MedicalCoverageEffectiveDate],
		[MedicalCoverageCancelDate],
		[MedicalEmployeeCoverageIndicator],
		[MedicalSpouseCoverageIndicator],
		[MedicalChildrenCoverageIndicator],
		[MedicalCollateralCoverageIndicator],
		[MedicalDependentLimitCoverageIndicator],
		[MedicalCOBRAEffectiveDate],
		[MedicalCOBRAPaidThruDate],
		[DentalAccountNumber],
		[DentalBranchCode],
		[DentalBenefitOptionCode],
		[DentalCoverageEffectiveDate],
		[DentalCoverageCancelDate],
		[DentalEmployeeCoverageIndicator],
		[DentalSpouseCoverageIndicator],
		[DentalChildrenCoverageIndicator],
		[DentalCollateralCoverageIndicator],
		[DentalDependentLimitCoverageIndicator],
		[Filler1],
		[DentalCOBRAEffectiveDate],
		[DentalCOBRAPaidThruDate],
		[HMOCode],
		[NetworkID],
		[PCPID],
		[EstablishedPatientIndicator],
		[PCPHMONetworkEffectiveDate],
		[DentalOfficeID],
		[AlternativeOfficeIDCode],
		[DentalEstablishedPatientIndicator],
		[Filler2],
		[HomeTelephoneNumber],
		[BusinessTelephoneNumber],
		[Address],
		[Filler3],
		[City],
		[StateCode],
		[ZipCode],
		[WorkZipCode],
		[CountyCode],
		[Filler4],
		[DeceasedIndicator],
		[DeceasedDate],
		[HandicapDisabledIndicator],
		[RetireeIndicator],
		[RetireeDate],
		[PriorEmployeeKeyType],
		[PriorEmployeeKeyValue],
		[CurrentSalary],
		[SalaryEffectiveDate],
		[SalaryFrequencyIndicator],
		[RelationshipCode],
		[MaritalStatus],
		[Filler5],
		[AccountNumber],
		[BranchCode],
		[BenefitOption],
		[CoverageEffectiveDate],
		[CoverageCancelDate],
		[EmployeeCoverageIndicator],
		[SpouseCoverageIndicator],
		[ChildrenCoverageIndicator],
		[CollateralCoverageIndicator],
		[DependentLimitCoverageIndicator],
		[COBRAEffectiveDate],
		[COBRAPaidThruDate],
		[OtherInsuranceIndicator],
		[HireDate],
		[Filler6],
		[OptionalSection1],
		[OptionalSection2],
		[OptionalSection3],
		[ErrorFlag],
		[ActionFlag]
		)
		
		(
		SELECT
				P.[mapEmployersID],                                           	-- [mapEmployersID]
				P.[mapJobsID],                                                	-- [mapJobsID]
				P.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
																				-- [RecordID]
				P.[PersonsID],                                                	-- [PersonsID]
				P.[MapperID],		                                          	-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],		                                          	-- [MapperID]
				'01',			                                               	-- [RecordType]
				'S',				                                          	-- [EmployeeKeyType]
				P.[SSN],			                                         	-- [EmployeeKeyValue]
				P.[LastName],                                                 	-- [LastName]
				P.[FirstName],                                                	-- [FirstName]
				P.[MiddleName],	                                            	-- [MiddleInitial]
				P.[NameSuffix],                                                 -- [Suffix]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				CAST(P.[eeGenderID] AS varchar),                                -- [Sex]
				P.[SSN],                                                      	-- [SSN]
				Null,															-- [OriginalEmployeeKeyType]
				Null,															-- [OriginalEmployeeKeyValue]
				Null,															-- [MedicalAccountNumber]
				Null,															-- [MedicalBranchCode]
				Null,															-- [MedicalBenefitOptionCode]
				Null,															-- [MedicalCoverageEffectiveDate]
				Null,															-- [MedicalCoverageCancelDate]
				Null,															-- [MedicalEmployeeCoverageIndicator]
				Null,															-- [MedicalSpouseCoverageIndicator]
				Null,															-- [MedicalChildrenCoverageIndicator]
				Null,															-- [MedicalCollateralCoverageIndicator]
				Null,															-- [MedicalDependentLimitCoverageIndicator]
				Null,															-- [MedicalCOBRAEffectiveDate]
				Null,															-- [MedicalCOBRAPaidThruDate]
				@cDentalAcctNo,		                                      		-- [DentalAccountNumber]
				@cDentalBranchCode,                                         	-- [DentalBranchCode]
				OPT.[EmployerKey],                                  			-- [DentalBenefitOptionCode]
				[DentalCoverageEffectiveDate] =
					CASE
						WHEN PC.[CoverageChangeDate] > PC.[CoverageBeginDate] THEN PC.[CoverageChangeDate]
						ELSE PC.[CoverageBeginDate]
					END,                              							-- [DentalCoverageEffectiveDate]
				PC.[CoverageEndDate],                                 			-- [DentalCoverageCancelDate]
				[DentalEmployeeCoverageIndicator] = 'Y',						-- [DentalEmployeeCoverageIndicator]
				[DentalSpouseCoverageIndicator] =
					CASE
						WHEN PC.[eeCoverageLevelsID] IN (3, 5) THEN 'Y'
						ELSE 'N'
					END,														-- [DentalSpouseCoverageIndicator]
				[DentalChildrenCoverageIndicator] =
					CASE
						WHEN PC.[eeCoverageLevelsID] IN (5, 44) THEN 'Y'
						ELSE 'N'
					END,														-- [DentalChildrenCoverageIndicator]
				'N',								                        	-- [DentalCollateralCoverageIndicator]
				'N',								                        	-- [DentalDependentLimitCoverageIndicator]
				Null,															-- [Filler1]
				Null,															-- [DentalCOBRAEffectiveDate]
				Null,															-- [DentalCOBRAPaidThruDate]
				Null,															-- [HMOCode]
				Null,															-- [NetworkID]
				Null,															-- [PCPID]
				Null,															-- [EstablishedPatientIndicator]
				Null,															-- [PCPHMONetworkEffectiveDate]
				Null,															-- [DentalOfficeID]
				Null,															-- [AlternativeOfficeIDCode]
				Null,															-- [DentalEstablishedPatientIndicator]
				Null,															-- [Filler2]
				P.[HomePhone],                                      			-- [HomeTelephoneNumber]
				P.[WorkPhone],                                  				-- [BusinessTelephoneNumber]
				P.[Address],                                                  	-- [Address]
				Null,															-- [Filler3]
				P.[City],                                                     	-- [City]
				P.[State],                                                		-- [StateCode]
				P.[Zip],                                                  		-- [ZipCode]
				CEL.[Zip],														-- [WorkZipCode]
				P.[County],                                               		-- [CountyCode]
				Null,															-- [Filler4]
--				[DeceasedIndicator] = 
--					CASE
--						WHEN P.[DeathDate] IS NOT NULL THEN 'Y'
--						ELSE 'N'
--					END,                                        				-- [DeceasedIndicator]
				Null,															-- [DeceasedIndicator]
				P.[DeathDate],                                      	       	-- [DeceasedDate]
--				P.[HandiCapStatus],                                				-- [HandicapDisabledIndicator]
				Null,			                                				-- [HandicapDisabledIndicator]
				[RetireeIndicator] =
					CASE
						WHEN P.[RetirementDate] IS NOT NULL THEN 'Y'
						ELSE 'N'
					END,                                         				-- [RetireeIndicator]
				P.[RetirementDate],                                             -- [RetireeDate]
				Null,															-- [PriorEmployeeKeyType]
				Null,															-- [PriorEmployeeKeyValue]
				Null,															-- [CurrentSalary]
				Null,															-- [SalaryEffectiveDate]
				Null,															-- [SalaryFrequencyIndicator]
				'EE',				                                         	-- [RelationshipCode]
				Null,                        									-- [MaritalStatus]
				Null,															-- [Filler5]
				Null,															-- [AccountNumber]
				Null,															-- [BranchCode]
				Null,															-- [BenefitOption]
				Null,															-- [CoverageEffectiveDate]
				Null,															-- [CoverageCancelDate]
				Null,															-- [EmployeeCoverageIndicator]
				Null,															-- [SpouseCoverageIndicator]
				Null,															-- [ChildrenCoverageIndicator]
				Null,															-- [CollateralCoverageIndicator]
				Null,															-- [DependentLimitCoverageIndicator]
				Null,															-- [COBRAEffectiveDate]
				Null,															-- [COBRAPaidThruDate]
				Null,															-- [OtherInsuranceIndicator]
				P.[HireDate],                                                 	-- [HireDate]
				Null,															-- [Filler6]
				Null,															-- [OptionalSection1]
				Null,															-- [OptionalSection2]
				Null,															-- [OptionalSection3]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]

		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
		WHERE 	P.[mapEmployersID] = @intEmployersID
		AND		P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0
		AND		CAST(PROD.[EmployerKey] AS int) = 2							-- Dental product
		AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2				-- All Cigna Dental options
		AND		(
				PC.CoverageBeginDate != PC.CoverageEndDate OR 
				PC.CoverageEndDate IS NULL
				)
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new Dependent Data 
************************************************************/
INSERT	INTO DataOutNorthsideC02CignaDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeKeyType],
		[EmployeeKeyValue],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Suffix],
		[DateOfBirth],
		[Sex],
		[SSN],
		[Filler1],
		[MedicalAccountNumber],
		[MedicalBranchCode],
		[MedicalBenefitOptionCode],
		[MedicalCoverageEffectiveDate],
		[MedicalCoverageCancelDate],
		[Filler2],
		[DentalAccountNumber],
		[DentalBranchCode],
		[DentalBenefitOptionCode],
		[DentalCoverageEffectiveDate],
		[DentalCoverageCancelDate],
		[Filler3],
		[HMOCode],
		[NetworkID],
		[PCPID],
		[EstablishedPatientIndicator],
		[Filler4],
		[DeceasedIndicator],
		[DeceasedDate],
		[HandicapDisabledIndicator],
		[RetireeIndicator],
		[RetireeDate],
		[PriorEmployeeKeyType],
		[PriorEmployeeKeyValue],
		[Filler5],
		[StudentVerificationDate],
		[StudentStatusIndicator],
		[RelationshipCode],
		[Filler6],
		[AccountNumber],
		[BranchCode],
		[BenefitOption],
		[CoverageEffectiveDate],
		[CoverageCancelDate],
		[Filler7],
		[OtherInsuranceIndicator],
		[Filler8],
		[OptionalSection1],
		[OptionalSection2],
		[OptionalSection3],
		[ErrorFlag],
		[ActionFlag]
		)
		
		(
		SELECT
				P.[mapEmployersID],                                           	-- [mapEmployersID]
				P.[mapJobsID],                                                	-- [mapJobsID]
				P.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
																				-- [RecordID]
				P.[PersonsID],                                                	-- [PersonsID]
				P.[MapperID],		                                          	-- [PersonsMapperID]
				D.[MapperID],													-- [DependentsMapperID]
				D.[MapperID],													-- [MapperID]
				'02',			                                               	-- [RecordType]
				'S',				                                          	-- [EmployeeKeyType]
				P.[SSN],			                                         	-- [EmployeeKeyValue]
				D.[LastName],                                                 	-- [LastName]
				D.[FirstName],                                                	-- [FirstName]
				D.[MiddleName],	                                            	-- [MiddleInitial]
				D.[NameSuffix],                                                 -- [Suffix]
				CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				CAST(D.[eeGenderID] AS varchar),                                -- [Sex]
				D.[SSN],                                                      	-- [SSN]
				Null,															-- [Filler1]
				Null,															-- [MedicalAccountNumber]
				Null,															-- [MedicalBranchCode]
				Null,															-- [MedicalBenefitOptionCode]
				Null,															-- [MedicalCoverageEffectiveDate]
				Null,															-- [MedicalCoverageCancelDate]
				Null,															-- [Filler2]
				@cDentalAcctNo,		                                      		-- [DentalAccountNumber]
				@cDentalBranchCode,                                         	-- [DentalBranchCode]
				OPT.[EmployerKey],                                  			-- [DentalBenefitOptionCode]
				[DentalCoverageEffectiveDate] = 
					CASE
						WHEN DC.[CoverageChangeDate] > DC.[CoverageBeginDate] THEN DC.[CoverageChangeDate]
						ELSE DC.[CoverageBeginDate]
					END,                              							-- [DentalCoverageEffectiveDate]
				DC.[CoverageEndDate],                                 			-- [DentalCoverageCancelDate]
				Null,															-- [Filler3]
				Null,															-- [HMOCode]
				Null,															-- [NetworkID]
				Null,															-- [PCPID]
				Null,															-- [EstablishedPatientIndicator]
				Null,															-- [Filler4]
				Null,															-- [DeceasedIndicator]
				Null,															-- [DeceasedDate]
				CAST(D.[eeDependentStatusID] AS varchar),						-- [HandicapDisabledIndicator]
				Null,															-- [RetireeIndicator]
				Null,															-- [RetireeDate]
				Null,															-- [PriorEmployeeKeyType]
				Null,															-- [PriorEmployeeKeyValue]
				Null,															-- [Filler5]
				Null,															-- [StudentVerificationDate]
				CAST(D.[eeDependentStatusID] AS varchar),						-- [StudentStatusIndicator]
				CAST(D.[eeDependentRelationID] AS varchar),						-- [RelationshipCode]
				Null,															-- [Filler6]
				Null,															-- [AccountNumber]
				Null,															-- [BranchCode]
				Null,															-- [BenefitOption]
				Null,															-- [CoverageEffectiveDate]
				Null,															-- [CoverageCancelDate]
				Null,															-- [Filler7]
				Null,															-- [OtherInsuranceIndicator]
				Null,															-- [Filler8]
				Null,															-- [OptionalSection1]
				Null,															-- [OptionalSection2]
				Null,															-- [OptionalSection3]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]

		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.PersonsCoverageID = PC.PersonsCoverageID
					AND DC.DependentsID = D.DependentsID
		WHERE 	P.[mapEmployersID] = @intEmployersID
		AND		P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0
		AND		CAST(PROD.[EmployerKey] AS int) = 2								-- Dental product
		AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2					-- All Cigna Dental options
		AND		(
				DC.CoverageBeginDate != DC.CoverageEndDate OR 
				DC.CoverageEndDate IS NULL
				)
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Employees Extract'
			WHEN 2 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Dependents Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
