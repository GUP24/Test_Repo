SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFRolesDropDown    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFRolesDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFRolesDropDown]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFRolesDropDown    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFRolesDropDown
	@CNFLogonID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/9/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the DropDown for the Roles

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CNFRolesID int
BEGIN
	Set NOCOUNT ON
	Select @CNFRolesID = CNFRolesID from CNF_LogonRoles Where CNFLogonID = ltrim(@CNFLogonID)

	If @CNFRolesID = 2
		Select 	CNFRolesID,CNFRoleName from CNF_Roles_SYS  Where CNFRolesID NOT IN (1,2) Order By CNFRolesID
	Else
		Select 	CNFRolesID,CNFRoleName from CNF_Roles_SYS  Where CNFRolesID NOT IN (1) Order By CNFRolesID
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

