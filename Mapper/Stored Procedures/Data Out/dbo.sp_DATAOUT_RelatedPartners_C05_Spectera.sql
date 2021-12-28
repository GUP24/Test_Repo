SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_RelatedPartners_C05_Spectera    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_RelatedPartners_C05_Spectera]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_RelatedPartners_C05_Spectera]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_RelatedPartners_C05_Spectera] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will Track the Changes between the C05 Spectera Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/13/2003		

History:	Hung Bui		02/13/2003		Created
			Thuy Bui		01/12/2004		Modified
											Version 5
											OrgField1ID
			
Notes:		

Sample:

exec 	sp_DATAOUT_RelatedPartners_C05_Spectera 35, 355, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 35
	SET @intJobsID 				= 355
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE
FROM	DataOutRelatedPartnersC05SpecteraSubscriber
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutRelatedPartnersC05SpecteraSubscriber --
************************************************************/
INSERT	INTO DataOutRelatedPartnersC05SpecteraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[ProductsEmployerKey],
		[OptionsID],
		[OptionsEmployerKey],
		[CoverageLevelsID],
		[EmployeeSSN],
		[Sex],
		[EmployeeStatus],
		[MaritalStatus],
		[EmployeeName],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[HomePhone],
		[WorkPhone],
		[DateOfBirth],
		[HireDate],
		[EffectiveDate],
		[TerminationDate],
		[LocationCode],
		[TierCode],
		[OrgField1ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				PC.[ProductsID],                                                -- [ProductsID]
				PROD.[EmployerKey],                                        		-- [ProductsEmployerKey]
				PC.[OptionsID],                                                 -- [OptionsID]
				OPT.[EmployerKey],                                         		-- [OptionsEmployerKey]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelsID]
				P.[SSN],                                                		-- [EmployeeSSN]
				P.[eeGenderID],                                                 -- [Sex]
				P.[eePersonStatusID],                                          	-- [EmployeeStatus]
				P.[eeMaritalStatusID],                                          -- [MaritalStatus]
				ISNULL(P.[LastName], '') + ', ' + 
					ISNULL(P.[FirstName], '') + ' ' + 
					ISNULL(P.[MiddleName], ''),     							-- [EmployeeName]
				P.[Address],                                                   	-- [Address1]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                                  -- [HomePhone]
				P.[WorkPhone],                                                  -- [WorkPhone]
				P.[DateOfBirth],                                                -- [DateOfBirth]
				P.[HireDate],                                                   -- [HireDate]
				PC.[CoverageBeginDate],                                         -- [EffectiveDate]
				PC.[CoverageEndDate],                                           -- [TerminationDate]
				EL.[Name],                                               		-- [LocationCode]
				PC.[eeCoverageLevelsID],                                        -- [TierCode]
				COrg.[EmployerKey],                                          	-- [Filler7]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC			ON 	PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts PROD 			ON 	PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT			ON 	OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				LEFT JOIN PersonOrgValue45 AS OV		ON 	OV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COrg	ON Corg.[OrgFieldID] = OV.[OrgField1ID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND 	CAST(PROD.[EmployerKey] AS int) = 3								-- Vision
		AND		OPT.[OptOutFlag] = 0											-- Please do not include opt out records. 
																				-- Only include records where product id=3 and option id=1.
--		AND		P.[eePersonStatusID] = 14										-- Active Employees Only
		)
		

--Purge the data for the load
DELETE
FROM	DataOutRelatedPartnersC05SpecteraDependent
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutRelatedPartnersC05SpecteraDependent --
************************************************************/
INSERT	INTO DataOutRelatedPartnersC05SpecteraDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[ProductsEmployerKey],
		[OptionsID],
		[OptionsEmployerKey],
		[CoverageLevelsID],
		[EmployeeSSN],
		[EffectiveDate],
		[DateOfBirth],
		[TerminationDate],
		[DependentName],
		[Sex],
		[DependentSSN],
		[HandicapCode],
		[StudentCode],
		[RelationshipCode],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				PC.[ProductsID],                                                -- [ProductsID]
				PROD.[EmployerKey],                                        		-- [ProductsEmployerKey]
				PC.[OptionsID],                                                	-- [OptionsID]
				OPT.[EmployerKey],                                         		-- [OptionsEmployerKey]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelsID]
				P.[SSN],                                                		-- [EmployeeSSN]
				DC.[CoverageBeginDate],                                         -- [EffectiveDate]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				DC.[CoverageEndDate],                                           -- [TerminationDate]
				ISNULL(D.[LastName], '') + ', ' + 
				ISNULL(D.[FirstName], '') + ' ' + 
				ISNULL(D.[MiddleName], ''),     								-- [DependentName]
				D.[eeGenderID],                                                 -- [Sex]
				D.[SSN],                                               			-- [DependentSSN]
				[HandicapCode] =
					CASE
						WHEN [eeDependentStatusID] IN (2, 4) THEN 'Y'
						ELSE 'N'
					END,                                               			-- [HandicapCode]
				[StudentCode] =
					CASE
						WHEN [eeDependentStatusID] IN (3, 4) THEN 'Y'
						ELSE 'N'
					END,                                                		-- [StudentCode]
				[RelationshipCode] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN
							CASE
								WHEN D.[eeGenderID] = 2 THEN 'W'
								WHEN D.[eeGenderID] = 1 THEN 'H'
								ELSE Null
							END
						WHEN D.[eeDependentRelationID] = 1 THEN
							CASE
								WHEN D.[eeGenderID] = 2 THEN 'D'
								WHEN D.[eeGenderID] = 1 THEN 'S'
								ELSE Null
							END
						WHEN D.[eeDependentRelationID] = 8 THEN 'P'
						ELSE 'A'
					END,                                           				-- [RelationshipCode]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC		ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD 			ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents45	AS D			ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC 	ON DC.[DependentsID] = D.[DependentsID]
														AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND 	CAST(PROD.[EmployerKey] AS int) = 3								-- Vision
		AND		OPT.[OptOutFlag] = 0											-- Please do not include opt out records. 
																				-- Only include records where product id=3 and option id=1.
--		AND		P.[eePersonStatusID] = 14										-- Active Employees Only
		)

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

