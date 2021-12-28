SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C010_UHC_Sentry    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C010_UHC_Sentry]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C010_UHC_Sentry]
GO


/******** File 			- DataOutInterface for COBRA	******** 
 ******** Created By   	- Hung Bui						******** 
 ******** Date 			- 11/06/2001	 				********/

/*******************************************************************************
Document History

Date		Author			Description

11/06/2001	Hung Bui		Created
11/07/2001	Hung Bui		Modified	Added more logic into the WHERE clause
11/08/2001	Hung Bui		Completed	Coding
12/19/2001	Hung Bui		Modified	Qualifying event code for event "change to ineligible class" S/B "2"
										22 --> 2
										We need to send the address on the dependents when the employee isn't sent.
										Also please eliminate the test location.
01/07/2002	Hung Bui		Modified	Added column DependentSSN to the output file.
01/09/2002	Hung Bui		Modified	Corrections on Qualifying Events, Qualifying Event Date,
										Billing Begin Date, Medical Plan, Medical Plan Tier
01/10/2002	Hung Bui		Modified	Corrections on people that declined coverages
03/13/2002	Hung Bui		Modified	Added code to support new specificiations for
										MedicalPlan, DentalPlan, and VisionPlan code
04/11/2002	Hung Bui		Modified	Changed code to pull dependents that eligiblie for COBRA										
05/16/2002	Chris Richards	Modified	Made the Script work with the 4.0 Database
										--Not Sending Dead Employee's
05/30/2002	Hung Bui		Modified	Implement revision 1.7
										Added HealthCare Flexible Spending Account code & cost
07/12/2002	Hung Bui		Modified	Implement revision 1.9
										Includes overage dependents of Retirees and Direct Pay
										Employees
07/24/2002	Hung Bui		Modified	Implement revision 2.0
08/28/2002	Hung Bui		Modified	Campus is flagging the OverageCoverageFlag for dependents that are
										not child. We need to include children only.
05/12/2003	Hung Bui		Modified	Changed Medical and Dental Code mapping to include translations for 
										dependents of Retirees in Section 5.1.1 and 5.1.2. 
05/19/2003	Chris Richards	Modified	Modified the code from the above section to pull the EmployerKey
										from the OrgField Table to get the Medical Codes
*******************************************************************************/

CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C010_UHC_Sentry](	@intEmployersID int,
															@intJobsID as int)
AS

SET NOCOUNT ON

DECLARE @HCFSAOptionCode	char(8)

SET @HCFSAOptionCode = '228500-2'

-- Purge the data for the load
DELETE 	DataOutPLICC010UHCSentry
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

/************************************************************
Insert new PERSON Data for DataOutPLICC010UHCSentry
************************************************************/
INSERT INTO DataOutPLICC010UHCSentry
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- RecordID
	[PersonsID],
	[RecordSource],
	[MBRID],
	[Status],
	[LastName],
	[FirstName],
	[SSN],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[Sex],
	[DOB],
	-- [QualifyingEvent],
	-- [QualifyingEventDate],
	-- [BillingBeginDate],
	-- [MedicalPlan],
	-- [MedicalPlanTier],
	-- [DentalPlan],
	-- [DentalPlanTier],
	-- [VisionPlan],
	-- [VisionPlanTier],
	-- [OtherPlan],
	-- [OtherPlanTier],
	-- [DependentsID],
	-- [DependentSSN],
	[Location],
	[OrgField3ID]
	-- [HCFSA],
	-- [MonthlyIncrements],
	-- [ErrorFlag],
	-- [ActionFlag]
	)
	(SELECT DISTINCT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		'P',
		'01' AS MBRID,
		'ee' AS Status,
		P.[LastName],
		P.[FirstName],
		P.[SSN],
		P.[Address],
		P.[Address2],
		P.[City],
		P.[State],
		P.[Zip],
		Sex = CASE P.[eeGenderID]
			WHEN 1 THEN 'M'
			WHEN 2 THEN 'F'
			ELSE 'x'
		END,
		P.[DateOfBirth],
		-- Evnt.EventName AS QualifyingEvent,
		-- PC.EventDate AS QualifyingEventDate,
		-- DATEADD(day, 1, PC.CoverageEndDate) AS BillingBeginDate,
		-- CP.ProductName,
		-- CL.CoverageLevelDescription AS MedicalPlanTier,
		-- Null AS [DentalPlan],
		-- Null AS [DentalPlanTier],
		-- Null AS [VisionPlan],
		-- Null AS [VisionPlanTier],
		-- Null AS [OtherPlan],
		-- Null AS [OtherPlanTier],
		-- Null AS [DependentsID],
		-- [DependentSSN],
		P.[EmployersLocationID],
		[OrgField3ID]
		-- Null AS [HCFSA],
		-- Null AS [MonthlyIncrements],
		-- Null AS [ErrorFlag],
		-- Null AS [ActionFlag] 
	FROM 	Persons40 AS P 
			INNER JOIN PersonDependentCobraCoverage40 PDCC 
				ON PDCC.PersonsID = P.PersonsID
			INNER JOIN PersonCoverage40 AS PERCOV 
				ON PERCOV.mapEmployersID = P.mapEmployersID
				AND PERCOV.PersonsID = P.PersonsID
				AND	PERCOV.PersonsID = PDCC.PersonsID
				AND	PERCOV.ProductsID = PDCC.ProductsID
				AND	PERCOV.OptionsID = PDCC.OptionsID
			INNER JOIN camEmployersLocation AS EL 
				ON EL.EmployersID = PDCC.EmployersID
				AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN camProducts AS CP 
				ON CP.EmployersID = PDCC.EmployersID
				AND CP.ProductsID = PDCC.ProductsID
			INNER JOIN camOptions AS CO 
				ON CO.EmployersID = PDCC.EmployersID
				AND CO.ProductsID = PDCC.ProductsID
				AND CO.OptionsID = PDCC.OptionsID
	-- HTB CODECHANGE 20020515
	-- Excluding Retiree classes
			INNER JOIN camClasses AS CC ON CC.EmployersID = P.EmployersID
				AND CC.eeClassID = P.eeClassID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	AND		PDCC.DependentsID IS NULL
	-- HTB CODECHANGE 04/11/2002
--	AND		PC.CoverageEndDate IS NOT NULL
	AND		PERCOV.CoverageBeginDate != PDCC.CoverageEndDate
	AND		P.DeathDate IS NULL
	AND		(
			((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
			OR ((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
			)
	AND 	CHARINDEX('-', EL.Name, 1) = 0										-- Excluding Test Locations
	AND		CAST(CC.EmployerKey AS smallint) NOT BETWEEN 10 AND 20				-- Excluding Retirees
	AND		CAST(CC.EmployerKey AS smallint) NOT BETWEEN 5 AND 6				-- Excluding Direct Pay
	)
		

/************************************************************
Insert new DEPENDENT Data for DataOutPLICC010UHCSentry
************************************************************/
INSERT INTO DataOutPLICC010UHCSentry
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- RecordID
	[PersonsID],
	[RecordSource],
	[DependentsID],
	[MBRID],
	[Status],
	[LastName],
	[FirstName],
	[SSN],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[Sex],
	[DOB],
	-- [QualifyingEvent],
	-- [QualifyingEventDate],
	-- [BillingBeginDate],
	-- [MedicalPlan],
	-- [MedicalPlanTier],
	-- [DentalPlan],
	-- [DentalPlanTier],
	-- [VisionPlan],
	-- [VisionPlanTier],
	-- [OtherPlan],
	-- [OtherPlanTier],
	[DependentSSN],
	[Location],
	[OrgField3ID]
	-- [HCFSA],
	-- [MonthlyIncrements],
	-- [ErrorFlag],
	-- [ActionFlag]
	)
	(SELECT DISTINCT D.mapEmployersID,
		D.mapJobsID,
		D.mapFileLoadLogID,
		D.PersonsID,
		'D',
		D.DependentsID,
		RIGHT('0' + CAST(D.DependentOrder AS varchar), 2) AS MBRID,
		Status = CASE D.eeDependentRelationID
					WHEN 1 THEN 'ch'
					WHEN 2 THEN 'sp'
					ELSE 'na'
				END,
		D.[LastName],
		D.[FirstName],
		P.[SSN],
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Address]
			ELSE 
				CASE LEN(D.[Address])
					WHEN 0 THEN P.[Address]
					ELSE ISNULL(D.[Address], P.[Address])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Address2]
			ELSE 
				CASE LEN(D.[Address2])
					WHEN 0 THEN P.[Address2]
					ELSE ISNULL(D.[Address2], P.[Address2])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[City]
			ELSE 
				CASE LEN(D.[City])
					WHEN 0 THEN P.[City]
					ELSE ISNULL(D.[City], P.[City])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[State]
			ELSE 
				CASE LEN(D.[State])
					WHEN 0 THEN P.[State]
					ELSE ISNULL(D.[State], P.[State])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Zip]
			ELSE
				CASE LEN(D.[Zip])
					WHEN 0 THEN P.[Zip]
					ELSE ISNULL(D.[Zip], P.[Zip])
				END
		END,
		Sex = CASE D.[eeGenderID]
			WHEN 1 THEN 'M'
			WHEN 2 THEN 'F'
			ELSE 'x'
		END,
		D.[DateOfBirth],
		-- Evnt.EventName AS QualifyingEvent,
		-- PC.EventDate AS QualifyingEventDate,
		-- DATEADD(day, 1, PC.CoverageEndDate) AS BillingBeginDate,
		-- CP.ProductName,
		-- CL.CoverageLevelDescription AS MedicalPlanTier,
		-- Null AS [DentalPlan],
		-- Null AS [DentalPlanTier],
		-- Null AS [VisionPlan],
		-- Null AS [VisionPlanTier],
		-- Null AS [OtherPlan],
		-- Null AS [OtherPlanTier],
		D.[SSN] AS [DependentSSN],
		P.[EmployersLocationID],
		P.[OrgField3ID]
		-- Null AS [HCFSA],
		-- Null AS [MonthlyIncrements],
		-- Null AS [ErrorFlag],
		-- Null AS [ActionFlag] 
	FROM 	Persons40 AS P 
			INNER JOIN Dependents40 AS D 
				ON D.mapEmployersID = P.mapEmployersID
				AND	D.mapJobsID = P.mapJobsID 
				AND D.PersonsID = P.PersonsID
			INNER JOIN PersonDependentCobraCoverage40 PDCC 
				ON P.PersonsID = PDCC.PersonsID
				AND	PDCC.DependentsID = D.DependentsID
			INNER JOIN PersonCoverage40 AS PERCOV 
				ON PERCOV.mapEmployersID = P.mapEmployersID
				AND	PERCOV.mapJobsID = P.mapJobsID 
				AND PERCOV.PersonsID = P.PersonsID
				AND	PERCOV.PersonsID = PDCC.PersonsID
				AND	PERCOV.ProductsID = PDCC.ProductsID
				AND	PERCOV.OptionsID = PDCC.OptionsID
			INNER JOIN camEmployersLocation AS EL 
				ON EL.EmployersID = PDCC.EmployersID
				AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN camProducts AS CP 
				ON CP.EmployersID = PDCC.EmployersID
				AND CP.ProductsID = PDCC.ProductsID
			INNER JOIN camOptions AS CO 
				ON CO.EmployersID = PDCC.EmployersID
				AND CO.ProductsID = PDCC.ProductsID
				AND CO.OptionsID = PDCC.OptionsID
			INNER JOIN DependentCoverage40 AS DC 
				ON DC.mapEmployersID = D.mapEmployersID
				AND	DC.mapJobsID = D.mapJobsID 
				AND	DC.DependentsID = D.DependentsID
				AND DC.PersonsCoverageID = PERCOV.PersonsCoverageID
			-- HTB CODECHANGE 20020515
			-- Excluding Retiree classes
			INNER JOIN camClasses AS CC 
				ON CC.EmployersID = P.EmployersID
				AND CC.eeClassID = P.eeClassID
			-- HTB CODECHANGE 20020828
			-- Excluding overage non children
			INNER JOIN cameeDependentRelation AS DR
				ON DR.eeDependentRelationID = D.eeDependentRelationID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	-- HTB CODECHANGE 04/11/2002
--	AND		P.COBRAFlag = 1
--	AND		PC.CoverageEndDate IS NOT NULL
	AND 	DC.CoverageBeginDate != PDCC.CoverageEndDate
	AND		(
			((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
			OR ((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
			)
	AND 	CHARINDEX('-', EL.Name, 1) = 0										-- Excluding Test Locations
	AND		(
			(
			(CAST(CC.EmployerKey AS smallint) NOT BETWEEN 10 AND 20) AND		-- Excluding Retirees
			(CAST(CC.EmployerKey AS smallint) NOT BETWEEN 5 AND 6)
			)																	-- Excluding Direct Pay
			OR		
			(
			(
			(CAST(CC.EmployerKey AS smallint) BETWEEN 10 AND 20) OR				-- Excluding Retirees
			(CAST(CC.EmployerKey AS smallint) BETWEEN 5 AND 6)
			)																	-- Excluding Direct Pay
			AND (DC.OverageCoverageFlag = 1)
			AND	(DR.RelationType IN (4, 5))
			)
			)
	)


/************************************************************
Insert new DEPENDENT Data for DataOutPLICC010UHCSentry 2
This will get Dependents where the Employee has Termed
************************************************************/
INSERT INTO DataOutPLICC010UHCSentry
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- RecordID
	[PersonsID],
	[RecordSource],
	[DependentsID],
	[MBRID],
	[Status],
	[LastName],
	[FirstName],
	[SSN],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[Sex],
	[DOB],
	-- [QualifyingEvent],
	-- [QualifyingEventDate],
	-- [BillingBeginDate],
	-- [MedicalPlan],
	-- [MedicalPlanTier],
	-- [DentalPlan],
	-- [DentalPlanTier],
	-- [VisionPlan],
	-- [VisionPlanTier],
	-- [OtherPlan],
	-- [OtherPlanTier],
	[DependentSSN],
	[Location],
	[OrgField3ID]
	-- [HCFSA],
	-- [MonthlyIncrements],
	-- [ErrorFlag],
	-- [ActionFlag]
	)
	(SELECT DISTINCT D.mapEmployersID,
		D.mapJobsID,
		D.mapFileLoadLogID,
		D.PersonsID,
		'D',
		D.DependentsID,
		RIGHT('0' + CAST(D.DependentOrder AS varchar), 2) AS MBRID,
		Status = CASE D.eeDependentRelationID
					WHEN 1 THEN 'ch'
					WHEN 2 THEN 'sp'
					ELSE 'na'
				END,
		D.[LastName],
		D.[FirstName],
		P.[SSN],
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Address]
			ELSE 
				CASE LEN(D.[Address])
					WHEN 0 THEN P.[Address]
					ELSE ISNULL(D.[Address], P.[Address])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Address2]
			ELSE 
				CASE LEN(D.[Address2])
					WHEN 0 THEN P.[Address2]
					ELSE ISNULL(D.[Address2], P.[Address2])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[City]
			ELSE 
				CASE LEN(D.[City])
					WHEN 0 THEN P.[City]
					ELSE ISNULL(D.[City], P.[City])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[State]
			ELSE 
				CASE LEN(D.[State])
					WHEN 0 THEN P.[State]
					ELSE ISNULL(D.[State], P.[State])
				END
		END,
		CASE D.SameAddressAsPerson
			WHEN 1 THEN P.[Zip]
			ELSE
				CASE LEN(D.[Zip])
					WHEN 0 THEN P.[Zip]
					ELSE ISNULL(D.[Zip], P.[Zip])
				END
		END,
		Sex = CASE D.[eeGenderID]
			WHEN 1 THEN 'M'
			WHEN 2 THEN 'F'
			ELSE 'x'
		END,
		D.[DateOfBirth],
		-- Evnt.EventName AS QualifyingEvent,
		-- PC.EventDate AS QualifyingEventDate,
		-- DATEADD(day, 1, PC.CoverageEndDate) AS BillingBeginDate,
		-- CP.ProductName,
		-- CL.CoverageLevelDescription AS MedicalPlanTier,
		-- Null AS [DentalPlan],
		-- Null AS [DentalPlanTier],
		-- Null AS [VisionPlan],
		-- Null AS [VisionPlanTier],
		-- Null AS [OtherPlan],
		-- Null AS [OtherPlanTier],
		D.[SSN] AS [DependentSSN],
		P.[EmployersLocationID],
		P.[OrgField3ID]
		-- Null AS [HCFSA],
		-- Null AS [MonthlyIncrements],
		-- Null AS [ErrorFlag],
		-- Null AS [ActionFlag] 
	FROM 	Persons40 AS P 
			INNER JOIN Dependents40 AS D 
				ON D.mapEmployersID = P.mapEmployersID
				AND	D.mapJobsID = P.mapJobsID 
				AND D.PersonsID = P.PersonsID
			INNER JOIN PersonDependentCobraCoverage40 PDCC 
				ON P.PersonsID = PDCC.PersonsID
			INNER JOIN PersonCoverage40 AS PERCOV 
				ON PERCOV.mapEmployersID = P.mapEmployersID
				AND	PERCOV.mapJobsID = P.mapJobsID 
				AND PERCOV.PersonsID = P.PersonsID
				AND	PERCOV.PersonsID = PDCC.PersonsID
				AND	PERCOV.ProductsID = PDCC.ProductsID
				AND	PERCOV.OptionsID = PDCC.OptionsID
			INNER JOIN camEmployersLocation AS EL 
				ON EL.EmployersID = PDCC.EmployersID
				AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN camProducts AS CP 
				ON CP.EmployersID = PDCC.EmployersID
				AND CP.ProductsID = PDCC.ProductsID
			INNER JOIN camOptions AS CO 
				ON CO.EmployersID = PDCC.EmployersID
				AND CO.ProductsID = PDCC.ProductsID
				AND CO.OptionsID = PDCC.OptionsID
			INNER JOIN DependentCoverage40 AS DC 
				ON DC.mapEmployersID = D.mapEmployersID
				AND	DC.mapJobsID = D.mapJobsID 
				AND	DC.DependentsID = D.DependentsID
				AND DC.PersonsCoverageID = PERCOV.PersonsCoverageID
				AND	DC.EventDate = PDCC.EventDate	--CCR - 8/19/2002
				AND	DC.eeEventID = PDCC.eeEventsID  	--CCR - 8/19/2002
			-- HTB CODECHANGE 20020515
			-- Excluding Retiree classes
			INNER JOIN camClasses AS CC ON CC.EmployersID = P.EmployersID
				AND CC.eeClassID = P.eeClassID
			-- HTB CODECHANGE 20020828
			-- Excluding overage non children
			INNER JOIN cameeDependentRelation AS DR
				ON DR.eeDependentRelationID = D.eeDependentRelationID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	AND 	DC.CoverageBeginDate != PDCC.CoverageEndDate
	AND		(
			((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
			OR ((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
			)
	AND 	CHARINDEX('-', EL.Name, 1) = 0		-- Excluding Test Locations
	AND		P.TerminationDate IS NOT NULL
	AND		PDCC.eeEventsID = 36   	--CCR - 8/19/2002
	AND		D.DependentsID NOT IN
			(
			SELECT	DependentsID
			FROM	DataOutPLICC010UHCSentry
			WHERE	mapJobsID = @intJobsID
			AND		DependentsID IS NOT NULL
			)
	AND		D.DependentsID NOT IN
			(
			SELECT	DependentsID
			FROM	PersonDependentCobraCoverage40
			WHERE	PersonsID = D.PersonsID
			AND		DependentsID IS NOT NULL
			)
	AND		(
				(
				(CAST(CC.EmployerKey AS smallint) NOT BETWEEN 10 AND 20) AND		-- Excluding Retirees
				(CAST(CC.EmployerKey AS smallint) NOT BETWEEN 5 AND 6)
				)																	-- Excluding Direct Pay
			OR		
				(
					(
					(CAST(CC.EmployerKey AS smallint) BETWEEN 10 AND 20) OR				-- Excluding Retirees
					(CAST(CC.EmployerKey AS smallint) BETWEEN 5 AND 6)
					)																	-- Excluding Direct Pay
				AND (DC.OverageCoverageFlag = 1)
				AND	(DR.RelationType IN (4, 5))
				)
			)
	)


/************************************************************
Update existing PERSON Data for DataOutPLICC010UHCSentry
Employee's QualifyingEvent, QualifyingEventDate, BillingBeginDate
************************************************************/
UPDATE 	UHC
SET		QualifyingEvent = CAST(PDCC.[eeEventsID] AS VARCHAR),
		QualifyingEventDate = PDCC.EventDate,
		BillingBeginDate = DATEADD(day, 1, PDCC.CoverageEndDate)
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = PDCC.EmployersID
			AND CO.ProductsID = PDCC.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'P'
AND		(
		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
		OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
		OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
		OR (CP.EmployerKey = '17')											-- 17 == HealthCare FSA
		)


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, 
Dependent's QualifyingEvent, QualifyingEventDate, BillingBeginDate
************************************************************/
UPDATE 	UHC
SET		QualifyingEvent = CAST(PDCC.[eeEventsID] AS VARCHAR),
		QualifyingEventDate = PDCC.EventDate,
		BillingBeginDate = DATEADD(day, 1, PDCC.CoverageEndDate)
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
			AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO ON CO.EmployersID = PDCC.EmployersID
			AND CO.ProductsID = PDCC.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		(
		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
		OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
		OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
		OR ((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
		)


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, 
Dependent's QualifyingEvent, QualifyingEventDate, BillingBeginDate
DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		QualifyingEvent = CAST(DC.[eeEventID] AS VARCHAR),
		QualifyingEventDate = DC.EventDate,
		BillingBeginDate = DATEADD(day, 1, DC.CoverageEndDate)
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = PDCC.EmployersID
			AND CO.ProductsID = PDCC.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		(
		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
		OR ((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
		OR ((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
		OR ((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
		)
AND		UHC.QualifyingEvent IS NULL


/************************************************************
Update existing PERSON Data for DataOutPLICC010UHCSentry, Employee's Medical Product Selection
************************************************************/
UPDATE 	UHC
SET		[MedicalPlan] = CO.EmployerKey,		
		[MedicalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDMed] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'P'
AND		PDCC.DependentsID is null
AND		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Medical Product Selection

For the dependent, if Org Field 4 (Retiree Alternative Plan) exists and 
Org date 3 (Alternative Option End Date) is null, use Org Field 4 to determine Medical Plan
************************************************************/
UPDATE 	UHC
SET		[MedicalPlan] = 
			CASE
			--	WHEN (ISNULL(P.[OrgField4ID], 0) != 0) AND (OrgDate3 IS NULL) THEN P.[OrgField4ID]
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (OrgDate3 IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.EmployerKey
			END,		
		[MedicalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDMed] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
			AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN Persons40 AS P
			ON P.[PersonsID] = UHC.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OF4 
			ON P.OrgField4ID = OF4.OrgFieldID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Medical Product Selection
DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[MedicalPlan] = 
			CASE
				--WHEN (ISNULL(P.[OrgField4ID], 0) != 0) AND (OrgDate3 IS NULL) THEN P.[OrgField4ID]
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (OrgDate3 IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.EmployerKey
			END,		
		[MedicalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDMed] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN Persons40 AS P
			ON P.[PersonsID] = UHC.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OF4 
			ON P.OrgField4ID = OF4.OrgFieldID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '1') AND (CO.EmployerKey NOT IN ('12', '13')))	-- 1 == Medical
AND		UHC.[MedicalPlan] IS NULL


/************************************************************
Update existing PERSON Data for DataOutPLICC010UHCSentry, Employee's Dental Insurance Election
************************************************************/
UPDATE 	UHC
SET		[DentalPlan] = CO.EmployerKey,		
		[DentalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDDent] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'P'
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Dental Product Selection
************************************************************/
UPDATE 	UHC
SET		[DentalPlan] = CO.EmployerKey,		
		[DentalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDDent] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
			AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Dental Product Selection
DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[DentalPlan] = CO.EmployerKey,		
		[DentalPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDDent] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
AND		UHC.[DentalPlan] IS NULL


/************************************************************
Update existing PERSON Data for DataOutPLICC010UHCSentry, Employee's Vision Insurance Election
************************************************************/
UPDATE 	UHC
SET		[VisionPlan] = CO.EmployerKey,		
		[VisionPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDVis] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'P'
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision


/************************************************************
-- Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Vision Product Selection
************************************************************/
UPDATE 	UHC
SET		[VisionPlan] = CO.EmployerKey,		
		[VisionPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDVis] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
			AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
		ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's Vision Product Selection
DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[VisionPlan] = CO.EmployerKey,		
		[VisionPlanTier] = PDCC.eeCoverageLevelsID,
		[TableRecordIDVis] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
AND		UHC.[VisionPlan] IS NULL


/************************************************************
Update existing PERSON Data for DataOutPLICC010UHCSentry, Employee's HealthCare Flexible Spending Account
************************************************************/
UPDATE 	UHC
SET		[HCFSA] = 
			CASE CO.EmployerKey
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,	
		[MonthlyIncrements] = PERCOV.MonthlyCost,
		[TableRecordIDFSA] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'P'
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's HealthCare Flexible Spending Account
************************************************************/
UPDATE 	UHC
SET		[HCFSA] = 
			CASE CO.EmployerKey
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,		
		[MonthlyIncrements] = PERCOV.MonthlyCost,
		[TableRecordIDFSA] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
			AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO 
			ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA


/************************************************************
Update existing Dependent Data for DataOutPLICC010UHCSentry, Dependent's HealthCare Flexible Spending Account
DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[HCFSA] = 
			CASE CO.EmployerKey
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,		
		[MonthlyIncrements] = PERCOV.MonthlyCost,
		[TableRecordIDFSA] = PDCC.TableRecordID
FROM 	DataOutPLICC010UHCSentry AS UHC
		INNER JOIN Dependents40 AS D 
			ON UHC.PersonsID = D.PersonsID
			AND UHC.DependentsID = D.DependentsID
		INNER JOIN PersonDependentCobraCoverage40 PDCC 
			ON UHC.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 AS PERCOV 
			ON PERCOV.mapEmployersID = UHC.mapEmployersID
			AND	PERCOV.mapJobsID = UHC.mapJobsID 
			AND PERCOV.PersonsID = UHC.PersonsID
			AND	PERCOV.PersonsID = PDCC.PersonsID
			AND	PERCOV.ProductsID = PDCC.ProductsID
			AND	PERCOV.OptionsID = PDCC.OptionsID
		INNER JOIN camEmployers AS E 
			ON E.EmployerKey = CAST(UHC.mapEmployersID AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.EmployersID = E.EmployersID
			AND CP.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions AS CO ON CO.EmployersID = CP.EmployersID
			AND CO.ProductsID = CP.ProductsID
			AND CO.OptionsID = PDCC.OptionsID
		INNER JOIN DependentCoverage40 AS DC 
			ON D.DependentsID = DC.DependentsID
			AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
WHERE	UHC.mapEmployersID = @intEmployersID
AND		UHC.RecordSource = 'D'
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA
AND		UHC.[HCFSA] IS NULL









GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

