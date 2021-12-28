SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescAdministratorList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportsDescAdministratorList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportsDescAdministratorList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescAdministratorList    Script Date: 05/01/2002 3:08:19 PM ******/
CREATE Procedure stp_S_ReportsDescAdministratorList
	@ReportsID int,
	@EmployersID int,	
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Admins using this report

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @GroupEmployerID int

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd1 = 	N''+' Select @GroupEmployerID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+''
	Set @paramdef = N' @GroupEmployerID int Output '
	Exec sp_executesql @cmd1,@paramdef,@GroupEmployerID Output
	
	Set @cmd = 'Select Distinct  a.AdministrationID,a.FirstName,a.LastName,
			Case isnull((Select count(*) from '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator
				Where AdministrationID = a.AdministrationID and ReportsID = '+ltrim(@ReportsID)+'
				and GroupEmployerID = '+ltrim(@GroupEmployerID)+' and EmployersID = Case
				(Select GroupEmployerFlag from '+ltrim(@CampDBName)+'.dbo.Reports Where ReportsID = '+ltrim(@ReportsID)+')
				When 1 then 0 Else '+ltrim(@EmployersID)+' End ) ,0) When 0 Then 0 Else 1 End as IsSelected,ela.EmployersID
			from '+ltrim(@CampDBName)+'.dbo.Administration  a LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin ela
				ON a.AdministrationID = ela.AdministrationID and ela.EmployersID = '+ltrim(@EmployersID)+'
			Where GroupEmployerID = '+ltrim(@GroupEmployerID)+'  and a.eeAdminRoleGroupID = 1 and a.TerminationDate is NULL Order By a.AdministrationID '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ReportsDescAdministratorList to configuser
GO
 

