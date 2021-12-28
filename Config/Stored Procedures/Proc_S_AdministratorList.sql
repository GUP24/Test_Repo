SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AdministratorList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AdministratorList]
GO
Create Procedure stp_S_AdministratorList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a list of Administrators configured for this Client

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select Distinct  a.AdministrationID,a.FirstName + " "+ a.LastName as Name,eear.AdminRoleGroupName,a.Email,a.UserName,
				Case isnull(TerminationDate,0) when 0 then "Active" Else "InActive" End as Status
				from '+ltrim(@CampDBName)+'.dbo.Administration a 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeAdminRoleGroup eear ON a.eeAdminRoleGroupID = eear.eeAdminRoleGroupID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON ge.GroupEmployerID = a.GroupEmployerID
				Where a.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+') 
				and a.eeAdminRoleGroupID = 1
				Order By a.AdministrationID '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

