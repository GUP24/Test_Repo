SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BorderFoods_C03_StantonGroup_Cobra]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BorderFoods_C03_StantonGroup_Cobra]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BorderFoods_C03_StantonGroup_Cobra] 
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
			Thuy Bui		09/04/2003		Modified
											Added TableRecordID column so we can update the Campus 'SentFlag' in the
											COBRA table

Notes:		

Sample:

exec 	sp_DATAOUT_BorderFoods_C03_StantonGroup_Cobra 29, 340, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 340
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE
FROM	DataOutBorderFoodsC03StantonGroupCOBRA
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutBorderFoodsC03StantonGroupCOBRA --
************************************************************/
INSERT	INTO DataOutBorderFoodsC03StantonGroupCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[QBSSN],
		[LastName],
		[FirstName],
		[MiddleInit],
		[Addr1],
		[Addr2],
		[Addr3],
		[City],
		[State],
		[Zip],
		[Country],
		[AreaCode],
		[HomePhone],
		[InternationalPhone],
		[Gender],
		[DateOfBirth],
		[Smoker],
		[SpouseSmoker],
		[SpouseDateOfBirth],
		[QBRelationshipCode],
		[EmpSSN],
		[EmpLastName],
		[EmpFirstName],
		[EmpMiddleInit],
		[EmpHireDate],
		[EmpNumber],
		[EmpSalary],
		[Level1Code],
		[Level2Code],
		[Level3Code],
		[Level4Code],
		[Level5Code],
		[QualEventDate],
		[QualEventCode],
		[PlanNameCode],
		[QBTypeCode],
		[CoverageLevelCode],
		[CoverageBeginDate],
		[CoverageEndDate],
		[LossOfCoverageDate],
		[LifeVolume],
		[PremiumAmt],
		[PremiumOverrideFlg],
		[ClientDefYN],
		[ClientDefRange1],
		[ClientDefRange2],
		[FSAElectionAmt],
		[FSAYTDCont],
		[FSAYTDClaimPaid],
		[PensionAccNbr],
		[PensionAmt],
		[PensionEffectiveDate],
		[WorkState],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[TableRecordID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.PersonsID,                                                    -- [PersonsID]
				P.MapperID,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.MapperID,                                                     -- [MapperID]
				NULL,                                                   -- [RecordType]
				P.SSN,                                                        -- [QBSSN]
				P.LastName,                                                     -- [LastName]
				P.FirstName,                                                    -- [FirstName]
				P.MiddleName,                                                   -- [MiddleInit]
				P.Address,                                                        -- [Addr1]
				P.Address2,                                                        -- [Addr2]
				NULL,                                                        -- [Addr3]
				P.City,                                                         -- [City]
				P.State,                                                        -- [State]
				P.Zip,                                                          -- [Zip]
				P.Country,                                                      -- [Country]
				P.HomePhone,                                                     -- [AreaCode]
				P.HomePhone,                                                    -- [HomePhone]
				NULL,                                           -- [InternationalPhone]
				P.eeGenderID,                                                       -- [Gender]
				P.DateOfBirth,                                                  -- [DateOfBirth]
				NULL,                                                       -- [Smoker]
				NULL,                                                 -- [SpouseSmoker]
				NULL,                                            -- [SpouseDateOfBirth]
				'0',                                           -- [QBRelationshipCode]
				P.SSN,                                                       -- [EmpSSN]
				P.LastName,                                                  -- [EmpLastName]
				P.FirstName,                                                 -- [EmpFirstName]
				P.MiddleName,                                                -- [EmpMiddleInit]
				P.HireDate,                                                  -- [EmpHireDate]
				P.SSN,                                                    -- [EmpNumber]
				NULL,                                                    -- [EmpSalary]
				EL.EmployerKey,                                                   -- [Level1Code]
				NULL,                                                   -- [Level2Code]
				NULL,                                                   -- [Level3Code]
				NULL,                                                   -- [Level4Code]
				NULL,                                                   -- [Level5Code]
				PC.EventDate,                                                -- [QualEventDate]
				ISNULL(PDCC.eeEventsID, PC.eeEventID),                                                -- [QualEventCode]
				PROD.EmployerKey,                                                 -- [PlanNameCode]
				NULL,                                                   -- [QBTypeCode]
				PC.eeCoverageLevelsID,                                            -- [CoverageLevelCode]
				PC.CoverageBeginDate,                                            -- [CoverageBeginDate]
				PC.CoverageEndDate,                                              -- [CoverageEndDate]
				PC.CoverageEndDate,                                           -- [LossOfCoverageDate]
				PC.Volume,                                                   -- [LifeVolume]
				NULL,                                                   -- [PremiumAmt]
				NULL,                                           -- [PremiumOverrideFlg]
				NULL,                                                  -- [ClientDefYN]
				NULL,                                              -- [ClientDefRange1]
				NULL,                                              -- [ClientDefRange2]
				PC.GoalAmount,                                               -- [FSAElectionAmt]
				NULL,                                                   -- [FSAYTDCont]
				NULL,                                              -- [FSAYTDClaimPaid]
				NULL,                                                -- [PensionAccNbr]
				NULL,                                                   -- [PensionAmt]
				NULL,                                         -- [PensionEffectiveDate]
				P.State,                                                    -- [WorkState]
				PC.ProductsID,                                             -- [CampusProductsID]
				PROD.EmployerKey,                                           -- [ProductEmployerKey]
				PC.OptionsID,                                              -- [CampusOptionsID]
				OPT.EmployerKey,                                            -- [OptionEmployerKey]
				PC.eeCoverageLevelsID,                                     -- [CampuseeCoverageLevelsID]
				PDCC.[TableRecordID],											-- [TableRecordID]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN PersonDependentCobraCoverage45 PDCC ON P.PersonsID = PDCC.PersonsID
														AND PC.ProductsID = PDCC.ProductsID
		WHERE	P.mapJobsID = @intJobsID
		)


/************************************************************
--Insert the Dependent Data into  -- DataOutBorderFoodsC03StantonGroupCOBRA --
************************************************************/
CREATE TABLE #tmpDep
	(DependentsID int)
	
INSERT INTO #tmpDep
SELECT	DependentsID
FROM	PersonDependentCobraCoverage45
WHERE	DependentsID IS NOT NULL
AND		DependentsID > 0


INSERT INTO #tmpDep
SELECT	D.DependentsID
FROM	Dependents45 D
		INNER JOIN Persons45 P 					ON D.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC ON P.PersonsID = PDCC.PersonsID
												AND PC.ProductsID = PDCC.ProductsID
		INNER JOIN DependentCoverage45 DC 		ON D.DependentsID = DC.DependentsID
												AND PC.PersonsCoverageID = DC.PersonsCoverageID
		LEFT JOIN #tmpDep T ON D.DependentsID = T.DependentsID
WHERE	DC.CoverageEndDate IS NOT NULL
AND		T.DependentsID IS NULL


INSERT	INTO DataOutBorderFoodsC03StantonGroupCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[QBSSN],
		[LastName],
		[FirstName],
		[MiddleInit],
		[Addr1],
		[Addr2],
		[Addr3],
		[City],
		[State],
		[Zip],
		[Country],
		[AreaCode],
		[HomePhone],
		[InternationalPhone],
		[Gender],
		[DateOfBirth],
		[Smoker],
		[SpouseSmoker],
		[SpouseDateOfBirth],
		[QBRelationshipCode],
		[EmpSSN],
		[EmpLastName],
		[EmpFirstName],
		[EmpMiddleInit],
		[EmpHireDate],
		[EmpNumber],
		[EmpSalary],
		[Level1Code],
		[Level2Code],
		[Level3Code],
		[Level4Code],
		[Level5Code],
		[QualEventDate],
		[QualEventCode],
		[PlanNameCode],
		[QBTypeCode],
		[CoverageLevelCode],
		[CoverageBeginDate],
		[CoverageEndDate],
		[LossOfCoverageDate],
		[LifeVolume],
		[PremiumAmt],
		[PremiumOverrideFlg],
		[ClientDefYN],
		[ClientDefRange1],
		[ClientDefRange2],
		[FSAElectionAmt],
		[FSAYTDCont],
		[FSAYTDClaimPaid],
		[PensionAccNbr],
		[PensionAmt],
		[PensionEffectiveDate],
		[WorkState],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[TableRecordID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.PersonsID,                                                    -- [PersonsID]
				P.MapperID,                                              -- [PersonsMapperID]
				D.MapperID,                                           -- [DependentsMapperID]
				D.MapperID,                                                     -- [MapperID]
				NULL,                                                   -- [RecordType]
				D.SSN,                                                        -- [QBSSN]
				D.LastName,                                                     -- [LastName]
				D.FirstName,                                                    -- [FirstName]
				D.MiddleName,                                                   -- [MiddleInit]
				Address = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.Address
						WHEN 0 THEN D.Address
					END,														-- [Addr1]
				Address2 = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.Address2
						WHEN 0 THEN D.Address2
					END,														-- [Addr2]
				NULL,                                                        -- [Addr3]
				City = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.City
						WHEN 0 THEN D.City
					END,														-- [City]
				State = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.State
						WHEN 0 THEN D.State
					END,														-- [State]
				ZIP = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.Zip
						WHEN 0 THEN D.Zip
					END,														-- [Zip]
				D.Country,                                                      -- [Country]
				AreaCode = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.HomePhone
						WHEN 0 THEN D.HomePhone
					END,														-- [AreaCode]
				HomePhone = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.HomePhone
						WHEN 0 THEN D.HomePhone
					END,														-- [HomePhone]
				NULL,                                           -- [InternationalPhone]
				D.eeGenderID,                                                       -- [Gender]
				D.DateOfBirth,                                                  -- [DateOfBirth]
				NULL,                                                       -- [Smoker]
				NULL,                                                 -- [SpouseSmoker]
				NULL,                                            -- [SpouseDateOfBirth]
				D.eeDependentRelationID,                                           -- [QBRelationshipCode]
				P.SSN,                                                       -- [EmpSSN]
				P.LastName,                                                  -- [EmpLastName]
				P.FirstName,                                                 -- [EmpFirstName]
				P.MiddleName,                                                -- [EmpMiddleInit]
				P.HireDate,                                                  -- [EmpHireDate]
				P.SSN,                                                    -- [EmpNumber]
				NULL,                                                    -- [EmpSalary]
				EL.EmployerKey,                                                   -- [Level1Code]
				NULL,                                                   -- [Level2Code]
				NULL,                                                   -- [Level3Code]
				NULL,                                                   -- [Level4Code]
				NULL,                                                   -- [Level5Code]
				DC.EventDate,                                                -- [QualEventDate]
				ISNULL(PDCC.eeEventsID, DC.eeEventID),                                                -- [QualEventCode]
				PROD.EmployerKEy,                                                 -- [PlanNameCode]
				NULL,                                                   -- [QBTypeCode]
				PC.eeCoverageLevelsID,                                            -- [CoverageLevelCode]
				DC.CoverageBeginDate,                                            -- [CoverageBeginDate]
				DC.CoverageEndDate,                                              -- [CoverageEndDate]
				DC.CoverageEndDate,                                           -- [LossOfCoverageDate]
				NULL,                                                   -- [LifeVolume]
				NULL,                                                   -- [PremiumAmt]
				NULL,                                           -- [PremiumOverrideFlg]
				NULL,                                                  -- [ClientDefYN]
				NULL,                                              -- [ClientDefRange1]
				NULL,                                              -- [ClientDefRange2]
				NULL,                                               -- [FSAElectionAmt]
				NULL,                                                   -- [FSAYTDCont]
				NULL,                                              -- [FSAYTDClaimPaid]
				NULL,                                                -- [PensionAccNbr]
				NULL,                                                   -- [PensionAmt]
				NULL,                                         -- [PensionEffectiveDate]
				State = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.State
						WHEN 0 THEN D.State
					END,													-- [WorkState]
				PC.ProductsID,                                             -- [CampusProductsID]
				PROD.EmployerKey,                                           -- [ProductEmployerKey]
				PC.OptionsID,                                              -- [CampusOptionsID]
				OPT.EmployerKey,                                            -- [OptionEmployerKey]
				PC.eeCoverageLevelsID,                                     -- [CampuseeCoverageLevelsID]
				PDCC.[TableRecordID],											-- [TableRecordID]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents45	D				ON P.PersonsID = D.PersonsID
				INNER JOIN #tmpDep	T					ON D.DependentsID = T.DependentsID
				INNER JOIN DependentCoverage45 DC		ON D.DependentsID = DC.DependentsID
														AND PC.PersonsCoverageID = DC.PersonsCoverageID
				LEFT JOIN PersonDependentCobraCoverage45 PDCC ON P.PersonsID = PDCC.PersonsID
														AND D.DependentsID = PDCC.DependentsID
														AND PC.ProductsID = PDCC.ProductsID

		WHERE	P.mapJobsID = @intJobsID
		)

DROP TABLE #tmpDep


--Clear the Volume for All but Life
UPDATE	DataOutBorderFoodsC03StantonGroupCOBRA
SET		LifeVolume = NULL
WHERE	mapJobsID = @intJobsID
-- AND		ProductEmployerKey != '13'
AND		CAST(ISNULL(ProductEmployerKey, '0') AS int) NOT BETWEEN 13 AND 18


--Clear the FSA for all but 19/20
UPDATE	DataOutBorderFoodsC03StantonGroupCOBRA
SET		FSAElectionAmt = NULL
WHERE	mapJobsID = @intJobsID
AND		ProductEmployerKey NOT IN ('19','20')


-- Err out Dependent FSA & 401 products
UPDATE	DataOutBorderFoodsC03StantonGroupCOBRA
SET		ErrorFlag = 1
WHERE	mapJobsID = @intJobsID
AND		ProductEmployerKey IN ('20', '49')


-- Set Smoker value
UPDATE	DataOutBorderFoodsC03StantonGroupCOBRA
SET		Smoker = 
			CASE
				WHEN [ProductEmployerKey] = '14' AND [OptionEmployerKey] = '1' THEN 'N'
				WHEN [ProductEmployerKey] = '14' AND [OptionEmployerKey] = '2' THEN 'Y'
				ELSE NULL
			END
WHERE	mapJobsID = @intJobsID


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

