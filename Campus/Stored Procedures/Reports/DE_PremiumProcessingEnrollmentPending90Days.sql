CREATE PROCEDURE [dbo].[DE_PremiumProcessingEnrollmentPending90Days]
	@intEmployersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: DE_PremiumProcessingEnrollmentPending
	-- Purpose	: Created for CoPERA - DE-06
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/4/2005

	-- Modifications:
	
	Date			Name			Description
06/30/2010		Carlis Knight		QC# 92222 - Include individuals who have never made a payment

**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int, @intDateDiff int
--SELECT @intEmployersID = 1, @intDateDiff = 0
-- End Test Data

SET NOCOUNT ON

SELECT	p.SSN AS [SSN],
		p.LastName AS [Last Name],
		p.FirstName AS [First Name],
		el.EmployerKey AS [Location #],
		el.Name AS [Location Name],
		ofv.OrgFieldValue AS [Pay Type],
		eps.PersonStatusName AS [Status],
		o.OptionName AS [Current Option],
		pc.MonthlyCostPost AS [Current Monthly Cost],
		convert(varchar,apc.AssignmentDate,101) AS [Date New Election Made],
		o1.OptionName AS [New Option],
		apc.MonthlyCostPost AS [New Monthly Cost],
		convert(varchar,pc.PaidThroughDate,101) AS [Paid Through Date],
		pppb.Balance AS [Premium Balance]
FROM 	Persons p
		INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (AppPersonCoverage apc
			INNER JOIN Options o1 ON apc.OptionsID = o1.OptionsID
			LEFT OUTER JOIN (PersonCoverage pc 
				INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
				ON apc.PersonsCoverageID = pc.PersonsCoverageID)
			ON p.PersonsID = apc.PersonsID
		LEFT OUTER JOIN PremiumPersonProductBalance pppb ON p.PersonsID = pppb.PersonsID AND pppb.ProductsID = 0
		INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID AND p.eePersonStatusID = eps.eePersonStatusID
WHERE	p.EmployersID = @intEmployersID 
		AND apc.eeApprovalFlagID = 3
		AND datediff(dd,apc.AssignmentDate,getdate()) > 90
		AND apc.CoverageEndDate IS NULL