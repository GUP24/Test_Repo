SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_CNFUserInfoList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFUserInfoList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFUserInfoList]
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFUserInfoList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFUserInfoList
	@CNFLogonID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of users defined in the System

	Modification Date	: 3/22/2006
	Modified By		: yogesh
	Description		: filtered inactive users
**/

/** Test Variable Definition
End Test Variable Definition **/

--Declare @CNFLogonID int
Declare @CNFRolesID int
--Set @CNFLogonID = 3
BEGIN
	Set NOCOUNT ON
	Select @CNFRolesID = CNFRolesID from CNF_LogonRoles Where CNFLogonID = ltrim(@CNFLogonID)

	If  @CNFRolesID = 2 
		Select ui.CNFUserInfoID,ui.CNFFirstName,ui.CNFMiddleName,ui.CNFLastName,l.CNFGroupID,l.CNFUserName,g.CNFGroupName,
				lr.CNFRolesID,r.CNFRoleName,Case isnull(ui.CNFTerminationDate,0) When 0 then "Active" Else "Not Active" End as Status
		From CNF_UserInfo ui  INNER JOIN
		(CNF_Logon l  INNER JOIN CNF_Groups g ON l.CNFGroupID =g.CNFGroupID and g.CNFGroupID = (Select CNFGroupID from CNF_Logon Where  CNFLogonID = ltrim(@CNFLogonID))
				INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Roles_SYS r ON lr.CNFRolesID = r.CNFRolesID and lr.CNFRolesID  != 1) ON l.CNFLogonID = lr.CNFLogonID)
		ON ui.CNFUserInfoID = l.CNFUserInfoID 
		Where (ui.CNFTerminationDate is NULL OR ui.CNFTerminationDate > convert(smalldatetime,getdate(),101))		
		Order By ui.CNFFirstName,ui.CNFLastName,Status

	Else If @CNFRolesID = 1
		Select ui.CNFUserInfoID,ui.CNFFirstName,ui.CNFMiddleName,ui.CNFLastName,l.CNFGroupID,l.CNFUserName,g.CNFGroupName,
				lr.CNFRolesID,r.CNFRoleName,Case isnull(ui.CNFTerminationDate,0) When 0 then "Active" Else "Not Active" End as Status
		From CNF_UserInfo ui  INNER JOIN
		(CNF_Logon l  INNER JOIN CNF_Groups g ON l.CNFGroupID =g.CNFGroupID 
				INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Roles_SYS r ON lr.CNFRolesID = r.CNFRolesID) ON l.CNFLogonID = lr.CNFLogonID)
		ON ui.CNFUserInfoID = l.CNFUserInfoID 
		Where (ui.CNFTerminationDate is NULL OR ui.CNFTerminationDate > convert(smalldatetime,getdate(),101))		
		Order By ui.CNFFirstName,ui.CNFLastName,Status
	

END



GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO

