SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_BillingRuleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_BillingRuleDetails]
GO

Create Procedure stp_S_BillingRuleDetails
	@BillingRuleID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh
	Description		: This procedure returns the details of a specific billing rule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select br.BillingRuleID,br.BillingRuleName,br.EmployerKey,brv.BillingRuleValueID,brv.FromDay,brv.ToDay,brv.ProratedPercentage,
	br.AuditLogonID,br.DataChangeDate,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l 
	ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = br.AuditLogonID) as LastLogonName
	from '+ltrim(@CampDBName)+'.dbo.BillingRule br LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.BillingRuleValue brv
	ON br.BillingRuleID = brv.BillingRuleID Where br.BillingRuleID = '+ltrim(@BillingRuleID)
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_BillingRuleDetails to configuser
GO
