CREATE PROCEDURE stage.DE_PremiumProcessingEnrollmentsByLocation
	@intEmployersID int,
	@intAdministrationID int,
	@intEmployersLocationID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: DE_PremiumProcessingEnrollmentsByLocation
	-- Purpose	: Created for CoPERA - DE-09
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/4/2005

	-- Modifications:
	
	Date			Name			Description
06/30/2010		Carlis Knight		QC# 92224 - All locations don't work
**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int, @intAdministrationID int, @intEmployersLocationID int
--SELECT @intEmployersID = 121, @intAdministrationID = 862, @intEmployersLocationID = 1290
-- End Test Data

SET NOCOUNT ON

Create Table #tblEnrollments(
	SSN char(11),
	LastName varchar(50),
	FirstName varchar(50),
	EmployerKey varchar(30),
	Name varchar(50),
	OrgFieldValue varchar(100),
	OptionName varchar(255),
	MonthlyCostPost decimal(18,2),
	apcOptionName varchar(255),
	apcMonthlyCostPost decimal(18,2),
	ppcOptionName varchar(255),
	ppcMonthlyCostPost decimal(18,2))

IF (@intEmployersLocationID = 0)
	BEGIN
		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (PersonCoverage pc
				INNER JOIN Options o ON pc.OptionsID = o.OptionsID
				LEFT OUTER JOIN (AppPersonCoverage apc
					INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID)
					ON pc.PersonsCoverageID = apc.PersonsCoverageID
				LEFT OUTER JOIN (PendingPersCoverage ppc 
					INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID)
					ON pc.PersonsCoverageID = ppc.PersonsCoverageID)
				ON p.PersonsID = pc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND (o.OptOutFlag = 0 OR o1.OptOutFlag = 0 OR o2.OptOutFlag = 0)
			AND (pc.CoverageEndDate > getdate() OR pc.CoverageEndDate IS NULL)
			AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)

		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (AppPersonCoverage apc
				INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID
				LEFT OUTER JOIN (PersonCoverage pc
					INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
					ON apc.PersonsCoverageID = pc.PersonsCoverageID
				LEFT OUTER JOIN (PendingPersCoverage ppc 
					INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID)
					ON apc.PersonsCoverageID = ppc.PersonsCoverageID)
				ON p.PersonsID = apc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND (o1.OptOutFlag = 0 OR o2.OptOutFlag = 0)
			AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)
			AND pc.PersonsCoverageID IS NULL

		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (PendingPersCoverage ppc
				INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID
				LEFT OUTER JOIN (PersonCoverage pc
					INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
					ON ppc.PersonsCoverageID = pc.PersonsCoverageID
				LEFT OUTER JOIN (AppPersonCoverage apc 
					INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID)
					ON ppc.PersonsCoverageID = apc.PersonsCoverageID)
				ON p.PersonsID = ppc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND o2.OptOutFlag = 0
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)
			AND pc.PersonsCoverageID IS NULL
			AND apc.PersonsCoverageID IS NULL
	END
ELSE
	BEGIN
		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (PersonCoverage pc
				INNER JOIN Options o ON pc.OptionsID = o.OptionsID
				LEFT OUTER JOIN (AppPersonCoverage apc
					INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID)
					ON pc.PersonsCoverageID = apc.PersonsCoverageID
				LEFT OUTER JOIN (PendingPersCoverage ppc 
					INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID)
					ON pc.PersonsCoverageID = ppc.PersonsCoverageID)
				ON p.PersonsID = pc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND p.EmployersLocationID = @intEmployersLocationID
			AND (o.OptOutFlag = 0 OR o1.OptOutFlag = 0 OR o2.OptOutFlag = 0)
			AND (pc.CoverageEndDate > getdate() OR pc.CoverageEndDate IS NULL)
			AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)

		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (AppPersonCoverage apc
				INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID
				LEFT OUTER JOIN (PersonCoverage pc
					INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
					ON apc.PersonsCoverageID = pc.PersonsCoverageID
				LEFT OUTER JOIN (PendingPersCoverage ppc 
					INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID)
					ON apc.PersonsCoverageID = ppc.PersonsCoverageID)
				ON p.PersonsID = apc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND p.EmployersLocationID = @intEmployersLocationID
			AND (o1.OptOutFlag = 0 OR o2.OptOutFlag = 0)
			AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)
			AND pc.PersonsCoverageID IS NULL

		INSERT INTO #tblEnrollments
		SELECT	p.SSN AS [SSN],
			p.LastName AS [Last Name],
			p.FirstName AS [First Name],
			el.EmployerKey AS [Location #],
			el.Name AS [Location Name],
			ofv.OrgFieldValue AS [Pay Type],
			o.OptionName AS [Current Option],
			pc.MonthlyCostPost AS [Current Monthly Cost],
			o1.OptionName AS [Pending Payment Option],
			apc.MonthlyCostPost AS [Pending Payment Monthly Cost],
			o2.OptionName AS [Pending EOI Option],
			ppc.MonthlyCostPost AS [Pending EOI Monthly Cost]
		FROM 	Persons p
			INNER JOIN (EmployersLocation el 
				INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
				ON p.EmployersLocationID = el.EmployersLocationID
			INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
				ON p.PersonsID = pov.PersonsID
			INNER JOIN (PendingPersCoverage ppc
				INNER JOIN Options o2 ON ppc.OptionsID = o2.OptionsID
				LEFT OUTER JOIN (PersonCoverage pc
					INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
					ON ppc.PersonsCoverageID = pc.PersonsCoverageID
				LEFT OUTER JOIN (AppPersonCoverage apc 
					INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID)
					ON ppc.PersonsCoverageID = apc.PersonsCoverageID)
				ON p.PersonsID = ppc.PersonsID
		WHERE	p.EmployersID = @intEmployersID
			AND ela.AdministrationID = @intAdministrationID
			AND p.EmployersLocationID = @intEmployersLocationID
			AND o2.OptOutFlag = 0
			AND (ppc.CoverageEndDate > getdate() OR ppc.CoverageEndDate IS NULL)
			AND pc.PersonsCoverageID IS NULL
			AND apc.PersonsCoverageID IS NULL
	END

SELECT	SSN AS [SSN],
	LastName AS [Last Name],
	FirstName AS [First Name],
	EmployerKey AS [Location #],
	Name AS [Location Name],
	OrgFieldValue AS [Pay Type],
	OptionName AS [Current Option],
	MonthlyCostPost AS [Current Monthly Cost],
	apcOptionName AS [Pending Payment Option],
	apcMonthlyCostPost AS [Pending Payment Monthly Cost],
	ppcOptionName AS [Pending EOI Option],
	ppcMonthlyCostPost AS [Pending EOI Monthly Cost]
FROM 	#tblEnrollments
ORDER BY SSN

drop table #tblEnrollments
