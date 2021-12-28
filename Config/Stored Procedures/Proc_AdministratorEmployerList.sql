SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AdminEmployerList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AdminEmployerList]
GO

Create Procedure stp_S_AdminEmployerList
	@AdministrationID int,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	: 7/19/2008
	Modified By		: Subhash
	Description		: Removed the prefix (employer alias) from Order by clause for SQL 2005 upgrade
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select Distinct e.EmployersID,EmployerName = "" ,Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = e.EmployersID and AdministrationID = '+ltrim(@AdministrationID)+') When 0 then 0 Else 1 End AS IsConfigured
		From '+ltrim(@CampDBName)+'.dbo.Employers e INNER JOIN '+ltrim(@CampDBName)+'.dbo.Administration a ON e.GroupEmployerID = a.GroupEmployerID and a.AdministrationID = '+ltrim(@AdministrationID)+' Order By EmployerName '
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

