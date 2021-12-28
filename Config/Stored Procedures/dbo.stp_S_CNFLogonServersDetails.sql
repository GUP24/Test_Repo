SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFLogonServersDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFLogonServersDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFLogonServersDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFLogonServersDetails    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFLogonServersDetails
	@CNFUserInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Servers used by the User

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
--Declare @CNFUserInfoID int
--Set @CNFUserInfoID = 4
BEGIN
SET NOCOUNT ON
	Select  s.CNFServerInfoID,s.CNFServerName,s.CNFCurrentServerFlag,s.CNFWriteAccessFlag,
		(Select CNFLogonID from CNF_LogonServers Where CNFServerInfoID = s.CNFServerInfoID 
			and CNFLogonID = (Select CNFLogonID from CNF_Logon Where CNFUserInfoID = ltrim(@CNFUserInfoID))) as CNFLogonID,
		(Select CNFLogonServerID from CNF_LogonServers Where CNFServerInfoID = s.CNFServerInfoID 
			and CNFLogonID = (Select CNFLogonID from CNF_Logon Where CNFUserInfoID = ltrim(@CNFUserInfoID))) as CNFLogonServerID,
		(Select count(*) from CNF_LogonServers Where CNFServerInfoID = s.CNFServerInfoID 
			and CNFLogonID = (Select CNFLogonID from CNF_Logon Where CNFUserInfoID = ltrim(@CNFUserInfoID))) as IsSelected
	From CNF_ServerInformation_SYS s Order By s.CNFServerInfoID	

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_S_CNFLogonServersDetails to configuser
GO
 
