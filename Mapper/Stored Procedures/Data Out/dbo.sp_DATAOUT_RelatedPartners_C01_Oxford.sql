SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_RelatedPartners_C01_Oxford    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_RelatedPartners_C01_Oxford]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_RelatedPartners_C01_Oxford]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_RelatedPartners_C01_Oxford] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will Track the Changes between the Anthem Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/13/2003		

History:	Hung Bui		02/13/2003		Created
			Thuy Bui		08/20/2003		Modified
											Version 2003.7
											Dependent Disenroll Reason
			Thuy Bui		01/12/2004		Modified
											Version 2004.1
			
Notes:		

Sample:

exec 	sp_DATAOUT_RelatedPartners_C01_Oxford 35, 348, -1
*******************************************************************/

DECLARE @vcGroupID varchar(8)

SET @vcGroupID = '00027381'

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 35
	SET @intJobsID 				= 348
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutRelatedPartnersC01OxfordSubscriber
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT	INTO DataOutRelatedPartnersC01OxfordSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProductsID],
		[ProductsEmployerKey],
		[OptionsID],
		[OptionsEmployerKey],
		[CoverageLevelsID],
		[FileDate],
		[GroupCode],
		[SubscriberSSN],
		[Filler1],
		[SubscriberMiddleInitial],
		[SubscriberLastName],
		[SubscriberFirstName],
		[SubscriberDateofBirth],
		[SubscriberDateofHire],
		[SubscriberDateofMarriage],
		[SubscriberNamePrefix],
		[SubscriberGender],
		[SubscriberEffectiveDate],
		[SubscriberCOBRAFlag],
		[SubscriberCOBRAQualifyingEvent],
		[SubscriberCOBRAQualifyingDate],
		[SubscriberCOBRAQualifyingBeneficiary],
		[SubscriberDisabledFlag],
		[Relationship],
		[DependentSSN],
		[Filler2],
		[DependentLastName],
		[DependentFirstName],
		[DependentMiddleInitial],
		[DependentNamePrefix],
		[DependentDateofBirth],
		[DependentGender],
		[DependentEffectiveDate],
		[SubscriberAddressLine1],
		[SubscriberAddressLine2],
		[City],
		[State],
		[Zip],
		[ZipExtension],
		[HomeAreaCode],
		[HomePhoneNumber],
		[Filler3],
		[BusinessAreaCode],
		[BusinessPhoneNumber],
		[Filler4],
		[COBIndicator],
		[COBCompanyName],
		[COBCoverageType],
		[COBPolicyType],
		[COBPolicyNumber],
		[COBEffectiveStartDate],
		[COBEffectiveTermDate],
		[COBGroupIndividual],
		[SubscriberPriorInsuranceName],
		[SubscriberPriorCoverageType],
		[SubscriberPriorPolicyType],
		[SubscriberVerifiedIndicator],
		[SubscriberPolicyNumber],
		[SubscriberPriorEffectiveStartDate],
		[SubscriberPriorEffectiveTermDate],
		[SubscriberPriorGroupIndividual],
		[SubscriberPriorCoverageStatus],
		[DependentDisabledFlag],
		[SubscriberDisenrollReasonCode],
		[Filler5],
		[PrimaryCarePhysicianCode],
		[CurrentPatientIndicatorFlag],
		[PrimaryCarePhysicanCodeDate],
		[PrimaryCareDentisCode],
		[CurrentPatienDentistIndicatorFlag],
		[PrimaryCareDentistCodeDate],
		[OBGYNCode],
		[CurrentPatientOBGYNIndicatorFlag],
		[OBGYNDate],
		[ContractSpecificPackageCode],
		[ContractSpecificChangeFlag],
		[ContractSpecificCodeDate],
		[BillingGroupCode],
		[BillingGroupCodeChangeFlag],
		[BillingGroupCodeDate],
		[ProcessingCode],
		[SubscriberTerminationDate],
		[DependentTerminationDate],
		[DependetnDisenrollReasonCode],
		[Filler6],
		[SubscriberCoverageCode],
		[SubscriberNumberCoveredDependents],
		[CompanyCode],
		[LocationCode],
		[CustomCode1],
		[CustomData1],
		[CustomCode2],
		[CustomData2],
		[CustomCode3],
		[CustomData3],
		[Filler7],
		[OrgField1ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                          					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'E',                                                 			-- [RecordType]
				PC.[ProductsID],                                                -- [ProductsID]
				PROD.[EmployerKey],                                        		-- [ProductsEmployerKey]
				PC.[OptionsID],                                                 -- [OptionsID]
				OPT.[EmployerKey],                                         		-- [OptionsEmployerKey]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelsID]
				GETDATE(),                                                   	-- [FileDate]
				'RP1555',                                                  		-- [GroupCode]
				P.[SSN],                                              			-- [SubscriberSSN]
				Null,                                          					-- [Filler1]
				P.[MiddleName],                                    				-- [SubscriberMiddleInitial]
				P.[LastName],                                         			-- [SubscriberLastName]
				P.[FirstName],                                        			-- [SubscriberFirstName]
				P.[DateofBirth],                                      			-- [SubscriberDateofBirth]
				P.[HireDate],                                       			-- [SubscriberDateofHire]
				Null,                                          					-- [SubscriberDateofMarriage]
				Null,                                          					-- [SubscriberNamePrefix]
				P.[eeGenderID],                                           		-- [SubscriberGender]
				PC.[CoverageBeginDate],                                    		-- [SubscriberEffectiveDate]
				Null,                                          					-- [SubscriberCOBRAFlag]
				Null,                                          					-- [SubscriberCOBRAQualifyingEvent]
				Null,                                          					-- [SubscriberCOBRAQualifyingDate]
				Null,                                          					-- [SubscriberCOBRAQualifyingBeneficiary]
				Null,                                          					-- [SubscriberDisabledFlag]
				'P',                                               				-- [Relationship]
				Null,                                          					-- [DependentSSN]
				Null,                                          					-- [Filler2]
				Null,                                          					-- [DependentLastName]
				Null,                                          					-- [DependentFirstName]
				Null,                                          					-- [DependentMiddleInitial]
				Null,                                          					-- [DependentNamePrefix]
				Null,                                          					-- [DependentDateofBirth]
				Null,                                          					-- [DependentGender]
				Null,                                          					-- [DependentEffectiveDate]
				P.[Address],                                     				-- [SubscriberAddressLine1]
				P.[Address2],                                     				-- [SubscriberAddressLine2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				[ZipExtension] =
					CASE
						WHEN LEN(ISNULL(P.[Zip], '')) = 10 THEN RIGHT(P.[Zip], 4)
						ELSE NULL
					END,                                               			-- [ZipExtension]
				[HomeAreaCode] =
					CASE
						WHEN LEN(ISNULL(P.[HomePhone], '')) >= 12 THEN LEFT(P.[HomePhone], 3)
						ELSE NULL
					END,                                               			-- [HomeAreaCode]
				[HomePhoneNumber] =
					CASE
						WHEN LEN(ISNULL(P.[HomePhone], '')) >= 12 THEN SUBSTRING(P.[HomePhone], 5, 8)
						ELSE NULL
					END,                                               			-- [HomePhoneNumber]
				Null,                                          					-- [Filler3]
				[BusinessAreaCode] =
					CASE
						WHEN LEN(ISNULL(P.[WorkPhone], '')) >= 12 THEN LEFT(P.[WorkPhone], 3)
						ELSE NULL
					END,                                               			-- [BusinessAreaCode]
				[BusinessPhoneNumber] =
					CASE
						WHEN LEN(ISNULL(P.[WorkPhone], '')) >= 12 THEN SUBSTRING(P.[WorkPhone], 5, 8)
						ELSE NULL
					END,                                               			-- [BusinessPhoneNumber]
				Null,                                          					-- [Filler4]
				Null,                                          					-- [COBIndicator]
				Null,                                          					-- [COBCompanyName]
				Null,                                          					-- [COBCoverageType]
				Null,                                          					-- [COBPolicyType]
				Null,                                          					-- [COBPolicyNumber]
				Null,                                          					-- [COBEffectiveStartDate]
				Null,                                          					-- [COBEffectiveTermDate]
				Null,                                          					-- [COBGroupIndividual]
				Null,                                          					-- [SubscriberPriorInsuranceName]
				Null,                                          					-- [SubscriberPriorCoverageType]
				Null,                                          					-- [SubscriberPriorPolicyType]
				Null,                                          					-- [SubscriberVerifiedIndicator]
				Null,                                          					-- [SubscriberPolicyNumber]
				Null,                                          					-- [SubscriberPriorEffectiveStartDate]
				Null,                                          					-- [SubscriberPriorEffectiveTermDate]
				Null,                                          					-- [SubscriberPriorGroupIndividual]
				Null,                                          					-- [SubscriberPriorCoverageStatus]
				Null,                                          					-- [DependentDisabledFlag]
				Null,                                          					-- [SubscriberDisenrollReasonCode]
				Null,                                          					-- [Filler5]
				Null,                                          					-- [PrimaryCarePhysicianCode]
				Null,                                          					-- [CurrentPatientIndicatorFlag]
				Null,                                          					-- [PrimaryCarePhysicanCodeDate]
				Null,                                          					-- [PrimaryCareDentisCode]
				Null,                                          					-- [CurrentPatienDentistIndicatorFlag]
				Null,                                          					-- [PrimaryCareDentistCodeDate]
				Null,                                          					-- [OBGYNCode]
				Null,                                          					-- [CurrentPatientOBGYNIndicatorFlag]
				Null,                                          					-- [OBGYNDate]
				OPT.[EmployerKey],                                				-- [ContractSpecificPackageCode]
				Null,                                          					-- [ContractSpecificChangeFlag]
				Null,                                          					-- [ContractSpecificCodeDate]
				EL.[Name],                                          			-- [BillingGroupCode]
				Null,                                          					-- [BillingGroupCodeChangeFlag]
--				Null,                                          					-- [BillingGroupCodeDate]
				[dbo].[mapMaxDate](CAST(PC.[CoverageBeginDate] AS datetime), CAST(PROD.[ProductPlanStartDate] AS datetime)),	-- [BillingGroupCodeDate]
				Null,                                          					-- [ProcessingCode]
				PC.[CoverageEndDate],                                  			-- [SubscriberTerminationDate]
				Null,                                          					-- [DependentTerminationDate]
				Null,                                          					-- [DependetnDisenrollReasonCode]
				Null,                                          					-- [Filler6]
				PC.[eeCoverageLevelsID],                                        -- [SubscriberCoverageCode]
				Null,                                          					-- [SubscriberNumberCoveredDependents]
				Null,                                          					-- [CompanyCode]
				Null,                                          					-- [LocationCode]
				Null,                                          					-- [CustomCode1]
				Null,                                          					-- [CustomData1]
				Null,                                          					-- [CustomCode2]
				Null,                                          					-- [CustomData2]
				Null,                                          					-- [CustomCode3]
				Null,                                          					-- [CustomData3]
				Null,                                          					-- [Filler7]
				COrg.[EmployerKey],                                          	-- [Filler7]
				Null,                                          					-- [ErrorFlag]
				Null                                          					-- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC	
					ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 
					ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 
					ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
				INNER JOIN cameeCoverageLevels AS CL
					ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
				LEFT JOIN PersonOrgValue45 AS OV
					ON OV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COrg
					ON Corg.[OrgFieldID] = OV.[OrgField1ID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND 	CAST(PROD.[EmployerKey] AS int) = 1								-- Medical
		AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 9 AND 16					-- Oxford choices
		)
		

/************************************************************
--Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutRelatedPartnersC01OxfordSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProductsID],
		[ProductsEmployerKey],
		[OptionsID],
		[OptionsEmployerKey],
		[CoverageLevelsID],
		[FileDate],
		[GroupCode],
		[SubscriberSSN],
		[Filler1],
		[SubscriberMiddleInitial],
		[SubscriberLastName],
		[SubscriberFirstName],
		[SubscriberDateofBirth],
		[SubscriberDateofHire],
		[SubscriberDateofMarriage],
		[SubscriberNamePrefix],
		[SubscriberGender],
		[SubscriberEffectiveDate],
		[SubscriberCOBRAFlag],
		[SubscriberCOBRAQualifyingEvent],
		[SubscriberCOBRAQualifyingDate],
		[SubscriberCOBRAQualifyingBeneficiary],
		[SubscriberDisabledFlag],
		[Relationship],
		[DependentSSN],
		[Filler2],
		[DependentLastName],
		[DependentFirstName],
		[DependentMiddleInitial],
		[DependentNamePrefix],
		[DependentDateofBirth],
		[DependentGender],
		[DependentEffectiveDate],
		[SubscriberAddressLine1],
		[SubscriberAddressLine2],
		[City],
		[State],
		[Zip],
		[ZipExtension],
		[HomeAreaCode],
		[HomePhoneNumber],
		[Filler3],
		[BusinessAreaCode],
		[BusinessPhoneNumber],
		[Filler4],
		[COBIndicator],
		[COBCompanyName],
		[COBCoverageType],
		[COBPolicyType],
		[COBPolicyNumber],
		[COBEffectiveStartDate],
		[COBEffectiveTermDate],
		[COBGroupIndividual],
		[SubscriberPriorInsuranceName],
		[SubscriberPriorCoverageType],
		[SubscriberPriorPolicyType],
		[SubscriberVerifiedIndicator],
		[SubscriberPolicyNumber],
		[SubscriberPriorEffectiveStartDate],
		[SubscriberPriorEffectiveTermDate],
		[SubscriberPriorGroupIndividual],
		[SubscriberPriorCoverageStatus],
		[DependentDisabledFlag],
		[SubscriberDisenrollReasonCode],
		[Filler5],
		[PrimaryCarePhysicianCode],
		[CurrentPatientIndicatorFlag],
		[PrimaryCarePhysicanCodeDate],
		[PrimaryCareDentisCode],
		[CurrentPatienDentistIndicatorFlag],
		[PrimaryCareDentistCodeDate],
		[OBGYNCode],
		[CurrentPatientOBGYNIndicatorFlag],
		[OBGYNDate],
		[ContractSpecificPackageCode],
		[ContractSpecificChangeFlag],
		[ContractSpecificCodeDate],
		[BillingGroupCode],
		[BillingGroupCodeChangeFlag],
		[BillingGroupCodeDate],
		[ProcessingCode],
		[SubscriberTerminationDate],
		[DependentTerminationDate],
		[DependetnDisenrollReasonCode],
		[Filler6],
		[SubscriberCoverageCode],
		[SubscriberNumberCoveredDependents],
		[CompanyCode],
		[LocationCode],
		[CustomCode1],
		[CustomData1],
		[CustomCode2],
		[CustomData2],
		[CustomCode3],
		[CustomData3],
		[Filler7],
		[OrgField1ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                            		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',                                                 			-- [RecordType]
				PC.[ProductsID],                                                -- [ProductsID]
				PROD.[EmployerKey],                                        		-- [ProductsEmployerKey]
				PC.[OptionsID],                                                 -- [OptionsID]
				OPT.[EmployerKey],                                         		-- [OptionsEmployerKey]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelsID]
				GETDATE(),                                                   	-- [FileDate]
				'RP1555',                                                  		-- [GroupCode]
				P.[SSN],                                              			-- [SubscriberSSN]
				Null,                                          					-- [Filler1]
				P.[MiddleName],                                    				-- [SubscriberMiddleInitial]
				P.[LastName],                                         			-- [SubscriberLastName]
				P.[FirstName],                                        			-- [SubscriberFirstName]
				P.[DateofBirth],                                      			-- [SubscriberDateofBirth]
				P.[HireDate],                                       			-- [SubscriberDateofHire]
				Null,                                          					-- [SubscriberDateofMarriage]
				Null,                                          					-- [SubscriberNamePrefix]
				P.[eeGenderID],                                           		-- [SubscriberGender]
				PC.[CoverageBeginDate],                                    		-- [SubscriberEffectiveDate]
				Null,                                          					-- [SubscriberCOBRAFlag]
				Null,                                          					-- [SubscriberCOBRAQualifyingEvent]
				Null,                                          					-- [SubscriberCOBRAQualifyingDate]
				Null,                                          					-- [SubscriberCOBRAQualifyingBeneficiary]
				Null,                                          					-- [SubscriberDisabledFlag]
				D.[eeDependentRelationID],                         				-- [Relationship]
				D.[SSN],                                          				-- [DependentSSN]
				Null,                                          					-- [Filler2]
				D.[LastName],                                  					-- [DependentLastName]
				D.[FirstName],                                 					-- [DependentFirstName]
				D.[MiddleName],                                					-- [DependentMiddleInitial]
				Null,                                          					-- [DependentNamePrefix]
				D.[DateOfBirth],                               					-- [DependentDateofBirth]
				D.[eeGenderID],                                          		-- [DependentGender]
				DC.[CoverageBeginDate],                                         -- [DependentEffectiveDate]
				Null,                                          					-- [SubscriberAddressLine1]
				Null,                                          					-- [SubscriberAddressLine2]
				Null,                                          					-- [City]
				Null,                                          					-- [State]
				Null,                                          					-- [Zip]
				Null,                                          					-- [ZipExtension]
				Null,                                          					-- [HomeAreaCode]
				Null,                                          					-- [HomePhoneNumber]
				Null,                                          					-- [Filler3]
				Null,                                          					-- [BusinessAreaCode]
				Null,                                          					-- [BusinessPhoneNumber]
				Null,                                          					-- [Filler4]
				Null,                                          					-- [COBIndicator]
				Null,                                          					-- [COBCompanyName]
				Null,                                          					-- [COBCoverageType]
				Null,                                          					-- [COBPolicyType]
				Null,                                          					-- [COBPolicyNumber]
				Null,                                          					-- [COBEffectiveStartDate]
				Null,                                          					-- [COBEffectiveTermDate]
				Null,                                          					-- [COBGroupIndividual]
				Null,                                          					-- [SubscriberPriorInsuranceName]
				Null,                                          					-- [SubscriberPriorCoverageType]
				Null,                                          					-- [SubscriberPriorPolicyType]
				Null,                                          					-- [SubscriberVerifiedIndicator]
				Null,                                          					-- [SubscriberPolicyNumber]
				Null,                                          					-- [SubscriberPriorEffectiveStartDate]
				Null,                                          					-- [SubscriberPriorEffectiveTermDate]
				Null,                                          					-- [SubscriberPriorGroupIndividual]
				Null,                                          					-- [SubscriberPriorCoverageStatus]
				Null,                                          					-- [DependentDisabledFlag]
				Null,                                          					-- [SubscriberDisenrollReasonCode]
				Null,                                          					-- [Filler5]
				Null,                                          					-- [PrimaryCarePhysicianCode]
				Null,                                          					-- [CurrentPatientIndicatorFlag]
				Null,                                          					-- [PrimaryCarePhysicanCodeDate]
				Null,                                          					-- [PrimaryCareDentisCode]
				Null,                                          					-- [CurrentPatienDentistIndicatorFlag]
				Null,                                          					-- [PrimaryCareDentistCodeDate]
				Null,                                          					-- [OBGYNCode]
				Null,                                          					-- [CurrentPatientOBGYNIndicatorFlag]
				Null,                                          					-- [OBGYNDate]
				OPT.[EmployerKey],                                				-- [ContractSpecificPackageCode]
				Null,                                          					-- [ContractSpecificChangeFlag]
				Null,                                          					-- [ContractSpecificCodeDate]
				EL.[Name],                                          			-- [BillingGroupCode]
				Null,                                          					-- [BillingGroupCodeChangeFlag]
--				Null,                                          					-- [BillingGroupCodeDate]
				[dbo].[mapMaxDate](CAST(DC.[CoverageBeginDate] AS datetime), CAST(PROD.[ProductPlanStartDate] AS datetime)),	-- [BillingGroupCodeDate]
				Null,                                          					-- [ProcessingCode]
				PC.[CoverageEndDate],                                  			-- [SubscriberTerminationDate]
				DC.[CoverageEndDate],                                          	-- [DependentTerminationDate]
				-- Null,                                          					-- [DependetnDisenrollReasonCode]
				[DependetnDisenrollReasonCode] =
					CASE
						WHEN DC.[CoverageEndDate] IS NULL THEN NULL
						ELSE 'ME16'
					END,                                          				-- [DependetnDisenrollReasonCode]
				Null,                                          					-- [Filler6]
				PC.[eeCoverageLevelsID],                                        -- [SubscriberCoverageCode]
				Null,                                          					-- [SubscriberNumberCoveredDependents]
				Null,                                          					-- [CompanyCode]
				Null,                                          					-- [LocationCode]
				Null,                                          					-- [CustomCode1]
				Null,                                          					-- [CustomData1]
				Null,                                          					-- [CustomCode2]
				Null,                                          					-- [CustomData2]
				Null,                                          					-- [CustomCode3]
				Null,                                          					-- [CustomData3]
				Null,                                          					-- [Filler7]
				COrg.[EmployerKey],                                          	-- [Filler7]
				Null,                                          					-- [ErrorFlag]
				Null                                          					-- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC	
					ON P.[PersonsID] = PC.[PersonsID]
				INNER JOIN Dependents45	D	
					ON P.[PersonsID] = D.[PersonsID]
				INNER JOIN DependentCoverage45 DC 
					ON D.[DependentsID] = DC.[DependentsID]
					AND PC.[PersonsCoverageID] = DC.[PersonsCoverageID]
				INNER JOIN camProducts PROD 
					ON PC.[ProductsID] = PROD.[ProductsID]
				INNER JOIN camOptions OPT 
					ON PC.[OptionsID] = OPT.[OptionsID]
					AND PC.[ProductsID] = OPT.[ProductsID]
				INNER JOIN cameeCoverageLevels AS CL
					ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
				INNER JOIN camEmployerDependentRelation AS DR
					ON DR.[eeDependentRelationID] = D.[eeDependentRelationID]
				LEFT JOIN PersonOrgValue45 AS OV
					ON OV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COrg
					ON Corg.[OrgFieldID] = OV.[OrgField1ID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND 	CAST(PROD.[EmployerKey] AS int) = 1								-- Medical
		AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 9 AND 16					-- Oxford choices
		-- AND		D.[IsBeneficiary] != 1
		)	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

