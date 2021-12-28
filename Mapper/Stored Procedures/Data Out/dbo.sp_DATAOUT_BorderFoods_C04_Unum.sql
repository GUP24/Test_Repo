SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BorderFoods_C04_Unum]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BorderFoods_C04_Unum]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BorderFoods_C04_Unum] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/05/2003

History:	Hung Bui		02/05/2003		Created

Notes:		

Sample:

exec 	sp_DATAOUT_BorderFoods_C04_Unum	29, 341, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 341
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE
FROM	DataOutBorderFoodsC04UNUMLife
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutBorderFoodsC04UNUMLife --
************************************************************/
INSERT	INTO DataOutBorderFoodsC04UNUMLife(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ACF2IDCurrentUser],
		[EmailAddressCurrentUser],
		[PolicyNumber],
		[Division],
		[MemberID],
		[Address1],
		[Address2],
		[City],
		[State],
		[Country],
		[Zip],
		[EmailAddressofMember],
		[Filler13],
		[DivisionQualifier1],
		[DivisionQualifier2],
		[DivisionQualifier3],
		[DivisionQualifier4],
		[DivisionQualifier5],
		[PriorDivisionQualifier1],
		[PriorDivisionQualifier2],
		[PriorDivisionQualifier3],
		[PriorDivisionQualifier4],
		[PriorDivisionQualifier5],
		[PriorDivision],
		[Filler25],
		[DateofHire],
		[Salary],
		[SalaryMode],
		[HourWorked],
		[TerminationDate],
		[TerminationReason],
		[Filler32],
		[NewMemberID],
		[EEFirstName],
		[EEMiddleName],
		[EELastName],
		[EENameSuffix],
		[EEGender],
		[EEBirthDate],
		[EEMaritalStatus],
		[SpouseFirstName],
		[SpouseGender],
		[SpouseBirthDate],
		[SpouseSSN],
		[TobaccoUse],
		[TobaccoChangeDate],
		[LanguagePreference],
		[TaxExemptCode],
		[Filler49],
		[PayrollQualifier1],
		[PayrollQualifier2],
		[PayrollQualifier3],
		[PayrollQualifier4],
		[PayrollQualifier5],
		[PayrollFrequency],
		[PayrollDeductionStartDate],
		[PayrollCoverageStartDate],
		[Filler58],
		[EligibilityGroupQualifier1],
		[EligibilityGroupQualifier2],
		[EligibilityGroupQualifier3],
		[EligibilityGroupQualifier4],
		[EligibilityGroupQualifier5],
		[Class],
		[SignatureDate],
		[EffectiveDate],
		[SpouseCoverage],
		[ChildCoverage],
		[Fille69],
		[PersonCovered_1],
		[Product_1],
		[BenefitQualifier3_1],
		[BenefitQualifier4_1],
		[BenefitQualifier5_1],
		[BenefitEffectiveDate_1],
		[BenefitQualifyingDate_1],
		[BenefitSignatureDate_1],
		[BenefitTerminationDate_1],
		[BenefitTerminationReason_1],
		[BenefitSectionAmount_1],
		[BenefitSelection_1],
		[Filler82],
		[PersonCovered_2],
		[Product_2],
		[BenefitQualifier3_2],
		[BenefitQualifier4_2],
		[BenefitQualifier5_2],
		[BenefitEffectiveDate_2],
		[BenefitQualifyingDate_2],
		[BenefitSignatureDate_2],
		[BenefitTerminationDate_2],
		[BenefitTerminationReason_2],
		[BenefitSelectionAmount_2],
		[BenefitSelection_2],
		[Filler94],
		[PersonCovered_3],
		[Product_3],
		[BenefitQualifier3_3],
		[BenefitQualifier4_3],
		[BenefitQualifier5_3],
		[BenefitEffectiveDate_3],
		[BenefitQualifyingDate_3],
		[BenefitSignatureDate_3],
		[BenefitTerminationDate_3],
		[BenefitTerminationReason_3],
		[BenefitSelectionAmount_3],
		[BenefitSelection_3],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.PersonsID,                                                    -- [PersonsID]
				P.MapperID,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.MapperID,                                                     -- [MapperID]
				NULL,                                            -- [ACF2IDCurrentUser]
				NULL,                                      -- [EmailAddressCurrentUser]
				NULL,                                                 -- [PolicyNumber]
				EL.EmployerKey,                                                     -- [Division]
				P.SSN,                                                     -- [MemberID]
				NULL,--P.Address,                                                     -- [Address1]
				NULL,--P.Address2,                                                     -- [Address2]
				NULL,--P.City,                                                         -- [City]
				NULL,--P.State,                                                        -- [State]
				NULL,--P.Country,                                                      -- [Country]
				NULL,--P.Zip,                                                          -- [Zip]
				NULL,--P.Email,                                         -- [EmailAddressofMember]
				NULL,                                                     -- [Filler13]
				NULL,                                           -- [DivisionQualifier1]
				NULL,                                           -- [DivisionQualifier2]
				NULL,                                           -- [DivisionQualifier3]
				NULL,                                           -- [DivisionQualifier4]
				NULL,                                           -- [DivisionQualifier5]
				NULL,                                      -- [PriorDivisionQualifier1]
				NULL,                                      -- [PriorDivisionQualifier2]
				NULL,                                      -- [PriorDivisionQualifier3]
				NULL,                                      -- [PriorDivisionQualifier4]
				NULL,                                      -- [PriorDivisionQualifier5]
				NULL,                                                -- [PriorDivision]
				NULL,                                                     -- [Filler25]
				P.HireDate,                                                   -- [DateofHire]
				CAST(PSV.Salary3Value as varchar),                                                       -- [Salary]
				NULL,                                                   -- [SalaryMode]
				NULL,                                                   -- [HourWorked]
				PC.CoverageEndDate,                                              -- [TerminationDate]
				P.eePersonStatusID,                                            -- [TerminationReason]
				NULL,                                                     -- [Filler32]
				NULL,                                                  -- [NewMemberID]
				P.FirstName,                                                  -- [EEFirstName]
				P.MiddleName,                                                 -- [EEMiddleName]
				P.LastName,                                                   -- [EELastName]
				P.NameSuffix,                                                 -- [EENameSuffix]
				P.eeGenderID,                                                     -- [EEGender]
				P.DateOfBirth,                                                  -- [EEBirthDate]
				P.eeMaritalStatusID,                                              -- [EEMaritalStatus]
				NULL,                                              -- [SpouseFirstName]
				NULL,                                                 -- [SpouseGender]
				NULL,                                              -- [SpouseBirthDate]
				NULL,                                                    -- [SpouseSSN]
				NULL,                                                   -- [TobaccoUse]
				NULL,                                            -- [TobaccoChangeDate]
				NULL,                                           -- [LanguagePreference]
				NULL,                                                -- [TaxExemptCode]
				NULL,                                                     -- [Filler49]
				NULL,                                            -- [PayrollQualifier1]
				NULL,                                            -- [PayrollQualifier2]
				NULL,                                            -- [PayrollQualifier3]
				NULL,                                            -- [PayrollQualifier4]
				NULL,                                            -- [PayrollQualifier5]
				NULL,                                             -- [PayrollFrequency]
				NULL,                                    -- [PayrollDeductionStartDate]
				NULL,                                     -- [PayrollCoverageStartDate]
				NULL,                                                     -- [Filler58]
				NULL,                                   -- [EligibilityGroupQualifier1]
				NULL,                                   -- [EligibilityGroupQualifier2]
				NULL,                                   -- [EligibilityGroupQualifier3]
				NULL,                                   -- [EligibilityGroupQualifier4]
				NULL,                                   -- [EligibilityGroupQualifier5]
				NULL,                                                        -- [Class]
				NULL,                                             -- [SignatureDate]
				NULL,                                                -- [EffectiveDate]
				'',                                               -- [SpouseCoverage]
				'',                                                -- [ChildCoverage]
				NULL,                                                      -- [Fille69]
				NULL,                                              -- [PersonCovered_1]
				NULL,                                                    -- [Product_1]
				NULL,                                          -- [BenefitQualifier3_1]
				NULL,                                          -- [BenefitQualifier4_1]
				NULL,                                          -- [BenefitQualifier5_1]
				NULL,                                       -- [BenefitEffectiveDate_1]
				NULL,                                      -- [BenefitQualifyingDate_1]
				NULL,                                       -- [BenefitSignatureDate_1]
				NULL,                                     -- [BenefitTerminationDate_1]
				NULL,                                   -- [BenefitTerminationReason_1]
				NULL,                                       -- [BenefitSectionAmount_1]
				NULL,                                           -- [BenefitSelection_1]
				NULL,                                                     -- [Filler82]
				NULL,                                              -- [PersonCovered_2]
				NULL,                                                    -- [Product_2]
				NULL,                                          -- [BenefitQualifier3_2]
				NULL,                                          -- [BenefitQualifier4_2]
				NULL,                                          -- [BenefitQualifier5_2]
				NULL,                                       -- [BenefitEffectiveDate_2]
				NULL,                                      -- [BenefitQualifyingDate_2]
				NULL,                                       -- [BenefitSignatureDate_2]
				NULL,                                     -- [BenefitTerminationDate_2]
				NULL,                                   -- [BenefitTerminationReason_2]
				NULL,                                     -- [BenefitSelectionAmount_2]
				NULL,                                           -- [BenefitSelection_2]
				NULL,                                                     -- [Filler94]
				NULL,                                              -- [PersonCovered_3]
				NULL,                                                   -- [Product_3]
				NULL,                                          -- [BenefitQualifier3_3]
				NULL,                                          -- [BenefitQualifier4_3]
				NULL,                                          -- [BenefitQualifier5_3]
				NULL,                                       -- [BenefitEffectiveDate_3]
				NULL,                                      -- [BenefitQualifyingDate_3]
				NULL,                                       -- [BenefitSignatureDate_3]
				NULL,                                     -- [BenefitTerminationDate_3]
				NULL,                                   -- [BenefitTerminationReason_3]
				NULL,                                     -- [BenefitSelectionAmount_3]
				NULL,                                           -- [BenefitSelection_3]
				NULL,                                  			  -- [CampusProductsID]
				NULL,                             				-- [ProductEmployerKey]
				NULL,                                    		   -- [CampusOptionsID]
				NULL,                               			 -- [OptionEmployerKey]
				NULL,                  					  -- [CampuseeCoverageLevelsID]
				NULL,                                                    -- [ErrorFlag]
				NULL                                                    -- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN PersonSalaryValue50 PSV		ON P.PersonsID = PSV.PersonsID
		WHERE	PROD.EmployerKey IN ('14','16','18')
		AND		OPT.OptOutFlag = 0
		)


-- Product 14 - EE Life
UPDATE	DO
SET		[TobaccoUse]					= OPT.EmployerKey,
		[TobaccoChangeDate]				= PC.CoverageChangeDate,
		[PersonCovered_1] 				= 'Member',
		[Product_1]						= 'Life',
--		[BenefitEffectiveDate_1]		= PC.CoverageChangeDate,
		[BenefitEffectiveDate_1]		= PC.CoverageCostChangeDate,
		[BenefitQualifyingDate_1]		= NULL,
--		[BenefitSignatureDate_1]		= PC.EventDate,
		[BenefitSignatureDate_1]		= PC.AssignmentDate,
		[BenefitTerminationDate_1]		= PC.CoverageEndDate,
		[BenefitTerminationReason_1]	= P.eePersonStatusID,
--		[BenefitSectionAmount_1]		= PC.Volume
		[BenefitSectionAmount_1]		= ISNULL(PPC.Volume, PC.Volume)
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P					ON DO.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
												AND OPT.[OptionsID] = PC.[OptionsID]
		LEFT JOIN PendingPersCoverage50 PPC		ON PC.PersonsCoverageID = PPC.PersonsCoverageID
WHERE	DO.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '14'
AND		OPT.OptOutFlag = 0
		

--Product 16 - Spouse Life
UPDATE	DO
SET		[SpouseFirstName]			= D.FirstName,
		[SpouseGender]				= D.eeGenderID,
		[SpouseBirthDate]			= D.DateOfBirth,
		[SpouseSSN]					= D.SSN,
		[SpouseCoverage]			= 'Y',
		[PersonCovered_2]			= 'Spouse',
		[Product_2]					= 'Life',
--		[BenefitEffectiveDate_2]	= PC.CoverageBeginDate,
		[BenefitEffectiveDate_2]	= PC.CoverageCostChangeDate,
		[BenefitQualifyingDate_2]	= NULL,
--		[BenefitSignatureDate_2]	= PC.EventDate,
		[BenefitSignatureDate_2]		= PC.AssignmentDate,
		[BenefitTerminationDate_2]	= PC.CoverageEndDate,
		[BenefitTerminationReason_2]	= P.eePersonStatusID,
		[BenefitSelectionAmount_2]	= ISNULL(PPC.Volume, PC.Volume)
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P					ON DO.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
												AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents50	D				ON P.PersonsID = D.PersonsID
		INNER JOIN cameeDependentRelation REL	ON D.eeDependentRelationID = REL.eeDependentRelationID
		LEFT JOIN PendingPersCoverage50 PPC		ON PC.PersonsCoverageID = PPC.PersonsCoverageID
WHERE	DO.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '16'
AND		OPT.OptOutFlag = 0
AND		REL.RelationType in (2,3)

--Product 18
UPDATE	DO
SET		[PersonCovered_3]				= 'Child',
		[Product_3]						= 'Life',
--		[BenefitEffectiveDate_3]		= PC.CoverageBeginDate,
		[BenefitEffectiveDate_3]		= PC.CoverageCostChangeDate,
		[BenefitQualifyingDate_3]		= NULL,
--		[BenefitSignatureDate_3] 		= PC.EventDate,
		[BenefitSignatureDate_3]		= PC.AssignmentDate,
		[BenefitTerminationDate_3]		= PC.CoverageEndDate,
		[BenefitTerminationReason_3]	= P.eePersonStatusID,
		[BenefitSelectionAmount_3]		= ISNULL(PPC.Volume, PC.Volume)
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P					ON DO.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
												AND OPT.[OptionsID] = PC.[OptionsID]
		LEFT JOIN PendingPersCoverage50 PPC		ON PC.PersonsCoverageID = PPC.PersonsCoverageID
WHERE	DO.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '18'
AND		OPT.OptOutFlag = 0

UPDATE	DO
SET		[ChildCoverage]			= 'Y'
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P					ON DO.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
												AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.mapJobsID = @intJobsID
--AND		PROD.EmployerKey IN ('17','18')
AND		PROD.EmployerKey = '18'
AND		OPT.OptOutFlag = 0



UPDATE	DO
SET		[SignatureDate]	= (
--			SELECT MAX(PC.EventDate) 
			SELECT MAX(PC.AssignmentDate) 
			FROM	Persons50 P					
					INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
					INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
					INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
															AND OPT.[OptionsID] = PC.[OptionsID]
			WHERE	P.PersonsID = DO.PersonsID
--			AND		PROD.EmployerKey IN ('14','16','17','18')
			AND		PROD.EmployerKey IN ('14','16','18') -- Remove Product 17
			AND		OPT.OptOutFlag = 0

			)
FROM	DataOutBorderFoodsC04UNUMLife DO
WHERE	DO.mapJobsID = @intJobsID

/*******************************
Get the Max Date from the Products
*******************************/
UPDATE	DO
SET		[EffectiveDate]	= (
			SELECT MAX(PC.CoverageChangeDate) 
			FROM	Persons50 P					
					INNER JOIN PersonCoverage50 PC			ON P.PersonsID = PC.PersonsID
					INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
					INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
															AND OPT.[OptionsID] = PC.[OptionsID]
			WHERE	P.PersonsID = DO.PersonsID
			AND		PROD.EmployerKey IN ('14','16','18')
			AND		OPT.OptOutFlag = 0

			)
FROM	DataOutBorderFoodsC04UNUMLife DO
WHERE	DO.mapJobsID = @intJobsID

UPDATE	DO
SET		[EffectiveDate]	= P.LocationChangeDate
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P ON DO.PersonsID = P.PersonsID
WHERE	DO.mapJobsID = @intJobsID
AND		P.LocationChangeDate > CAST(DO.EffectiveDate AS datetime)

UPDATE	DO
SET		[EffectiveDate]	= P.ClassDate
FROM	DataOutBorderFoodsC04UNUMLife DO
		INNER JOIN Persons50 P ON DO.PersonsID = P.PersonsID
WHERE	DO.mapJobsID = @intJobsID
AND		P.ClassDate > CAST(DO.EffectiveDate AS datetime)



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

