SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFUserInfoDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFUserInfoDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFUserInfoDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFUserInfoDetails    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFUserInfoDetails
	@CNFUserInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific users.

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
		Select ui.CNFUserInfoID,ui.CNFFirstName,ui.CNFMiddleName,ui.CNFLastName,CNFEmail,CNFTerminationDate,
			ui.DataChangeDate,ui.AuditLogonID,l.CNFLogonID,l.CNFUserName,l.CNFClientUserFlag,l.CNFGroupID,g.CNFGroupName,
			lr.CNFLogonRolesID,lr.CNFRolesID,r.CNFRoleName,
		(Select  CNFFirstName +'  '+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = ui.AuditlogonID)) as LastLogonName
		From CNF_UserInfo ui  INNER JOIN
		(CNF_Logon l  INNER JOIN CNF_Groups g ON l.CNFGroupID =g.CNFGroupID 
				INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Roles_SYS r ON lr.CNFRolesID = r.CNFRolesID) ON l.CNFLogonID = lr.CNFLogonID)
		ON ui.CNFUserInfoID = l.CNFUserInfoID
		Where ui.CNFUserInfoID = ltrim(@CNFUserInfoID)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

