SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFLogonServersList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFLogonServersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFLogonServersList]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFLogonServersList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFLogonServersList
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of LogonServers

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/


BEGIN
SET NOCOUNT ON
	Select CNFServerInfoID,CNFServerName,CNFCurrentServerFlag from CNF_ServerInformation_SYS Order By CNFServerInfoID
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_S_CNFLogonServersList to configuser
GO
 
