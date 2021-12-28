if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllPersons]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllPersons]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		For Employee Directory/search
CAMPUS VERSION: 4.5
DATE CREATED:	07/02/2002
AUTHOR: 	Tamara
DESCRIPTION	Will return all Person a srequested admin can manage.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
11/10/2004	yogesh			added one more search criteria based on project 60-10,
							cleaned up stored procedure
8/8/2007	Subhash		Added middle initial to the name TD#7456
********************************************************************************/
CREATE PROCEDURE dbo.stp_FindAllPersons
(
	@intAdminID int,
	@intlocationID int,
	@intEmployersID int,
	@strLastName VarChar(200),
	@strFirstName VarChar(200),
	@strEmployerKey varchar(30) = null
)


AS
/** Test Code 
declare	@intAdminID int,
		@intlocationID int,
		@intEmployersID int,
		@strLastName VarChar(200),
		@strFirstName VarChar(200),
		@strEmployerKey varchar(30)


Select 	@intAdminID = 1,
		@intlocationID = 0,
		@intEmployersID  = 1,
		@strLastName  = '',
		@strFirstName  = '',
		@strEmployerKey = 'myKey'
 **/
BEGIN

Declare @RCount int


	-- if administering more than one company return persons that belong to all those companies
	
	Select @RCount = count(distinct EmployersID) from EmpLocationAdmin Where AdministrationID = @intAdminID

	if @RCount > 1 and @intEmployersID > 0
		Set @RCount = 0
		
	

	if @strEmployerKey is Null OR @strEmployerKey = "" 
		Begin
				Set @strLastName = ''+ltrim(@strLastName)+'%'
				Set @strFirstName = ''+ltrim(@strFirstName)+'%'
	
	
				Select personsid,lastname+', '+firstname + ' '+isnull(left(ltrim(middlename),1),'') as name,SSN,p.employerslocationid,
						eps.PersonStatusName as Status,cl.ClassName as Class,el.Name as Location,
						e.Name as Company
						from Persons p 
							INNER JOIN Employers e ON p.EmployersID = e.EmployersID
							INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
							INNER JOIN EmployersLocation el ON p.EmployersID = el.EmployersID and p.EmployersLocationID = el.EmployersLocationID
							INNER JOIN EmpLocationAdmin ela ON ela.EmployersLocationID = el.EmployersLocationID
							INNER JOIN Classes cl ON cl.EmployersID = p.EmployersID and cl.eeClassID = p.eeClassID
				Where 	p.EmployersID = Case When (@RCount > 1) then p.EmployersID else @intEmployersID End and 
						ela.AdministrationID = @intAdminID and 
						el.EmployersLocationID = Case When (@intLocationID > 0) then @intLocationID Else el.EmployersLocationID End and
						p.FirstName like @strFirstName and 
						p.LastName like @strLastName
				order by lastname,firstname
			End
		Else
			Begin
				Select personsid,lastname+', '+firstname + ' '+isnull(left(ltrim(middlename),1),'') as Name,SSN,p.employerslocationid,
				eps.PersonStatusName as Status,cl.ClassName as Class,el.Name as Location,
				e.Name as Company
				from Persons p 
					INNER JOIN Employers e ON p.EmployersID = e.EmployersID
					INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
					INNER JOIN EmployersLocation el ON p.EmployersID = el.EmployersID and p.EmployersLocationID = el.EmployersLocationID
					INNER JOIN EmpLocationAdmin ela ON ela.EmployersLocationID = el.EmployersLocationID
					INNER JOIN Classes cl ON cl.EmployersID = p.EmployersID and cl.eeClassID = p.eeClassID
				Where	p.EmployerKey = @strEmployerKey and 
						p.EmployersID = Case When (@RCount > 1) then p.EmployersID else @intEmployersID End and  
						ela.AdministrationID = @intAdminID
				order by lastname,firstname
			End

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

