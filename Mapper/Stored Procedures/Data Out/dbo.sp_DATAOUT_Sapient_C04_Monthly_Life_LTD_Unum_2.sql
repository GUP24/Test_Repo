SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_BAFF11_Standard    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum]
GO



CREATE PROCEDURE [dbo].[sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum]
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSapientC04LifeLTDUnum table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		08/13/2002
			Hung Bui	Modified	09/17/2002
									Changes according Revision Number 1.2
									Hard code Column D to '0001'
									Hard code Column BG with 'N'
									Use monthly salary in Column AA, not annual
			Hung Bui	Modified	01/13/2003
									Changes according Revision Number 1.4
									Use pended Volume amount if exists
			Hung Bui	Modified	04/03/2003
									Use Event Date for Signature Date
			Hung Bui	04/21/2003	Mofified
									AssignmentDate added to Record Layout in Column BM for 5.0 update
			Thuy Bui	08/26/2003	Modified
									Version 1.7
			Thuy Bui	03/28/2005	This table is now shared. 
										1) We are no longer truncate the table.
										2) Added tighter joins.
										3) Update Signature Date with the most recent AssignmentDate for Life
			Thuy Bui	05/16/2005	On:  3/29/2005
									Details:  Updated the logic in column BM to pull options 1-5 for product 18 instead of just option 1.

									SalesEmployee:
										For Policy row 568568 leave blank
										For Policy row 568567
											If OrgField3ID is Sales then 
												Y
											Else 
												N
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@cDivision		char(4)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 18
	SET @intJobsID 				= 229
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON

SET @cDivision = '0001'


-- Delete the DataOutSapientC04LifeLTDUnum Table
DELETE	
FROM	DataOutSapientC04LifeLTDUnum
WHERE	[mapJobsID] = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutSapientC04LifeLTDUnum
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		-- [RecordID],													-- [RecordID],
		[PersonsID],													-- [PersonsID],
		[PersonsMapperID],												-- [PersonsMapperID],
		[DependentsMapperID],											-- [DependentsMapperID],
		[MapperID],														-- [MapperID],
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
		[FillerAR],														-- [FillerAR],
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
		[SalesEmployee],												-- [SalesEmployee],
		[LifeCoverage],													-- [LifeCoverage],
		[LTDCoverage],													-- [LTDCoverage],
		[FillerBJ],														-- [FillerBJ],
		[FillerBK],														-- [FillerBK],
		[FillerBL],														-- [FillerBL],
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
				P.[MapperID],											-- [MapperID],
				'4',													-- [ProcessOrder],
				Null,													-- [FillerA],
				Null,													-- [FillerB],
				CASE 
					WHEN PROD.[EmployerKey] IN ('6', '13') THEN 'LifeLTD'
					WHEN PROD.[EmployerKey] IN ('14', '16', '18') THEN 'Life'
					ELSE 'xx'
				END,													-- [PolicyNumber],
				@cDivision,												-- [Division],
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
				-- CAST(SAL.[Salary1Value] / 12 AS varchar),				-- [Salary],
				CAST(SAL.[Salary1Value] AS varchar),					-- [Salary],
				-- PAY.[EmployerKey],										-- [SalaryMode],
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
				Null,													-- [FillerAR],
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
				-- 'N',													-- [SalesEmployee],
				CASE 
					WHEN PROD.[EmployerKey] IN ('6', '13') THEN
						CASE
							WHEN COrg.[EmployerKey] = 'Sales' THEN 'Y'
							ELSE 'N'
						END
					ELSE NULL
				END,													-- [SalesEmployee],
				Null,													-- [LifeCoverage],
				Null,													-- [LTDCoverage],
				Null,													-- [FillerBJ],
				Null,													-- [FillerBK],
				Null,													-- [FillerBL],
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
				
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS CEL 				ON 	CEL.[EmployersID] 			= 	P.[EmployersID]
																	AND	CEL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN PersonSalaryValue50 AS SAL				ON 	SAL.[EmployersID]			=	P.[EmployersID]
																	AND	SAL.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camPayCycle AS PAY						ON 	PAY.[EmployersID]			=	P.[EmployersID]
																	AND	PAY.[PayCycleID] 			= 	P.[PayCycleID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID]				=	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID]			=	PC.[EmployersID]
																	AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID]			=	PC.[EmployersID]
																	AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				LEFT JOIN PersonOrgValue50	AS POrg					ON	POrg.[mapJobsID]			=	P.[mapJobsID]
																	AND	POrg.[EmployersID]			=	P.[EmployersID]
																	AND	POrg.[PersonsID]			=	P.[PersonsID]
				INNER JOIN camOrgFieldsValues31	AS COrg				ON	COrg.[EmployersID]			=	POrg.[EmployersID]
																	AND	COrg.[OrgFieldID]			=	POrg.[OrgField3ID]
																	
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		(
						(
							(CAST(PROD.[EmployerKey] AS int) IN (6, 13)) AND		-- 6	==	Long Term Disability
																					-- 13	==	Basic Life Insurance
							(CAST(OPT.[Employerkey] AS int) = 1)					-- 1	==	LTD - 60% of Monthly Compensation
																					-- 1	==	UNUM Basic Life Insurance
						)
				OR		(
							(CAST(PROD.[EmployerKey] AS int) IN (14, 16)) AND		-- 14	==	Supplemental Life Insurance
																					-- 16	==	Spouse Life Insurance
							(CAST(OPT.[Employerkey] AS int) = 1)					-- 1	==	Supplemental Life Insurance
																					-- 1	==	Spouse Life Insurance
							)
				OR		(
							(CAST(PROD.[EmployerKey] AS int) = 18) AND				-- 18	==	Child Life Insurance
							(CAST(OPT.[Employerkey] AS int) BETWEEN 1 AND 5)		-- 1	==	Child Life Insurance
							)
				)
	)			 
	
	
/************************************************************
		Update OptionBAFFCode values
************************************************************/
UPDATE	DO
SET		[OptionBAFFCode6] = OPT.[EmployerKey]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '6'
AND		DO.[PolicyNumber] = 'LifeLTD'


UPDATE	DO
SET		[OptionBAFFCode13] = OPT.[EmployerKey]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '13'
AND		DO.[PolicyNumber] = 'LifeLTD'


UPDATE	DO
SET		[OptionBAFFCode14] = OPT.[EmployerKey]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '14'
AND		DO.[PolicyNumber] = 'Life'


UPDATE	DO
SET		[OptionBAFFCode16] = OPT.[EmployerKey]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '16'
AND		DO.[PolicyNumber] = 'Life'


UPDATE	DO
SET		[OptionBAFFCode18] = OPT.[EmployerKey]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '18'
AND		DO.[PolicyNumber] = 'Life'


/************************************************************
		Update ReasonForTermination, Termination Date with CoverageEndDate for Life/LTD
************************************************************/
UPDATE	DO
SET		[ReasonForTermination] = 
			CASE 
				WHEN P.[eePersonStatusID] IN (1, 2, 3, 5) THEN CAST(P.[eePersonStatusID] AS varchar)
				ELSE Null
			END,					
		[TerminationDate] = 
			(
				SELECT	MAX(PC.[CoverageEndDate])
				FROM	ConsolidatedPendingPersCoverage50 AS PC
						INNER JOIN camProducts AS PROD
							ON PROD.ProductsID = PC.ProductsID
				WHERE	PC.[mapJobsID] = @intJobsID
				AND		PC.[PersonsID] = DO.[PersonsID]
				AND		PROD.[EmployerKey] IN (6, 13)
				AND		PC.[CoverageEndDate] IS NOT NULL
			)
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'
		

/************************************************************
		Update NewMemberID
************************************************************/
UPDATE	DO
SET		[NewMemberID] = DO.[MemberID]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[MemberID], '') != ISNULL(ADO.[MemberID], '')


/************************************************************
		Update PERSON Spouse Data 
************************************************************/
UPDATE	DO
SET		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents50 AS D
			ON D.PersonsID = PC.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Spouse Life Insurance
AND		DO.[PolicyNumber] = 'Life'
AND		D.[eeDependentRelationID] = 2										-- 2	== Spouse


/************************************************************
		Update PERSON Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[LifeCoverage] = 
			CASE [OptionBAFFCode13]
				WHEN '1' 	THEN 'Y'
				WHEN '99' 	THEN 'N'
				ELSE Null
			END
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'


/************************************************************
		Update PERSON LTD Coverage Data 
************************************************************/
UPDATE	DO
SET		[LTDCoverage] = 
			CASE [OptionBAFFCode6]
				WHEN '1' 	THEN 'Y'
				WHEN '99' 	THEN 'N'
				ELSE Null
			END
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'


/************************************************************
		Update Signature Date with the most recent 
		AssignmentDate for Life/LTD
************************************************************/
UPDATE	DO
SET		[SignatureDate] = 
			(
				SELECT 	MAX(PC.[AssignmentDate])
				FROM 	ConsolidatedPendingPersCoverage50 AS PC
						INNER JOIN camProducts AS PROD
							ON PROD.[ProductsID] = PC.[ProductsID]
						INNER JOIN camOptions AS OPT
							ON OPT.[ProductsID] = PC.[ProductsID]
							AND OPT.[OptionsID] = PC.[OptionsID]
				WHERE 	PC.[mapJobsID] = @intJobsID
				AND		(
							PROD.[EmployerKey] IN ('6', '13') AND
							OPT.[EmployerKey] = '1'
						)
				AND		PC.[PersonsID] = DO.[PersonsID]
			)
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'


/************************************************************
		for Life/LTD
		If Salary1Value != Salary1Value from last report
			Update EffectiveDate with the date the salary changed
		Else
			Leave Update EffectiveDate with the most recent
			CoverageChangeDate
************************************************************/
-- If the Salary has not changed, use the old SalaryChangDate 
-- that stored in the Archive table
UPDATE 	DO
SET		[SalaryChangeDate] = ADO.[SalaryChangeDate]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[MapperID] = DO.[MapperID]
			AND ISNULL(ADO.[Salary], '') = ISNULL(DO.[Salary], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'
AND		ADO.[SalaryChangeDate] IS NOT NULL


-- Set the EffectiveDate to the max of the CoverageChangeDate
UPDATE	DO
SET		[EffectiveDate] = 
			(
				SELECT 	MAX(PC.[CoverageChangeDate])
				FROM 	ConsolidatedPendingPersCoverage50 AS PC
						INNER JOIN camProducts AS PROD
							ON PROD.[ProductsID] = PC.[ProductsID]
						INNER JOIN camOptions AS OPT
							ON OPT.[ProductsID] = PC.[ProductsID]
							AND OPT.[OptionsID] = PC.[OptionsID]
				WHERE 	PC.[mapJobsID] = @intJobsID
				AND		PROD.[EmployerKey] IN ('6', '13')
				AND		PC.[PersonsID] = DO.[PersonsID]
			)
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'


-- Update the SalaryChangeDate if Salary changed
UPDATE	DO
SET		[SalaryChangeDate] = Sal.[DataChangeDate]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
		INNER JOIN PersonSalaryValue50 AS Sal
			ON Sal.[PersonsID] = DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'
AND 	ISNULL(DO.[Salary], '') != ISNULL(ADO.[Salary], '')


-- Use the max between SalaryChangeDate and CoverageChangeDate
UPDATE	DO
SET		[EffectiveDate] = [dbo].[mapMaxDate]([EffectiveDate], [SalaryChangeDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'LifeLTD'


/************************************************************
		Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[SpouseCoverage] = 
			CASE [OptionBAFFCode16]
				WHEN '1' 	THEN 'Y'
				WHEN '99' 	THEN 'N'
				ELSE Null
			END
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'


/************************************************************
		Update PERSON ChildLife Coverage Data 
************************************************************/
UPDATE	DO
SET		[ChildCoverage] = 
			CASE [OptionBAFFCode18]
				WHEN '1' 	THEN 'Y'
				WHEN '99' 	THEN 'N'
				ELSE Null
			END
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'


/************************************************************
		Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[EECovered] = 'Member',
		[Product] = 'Life',
		[EEBenefitEffectiveDate] = Null,
		[EEBenefitQualifyingDate] = PC.[CoverageChangeDate],
		[EEBenefitSignatureDate] = PC.[AssignmentDate],
		[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	EE Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	EE Life Insurance


UPDATE	DO
SET		[EEBenefitTerminationReason] = 
			CASE 
				WHEN P.[eePersonStatusID] IN (1, 2, 3, 5) THEN CAST(P.[eePersonStatusID] AS varchar)
				ELSE Null
			END,					
		[EEBenefitTerminationDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
		INNER JOIN Persons50 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		DO.[OptionBAFFCode14] = '99'
AND		ISNULL(DO.[OptionBAFFCode14], '') != ISNULL(ADO.[OptionBAFFCode14], '')
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	EE Life Insurance


/************************************************************
		Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[SpouseCovered] = 'Spouse',
		[SpouseProduct] = 'Life',
		[SpouseBenefitEffectiveDate] = Null,
		[SpouseBenefitQualifyingDate] = Null,
		[SpouseBenefitSignatureDate] = PC.[AssignmentDate],
		[SpouseBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Spouse Life Insurance


UPDATE	DO
SET		[SpouseBenefitTerminationReason] = 
			CASE 
				WHEN P.[eePersonStatusID] IN (1, 2, 3, 5) THEN CAST(P.[eePersonStatusID] AS varchar)
				ELSE Null
			END,					
		[SpouseBenefitTerminationDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
		INNER JOIN Persons50 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		DO.[OptionBAFFCode16] = '99'
AND		ISNULL(DO.[OptionBAFFCode16], '') != ISNULL(ADO.[OptionBAFFCode16], '')
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance


/************************************************************
		Update PERSON Child Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[ChildCovered] = 'Child',
		[ChildProduct] = 'Life',
		[ChildBenefitEffectiveDate] = Null,
		[ChildBenefitQualifyingDate] = PC.[CoverageChangeDate],
		[ChildBenefitSignatureDate] = PC.[AssignmentDate],
		[ChildBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.[EmployersID] = DO.[MapEmployersID]
			AND PC.[MapJobsID] = DO.[MapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET		[ChildBenefitTerminationReason] = 
			CASE 
				WHEN P.[eePersonStatusID] IN (1, 2, 3, 5) THEN CAST(P.[eePersonStatusID] AS varchar)
				ELSE Null
			END,					
		[ChildBenefitTerminationDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
		INNER JOIN Persons50 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'
AND		ISNULL(DO.[OptionBAFFCode18], '') != ISNULL(ADO.[OptionBAFFCode18], '')
AND		DO.[OptionBAFFCode18] = '99'
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance


/************************************************************
		Update Signature Date with the most recent 
		AssignmentDate for Life
************************************************************/
UPDATE	DO
SET		[SignatureDate] = 
			(
				SELECT 	MAX(PC.[AssignmentDate])
				FROM 	ConsolidatedPendingPersCoverage50 AS PC
						INNER JOIN camProducts AS PROD
							ON PROD.[ProductsID] = PC.[ProductsID]
						INNER JOIN camOptions AS OPT
							ON OPT.[ProductsID] = PC.[ProductsID]
							AND OPT.[OptionsID] = PC.[OptionsID]
				WHERE 	PC.[mapJobsID] = @intJobsID
				AND		(
								(
									PROD.[EmployerKey] IN ('14', '16') AND
									OPT.[EmployerKey] = '1'
								)
						OR		(
									PROD.[EmployerKey] = '18' AND
									OPT.[EmployerKey] IN ('1', '2', '3', '4', '5')
								)
						)
				AND		PC.[PersonsID] = DO.[PersonsID]
			)
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = 'Life'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
Blanks
*************************************************************************/
INSERT INTO DataOutSapientC04LifeLTDUnum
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
		[FillerAR],														-- [FillerAR],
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
		[SalesEmployee],												-- [SalesEmployee],
		[LifeCoverage],													-- [LifeCoverage],
		[LTDCoverage],													-- [LTDCoverage],
		[FillerBJ],														-- [FillerBJ],
		[FillerBK],														-- [FillerBK],
		[FillerBL],														-- [FillerBL],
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
				Null,													-- [FillerAR],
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
				Null,													-- [SalesEmployee],
				Null,													-- [LifeCoverage],
				Null,													-- [LTDCoverage],
				Null,													-- [FillerBJ],
				Null,													-- [FillerBK],
				Null,													-- [FillerBL],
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

