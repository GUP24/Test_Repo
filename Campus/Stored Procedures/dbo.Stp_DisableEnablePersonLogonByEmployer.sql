if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_DisableEnablePersonLogonByEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_DisableEnablePersonLogonByEmployer]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR			: Stp_DisableEnablePersonLogonByEmployer
VERSION CREATED		: 5.0
DATE CREATED		: 02/04/2003
AUTHOR			: Pradeep Kumar
DESCRIPTION		: This store procedure will enable and disable all employee logon for
			  Employer administarted by admin.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
********************************************************************************/
CREATE PROCEDURE dbo.Stp_DisableEnablePersonLogonByEmployer
(
@intEmployerID  int,
@intAdminID     int,
@intEmpLocID	int,	
@intDisEnaFlag 	int, -- 1 - Disable Logon , 0 - Enable Logon , 3 - Disable Admin Logon, 2 - Enable Admin Logon
@ReturnFlag 	int output
)

WITH ENCRYPTION
AS

Set nocount on

declare @sql1 varchar(5000)
declare @strCampusDb varchar(30)
declare @strIncCampusDb varchar(30)
declare @intAuditLogonID int

Select @strCampusDb = CampusDatabaseName, @strIncCampusDb = IncCampusDatabaseName 
from eeDatabasename

Select @intAuditLogonID = LogonID from Administration where AdministrationID = @intAdminID

if @intDisEnaFlag = 1
	Begin
	Set @sql1 = 'Update ' + @strIncCampusDb + '.dbo.Logon set FirstLogon = FirstLogon + 10, 
		AuditLogonID = ' + ltrim(@intAuditLogonID) + ' where 
		firstlogon < 3 and logonid in (Select LogonID from Persons where EmployersID = ' + str(@intEmployerID)   
	if @intEmpLocID > 0
		Begin
		Set @Sql1 = @Sql1 + ' and EmployersLocationID = ' + str(@intEmpLocID)
		End
	Set @Sql1 = @Sql1 + ' )'
	End
else if @intDisEnaFlag = 0
	Begin
	Set @sql1 = 'Update ' + @strIncCampusDb + '.dbo.Logon set FirstLogon = FirstLogon - 10, 
		AuditLogonID = ' + ltrim(@intAuditLogonID) + ' where  
		firstlogon > 2 and logonid in (Select LogonID from Persons where EmployersID = ' + str(@intEmployerID)   
	if @intEmpLocID > 0
		Begin
		Set @Sql1 = @Sql1 + ' and EmployersLocationID = ' + str(@intEmpLocID)
		End
	Set @Sql1 = @Sql1 + ' )'
	End
else if @intDisEnaFlag = 2
	Begin
	Set @sql1 = 'Update ' + @strIncCampusDb + '.dbo.Logon set FirstLogon = FirstLogon - 10, 
			AuditLogonID = ' + ltrim(@intAuditLogonID) + ' where  
			firstlogon > 2 and logonid in (Select  LogonID from  Administration INNER JOIN  

			EmpLocationAdmin ON EmpLocationAdmin.AdministrationID = Administration.AdministrationID 
			where EmployersID = ' + ltrim(@intEmployerID) + ' and 

			eeAdminRoleGroupID <> 1 and  EmpLocationAdmin.EmployersLocationID in (Select  

			EmployersLocationID from EmpLocationAdmin where AdministrationID = ' + ltrim(@intAdminID) + ' and 

			EmployersId = ' + ltrim(@intEmployerID) + ')'  
	if @intEmpLocID > 0
		Begin
		Set @Sql1 = @Sql1 + ' and EmployersLocationID = ' + str(@intEmpLocID)
		End
	Set @Sql1 = @Sql1 + ' )'
	End

else if @intDisEnaFlag = 3
	Begin
--select '1'
	Set @sql1 = 'Update ' + @strIncCampusDb + '.dbo.Logon set FirstLogon = FirstLogon + 10, 
			AuditLogonID = ' + ltrim(@intAuditLogonID) + 
			' where firstlogon < 3 and logonid in (Select  LogonID from  Administration INNER JOIN  
			EmpLocationAdmin ON EmpLocationAdmin.AdministrationID = Administration.AdministrationID 
			where EmployersID = ' + ltrim(@intEmployerID) +
			' and eeAdminRoleGroupID <> 1 and  EmpLocationAdmin.EmployersLocationID in (Select  
			EmployersLocationID from EmpLocationAdmin where AdministrationID = ' + str(@intAdminID) +
			' and EmployersId = ' + ltrim(@intEmployerID) + ')'  
--select '2'
	if @intEmpLocID > 0
		Begin
		Set @Sql1 = @Sql1 + ' and EmployersLocationID = ' + str(@intEmpLocID)
		End
	Set @Sql1 = @Sql1 + ' )'
	End


exec(@Sql1)
--Select 'Error', @@error 
if @@error > 0
	Set @ReturnFlag = 1
Else
	Set @ReturnFlag = 0
--Select @@rowcount

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_DisableEnablePersonLogonByEmployer]  TO [eeCampus]
GO
