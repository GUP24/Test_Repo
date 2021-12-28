if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIDependents]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIDependents]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



CREATE PROCEDURE dbo.stp_S_PIDependents
@intPersonsID int

AS

/********************************************************************************
FOR:		stp_S_PIDependents
CAMPUS VERSION: [7.33727]
DATE CREATED:	[3/23/2006]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

SELECT 	(CASE d.SameAddressAsPerson When 1 then p.Address Else d.Address End) AS Address1,
	(CASE d.SameAddressAsPerson When 1 then p.Address2 Else d.Address2 End) AS Address2,
	(CASE d.SameAddressAsPerson When 1 then p.City Else d.City End) AS City,
	d.DataChangeDate,
	d.DateOfBirth,
	(CASE d.eeDependentStatusID When 1 Then "NA" When 2 Then "Handicap" When 3 Then "Student" When 4 Then "HandicapStudent" Else "NA" End) AS DependentStatus,
	d.Email,
	d.FirstName,
	(CASE d.eeGenderID When 1 Then "Male" When 2 Then "Female" Else "NA" End) AS Gender,
	ltrim(rtrim(d.HomePhone)) AS HomePhone,
	d.LastName,
	(Select CASE d.eeMaritalStatusID When 6 Then "Separated" When 5 Then "Widow" Else eM.MaritalStatusName End From eeMaritalStatus eM Where d.eeMaritalStatusID = eM.eeMaritalStatusID) AS MaritalStatus,
	d.MiddleName,
	da.OccupationCode AS Occupation,
	replace(replace(replace(edr.RelationShipName,"-",""),"'","")," ","") AS RelationType,
	da.SchoolName,
	d.SSN,
	(CASE d.SameAddressAsPerson 
		When 1 then (CASE p.State When 'xx' Then "NA" Else p.State End) 
		Else (CASE d.State When 'xx' Then "NA" Else d.State End) 
		End)  AS State,
	d.Title,
	ltrim(rtrim(d.WorkPhone)) AS WorkPhone,
	(CASE d.SameAddressAsPerson When 1 then p.Zip Else d.Zip End)  AS Zip
	
FROM	Dependents d
	Inner Join Persons p ON p.PersonsID = d.PersonsID
	Left Join DependentsAdditionalInfo da ON da.DependentsID = d.DependentsID
	Inner Join eeDependentRelation edr ON edr.eeDependentRelationID = d.eeDependentRelationID
	
WHERE	d.PersonsID = @intPersonsID
	AND d.IsBeneficiary in (2,3)




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

