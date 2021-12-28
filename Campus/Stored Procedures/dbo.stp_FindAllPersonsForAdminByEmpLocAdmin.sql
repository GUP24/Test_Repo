if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllPersonsForAdminByEmpLocAdmin]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllPersonsForAdminByEmpLocAdmin]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		For Employee Directory/search
CAMPUS VERSION: 4.5
DATE CREATED:	07/02/2002
AUTHOR: 	Tamara
DESCRIPTION	Will return all Person a requested admin can manage for a location and employer.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
/23/2004	yogesh			optimized the query 
11/12/2004	yogesh			revamped the stored procedure, removed dynamic sql and changed the selection list.
8/8/2007	Subhash		Added middle initial to the name TD#7456
********************************************************************************/
CREATE PROCEDURE dbo.stp_FindAllPersonsForAdminByEmpLocAdmin
(
	@intEmpLocID	INT,
	@intEmployersID	INT,
	@intAdminID	INT,
	@strStartWith	VARCHAR(30)
)

AS
/** Test Code
declare	@intEmpLocID	INT,
	@intEmployersID	INT,
	@intAdminID	INT,
	@strStartWith	VARCHAR(30)

select 	@intEmpLocID = 1,
	@intEmployersID = 1,	
	@intAdminID = 1,
	@strStartWith = ''
**/
BEGIN
	Set @strStartWith = ''+ltrim(@strStartWith)+'%'

	Select 	personsid, lastname+', '+firstname + ' '+isnull(left(ltrim(middlename),1),'') as Name,SSN,eps.PersonStatusName as Status, cl.ClassName as Class,
			el.Name as Location, e.Name as Company,
			Case When (isnull(ela.EmployersLocationID,0) = 0) then "0"  Else "1" End as HaveAccess
		from Persons p
			INNER JOIN Employers e ON p.EmployersID = e.EmployersID
			INNER JOIN EmployerPersonStatus eps ON eps.EmployersID = p.EmployersID and eps.eePersonStatusID = p.eePersonStatusID
			INNER JOIN Classes cl ON cl.EmployersID = p.EmployersID and cl.eeClassID = p.eeClassID			
			INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
			LEFT OUTER JOIN EmpLocationAdmin ela ON ela.EmployersLocationID = p.EmployersLocationID and ela.AdministrationID = @intAdminID
	Where
		p.EmployersID = @intEmployersID and
		p.EmployersLocationID = Case When (@intEmpLocID > 0) then @intEmpLocID Else p.EmployersLocationID End and
		p.LastName like @strStartWith
	order by p.LastName,p.FirstName
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
