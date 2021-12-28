SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractAdministrator]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractAdministrator]
GO

Create Procedure stp_S_DataExtractAdministrator
	@EmployersID int,
	@DataExtractsID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 6/8/2004
	Created By		: Carlis Knight
	Description		: This Procedure returns the List of DataExtract Admins

	Modification Date	: 3/14/2005
	Modified By		: yogesh
	Description		: changed the field length of @cmd and @cmd1 as they were failing when trying to access the remote server. TD 3483
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(750)
Declare @paramdef nvarchar(100)
Declare @GroupEmployerID int

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' Select @GroupEmployerID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @GroupEmployerID int Output'
	Exec sp_executesql @cmd1,@paramdef,@GroupEmployerID Output

	Set @cmd = '
		Select Distinct  a.AdministrationID,a.FirstName,a.LastName,
			Case IsNull((Select count(*) from '+ltrim(@CampDBName)+'.dbo.dataExtractAdmin
				Where AdministrationID = a.AdministrationID and DataExtractsID = '+ltrim(@DataExtractsID)+'
				and EmployersID = '+ltrim(@EmployersID)+') ,0) 
			When 0 Then 0 Else 1 End as IsSelected,ela.EmployersID
		From '+ltrim(@CampDBName)+'.dbo.Administration a 
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin ela
				ON a.AdministrationID = ela.AdministrationID and ela.EmployersID = '+ltrim(@EmployersID)+'
		Where GroupEmployerID = '+ltrim(@GroupEmployerID)+' and a.eeAdminRoleGroupID = 1 and a.TerminationDate is NULL Order By a.AdministrationID '

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON
GO

GO
 

