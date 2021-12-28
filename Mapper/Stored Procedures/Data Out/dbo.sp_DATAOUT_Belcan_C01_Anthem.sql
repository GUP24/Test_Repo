SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Belcan_C01_Anthem    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Belcan_C01_Anthem]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Belcan_C01_Anthem]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_Belcan_C01_Anthem] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

DECLARE @vcGroupID varchar(8)

SET @vcGroupID = '00027381'

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 260
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutBelcanC01AnthemSubscriber
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT	INTO DataOutBelcanC01AnthemSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationDate],
		[eeCoverageLevelsID],
		[ID],
		[GroupID],
		[LastName],
		[FirstName],
		[MiddleName],
		[OriginalEffectiveDate],
		[Status],
		[EmployeeID],
		[HireDate],
		[FamilyIndicator],
		[Address],
		[Address2],
		[Address3],
		[City],
		[State],
		[Zip],
		[County],
		[HomePhone],
		[ClassEffectiveDate],
		[EligibilityDate],
		[EligibilityType],
		[MedicalPlan],
		[MedicalCoverageLevel],
		[DentalPlan],
		[DentalCoverageLevel],
		[VisionPlan],
		[VisionCoverageLevel],
		[LifePlan],
		[LifeCoverageLevel],
		[EligibilityReason],
		[RelationshipEffectiveDate],
		[EmployerLocationName],
		[MemberRelationship],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleName],
		[MemberOriginalEffectiveDate],
		[MemberSSN],
		[MemberSex],
		[MemberDateOfBirth],
		[MemberWorkPhone],
		[MemberWorkPhoneExtension],
		[MemberStatus],
		[MemberMaritalStatus],
		[MemberHealthInsuranceCarrierNumber],
		[MemberCOBIndicator],
		[MemberEligibilityDate],
		[MemberEligibilityReason],
		[MemberEligibilityType],
		[MemberPrimaryCareEffectiveDate],
		[PCPSelectionOverrideReason],
		[PCPProviderID],
		[MemberIsAStudent],
		[MemberIsAHandicap],
		[MemberPreexistingEffectiveDate],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT
			P.[mapEmployersID],                                             -- [mapEmployersID]
			P.[mapJobsID],                                                  -- [mapJobsID]
			P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
			--[RecordID],                                                   -- [RecordID]
			P.[PersonsID],                                                  -- [PersonsID]
			P.[MapperID],                                              		-- [PersonsMapperID]
			Null,					                                        -- [DependentsMapperID]
			P.[MapperID],                                                   -- [MapperID]
			PC.[CoverageBeginDate],											-- [CoverageBeginDate],
			PC.[CoverageChangeDate],										-- [CoverageChangeDate],
			PC.[CoverageEndDate],											-- [CoverageEndDate],
			P.[TerminationDate],											-- [TerminationDate],
			PC.[eeCoverageLevelsID],										-- [eeCoverageLevelsID],
			P.[SSN],                                                        -- [ID]
			@vcGroupID,                                                     -- [GroupID]
			P.[LastName],                                                   -- [LastName]
			P.[FirstName],                                                  -- [FirstName]
			[MiddleName] =
				CASE
					WHEN LEN(LTRIM(RTRIM(P.[MiddleName]))) > 1 THEN LEFT(P.[MiddleName], 1)
					ELSE P.[MiddleName]
				END,                                        				-- [MiddleName]
			Null,					                                        -- [OriginalEffectiveDate]
			[Status] =
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN 'ACTI'
					ELSE 'TERM'
				END,                          								-- [Status]
			Null,					                                        -- [EmployeeID]
			CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
			CAST(CL.[eeCoverageLevelsID] AS varchar),                       -- [FamilyIndicator]
			P.[Address],                                                    -- [Address]
			P.[Address2],                                                   -- [Address2]
			Null,					                                        -- [Address3]
			P.[City],                                                       -- [City]
			P.[State],                                                      -- [State]
			P.[Zip],                                                        -- [Zip]
			P.[County],                                                     -- [County]
			P.[HomePhone],                                                  -- [HomePhone]
			Null,					                                        -- [ClassEffectiveDate]
			[EligibilityDate] = ISNULL(PC.[CoverageEndDate], PC.[CoverageChangeDate]),	-- [EligibilityDate]
			[EligibilityType] = 
				CASE
					WHEN PC.[CoverageEndDate] IS NOT NULL THEN 'TM'
					WHEN PC.[CarrierStartDate] = PC.[CoverageBeginDate] THEN 'SL'
					ELSE 'CH'
				END,                                            			-- [EligibilityType]
			OPT.[EmployerKey],                                              -- [MedicalPlan]
			CAST(CL.[eeCoverageLevelsID] AS varchar),                       -- [MedicalCoverageLevel]
			Null,					                                        -- [DentalPlan]
			Null,					                                        -- [DentalCoverageLevel]
			Null,					                                        -- [VisionPlan]
			Null,					                                        -- [VisionCoverageLevel]
			Null,					                                        -- [LifePlan]
			Null,					                                        -- [LifeCoverageLevel]
			Null,					                                        -- [EligibilityReason]
			Null,					                                        -- [RelationshipEffectiveDate]
			SUBSTRING(EL.[EmployerKey], 2, LEN(EL.[EmployerKey]) - 1), 		-- [EmployerLocationName]
			'M',                                      						-- [MemberRelationship]
			P.[LastName],                                             		-- [MemberLastName]
			P.[FirstName],                                            		-- [MemberFirstName]
			[MiddleName] =
				CASE
					WHEN LEN(LTRIM(RTRIM(P.[MiddleName]))) > 1 THEN LEFT(P.[MiddleName], 1)
					ELSE P.[MiddleName]
				END,                                        				-- [MemberMiddleName]
			Null,					                                        -- [MemberOriginalEffectiveDate]
			P.[SSN],                                                  		-- [MemberSSN]
			P.[eeGenderID],                                                 -- [MemberSex]
			P.[DateOfBirth],                                          		-- [MemberDateOfBirth]
			P.[WorkPhone],                                            		-- [MemberWorkPhone]
			P.[WorkPhone],                                   				-- [MemberWorkPhoneExtension]
			[MemberStatus] =
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN 'ACTI'
					ELSE NULL
				END,                          								-- [MemberStatus]
			P.[eeMaritalStatusID],                                        	-- [MemberMaritalStatus]
			Null,                         									-- [MemberHealthInsuranceCarrierNumber]
			'U',                         									-- [MemberCOBIndicator]
			[MemberEligibilityDate] = ISNULL(PC.[CoverageEndDate], PC.[CoverageChangeDate]),	-- [MemberEligibilityDate]
			Null,                         									-- [MemberEligibilityReason]
			[MemberEligibilityType] =
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN NULL
					ELSE 'TM'
				END,                                      					-- [MemberEligibilityType]
			Null,                                            				-- [MemberPrimaryCareEffectiveDate]
			Null,                         									-- [PCPSelectionOverrideReason]
			Null,                         									-- [PCPProviderID]
			'N', 			                                            	-- [MemberIsAStudent]
			[MemberIsAHandicap] = 
				CASE
					WHEN P.[HandiCapStatus] = 1 THEN 'Y'
					ELSE 'N'
				END,                                          				-- [MemberIsAHandicap]
			Null,                         									-- [MemberPreexistingEffectiveDate]
			Null,                         									-- [ErrorFlag]
			Null                         									-- [ActionFlag]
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
	WHERE 	P.mapJobsID = @intJobsID
	AND		EL.[LocationFlag] = 0
	AND 	CAST(PROD.[EmployerKey] AS int) = 1								-- Medical
	AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2					-- Anthem choices
)
		

/************************************************************
--Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutBelcanC01AnthemSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationDate],
		[eeCoverageLevelsID],
		[ID],
		[GroupID],
		[LastName],
		[FirstName],
		[MiddleName],
		[OriginalEffectiveDate],
		[Status],
		[EmployeeID],
		[HireDate],
		[FamilyIndicator],
		[Address],
		[Address2],
		[Address3],
		[City],
		[State],
		[Zip],
		[County],
		[HomePhone],
		[ClassEffectiveDate],
		[EligibilityDate],
		[EligibilityType],
		[MedicalPlan],
		[MedicalCoverageLevel],
		[DentalPlan],
		[DentalCoverageLevel],
		[VisionPlan],
		[VisionCoverageLevel],
		[LifePlan],
		[LifeCoverageLevel],
		[EligibilityReason],
		[RelationshipEffectiveDate],
		[EmployerLocationName],
		[MemberRelationship],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleName],
		[MemberOriginalEffectiveDate],
		[MemberSSN],
		[MemberSex],
		[MemberDateOfBirth],
		[MemberWorkPhone],
		[MemberWorkPhoneExtension],
		[MemberStatus],
		[MemberMaritalStatus],
		[MemberHealthInsuranceCarrierNumber],
		[MemberCOBIndicator],
		[MemberEligibilityDate],
		[MemberEligibilityReason],
		[MemberEligibilityType],
		[MemberPrimaryCareEffectiveDate],
		[PCPSelectionOverrideReason],
		[PCPProviderID],
		[MemberIsAStudent],
		[MemberIsAHandicap],
		[MemberPreexistingEffectiveDate],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT
			P.[mapEmployersID],                                             -- [mapEmployersID]
			P.[mapJobsID],                                                  -- [mapJobsID]
			P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
			--[RecordID],                                                   -- [RecordID]
			P.[PersonsID],                                                  -- [PersonsID]
			P.[MapperID],                                              		-- [PersonsMapperID]
			D.[MapperID],					                                -- [DependentsMapperID]
			D.[MapperID],                                                   -- [MapperID]
			DC.[CoverageBeginDate],											-- [CoverageBeginDate],
			DC.[CoverageChangeDate],										-- [CoverageChangeDate],
			DC.[CoverageEndDate],											-- [CoverageEndDate],
			P.[TerminationDate],											-- [TerminationDate],
			PC.[eeCoverageLevelsID],										-- [eeCoverageLevelsID],
			P.[SSN],                                                        -- [ID]
			@vcGroupID,                                                     -- [GroupID]
			P.[LastName],                                                   -- [LastName]
			P.[FirstName],                                                  -- [FirstName]
			[MiddleName] =
				CASE
					WHEN LEN(LTRIM(RTRIM(P.[MiddleName]))) > 1 THEN LEFT(P.[MiddleName], 1)
					ELSE P.[MiddleName]
				END,                                        				-- [MiddleName]
			Null,					                                        -- [OriginalEffectiveDate]
			[Status] =
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN 'ACTI'
					ELSE 'TERM'
				END,                          								-- [Status]
			Null,					                                        -- [EmployeeID]
			CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
			CAST(CL.[eeCoverageLevelsID] AS varchar),                       -- [FamilyIndicator]
			P.[Address],                                                    -- [Address]
			P.[Address2],                                                   -- [Address2]
			Null,					                                        -- [Address3]
			P.[City],                                                       -- [City]
			P.[State],                                                      -- [State]
			P.[Zip],                                                        -- [Zip]
			P.[County],                                                     -- [County]
			P.[HomePhone],                                                  -- [HomePhone]
			Null,					                                        -- [ClassEffectiveDate]
			[EligibilityDate] = ISNULL(PC.[CoverageEndDate], PC.[CoverageChangeDate]),	-- [EligibilityDate]
			Null,					                                        -- [EligibilityType]
			OPT.[EmployerKey],                                              -- [MedicalPlan]
			CAST(CL.[eeCoverageLevelsID] AS varchar),                       -- [MedicalCoverageLevel]
			Null,					                                        -- [DentalPlan]
			Null,					                                        -- [DentalCoverageLevel]
			Null,					                                        -- [VisionPlan]
			Null,					                                        -- [VisionCoverageLevel]
			Null,					                                        -- [LifePlan]
			Null,					                                        -- [LifeCoverageLevel]
			Null,					                                        -- [EligibilityReason]
			Null,					                                        -- [RelationshipEffectiveDate]
			SUBSTRING(EL.[EmployerKey], 2, LEN(EL.[EmployerKey]) - 1), 		-- [EmployerLocationName]
			D.[eeDependentRelationID],                                      -- [MemberRelationship]
			D.[LastName],                                             		-- [MemberLastName]
			D.[FirstName],                                            		-- [MemberFirstName]
			[MiddleName] =
				CASE
					WHEN LEN(LTRIM(RTRIM(D.[MiddleName]))) > 1 THEN LEFT(D.[MiddleName], 1)
					ELSE D.[MiddleName]
				END,                                        				-- [MemberMiddleName]
			Null,					                                        -- [MemberOriginalEffectiveDate]
			D.[SSN],                                                  		-- [MemberSSN]
			D.[eeGenderID],                                                 -- [MemberSex]
			D.[DateOfBirth],                                          		-- [MemberDateOfBirth]
			D.[WorkPhone],                                            		-- [MemberWorkPhone]
			D.[WorkPhone],                                   				-- [MemberWorkPhoneExtension]
			[MemberStatus] =
				CASE
					WHEN DC.[CoverageEndDate] IS NULL THEN 'ACTI'
					ELSE NULL
				END,                          								-- [MemberStatus]
			Null,					                                        -- [MemberMaritalStatus]
			Null,                         									-- [MemberHealthInsuranceCarrierNumber]
			Null,                         									-- [MemberCOBIndicator]
			[MemberEligibilityDate] = ISNULL(DC.[CoverageEndDate], DC.[CoverageChangeDate]),	-- [MemberEligibilityDate]
			Null,                         									-- [MemberEligibilityReason]
			[MemberEligibilityType] =
				CASE
					WHEN DC.[CoverageEndDate] IS NULL THEN NULL
					ELSE 'TM'
				END,                                      					-- [MemberEligibilityType]
			Null,                                            				-- [MemberPrimaryCareEffectiveDate]
			Null,                         									-- [PCPSelectionOverrideReason]
			Null,                         									-- [PCPProviderID]
			Null, 			                                            	-- [MemberIsAStudent]
			[MemberIsAHandicap] = 
				CASE
					WHEN D.[eeDependentStatusID] IN (2, 4) THEN 'Y'
					ELSE 'N'
				END,                                          				-- [MemberIsAHandicap]
			Null,                         									-- [MemberPreexistingEffectiveDate]
			Null,                         									-- [ErrorFlag]
			Null                         									-- [ActionFlag]
	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL
				ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN PersonCoverage45 PC	
				ON P.PersonsID = PC.PersonsID
			INNER JOIN Dependents45	D	
				ON P.PersonsID = D.PersonsID
			INNER JOIN DependentCoverage45 DC 
				ON D.DependentsID = DC.DependentsID
				AND PC.PersonsCoverageID = DC.PersonsCoverageID
			INNER JOIN camProducts PROD 
				ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 
				ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
			INNER JOIN cameeCoverageLevels AS CL
				ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
	WHERE 	P.mapJobsID = @intJobsID
	AND		EL.[LocationFlag] = 0
	AND 	CAST(PROD.[EmployerKey] AS int) = 1								-- Medical
	AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2					-- Anthem choices
	AND		D.IsBeneficiary != 1
)	


-- Update work phone and work phone extension fields
UPDATE	DO
SET		[MemberWorkPhone] = LEFT([MemberWorkPhone], 12)
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE 	mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM([MemberWorkPhone]))) > 12


UPDATE	DO
SET		[MemberWorkPhoneExtension] = NULL
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE 	mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM([MemberWorkPhoneExtension]))) = 12


UPDATE	DO
SET		[MemberWorkPhoneExtension] = SUBSTRING([MemberWorkPhoneExtension], 13, LEN(MemberWorkPhoneExtension) - 12)
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE 	mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM([MemberWorkPhoneExtension]))) > 12


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

