SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_ServerInformationList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ServerInformationList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ServerInformationList]
GO


/****** Object:  Stored Procedure dbo.stp_S_ServerInformationList    Script Date: 05/01/2002 3:08:19 PM ******/

Create Procedure stp_S_ServerInformationList
	@CNFLogonID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/4/2002
	Created By		: Yogesh P
	Description		: This Stored Procedure provides a List of Servers that a particular Logon can work on.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
SET NOCOUNT ON
	Select ls.CNFServerInfoID,
		s.CNFServerName,
		s.CNFCurrentServerFlag,
		s.CNFWriteAccessFlag
	from CNF_LogonServers ls INNER JOIN CNF_ServerInformation_SYS s ON
		ls.CNFServerInfoID = s.CNFServerInfoID
	Where ls.CNFLogonID = @CNFLogonID  Order By s.CNFServerName

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ServerInformationList to configuser
GO
 

