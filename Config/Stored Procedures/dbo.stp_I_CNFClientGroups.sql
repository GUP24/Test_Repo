SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_CNFClientGroups    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_CNFClientGroups]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_CNFClientGroups]
GO


/****** Object:  Stored Procedure dbo.stp_I_CNFClientGroups    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_CNFClientGroups
	@CNFClientGroupID int,
	@CNFClientID int,
	@CNFGroupID int,
	@AuditLogonID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in CNF_ClientGroups

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
Set @ReturnCode = 1
BEGIN
	SET NOCOUNT ON
	If Not Exists(Select * from CNF_ClientGroups 
			Where CNFGroupID = ltrim(@CNFGroupID) and CNFClientID = ltrim(@CNFClientID))
		BEGIN
			Insert into CNF_ClientGroups(CNFClientGroupID,CNFClientID,CNFGroupID,AuditLogonID)
			Select isnull(max(CNFClientGroupID),0) + 1,ltrim(@CNFClientID),
				ltrim(@CNFGroupID),ltrim(@AuditLogonID) from CNF_ClientGroups

			Set @ReturnCode = 0
		END
	Else
		Set @ReturnCode = 1
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_CNFClientGroups to configuser
GO
 

