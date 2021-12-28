SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFClientGroupDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFClientGroupDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFClientGroupDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFClientGroupDetails    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFClientGroupDetails
	@CNFGroupID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific group

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFGroupID int
Set @CNFGroupID = 1
End Test Variable Definition **/

BEGIN
SET NOCOUNT ON
	Select csi.CNFClientID,csi.CNFClientName,cg.CNFClientGroupID,cg.CNFGroupID,g.CNFGroupName,
				cg.AuditLogonID,cg.DataChangeDate,
		(Select  CNFFirstName +'  '+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = cg.AuditlogonID)) as LastLogonName,
	(Select count(*) from CNF_ClientGroups Where CNFClientID = csi.CNFClientID and CNFGroupID = cg.CNFGroupID) as IsSelected
	from CNF_ClientSetupInfo  csi LEFT OUTER JOIN 
	(CNF_ClientGroups cg  INNER JOIN CNF_Groups g ON g.CNFGroupID = cg.CNFGroupID and cg.CNFGroupID = ltrim(@CNFGroupID) )
					ON cg.CNFClientID = csi.CNFClientID Order By CNFClientGroupID	 Desc				

END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

