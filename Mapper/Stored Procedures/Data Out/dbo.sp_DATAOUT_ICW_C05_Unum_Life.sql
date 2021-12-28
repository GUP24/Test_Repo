create procedure stage.sp_DATAOUT_ICW_C05_Unum_Life
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC05UnumLifeSubscriber table

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Hung Bui	Created		12/03/2002
			Hung Bui	Modified	12/16/2002
									Made changes according to version 1.2
									MemberID
			Hung Bui	Modified	01/13/2003
									Changes according Revision Number 1.3
									Use pended Volume amount if exists

			Hung Bui	04/21/2003	Mofified
									AssignmentDate added to Record Layout in Column BM for 5.0 update
			Thuy Bui	08/19/2004	Modified code to pull Pending coverage data
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 278
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutICWC05UnumLifeSubscriber Table
DELETE
FROM	DataOutICWC05UnumLifeSubscriber
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutICWC05UnumLifeSubscriber
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		-- [RecordID],													-- [RecordID],
		[PersonsID],													-- [PersonsID],
		[PersonsMapperID],												-- [PersonsMapperID],
		[DependentsMapperID],											-- [DependentsMapperID],
		[ProcessOrder],													-- [ProcessOrder],
		-- [OptionsID14],													-- [OptionsID14],
		-- [OptionsID16],													-- [OptionsID16],
		-- [OptionsID18],													-- [OptionsID18],
		[FillerA],														-- [FillerA],
		[FillerB],														-- [FillerB],
		[PolicyNumber],													-- [PolicyNumber],
		[Division],														-- [Division],
		[MemberID],														-- [MemberID],
		[FillerF],														-- [FillerF],
		[FillerG],														-- [FillerG],
		[FillerH],														-- [FillerH],
		[FillerI],														-- [FillerI],
		[FillerJ],														-- [FillerJ],
		[FillerK],														-- [FillerK],
		[FillerL],														-- [FillerL],
		[FillerM],														-- [FillerM],
		[FillerN],														-- [FillerN],
		[FillerO],														-- [FillerO],
		[FillerP],														-- [FillerP],
		[FillerQ],														-- [FillerQ],
		[FillerR],														-- [FillerR],
		[FillerS],														-- [FillerS],
		[FillerT],														-- [FillerT],
		[FillerU],														-- [FillerU],
		[FillerV],														-- [FillerV],
		[FillerW],														-- [FillerW],
		[FillerX],														-- [FillerX],
		[FillerY],														-- [FillerY],
		[DateOfHire],													-- [DateOfHire],
		[Salary],														-- [Salary],
		[SalaryMode],													-- [SalaryMode],
		[HoursWorked],													-- [HoursWorked],
		[TerminationDate],												-- [TerminationDate],
		[ReasonForTermination],											-- [ReasonForTermination],
		[FillerAF],														-- [FillerAF],
		[NewMemberID],													-- [NewMemberID],
		[EEFirstName],													-- [EEFirstName],
		[EEMiddleName],													-- [EEMiddleName],
		[EELastName],													-- [EELastName],
		[EENameSuffix],													-- [EENameSuffix],
		[Gender],														-- [Gender],
		[EEDateOfBirth],												-- [EEDateOfBirth],
		[MaritalStatus],												-- [MaritalStatus],
		[SpouseFirstName],												-- [SpouseFirstName],
		[SpouseGender],													-- [SpouseGender],
		[SpouseBirthDate],												-- [SpouseBirthDate],
		[SpouseSSN],													-- [SpouseSSN],
		[TobaccoUse],													-- [TobaccoUse],
		[TobaccoChangeDate],											-- [TobaccoChangeDate],
		[FillerAU],														-- [FillerAU],
		[FillerAV],														-- [FillerAV],
		[FillerAW],														-- [FillerAW],
		[FillerAX],														-- [FillerAX],
		[FillerAY],														-- [FillerAY],
		[FillerAZ],														-- [FillerAZ],
		[FillerBA],														-- [FillerBA],
		[FillerBB],														-- [FillerBB],
		[FillerBC],														-- [FillerBC],
		[FillerBD],														-- [FillerBD],
		[FillerBE],														-- [FillerBE],
		[FillerBF],														-- [FillerBF],
		[FillerBG],														-- [FillerBG],
		[FillerBH],														-- [FillerBH],
		[FillerBI],														-- [FillerBI],
		[FillerBJ],														-- [FillerBJ],
		[FillerBK],														-- [FillerBK],
		[Class],														-- [Class],
		[SignatureDate],												-- [SignatureDate],
		[EffectiveDate],												-- [EffectiveDate],
		[SpouseCoverage],												-- [SpouseCoverage],
		[ChildCoverage],												-- [ChildCoverage],
		[FillerBQ],														-- [FillerBQ],
		[EECovered],													-- [EECovered],
		[Product],														-- [Product],
		[FillerBT],														-- [FillerBT],
		[FillerBU],														-- [FillerBU],
		[FillerBV],														-- [FillerBV],
		[EEBenefitEffectiveDate],										-- [EEBenefitEffectiveDate],
		[EEBenefitQualifyingDate],										-- [EEBenefitQualifyingDate],
		[EEBenefitSignatureDate],										-- [EEBenefitSignatureDate],
		[EEBenefitTerminationDate],										-- [EEBenefitTerminationDate],
		[EEBenefitTerminationReason],									-- [EEBenefitTerminationReason],
		[EEBenefitSelectionAmount],										-- [EEBenefitSelectionAmount],
		[FillerCC],														-- [FillerCC],
		[FillerCD],														-- [FillerCD],
		[SpouseCovered],												-- [SpouseCovered],
		[SpouseProduct],												-- [SpouseProduct],
		[FillerCG],														-- [FillerCG],
		[FillerCH],														-- [FillerCH],
		[FillerCI],														-- [FillerCI],
		[SpouseBenefitEffectiveDate],									-- [SpouseBenefitEffectiveDate],
		[SpouseBenefitQualifyingDate],									-- [SpouseBenefitQualifyingDate],
		[SpouseBenefitSignatureDate],									-- [SpouseBenefitSignatureDate],
		[SpouseBenefitTerminationDate],									-- [SpouseBenefitTerminationDate],
		[SpouseBenefitTerminationReason],								-- [SpouseBenefitTerminationReason],
		[SpouseBenefitSelectionAmount],									-- [SpouseBenefitSelectionAmount],
		[FillerCP],														-- [FillerCP],
		[FillerCQ],														-- [FillerCQ],
		[ChildCovered],													-- [ChildCovered],
		[ChildProduct],													-- [ChildProduct],
		[FillerCT],														-- [FillerCT],
		[FillerCU],														-- [FillerCU],
		[FillerCV],														-- [FillerCV],
		[ChildBenefitEffectiveDate],									-- [ChildBenefitEffectiveDate],
		[ChildBenefitQualifyingDate],									-- [ChildBenefitQualifyingDate],
		[ChildBenefitSignatureDate],									-- [ChildBenefitSignatureDate],
		[ChildBenefitTerminationDate],									-- [ChildBenefitTerminationDate],
		[ChildBenefitTerminationReason],								-- [ChildBenefitTerminationReason],
		[ChildBenefitSelectionAmount],									-- [ChildBenefitSelectionAmount],
		[FillerDC],														-- [FillerDC],
		[FillerDD],														-- [FillerDD],
		[ErrorFlag],													-- [ErrorFlag],
		[ActionFlag] 													-- [ActionFlag] 
	)
	(
		SELECT 	DISTINCT
				@intEmployersID,										-- [mapEmployersID],
				@intJobsID,												-- [mapJobsID],
				@intFileLoadLogID,										-- [mapFileLoadLogID],
																		-- [RecordID],
				P.[PersonsID],											-- [PersonsID],
				P.[MapperID],											-- [PersonsMapperID],
				Null,													-- [DependentsMapperID],
				'4',													-- [ProcessOrder],
				-- [OptionsID14],										-- [OptionsID14],
				-- [OptionsID16],										-- [OptionsID16],
				-- [OptionsID18],										-- [OptionsID18],
				Null,													-- [FillerA],
				Null,													-- [FillerB],
				'549841',												-- [PolicyNumber],
				'0001',													-- [Division],
				P.[SSN],												-- [MemberID],
				Null,													-- [FillerF],
				Null,													-- [FillerG],
				Null,													-- [FillerH],
				Null,													-- [FillerI],
				Null,													-- [FillerJ],
				Null,													-- [FillerK],
				Null,													-- [FillerL],
				Null,													-- [FillerM],
				Null,													-- [FillerN],
				Null,													-- [FillerO],
				Null,													-- [FillerP],
				Null,													-- [FillerQ],
				Null,													-- [FillerR],
				Null,													-- [FillerS],
				Null,													-- [FillerT],
				Null,													-- [FillerU],
				Null,													-- [FillerV],
				Null,													-- [FillerW],
				Null,													-- [FillerX],
				Null,													-- [FillerY],
				CAST(P.[HireDate] AS varchar),							-- [DateOfHire],
--				CAST(SAL.[Salary1Value] / 12 AS varchar),				-- [Salary],
--				PAY.[EmployerKey],										-- [SalaryMode],
				CAST(SAL.[Salary1Value] AS varchar),					-- [Salary],
				'M',													-- [SalaryMode],
				Null,													-- [HoursWorked],
				Null,													-- [TerminationDate],
				Null,													-- [ReasonForTermination],
				Null,													-- [FillerAF],
				Null,													-- [NewMemberID],
				P.[FirstName],											-- [EEFirstName],
				P.[MiddleName],											-- [EEMiddleName],
				P.[LastName],											-- [EELastName],
				P.[NameSuffix],											-- [EENameSuffix],
				CAST(P.[eeGenderID] AS varchar),						-- [Gender],
				CAST(P.[DateOfBirth] AS varchar),						-- [EEDateOfBirth],
				CAST(P.[eeMaritalStatusID] AS varchar),					-- [MaritalStatus],
				Null,													-- [SpouseFirstName],
				Null,													-- [SpouseGender],
				Null,													-- [SpouseBirthDate],
				Null,													-- [SpouseSSN],
				'N',													-- [TobaccoUse],
				Null,													-- [TobaccoChangeDate],
				Null,													-- [FillerAU],
				Null,													-- [FillerAV],
				Null,													-- [FillerAW],
				Null,													-- [FillerAX],
				Null,													-- [FillerAY],
				Null,													-- [FillerAZ],
				Null,													-- [FillerBA],
				Null,													-- [FillerBB],
				Null,													-- [FillerBC],
				Null,													-- [FillerBD],
				Null,													-- [FillerBE],
				Null,													-- [FillerBF],
				Null,													-- [FillerBG],
				Null,													-- [FillerBH],
				Null,													-- [FillerBI],
				Null,													-- [FillerBJ],
				Null,													-- [FillerBK],
				'1000',													-- [Class],
				Null,													-- [SignatureDate],
				Null,													-- [EffectiveDate],
				'N',													-- [SpouseCoverage],
				Null,													-- [ChildCoverage],
				Null,													-- [FillerBQ],
				Null,													-- [EECovered],
				Null,													-- [Product],
				Null,													-- [FillerBT],
				Null,													-- [FillerBU],
				Null,													-- [FillerBV],
				Null,													-- [EEBenefitEffectiveDate],
				Null,													-- [EEBenefitQualifyingDate],
				Null,													-- [EEBenefitSignatureDate],
				Null,													-- [EEBenefitTerminationDate],
				Null,													-- [EEBenefitTerminationReason],
				Null,													-- [EEBenefitSelectionAmount],
				Null,													-- [FillerCC],
				Null,													-- [FillerCD],
				Null,													-- [SpouseCovered],
				Null,													-- [SpouseProduct],
				Null,													-- [FillerCG],
				Null,													-- [FillerCH],
				Null,													-- [FillerCI],
				Null,													-- [SpouseBenefitEffectiveDate],
				Null,													-- [SpouseBenefitQualifyingDate],
				Null,													-- [SpouseBenefitSignatureDate],
				Null,													-- [SpouseBenefitTerminationDate],
				Null,													-- [SpouseBenefitTerminationReason],
				Null,													-- [SpouseBenefitSelectionAmount],
				Null,													-- [FillerCP],
				Null,													-- [FillerCQ],
				Null,													-- [ChildCovered],
				Null,													-- [ChildProduct],
				Null,													-- [FillerCT],
				Null,													-- [FillerCU],
				Null,													-- [FillerCV],
				Null,													-- [ChildBenefitEffectiveDate],
				Null,													-- [ChildBenefitQualifyingDate],
				Null,													-- [ChildBenefitSignatureDate],
				Null,													-- [ChildBenefitTerminationDate],
				Null,													-- [ChildBenefitTerminationReason],
				Null,													-- [ChildBenefitSelectionAmount],
				Null,													-- [FillerDC],
				Null,													-- [FillerDD],
				Null,													-- [ErrorFlag],
				Null													-- [ActionFlag] 
				
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonSalaryValue50 AS SAL
					ON SAL.PersonsID = P.PersonsID
				INNER JOIN camPayCycle AS PAY
					ON PAY.PayCycleID = P.PayCycleID
				-- INNER JOIN PersonCoverage50 AS PC
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
					
		WHERE 	P.mapJobsID = @intJobsID
		AND		
		(
				(
				(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
				(CAST(OPT.Employerkey AS int) IN (1, 2, 3))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																		-- 2	==	Employee Supplemental Term Life for Tobacco User
																		-- 3	==	?????
				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
				(CAST(OPT.Employerkey AS int) IN (1, 2))				-- 1	==	Spouse Supplemental Term Life
																		-- 2	==	Grandfather Spouse Supplemental Term Life
				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
				(CAST(OPT.Employerkey AS int) = 1)						-- 1	==	Child(ren) Supplemental Term Life
				)
		)
	)			 
	

/************************************************************
-- 		Update OptionsID info for Products 14, 16, and 18
************************************************************/
UPDATE	DO
SET		[OptionsID14] = OPT.[EmployerKey]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 14) 							-- 14	==	Employee Supplemental Life

	
UPDATE	DO
SET		[OptionsID16] = OPT.[EmployerKey]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16) 							-- 16	==	Spouse Supplemental Life

	
UPDATE	DO
SET		[OptionsID18] = OPT.[EmployerKey]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 18) 							-- 18	==	Child(ren) Supplemental Life

	
/************************************************************
 		Update MemberID with Spouse SSN	if EE has only 
 		selected Spouse Grandfathered coverage Productsid 16 
 		OptionsID 2
************************************************************/
UPDATE	DO
SET		[MemberID] = D.[SSN],
		[EEFirstName] = D.[FirstName],
		[EEMiddleName] = D.[MiddleName],
		[EELastName] = D.[LastName],
		[EENameSuffix] = D.[NameSuffix],
		[Gender] = D.[eeGenderID],
		[EEDateOfBirth] = D.[DateOfBirth],
		[Class] = '2000'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
		(DO.[OptionsID14] = '99') 	AND
		(DO.[OptionsID16] = '2')	AND
		(DO.[OptionsID18] = '99')
		)
AND		D.[eeDependentRelationID] = 2									-- 2	== 	Spouse


UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
		(DO.[OptionsID14] = '99') 	AND
		(DO.[OptionsID16] = '2')	AND
		(DO.[OptionsID18] = '99')
		)
AND		PROD.[EmployerKey] = '16'
AND		OPT.[EmployerKey] = '2'


/************************************************************
-- Update Signature Date with CoverageBeginDate and Effective Date with Coverage Change Date for Supp. Life
************************************************************/
UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(
		(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1, 2, 3))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																-- 2	==	Employee Supplemental Term Life for Tobacco User
																-- 3	==	?????
		)
		

/************************************************************
-- Update ReasonForTermination, Termination Date with CoverageEndDate for Supplemental Life
************************************************************/
UPDATE	DO
SET		[ReasonForTermination] = CAST(P.[eePersonStatusID] AS varchar),					
		[TerminationDate] = PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.MapperID = DO.PersonsMapperID
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(
			(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
			(CAST(OPT.Employerkey AS int) IN (1, 2, 3))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																	-- 2	==	Employee Supplemental Term Life for Tobacco User
																	-- 3	==	?????
		)
AND		DO.[OptionsID14] = OPT.[EmployerKey]
AND		PC.[CoverageEndDate] IS NOT NULL
		

UPDATE	DO
SET		[ReasonForTermination] = CAST(P.[eePersonStatusID] AS varchar),					
		[TerminationDate] = PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.MapperID = DO.PersonsMapperID
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(
			(CAST(PROD.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
			(CAST(OPT.Employerkey AS int) IN (1, 2))				-- 1	==	Spouse Supplemental Term Life
																	-- 2	==	Grandfather Spouse Supplemental Term Life
		)
AND		DO.[OptionsID16] = OPT.[EmployerKey]
AND		PC.[CoverageEndDate] IS NOT NULL
		

UPDATE	DO
SET		[ReasonForTermination] = CAST(P.[eePersonStatusID] AS varchar),					
		[TerminationDate] = PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.MapperID = DO.PersonsMapperID
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(
			(CAST(PROD.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
			(CAST(OPT.Employerkey AS int) = 1)						-- 1	==	Child(ren) Supplemental Term Life
		)
AND		DO.[OptionsID18] = OPT.[EmployerKey]
AND		PC.[CoverageEndDate] IS NOT NULL
		

/************************************************************
-- Update PERSON Spouse Data 
************************************************************/
UPDATE	DO
SET		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth],
		[SpouseSSN] = D.[SSN]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents50 AS D
			ON D.PersonsID = DO.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life
AND		D.[DependentOrder] = 2												-- 2	== 	Spouse


/************************************************************
-- Update PERSON TobaccoUse
************************************************************/
UPDATE	DO
SET		[TobaccoUse] = 'Y'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.MapperID = DO.PersonsMapperID
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Employee Supplemental Life
AND		(CAST(OPT.EmployerKey AS int) = 2)									-- 2	==	Employee Supplemental Term Life for Tobacco User


/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[SpouseCoverage] = 'Y',
		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth],
		[SpouseSSN] = D.[SSN]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = PC.[PersonsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life
AND		D.[eeDependentRelationID] = 2										-- 2	==	Spouse


/************************************************************
-- Update PERSON ChildLife Coverage Data 
************************************************************/
UPDATE	DO
SET		[ChildCoverage] = 
			CASE OPT.EmployerKey
				WHEN '1' THEN 'Y'
				WHEN '99' THEN 'N'
				ELSE ''
			END
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.MapperID = DO.PersonsMapperID
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child(ren) Supplemental Life


/************************************************************
-- Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[EECovered] = 'Member',
		[Product] = 'Life',
		[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[EEBenefitSignatureDate] = PC.[AssignmentDate],
		[EEBenefitTerminationDate] = PC.[CoverageEndDate],
		[EEBenefitTerminationReason] = DO.[ReasonForTermination],
		[EEBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'EE'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[EECovered] IS Null
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1, 2, 3))							-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																			-- 2	==	Employee Supplemental Term Life for Tobacco User
																			-- 3	==	?????


UPDATE	DO
SET		[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1, 2, 3))							-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																			-- 2	==	Employee Supplemental Term Life for Tobacco User
																			-- 3	==	?????
AND		DO.[ActionFlag] = 'EE'


/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[EECovered] = 'Spouse',
		[Product] = 'Life',
		[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[EEBenefitSignatureDate] = 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[EEBenefitTerminationDate] = PC.[CoverageEndDate],
		[EEBenefitTerminationReason] = DO.[ReasonForTermination],
		[EEBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'S1'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[EECovered] IS Null
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life


UPDATE	DO
SET		[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life
AND		DO.[ActionFlag] = 'S1'


UPDATE	DO
SET		[SpouseCovered] = 'Spouse',
		[SpouseProduct] = 'Life',
		[SpouseBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[SpouseBenefitSignatureDate] = 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[SpouseBenefitTerminationDate] = PC.[CoverageEndDate],
		[SpouseBenefitTerminationReason] = DO.[ReasonForTermination],
		[SpouseBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'S2'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[EECovered] IS NOT Null
AND		DO.[ActionFlag] != 'S1'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life

UPDATE	DO
SET		[SpouseBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
AND		DO.[ActionFlag] = 'S2'
																			-- 2	==	Grandfather Spouse Supplemental Term Life

/************************************************************
-- Update PERSON Child Life Coverage Data 
************************************************************/
-- Putting Child Life Insurance information into the EE section
UPDATE	DO
SET		[EECovered] = 'Child',
		[Product] = 'Life',
		[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[EEBenefitSignatureDate] = 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[EEBenefitTerminationDate] = PC.[CoverageEndDate],
		[EEBenefitTerminationReason] = DO.[ReasonForTermination],
		[EEBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'C1'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[EECovered] IS Null
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET		[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND		DO.[ActionFlag] = 'C1'


-- Putting Child Life Insurance information into the Spouse section
UPDATE	DO
SET		[SpouseCovered] = 'Child',
		[SpouseProduct] = 'Life',
		[SpouseBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[SpouseBenefitSignatureDate] = 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[SpouseBenefitTerminationDate] = PC.[CoverageEndDate],
		[SpouseBenefitTerminationReason] = DO.[ReasonForTermination],
		[SpouseBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'C2'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[EECovered] IS Not Null
AND		DO.[ActionFlag] != 'C1'
AND		DO.[ActionFlag] != 'S2'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET		[SpouseBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND		[ActionFlag] = 'C2'


UPDATE	DO
SET		[ChildCovered] = 'Child',
		[ChildProduct] = 'Life',
		[ChildBenefitEffectiveDate] = PC.[CoverageChangeDate],
		[ChildBenefitSignatureDate] = 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[ChildBenefitTerminationDate] = PC.[CoverageEndDate],
		[ChildBenefitTerminationReason] = DO.[ReasonForTermination],
		[ChildBenefitSelectionAmount] = PC.[Volume],
		[ActionFlag] = 'C3'
FROM	DataOutICWC05UnumLifeSubscriber AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		DO.[SpouseCovered] IS Not Null
AND		DO.[ActionFlag] != 'C2'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET		[ChildBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND		DO.[ActionFlag] = 'C3'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
Blanks
*************************************************************************/
INSERT INTO DataOutICWC05UnumLifeSubscriber
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		-- [RecordID],													-- [RecordID],
		[PersonsID],													-- [PersonsID],
		[PersonsMapperID],												-- [PersonsMapperID],
		[DependentsMapperID],											-- [DependentsMapperID],
		[ProcessOrder],													-- [ProcessOrder],
		-- [OptionsID14],													-- [OptionsID14],
		-- [OptionsID16],													-- [OptionsID16],
		-- [OptionsID18],													-- [OptionsID18],
		[FillerA],														-- [FillerA],
		[FillerB],														-- [FillerB],
		[PolicyNumber],													-- [PolicyNumber],
		[Division],														-- [Division],
		[MemberID],														-- [MemberID],
		[FillerF],														-- [FillerF],
		[FillerG],														-- [FillerG],
		[FillerH],														-- [FillerH],
		[FillerI],														-- [FillerI],
		[FillerJ],														-- [FillerJ],
		[FillerK],														-- [FillerK],
		[FillerL],														-- [FillerL],
		[FillerM],														-- [FillerM],
		[FillerN],														-- [FillerN],
		[FillerO],														-- [FillerO],
		[FillerP],														-- [FillerP],
		[FillerQ],														-- [FillerQ],
		[FillerR],														-- [FillerR],
		[FillerS],														-- [FillerS],
		[FillerT],														-- [FillerT],
		[FillerU],														-- [FillerU],
		[FillerV],														-- [FillerV],
		[FillerW],														-- [FillerW],
		[FillerX],														-- [FillerX],
		[FillerY],														-- [FillerY],
		[DateOfHire],													-- [DateOfHire],
		[Salary],														-- [Salary],
		[SalaryMode],													-- [SalaryMode],
		[HoursWorked],													-- [HoursWorked],
		[TerminationDate],												-- [TerminationDate],
		[ReasonForTermination],											-- [ReasonForTermination],
		[FillerAF],														-- [FillerAF],
		[NewMemberID],													-- [NewMemberID],
		[EEFirstName],													-- [EEFirstName],
		[EEMiddleName],													-- [EEMiddleName],
		[EELastName],													-- [EELastName],
		[EENameSuffix],													-- [EENameSuffix],
		[Gender],														-- [Gender],
		[EEDateOfBirth],												-- [EEDateOfBirth],
		[MaritalStatus],												-- [MaritalStatus],
		[SpouseFirstName],												-- [SpouseFirstName],
		[SpouseGender],													-- [SpouseGender],
		[SpouseBirthDate],												-- [SpouseBirthDate],
		[SpouseSSN],													-- [SpouseSSN],
		[TobaccoUse],													-- [TobaccoUse],
		[TobaccoChangeDate],											-- [TobaccoChangeDate],
		[FillerAU],														-- [FillerAU],
		[FillerAV],														-- [FillerAV],
		[FillerAW],														-- [FillerAW],
		[FillerAX],														-- [FillerAX],
		[FillerAY],														-- [FillerAY],
		[FillerAZ],														-- [FillerAZ],
		[FillerBA],														-- [FillerBA],
		[FillerBB],														-- [FillerBB],
		[FillerBC],														-- [FillerBC],
		[FillerBD],														-- [FillerBD],
		[FillerBE],														-- [FillerBE],
		[FillerBF],														-- [FillerBF],
		[FillerBG],														-- [FillerBG],
		[FillerBH],														-- [FillerBH],
		[FillerBI],														-- [FillerBI],
		[FillerBJ],														-- [FillerBJ],
		[FillerBK],														-- [FillerBK],
		[Class],														-- [Class],
		[SignatureDate],												-- [SignatureDate],
		[EffectiveDate],												-- [EffectiveDate],
		[SpouseCoverage],												-- [SpouseCoverage],
		[ChildCoverage],												-- [ChildCoverage],
		[FillerBQ],														-- [FillerBQ],
		[EECovered],													-- [EECovered],
		[Product],														-- [Product],
		[FillerBT],														-- [FillerBT],
		[FillerBU],														-- [FillerBU],
		[FillerBV],														-- [FillerBV],
		[EEBenefitEffectiveDate],										-- [EEBenefitEffectiveDate],
		[EEBenefitQualifyingDate],										-- [EEBenefitQualifyingDate],
		[EEBenefitSignatureDate],										-- [EEBenefitSignatureDate],
		[EEBenefitTerminationDate],										-- [EEBenefitTerminationDate],
		[EEBenefitTerminationReason],									-- [EEBenefitTerminationReason],
		[EEBenefitSelectionAmount],										-- [EEBenefitSelectionAmount],
		[FillerCC],														-- [FillerCC],
		[FillerCD],														-- [FillerCD],
		[SpouseCovered],												-- [SpouseCovered],
		[SpouseProduct],												-- [SpouseProduct],
		[FillerCG],														-- [FillerCG],
		[FillerCH],														-- [FillerCH],
		[FillerCI],														-- [FillerCI],
		[SpouseBenefitEffectiveDate],									-- [SpouseBenefitEffectiveDate],
		[SpouseBenefitQualifyingDate],									-- [SpouseBenefitQualifyingDate],
		[SpouseBenefitSignatureDate],									-- [SpouseBenefitSignatureDate],
		[SpouseBenefitTerminationDate],									-- [SpouseBenefitTerminationDate],
		[SpouseBenefitTerminationReason],								-- [SpouseBenefitTerminationReason],
		[SpouseBenefitSelectionAmount],									-- [SpouseBenefitSelectionAmount],
		[FillerCP],														-- [FillerCP],
		[FillerCQ],														-- [FillerCQ],
		[ChildCovered],													-- [ChildCovered],
		[ChildProduct],													-- [ChildProduct],
		[FillerCT],														-- [FillerCT],
		[FillerCU],														-- [FillerCU],
		[FillerCV],														-- [FillerCV],
		[ChildBenefitEffectiveDate],									-- [ChildBenefitEffectiveDate],
		[ChildBenefitQualifyingDate],									-- [ChildBenefitQualifyingDate],
		[ChildBenefitSignatureDate],									-- [ChildBenefitSignatureDate],
		[ChildBenefitTerminationDate],									-- [ChildBenefitTerminationDate],
		[ChildBenefitTerminationReason],								-- [ChildBenefitTerminationReason],
		[ChildBenefitSelectionAmount],									-- [ChildBenefitSelectionAmount],
		[FillerDC],														-- [FillerDC],
		[FillerDD],														-- [FillerDD],
		[ErrorFlag],													-- [ErrorFlag],
		[ActionFlag] 													-- [ActionFlag] 
	)
	(
		SELECT 	DISTINCT
				@intEmployersID,										-- [mapEmployersID],
				@intJobsID,												-- [mapJobsID],
				@intFileLoadLogID,										-- [mapFileLoadLogID],
																		-- [RecordID],
				Null,													-- [PersonsID],
				Null,													-- [PersonsMapperID],
				Null,													-- [DependentsMapperID],
				'3',													-- [ProcessOrder],
				-- [OptionsID14],										-- [OptionsID14],
				-- [OptionsID16],										-- [OptionsID16],
				-- [OptionsID18],										-- [OptionsID18],
				Null,													-- [FillerA],
				Null,													-- [FillerB],
				Null,													-- [PolicyNumber],
				Null,													-- [Division],
				Null,													-- [MemberID],
				Null,													-- [FillerF],
				Null,													-- [FillerG],
				Null,													-- [FillerH],
				Null,													-- [FillerI],
				Null,													-- [FillerJ],
				Null,													-- [FillerK],
				Null,													-- [FillerL],
				Null,													-- [FillerM],
				Null,													-- [FillerN],
				Null,													-- [FillerO],
				Null,													-- [FillerP],
				Null,													-- [FillerQ],
				Null,													-- [FillerR],
				Null,													-- [FillerS],
				Null,													-- [FillerT],
				Null,													-- [FillerU],
				Null,													-- [FillerV],
				Null,													-- [FillerW],
				Null,													-- [FillerX],
				Null,													-- [FillerY],
				Null,													-- [DateOfHire],
				Null,													-- [Salary],
				Null,													-- [SalaryMode],
				Null,													-- [HoursWorked],
				Null,													-- [TerminationDate],
				Null,													-- [ReasonForTermination],
				Null,													-- [FillerAF],
				Null,													-- [NewMemberID],
				Null,													-- [EEFirstName],
				Null,													-- [EEMiddleName],
				Null,													-- [EELastName],
				Null,													-- [EENameSuffix],
				Null,													-- [Gender],
				Null,													-- [EEDateOfBirth],
				Null,													-- [MaritalStatus],
				Null,													-- [SpouseFirstName],
				Null,													-- [SpouseGender],
				Null,													-- [SpouseBirthDate],
				Null,													-- [SpouseSSN],
				Null,													-- [TobaccoUse],
				Null,													-- [TobaccoChangeDate],
				Null,													-- [FillerAU],
				Null,													-- [FillerAV],
				Null,													-- [FillerAW],
				Null,													-- [FillerAX],
				Null,													-- [FillerAY],
				Null,													-- [FillerAZ],
				Null,													-- [FillerBA],
				Null,													-- [FillerBB],
				Null,													-- [FillerBC],
				Null,													-- [FillerBD],
				Null,													-- [FillerBE],
				Null,													-- [FillerBF],
				Null,													-- [FillerBG],
				Null,													-- [FillerBH],
				Null,													-- [FillerBI],
				Null,													-- [FillerBJ],
				Null,													-- [FillerBK],
				Null,													-- [Class],
				Null,													-- [SignatureDate],
				Null,													-- [EffectiveDate],
				Null,													-- [SpouseCoverage],
				Null,													-- [ChildCoverage],
				Null,													-- [FillerBQ],
				Null,													-- [EECovered],
				Null,													-- [Product],
				Null,													-- [FillerBT],
				Null,													-- [FillerBU],
				Null,													-- [FillerBV],
				Null,													-- [EEBenefitEffectiveDate],
				Null,													-- [EEBenefitQualifyingDate],
				Null,													-- [EEBenefitSignatureDate],
				Null,													-- [EEBenefitTerminationDate],
				Null,													-- [EEBenefitTerminationReason],
				Null,													-- [EEBenefitSelectionAmount],
				Null,													-- [FillerCC],
				Null,													-- [FillerCD],
				Null,													-- [SpouseCovered],
				Null,													-- [SpouseProduct],
				Null,													-- [FillerCG],
				Null,													-- [FillerCH],
				Null,													-- [FillerCI],
				Null,													-- [SpouseBenefitEffectiveDate],
				Null,													-- [SpouseBenefitQualifyingDate],
				Null,													-- [SpouseBenefitSignatureDate],
				Null,													-- [SpouseBenefitTerminationDate],
				Null,													-- [SpouseBenefitTerminationReason],
				Null,													-- [SpouseBenefitSelectionAmount],
				Null,													-- [FillerCP],
				Null,													-- [FillerCQ],
				Null,													-- [ChildCovered],
				Null,													-- [ChildProduct],
				Null,													-- [FillerCT],
				Null,													-- [FillerCU],
				Null,													-- [FillerCV],
				Null,													-- [ChildBenefitEffectiveDate],
				Null,													-- [ChildBenefitQualifyingDate],
				Null,													-- [ChildBenefitSignatureDate],
				Null,													-- [ChildBenefitTerminationDate],
				Null,													-- [ChildBenefitTerminationReason],
				Null,													-- [ChildBenefitSelectionAmount],
				Null,													-- [FillerDC],
				Null,													-- [FillerDD],
				Null,													-- [ErrorFlag],
				Null													-- [ActionFlag] 
	)	
	
	
	
	
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
