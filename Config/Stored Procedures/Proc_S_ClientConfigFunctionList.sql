SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ClientConfigFunctionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ClientConfigFunctionsList]
GO

Create Procedure stp_S_ClientConfigFunctionsList
	@EmployersID int,
	@LogonID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 11/22/2002
	Created By		: Yogesh P
	Description		: This procedure returns a list of functions that a user can work on based on whether the basic client configuration is complete

	Modification Date	: 12/10/2002
	Modified By		: Yogesh P
	Description		: This Procedure has been modified to handle the Current Year and Next Year Functions seperately.

	Modification Date	: 10/04/2004
	Modified By		: scudd
	Description		: Added Config Migration to the functionality list.

**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd1 nvarchar(500)
Declare @cmd varchar(1000)
Declare @paramdef nvarchar(100)
Declare @ClientID int
Declare @WhereClause varchar(100)
Declare @ConfigStatus int

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @EmployersID is NULL OR @EmployersID <= 0
		Select CNFFunctionalityID from CNF_Functionality_SYS Where CNFFunctionalityID NOT IN (1,5,6,7)
	Else
		BEGIN
			Set @cmd1 = N''+' Select @ClientID = convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @ClientID int Output '
			Exec  sp_executesql @cmd1,@paramdef,@ClientID Output

			Select @ConfigStatus = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID = ltrim(@ClientID)

			If @ConfigStatus = 4
				Select CNFFunctionalityID from CNF_Functionality_SYS Where CNFFunctionalityID NOT IN (
				Select CNFFunctionalityID from CNF_RoleFunctionality_SYS rf INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Logon l ON
				lr.CNFLogonID = l.CNFLogonID and l.CNFLogonID = ltrim(@LogonID))  ON rf.CNFRolesID = lr.CNFRolesID)
			Else If @ConfigStatus = 3
					Select CNFFunctionalityID from CNF_Functionality_SYS where CNFFunctionalityID NOT IN (1,2,4,5,6,7,8,9)
			Else If @ConfigStatus = 2
				Select CNFFunctionalityID from CNF_Functionality_SYS where CNFFunctionalityID NOT IN (1,2,3,5,6,7,8,9)
			Else If @ConfigStatus = 1
				Select CNFFunctionalityID from CNF_Functionality_SYS where CNFFunctionalityID NOT IN (1,2,5,6,7,8,9)
		END
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ClientConfigFunctionsList to configuser
GO
 
 
