SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AdminEmployersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AdminEmployersList]
GO
Create Procedure stp_S_AdminEmployersList
	@LogonID int  = NULL,
	@AdministrationID int = NULL,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2002
	Created By			: Yogesh P
	Description			: This procedure lists all the employers for a specific group and whether they are configured for an Administrator

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @GroupEmployerID int
Declare @AdministrationID int
Declare @CNFServerInfoID int
Set @GroupEmployerID = 3
--Set @AdministrationID = 8
Set @CNFServerInfoID = 1
End Test Variable Definition **/
/** Either the Logon or the Administration ID would be provided for data. In case the LogonID is provided then it is implied that this is a New Admin Configuration
	In case the AdminID is provided then it is implied that we are in the Edit mode of the Admin configuration**/
	
Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @Default int
BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @LogonID is Null and @AdministrationID is NOT NULL
		Set @cmd = 'Select e.EmployersID,e.Name,
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = e.EmployersID 
			and AdministrationID = '+ltrim(@AdministrationID)+') When 0 then 0 Else 1 End as IsConfigured
			 from '+ltrim(@CampDBName)+'.dbo.Employers e INNER JOIN '+ltrim(@CampDBName)+'.dbo.Administration a ON e.GroupEmployerID = a.GroupEmployerID 
			 and a.AdministrationID = '+ltrim(@AdministrationID)+'	Order By e.Name'
	Else If @LogonID is NOT NULL and @AdministrationID is NULL
		BEGIN
			Select @Default = g.CNFIsDefault  from CNF_Groups g INNER JOIN
				CNF_Logon l ON l.CNFGroupID = g.CNFGroupID and l.CNFLogonID = ltrim(@LogonID)
			If @Default = 0
				Set @cmd = 'Select  g.GroupEmployerID,g.GroupEmployerName,e.EmployersID,e.Name,IsConfigured = 0
						from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g
						INNER JOIN CNF_Logon l ON l.CNFGroupID = convert(int,g.ConfigID) and l.CNFLogonID = '+ltrim(@LogonID)+'
						INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON e.GroupEmployerID = g.GroupEmployerID
						Order By g.GroupEmployerName,e.Name '
			Else
				Set @cmd = 'Select  DISTINCT g.GroupEmployerID,g.GroupEmployerName,e.EmployersID,e.Name,IsConfigured = 0
						from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g
						INNER JOIN CNF_Logon l ON l.CNFGroupID = convert(int,g.ConfigID)						
						INNER JOIN CNF_Groups cg ON cg.CNFGroupID = l.CNFGroupID
						INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON e.GroupEmployerID = g.GroupEmployerID
						Order By g.GroupEmployerName,e.Name '
		END
	
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

