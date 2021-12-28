SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ProductBillingRuleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ProductBillingRuleDetails]
GO

Create Procedure stp_S_ProductBillingRuleDetails
	@ProductsID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 1/20/2003
	Created By		: Yogesh P
	Description		: This Procedure returns a the details of all billing rules configured for the Product

	Modification Date	: 1/21/2003
	Modified By		: Yogesh
	Description		: This procedure returns only those options that are configured in the EmployersBillingCycle Page
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(4500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.EmployersID,
		ebr.TerminatedBillingRuleID,ebr.EffectiveBillingRuleID,ebr.EmployerKey,
		br1.BillingRuleName as TerminatedBillingRuleName,br2.BillingRuleName as EffectiveBillingRuleName,
		Case isnull(ebr.OptionsID,0) When 0 Then 0 Else 1 End as IsConfigured,
	 	ebr.AuditLogonID,ebr.DataChangeDate,
	 	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo cu INNER JOIN CNF_Logon cl ON
	 	cu.CNFUserInfoID = cl.CNFUserInfoID Where cl.CNFLogonID = ebr.AuditlogonID) as LastLogonName	
		From '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o
		on p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID 
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle eby ON eby.EmployersID = o.EmployersID and 
		eby.ProductsID = o.ProductsID and eby.OptionsID = o.OptionsID
		LEFT OUTER JOIN ('+ltrim(@CampDBName)+'.dbo.EmployersBillingRule ebr INNER JOIN '+ltrim(@CampDBName)+'.dbo.BillingRule br1 ON ebr.TerminatedBillingRuleID = br1.BillingRuleID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.BillingRule br2 ON ebr.EffectiveBillingRuleID = br2.BillingRuleID)
		ON ebr.ProductsID = o.ProductsID and ebr.OptionsID = o.OptionsID
		and ebr.EmployersID = o.EmployersID '
	
	Set @cmd = @cmd + 'Where p.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName '
	
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ProductBillingRuleDetails to configuser
GO
