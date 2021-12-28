SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ProductBillingCycleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ProductBillingCycleDetails]
GO

Create Procedure stp_S_ProductBillingCycleDetails
	@ProductsID int,
	@BillingCycleID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/20/2003
	Created By		: Yogesh P
	Description		: This Procedure returns the details regarding the billing cycle configuration of a Product

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd =' Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,p.EmployersID,ebc.BillingCycleID,ebc.BillingCycleName,
	ebc.CycleFrequency,ebc.NbofWeek_Month,ebc.DateDays,ebc.AuditLogonID,ebc.EmployerKey,ebc.DataChangeDate,
	Case isnull(ebc.OptionsID,0) When 0 Then 
	Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where OptionsID = o.OptionsID and ProductsID = p.ProductsID and BillingCycleID != '+ltrim(@BillingCycleID)+' )
	When 1 Then 5 Else 0 End
	Else 
	Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where OptionsID = o.OptionsID and ProductsID = p.ProductsID and BillingCycleID != '+ltrim(@BillingCycleID)+' )
	When 1 Then 5 Else 1 End  End as IsConfigured,
	(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule Where EmployersID = p.EmployersID and ProductsID = p.ProductsID and OptionsID = o.OptionsID) as HasBillingRule,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = ebc.AuditlogonID)) as LastLogonName	
	from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID
	LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle ebc ON ebc.ProductsID = o.ProductsID and ebc.OptionsID = o.OptionsID and ebc.EmployersID = o.EmployersID 
	Where p.ProductsID = '+ltrim(@ProductsID)
	
	if @BillingCycleID > 0
		begin
			Set @cmd = @cmd +' and (ebc.BillingCycleID = '+ltrim(@BillingCycleID)+' or ebc.BillingCycleID is null)  Order By p.ProductName,o.OptionName'
		end
	else
		begin
			Set @cmd = @cmd +'  Order By p.ProductName,o.OptionName,IsConfigured desc'
		end

	Exec (@cmd)
--	and ebc.BillingCycleID = '+ltrim(@BillingCycleID)+'
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ProductBillingCycleDetails to configuser
GO
