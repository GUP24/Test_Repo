SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_CNFLogonServers    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_CNFLogonServers]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_CNFLogonServers]
GO


/****** Object:  Stored Procedure dbo.stp_D_CNFLogonServers    Script Date: 05/01/2002 3:05:47 PM ******/

Create Procedure stp_D_CNFLogonServers
	@CNFLogonServerID int = NULL,
	@CNFLogonID int,
	@CNFServerInfoID int,
	@AuditLogonID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes the Server for a specific User

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
Set @ReturnCode = 1
BEGIN
	If  Exists(Select * from CNF_LogonServers Where CNFLogonID = ltrim(@CNFLogonID) and CNFServerInfoID = ltrim(@CNFServerInfoID))
		BEGIN
			Delete from CNF_LogonServers Where CNFLogonID = ltrim(@CNFLogonID) and CNFServerInfoID = ltrim(@CNFServerInfoID)

			Set @ReturnCode = 0
		END
	Else
		Set @ReturnCode = -1
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

