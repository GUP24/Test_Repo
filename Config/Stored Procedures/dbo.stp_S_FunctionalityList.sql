SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_FunctionalityList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_FunctionalityList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_FunctionalityList]
GO


/****** Object:  Stored Procedure dbo.stp_S_FunctionalityList    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_FunctionalityList
	@CNFLogonID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/04/2002
	Created By		: Yogesh P
	Description		: The Procedure returns a List of Functionalities that a User can work on.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFLogonID int
Set @CNFLogonID = 1
End Test Variable Definition **/
SET NOCOUNT ON
	Select 	rf.CNFFunctionalityID, 
		f.CNFFunctionalityDescription,
		f.CNFDisplayOrder 
	from 	CNF_RoleFunctionality_SYS  rf INNER JOIN CNF_Functionality_SYS f ON rf.CNFFunctionalityID = f.CNFFunctionalityID
	Where rf.CNFRolesID = (Select CNFRolesID from CNF_LogonRoles Where CNFLogonID = @CNFLogonID) 
	Order By f.CNFDisplayOrder
		



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

