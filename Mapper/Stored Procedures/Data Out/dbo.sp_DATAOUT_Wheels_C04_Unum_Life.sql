create procedure stage.sp_DATAOUT_Wheels_C04_Unum_Life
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

Authors :	Hung Bui	12/03/2002		Created		

			Hung Bui	04/21/2003		Mofified
										AssignmentDate added to Record Layout in Column BM for 5.0 update

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 315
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
				Null,													-- [FillerA],
				Null,													-- [FillerB],
				'137516',												-- [PolicyNumber],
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
				CAST(SAL.[Salary1Value] AS varchar),					-- [Salary],
				'A',													-- [SalaryMode],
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
				NULL,													-- [MaritalStatus],
				Null,													-- [SpouseFirstName],
				Null,													-- [SpouseGender],
				Null,													-- [SpouseBirthDate],
				Null,													-- [SpouseSSN],
				NULL,													-- [TobaccoUse],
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
				CLASS.EmployerKey,										-- [Class],
				-- PC.[EventDate],											-- [SignatureDate],
				PC.[AssignmentDate],									-- [SignatureDate],
				PC.[CoverageChangeDate],								-- [EffectiveDate],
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
				
		FROM 	Persons50 AS P
				INNER JOIN PersonSalaryValue50 AS SAL	ON SAL.PersonsID = P.PersonsID
				INNER JOIN camPayCycle AS PAY			ON PAY.PayCycleID = P.PayCycleID
				INNER JOIN PersonCoverage50 AS PC		ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camClasses AS CLASS			ON P.eeClassID = CLASS.eeClassID
					
		WHERE 	P.mapJobsID = @intJobsID
		AND		PROD.EmployerKey = '6'
		AND		OPT.EmployerKey = '1'
	)			 
	
	
/************************************************************
-- Update Signature Date with CoverageBeginDate and Effective Date with Coverage Change Date for Supp. Life
************************************************************/
/*
UPDATE	DO
SET		[SignatureDate] = PC.[CoverageBeginDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P			ON P.MapperID = DO.PersonsMapperID
		INNER JOIN PersonCoverage50 AS PC	ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD		ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT		ON OPT.ProductsID = PC.ProductsID
										AND OPT.OptionsID = PC.OptionsID
WHERE 	P.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '6'
AND		OPT.EmployerKey = '1'
*/		

/************************************************************
-- Update ReasonForTermination, Termination Date with CoverageEndDate for Supplemental Life
************************************************************/
UPDATE	DO
SET		[ReasonForTermination] = CAST(P.[eePersonStatusID] AS varchar),					
		[TerminationDate] = PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriber AS DO
		INNER JOIN Persons50 AS P			ON P.MapperID = DO.PersonsMapperID
		INNER JOIN PersonCoverage50 AS PC	ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD		ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT		ON OPT.ProductsID = PC.ProductsID
										AND OPT.OptionsID = PC.OptionsID
WHERE 	P.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '6'
AND		OPT.EmployerKey = '1'
AND		P.eePersonStatusID IN (1,2,3)
		

/************************************************************
-- Insert new Header Data
************************************************************/
/*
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
				'2',													-- [ProcessOrder],
				NULL,												-- [FillerA],
				NULL,												-- [FillerB],
				'Policy Number',										-- [PolicyNumber],
				'Division',												-- [Division],
				'Member ID',											-- [MemberID],
				NULL,												-- [FillerF],
				NULL,												-- [FillerG],
				NULL,												-- [FillerH],
				NULL,												-- [FillerI],
				NULL,												-- [FillerJ],
				NULL,												-- [FillerK],
				NULL,												-- [FillerL],
				NULL,												-- [FillerM],
				NULL,												-- [FillerN],
				NULL,												-- [FillerO],
				NULL,												-- [FillerP],
				NULL,												-- [FillerQ],
				NULL,												-- [FillerR],
				NULL,												-- [FillerS],
				NULL,												-- [FillerT],
				NULL,												-- [FillerU],
				NULL,												-- [FillerV],
				NULL,												-- [FillerW],
				NULL,												-- [FillerX],
				NULL,												-- [FillerY],
				'Date Of Hire',											-- [DateOfHire],
				'Salary',												-- [Salary],
				'Salary Mode',											-- [SalaryMode],
				'Hours Worked',											-- [HoursWorked],
				'Termination Date',										-- [TerminationDate],
				'Reason for Termination',								-- [ReasonForTermination],
				NULL,												-- [FillerAF],
				'New Member ID',										-- [NewMemberID],
				'EE First Name',										-- [EEFirstName],
				'EE Middle Name',										-- [EEMiddleName],
				'EE Last Name',											-- [EELastName],
				'EE Name Suffix',										-- [EENameSuffix],
				'Gender',												-- [Gender],
				'EE Date Of Birth',										-- [EEDateOfBirth],
				NULL,												-- [MaritalStatus],
				NULL,												-- [SpouseFirstName],
				NULL,												-- [SpouseGender],
				NULL,												-- [SpouseBirthDate],
				NULL,												-- [SpouseSSN],
				NULL,												-- [TobaccoUse],
				NULL,												-- [TobaccoChangeDate],
				NULL,												-- [FillerAU],
				NULL,												-- [FillerAV],
				NULL,												-- [FillerAW],
				NULL,												-- [FillerAX],
				NULL,												-- [FillerAY],
				NULL,												-- [FillerAZ],
				NULL,												-- [FillerBA],
				NULL,												-- [FillerBB],
				NULL,												-- [FillerBC],
				NULL,												-- [FillerBD],
				NULL,												-- [FillerBE],
				NULL,												-- [FillerBF],
				NULL,												-- [FillerBG],
				NULL,												-- [FillerBH],
				NULL,												-- [FillerBI],
				NULL,												-- [FillerBJ],
				NULL,												-- [FillerBK],
				'Class',												-- [Class],
				'Signature Date',										-- [SignatureDate],
				'Effective Date',										-- [EffectiveDate],
				NULL,												-- [SpouseCoverage],
				NULL,												-- [ChildCoverage],
				NULL,												-- [FillerBQ],
				NULL,												-- [EECovered],
				NULL,												-- [Product],
				NULL,												-- [FillerBT],
				NULL,												-- [FillerBU],
				NULL,												-- [FillerBV],
				NULL,												-- [EEBenefitEffectiveDate],
				NULL,												-- [EEBenefitQualifyingDate],
				NULL,												-- [EEBenefitSignatureDate],
				NULL,												-- [EEBenefitTerminationDate],
				NULL,												-- [EEBenefitTerminationReason],
				NULL,												-- [EEBenefitSelectionAmount],
				NULL,												-- [FillerCC],
				NULL,												-- [FillerCD],
				NULL,												-- [SpouseCovered],
				NULL,												-- [SpouseProduct],
				NULL,												-- [FillerCG],
				NULL,												-- [FillerCH],
				NULL,												-- [FillerCI],
				NULL,												-- [SpouseBenefitEffectiveDate],
				NULL,												-- [SpouseBenefitQualifyingDate],
				NULL,												-- [SpouseBenefitSignatureDate],
				NULL,												-- [SpouseBenefitTerminationDate],
				NULL,												-- [SpouseBenefitTerminationReason],
				NULL,												-- [SpouseBenefitSelectionAmount],
				NULL,												-- [FillerCP],
				NULL,												-- [FillerCQ],
				NULL,												-- [ChildCovered],
				NULL,												-- [ChildProduct],
				NULL,												-- [FillerCT],
				NULL,												-- [FillerCU],
				NULL,												-- [FillerCV],
				NULL,												-- [ChildBenefitEffectiveDate],
				NULL,												-- [ChildBenefitQualifyingDate],
				NULL,												-- [ChildBenefitSignatureDate],
				NULL,												-- [ChildBenefitTerminationDate],
				NULL,												-- [ChildBenefitTerminationReason],
				NULL,												-- [ChildBenefitSelectionAmount],
				NULL,												-- [FillerDC],
				NULL,												-- [FillerDD],
				Null,													-- [ErrorFlag],
				Null													-- [ActionFlag] 
		FROM 	Persons50 AS P
				INNER JOIN PersonSalaryValue50 AS SAL	ON SAL.PersonsID = P.PersonsID
				INNER JOIN camPayCycle AS PAY			ON PAY.PayCycleID = P.PayCycleID
				INNER JOIN PersonCoverage50 AS PC		ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camClasses AS CLASS			ON P.eeClassID = CLASS.eeClassID
					
		WHERE 	P.mapJobsID = @intJobsID
		AND		PROD.EmployerKey = '6'
		AND		OPT.EmployerKey = '1'
	)			 
*/
/*************************************************************************
Blanks
*************************************************************************/
INSERT INTO DataOutICWC05UnumLifeSubscriber
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		[ProcessOrder]													-- [ProcessOrder],
	)
VALUES
	(
				@intEmployersID,										-- [mapEmployersID],
				@intJobsID,												-- [mapJobsID],
				@intFileLoadLogID,										-- [mapFileLoadLogID],
				'3'														-- [ProcessOrder],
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
