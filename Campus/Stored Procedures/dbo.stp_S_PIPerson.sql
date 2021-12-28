if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIPerson]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIPerson]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



CREATE PROCEDURE dbo.stp_S_PIPerson
@intPersonsID int,
@inteeEventsID int

AS

/********************************************************************************
FOR:		stp_S_PIPerson
CAMPUS VERSION: [7.33727]
DATE CREATED:	[3/23/2006]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
10/18/2006	Subhash		Event is considered for Salary value

********************************************************************************/

SET NOCOUNT ON

SELECT 	DISTINCT TOP 1
	p.SSN,
	NULL AS EmployeeNumber,
	NULL AS Title,
	Left(p.FirstName,25) AS FirstName,
	Left(p.LastName,25) AS LastName,
	Left(p.MiddleName,25) AS MiddleName,
	Left(p.NameSuffix,5) AS NameSuffix,
	p.DateOfBirth,
	NULL AS BirthCountry,
	(CASE p.BirthState When 'xx' Then "NA" Else p.BirthState End) AS BirthState,
	NULL AS LengthUSResidence,
	(Select CASE When (p.eeGenderID = 0) Then "NA" Else GenderName End from eeGender Where eeGenderID = p.eeGenderID) AS Gender,
	(Select CASE p.eeMaritalStatusID When 5 Then "Widow" When 6 Then "Separated" When 0 Then "NA" Else MaritalStatusName End From eeMaritalStatus Where eeMaritalStatusID = p.eeMaritalStatusID) AS MaritalStatus,
	(CASE When (ofv.EmployerKey IS NULL) Then ofv.OrgFieldValue Else ofv.EmployerKey End) AS Class,
	tpLoc.PI_Third_Party_Value AS Location,
	p.Address AS Address1,
	p.Address2,
	p.City,
	(CASE p.State When 'xx' Then "NA" Else p.State End) AS State,
	p.Zip,
	p.Country,
	rtrim(ltrim(p.HomePhone)) AS HomePhone,
	left(rtrim(ltrim(p.WorkPhone)),12) AS WorkPhone,
	rtrim(ltrim(p.Fax)) AS Fax,
	p.Email,
	p.Title AS Occupation,
	(CASE When @inteeEventsID in (2,31)Then ns.Salary1Value Else ps.Salary1Value End) AS Salary,
	p.HireDate AS DateOfHire,
	cast(pa.Height as int)/12 AS Height_FT,
	cast(pa.Height as int)%12 AS Height_IN,
	pa.Weight,
	p.HoursWorkedPerWeek,
	NULL AS Bonus,
	NULL AS Duties,
	p.DataChangeDate,
	NULL AS AnnWorkDays,
	NULL AS PinCode,
	Left(p.County,40) AS County,
	Left(p.Department,30) AS Department,
	'Salary' AS PayTypeList,
	NULL AS Shift,
	NULL AS TaxRate,
	NULL AS W4Exempt,
	NULL AS LocationInfo

FROM	Persons p
	Inner Join Employerslocation el ON p.EmployersLocationID = el.EmployersLocationID
	Left Join PersonAdditionalInfo pa ON p.PersonsID = pa.PersonsID
	Left Join PersonSalaryValue ps ON p.PersonsID = ps.PersonsID
	Left Join NextYearSalaries ns ON ns.PersonsID = p.PersonsID
	Inner Join Exg_Third_Party_Info tpEmp ON tpEmp.PI_Campus_Employers_ID = p.EmployersID
	Inner Join Exg_Third_Party_Application_Info tpApp ON tpApp.PI_Third_Party_ID = tpEmp.PI_Third_Party_ID
	Inner Join Exg_Column_Map tpLoc ON tpLoc.PI_Third_Party_Application_ID = tpApp.PI_Third_Party_Application_ID 
		And p.EmployersID = tpLoc.PI_Campus_Employers_ID And p.EmployersLocationID = tpLoc.PI_Campus_Value And tpLoc.EE_Column_ID = 2
	Inner Join PersonOrgValue pov ON p.PersonsID = pov.PersonsID
	Inner Join OrgFieldsValues ofv ON pov.OrgField9ID = ofv.OrgFieldID

WHERE	p.PersonsID = @intPersonsID
	And tpLoc.PI_Third_Party_Value IS NOT NULL


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

