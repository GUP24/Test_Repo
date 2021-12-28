IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[DE_NewOrChangedEnrollmentsForPERA]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[DE_NewOrChangedEnrollmentsForPERA]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.DE_NewOrChangedEnrollmentsForPERA
	@intEmployersID int,
	@intAdministrationID int,
	@intEmployersLocationID int,
	@dtFromDate smalldatetime,
	@dtToDate smalldatetime
AS


/**********************************************************************************************************************************************
--ProcedureName	: DE_NewOrChangedEnrollmentsForPERA (original DE_NewOrChangedEnrollments)
	-- Purpose	: Created for CoPERA - DE-01
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 2/25/2005

	-- Modifications:
	
	Date			Name			Description
	11/30/2005		Carlis Knight		TD #5230 - Spec v6.0
	06/06/2006		Carlis Knight		TD #5836 - Spec v7.0 - change from assignment date filter to datachangedate filter
	05/09/2008		Subhash				QC #8570 - Spec v8.0 - change to add new fileds to the DE
	06/07/2013		Subhash				SR478241 - Rev2013.01 - Remove Location Info Fileds from the Report for CoPERA ESO system
**********************************************************************************************************************************************/

--Begin Test Data
--DECLARE @intEmployersID int,@intAdministrationID int,@intEmployersLocationID int,@dtFromDate smalldatetime,@dtToDate smalldatetime
--SELECT @intEmployersID=68,@intAdministrationID=-99,@intEmployersLocationID=0,@dtFromDate='3/1/2013',@dtToDate='3/15/2013'
--End Test Data

--Begin Variable Declaration Section
DECLARE @tblEnrollments Table(
	EmployerKey varchar(30),
	Name varchar(50),
	--AdminContactName varchar(50),--SR478241
	--AdminEmailID varchar(50),
	--Phone varchar(20),
	--Address varchar(50),
	--Address2 varchar (50),
	--City varchar(40),
	--State char(2),
	--Zip varchar(10), --SR478241
	SSN varchar(11),
	PersonStatusName varchar(50),
	OrgFieldValue varchar(100),
	LastName varchar(50),
	FirstName varchar(50),
	PersonsCoverageID int,
	OptionName varchar(255),
	MonthlyCostPost decimal(18,2),
	CoverageEndDate smalldatetime,
	NewOption varchar(255),
	NewMonthlyCost decimal(18,2),
	PaidThroughDate varchar(10))
--End Variable Declaration Section

BEGIN
	SET NOCOUNT ON

	If @intEmployersLocationID = 0 AND @intAdministrationID = -99
		BEGIN
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate, 101)
			FROM	Persons p
				INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (PersonCoverage pc
					INNER JOIN Options o on pc.OptionsID = o.OptionsID
					LEFT OUTER JOIN (AppPersonCoverage apc
						INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID)
						ON pc.PersonsCoverageID = apc.PersonsCoverageID)
					ON p.PersonsID = pc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersID = @intEmployersID
				AND (convert(varchar,p.LocationChangeDate,101) between @dtFromDate and @dtToDate
					OR convert(varchar,pc.TerminationAssignmentDate,101) between @dtFromDate and @dtToDate)
				AND (o.OptOutFlag = 0 OR o2.OptOutFlag = 0)
			
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate,101)
			FROM	Persons p
				INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (AppPersonCoverage apc
					INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID
					LEFT OUTER JOIN (PersonCoverage pc
						INNER JOIN Options o on pc.OptionsID = o.OptionsID)
						ON apc.PersonsCoverageID = pc.PersonsCoverageID)
					ON p.PersonsID = apc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersID = @intEmployersID
				AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
				AND apc.PersonsCoverageID NOT IN (SELECT PersonsCoverageID FROM @tblEnrollments)
				AND appPersonRecordID in (SELECT DISTINCT AppPersonRecordID FROM AppPersonCoverageHistory WHERE EmployersID = @intEmployersID AND convert(varchar,HistoryDataChangeDate,101) between @dtFromDate and @dtToDate)
		END
	Else If @intEmployersLocationID = 0
		BEGIN
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate,101)
			FROM	Persons p
				INNER JOIN (EmployersLocation el 
					INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
					ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (PersonCoverage pc
					INNER JOIN Options o on pc.OptionsID = o.OptionsID
					LEFT OUTER JOIN (AppPersonCoverage apc
						INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID)
						ON pc.PersonsCoverageID = apc.PersonsCoverageID)
					ON p.PersonsID = pc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersID = @intEmployersID
				AND (convert(varchar,p.LocationChangeDate,101) between @dtFromDate and @dtToDate
					OR convert(varchar,pc.TerminationAssignmentDate,101) between @dtFromDate and @dtToDate)
				AND (o.OptOutFlag = 0 OR o2.OptOutFlag = 0)
				AND ela.AdministrationID = @intAdministrationID
			
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate,101)
			FROM	Persons p
				INNER JOIN (EmployersLocation el 
					INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
					ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (AppPersonCoverage apc
					INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID
					LEFT OUTER JOIN (PersonCoverage pc
						INNER JOIN Options o on pc.OptionsID = o.OptionsID)
						ON apc.PersonsCoverageID = pc.PersonsCoverageID)
					ON p.PersonsID = apc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersID = @intEmployersID
				AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
				AND apc.PersonsCoverageID NOT IN (SELECT PersonsCoverageID FROM @tblEnrollments)
				AND ela.AdministrationID = @intAdministrationID
				AND appPersonRecordID in (SELECT DISTINCT AppPersonRecordID FROM AppPersonCoverageHistory WHERE EmployersID = @intEmployersID AND convert(varchar,HistoryDataChangeDate,101) between @dtFromDate and @dtToDate)
		END
	ELSE
		BEGIN
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate,101)
			FROM	Persons p
				INNER JOIN (EmployersLocation el 
					INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
					ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (PersonCoverage pc
					INNER JOIN Options o on pc.OptionsID = o.OptionsID
					LEFT OUTER JOIN (AppPersonCoverage apc
						INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID)
						ON pc.PersonsCoverageID = apc.PersonsCoverageID)
					ON p.PersonsID = pc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersLocationID = @intEmployersLocationID
				AND (convert(varchar,p.LocationChangeDate,101) between @dtFromDate and @dtToDate
					OR convert(varchar,pc.TerminationAssignmentDate,101) between @dtFromDate and @dtToDate)
				AND (o.OptOutFlag = 0 OR o2.OptOutFlag = 0)
				AND ela.AdministrationID = @intAdministrationID
			
			INSERT INTO @tblEnrollments
			SELECT	DISTINCT el.EmployerKey,
				el.Name,
				--el.AdminContactName,
				--el.AdminEmailID,
				--el.Phone,
				--el.Address,
				--el.Address2,
				--el.City,
				--el.State,
				--el.Zip,
				p.SSN,
				eps.PersonStatusName,
				ofv.OrgFieldValue,
				p.LastName,
				p.FirstName,
				pc.PersonsCoverageID,
				o.OptionName,
				pc.MonthlyCostPost,
				pc.CoverageEndDate,
				o2.OptionName,
				apc.MonthlyCostPost,
				convert(varchar(10),pc.PaidThroughDate,101)
			FROM	Persons p
				INNER JOIN (EmployersLocation el 
					INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
					ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID
					AND p.EmployersID = eps.EmployersID
				INNER JOIN (AppPersonCoverage apc
					INNER JOIN Options o2 on apc.OptionsID = o2.OptionsID
					LEFT OUTER JOIN (PersonCoverage pc
						INNER JOIN Options o on pc.OptionsID = o.OptionsID)
						ON apc.PersonsCoverageID = pc.PersonsCoverageID)
					ON p.PersonsID = apc.PersonsID
				INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
					ON p.PersonsID = pov.PersonsID
			WHERE	p.EmployersLocationID = @intEmployersLocationID
				AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
				AND apc.PersonsCoverageID NOT IN (SELECT PersonsCoverageID FROM @tblEnrollments)
				AND ela.AdministrationID = @intAdministrationID
				AND appPersonRecordID in (SELECT DISTINCT AppPersonRecordID FROM AppPersonCoverageHistory WHERE EmployersID = @intEmployersID AND convert(varchar,HistoryDataChangeDate,101) between @dtFromDate and @dtToDate)
		END
	
	SELECT	DISTINCT EmployerKey AS [Location #],
		Name AS [Location Name],
		--AdminContactName AS [Location Admin Contact],
		--AdminEmailID AS [Location Admin Email],
		--Phone AS [Phone],
		--Address AS [Address 1],
		--Address2 AS [Address 2],
		--City AS [City],
		--State AS [State],
		--Zip AS [Zip],
		SSN AS [SSN],
		PersonStatusName AS [Person Status],
		OrgFieldValue AS [Pay Type],
		LastName AS [Last Name],
		FirstName AS [First Name],
		OptionName AS [Current Option],
		MonthlyCostPost AS [Current Monthly Cost],
		CoverageEndDate AS [Current Option Term Date],
		NewOption AS [New Option],
		NewMonthlyCost AS [New Monthly Cost],
		PaidThroughDate AS [Paid Through Date]
	FROM	@tblEnrollments
	ORDER BY EmployerKey, LastName, FirstName
END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
	