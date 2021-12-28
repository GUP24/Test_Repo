SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFGroupDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFGroupDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFGroupDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFGroupDetails    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFGroupDetails
	@CNFGroupID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
SET NOCOUNT ON
	Select g.CNFGroupID,g.CNFGroupName,g.DataChangeDate,g.AuditLogonID,
		(Select  CNFFirstName +'  '+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = g.AuditlogonID)) as LastLogonName
	From CNF_Groups  g Where g.CNFGroupID = ltrim(@CNFGroupID)
		
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

