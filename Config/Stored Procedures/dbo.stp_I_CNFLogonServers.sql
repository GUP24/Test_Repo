SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_CNFLogonServers    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_CNFLogonServers]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_CNFLogonServers]
GO


/****** Object:  Stored Procedure dbo.stp_I_CNFLogonServers    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_CNFLogonServers
	@CNFLogonServerID int = NULL,
	@CNFLogonID int,
	@CNFServerInfoID int,
	@AuditLogonID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in the CNF_LogonServers table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@CNFLogonServerID int 
DECLARE	@CNFLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@AuditLogonID int
DECLARE	@ReturnCode int 

Set @CNFLogonID = 7
Set @CNFServerInfoID = 1
Set @AuditLogonID = 333

End Test Variable Definition **/

BEGIN
	SET NOCOUNT ON
	If Not Exists (Select * from CNF_LogonServers Where CNFLogonID = ltrim(@CNFLogonID) and CNFServerInfoID = ltrim(@CNFServerInfoID))
		BEGIN
			Insert into CNF_LogonServers(CNFLogonServerID,CNFLogonID,CNFServerInfoID,AuditLogonID)
			Select isnull(max(CNFLogonServerID),0) + 1,ltrim(@CNFLogonID),ltrim(@CNFServerInfoID),ltrim(@AuditLogonID)
			 from CNF_LogonServers
			
			If @@Error != 0 OR @@RowCount = 0
				Set @ReturnCode = 1
			Else
				Set @ReturnCode = 0
			
			GOTO ReturnResult
		END
	Else
		Set @ReturnCode =  -1

ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_CNFLogonServers to configuser
GO
 

