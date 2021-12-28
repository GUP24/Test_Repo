SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_GroupEmployerDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_GroupEmployerDetails]
GO

Create Procedure stp_S_GroupEmployerDetails
	@GroupEmployerID int,
	@CNFServerInfoID int
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/19/2002
	Created By		: Yogesh P
	Description		: This procedure provides a detailed info on the Group defined in Campus

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @GroupEmployerID int
Declare @CNFServerInfoID int

Set @GroupEmployerID = 3
Set @CNFServerInfoID = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	/* This statement returns a flag called SelfGroupFlag that indicates whether this group is a self group. In case it is a self group then
	the name should not be allowed to be modified -- 08/28/2002 -- Yogesh  Change Request By : Raymond*/
/* Error While reporting the value in the SelfGroupFlag , a case statement is added to handle the correct values -- 08/29/2002 -- Yogesh */

	Set @cmd = 'Select g.GroupEmployerID,g.GroupEmployerName,g.UseGroupEmployerLogoFlag,g.UseBALogoFlag,g.EmployerKey,
			g.AuditLogonID,g.DataChangeDate,AdminEmailID,AdminEmailName,
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = g.GroupEmployerID and
				GroupEmployerTypeFlag = 0) When 0 then 1 Else 0 End as SelfGroupFlag,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l 
				ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = g.AuditLogonID) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g  Where g.GroupEmployerID = '+ltrim(@GroupEmployerID)
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
