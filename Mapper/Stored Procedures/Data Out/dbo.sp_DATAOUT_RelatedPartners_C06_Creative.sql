SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_RelatedPartners_C06_Creative    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_RelatedPartners_C06_Creative]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_RelatedPartners_C06_Creative]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_RelatedPartners_C06_Creative] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

DECLARE @vcClientNo varchar(8)

SET @vcClientNo = '2180'

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 35
	SET @intJobsID 				= 362
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE
FROM	DataOutRelatedPartnersC06CreativeSubscriber
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutRelatedPartnersC06CreativeSubscriber --
************************************************************/
INSERT	INTO DataOutRelatedPartnersC06CreativeSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[IncludeInFile],
		[ArchiveData],
		[OrgField1ID],
		[CampusEmployersLocationID],
		[FileType],
		[DepositDate],
		[DateOfBirth],
		[HireDate],
		[TermDate],
		[EmploymentEffectiveDate],
		[ClientNo],
		[DivisionNo],
		[BranchNo],
		[SSN],
		[SSNOriginal],
		[EmployeeNo],
		[FirstName],
		[LastName],
		[MiddleName],
		[Address1],
		[Address2],
		[City],
		[State],
		[PostalCode],
		[Country],
		[HomePhoneNumber],
		[FaxNumber],
		[BankAccountNo],
		[RoutingNo],
		[EmailAddress],
		[ElectionEffectiveDate],
		[ElectionChangeDate],
		[ElectionEndDate],
		[BenefitNo],
		[SubAccountNo],
		[ElectedAmount],
		[DeductionAmount],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				CAST(PROD.[ProductsID] AS varchar),                             -- [CampusProductsID]
				PROD.[EmployerKey],                                         	-- [ProductEmployerKey]
				CAST(OPT.[OptionsID] AS varchar),                               -- [CampusOptionsID]
				OPT.[EmployerKey],                                          	-- [OptionEmployerKey]
				CAST(PC.[eeCoverageLevelsID] AS varchar),                       -- [CampuseeCoverageLevelsID]
				'1',                                                           	-- [IncludeInFile]
				'1',                                                			-- [ArchiveData]
				CORG.[EmployerKey],                             				-- [OrgField1ID]
				EL.[Name],                       								-- [CampusEmployersLocationID]
				'Eligibility',                                                  -- [FileType]
				PROD.[ProductPlanStartDate],                                    -- [DepositDate]
				P.[DateOfBirth],                                                -- [DateOfBirth]
				P.[HireDate],                                                   -- [HireDate]
				P.[TerminationDate],                                            -- [TermDate]
				[EmploymentEffectiveDate] =
					CASE
						WHEN ISNULL(PROD.[ProductPlanStartDate], '') > ISNULL(PC.[CoverageBeginDate], '') THEN PROD.[ProductPlanStartDate]
						ELSE PC.[CoverageBeginDate]
					END,                                    					-- [EmploymentEffectiveDate]
				@vcClientNo,                                                   	-- [ClientNo]
				NULL,                                                      -- [DivisionNo]
				'00',                                                   		-- [BranchNo]
				P.[SSN],                                                        -- [SSN]
				NULL,                                                           -- [SSNOriginal]
				NULL,                                                           -- [EmployeeNo]
				P.[FirstName],                                                  -- [FirstName]
				P.[LastName],                                                   -- [LastName]
				P.[MiddleName],                                                 -- [MiddleName]
				P.[Address],                                                   	-- [Address1]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                 		-- [PostalCode]
				P.[Country],                                                    -- [Country]
				LTRIM(RTRIM(P.[HomePhone])),                                    -- [HomePhoneNumber]
				P.[Fax],                                                  		-- [FaxNumber]
				NULL,                                                           -- [BankAccountNo]
				NULL,                                                           -- [RoutingNo]
				P.[Email],                                               		-- [EmailAddress]
				[ElectionEffectiveDate] =
					CASE
						WHEN ISNULL(PROD.[ProductPlanStartDate], '') > ISNULL(PC.[CoverageBeginDate], '') THEN PROD.[ProductPlanStartDate]
						ELSE PC.[CoverageBeginDate]
					END,                                    					-- [ElectionEffectiveDate]
				PC.[CoverageChangeDate],                                        -- [ElectionChangeDate]
				PC.[CoverageEndDate],                                           -- [ElectionEndDate]
				PROD.[EmployerKey],                                             -- [BenefitNo]
				NULL,                                                           -- [SubAccountNo]
				PC.[GoalAmount],                                              	-- [ElectedAmount]
				CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar),	-- [DeductionAmount]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = 	P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 	AS PC	ON PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD ON PROD.[ProductsID] 		= 	PC.[ProductsID]
				INNER JOIN camOptions 			AS OPT	ON OPT.[ProductsID] 		= 	PC.[ProductsID]
														AND OPT.[OptionsID] 		= 	PC.[OptionsID]
				INNER JOIN PersonOrgValue45 	AS ORG	ON ORG.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS CORG	ON CORG.[OrgFieldID] 		= 	ORG.[OrgField1ID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND 	CAST(PROD.[EmployerKey] AS int) IN (19, 20)						-- FSA
		AND		OPT.[OptOutFlag] = 0
		)


/************************************************************
		DivisionNo
************************************************************/
UPDATE	DO
SET		[DivisionNo] = 
			CASE
				WHEN 	([CampusEmployersLocationID] = 'AFF' AND [OrgField1ID] = 'EEP') OR
						([CampusEmployersLocationID] = 'AEV' AND [OrgField1ID] NOT IN ('RCP', 'PWF', 'LRDEV')) 
						THEN '1'
				WHEN ([CampusEmployersLocationID] = 'AEV' AND [OrgField1ID] IN ('RCP', 'PWF')) 	THEN '2'
				WHEN ([CampusEmployersLocationID] = 'AEV' AND [OrgField1ID] = 'LRDEV') 			THEN '3'
				WHEN ([CampusEmployersLocationID] = 'FPF') 										THEN '4'
				WHEN ([CampusEmployersLocationID] = 'FPK') 										THEN '5'
				ELSE Null	
			END
FROM	DataOutRelatedPartnersC06CreativeSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

