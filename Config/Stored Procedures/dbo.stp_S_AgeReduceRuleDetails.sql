SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_AgeReduceRuleDetails    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeReduceRuleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeReduceRuleDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_AgeReduceRuleDetails    Script Date: 05/01/2002 3:08:16 PM ******/

Create Procedure dbo.stp_S_AgeReduceRuleDetails
	@AgeReduceRulesID int,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/18/2002
	Created By			: Yogesh P
	Description			: This Procedure returns the details of a specific AgeRule definition

	Modification Date		: 3/1/2004
	Modified By			: yogesh
	Description			: added 5.5 changes
**/

/** Test Variable Definition
Declare @AgeReduceRulesID int
Declare @CNFServerInfoID  int
Set @AgeReduceRulesID = 10
Set @CNFServerINfoID =1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @ProductsTableName varchar(100)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' If Exists (Select p.* from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+')
									Set @ProductsTableName = "Products"
							Else If Exists (Select p.* from '+ltrim(@CampDBName)+'.dbo.NextYearProducts p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+')
								Set @ProductsTableName = "NextYearProducts"'+''
	Set @paramdef = N' @ProductsTableName varchar(100) Output '
	Exec sp_executesql @cmd1,@paramdef,@ProductsTableName Output

	--Select @ProductsTableName
	If (@ProductsTableName is NULL OR @ProductsTableName = "")
		Set @ProductsTableName = 'Products'
		
		Set @cmd = 'Select arr.EmployersID,arr.AgeReduceRulesID,arr.ProductsID ,arr.AgeReduceRuleName,arr.UseCovLevelFlag,arr.AuditLogonID,
				arr.DataChangeDate,arr.EmployerKey,p.ProductName,p.eeProductTypeID as SysProductTypeID,
				(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = arr.ProductsID) as NYFlag,RuleTypeFlag,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l ON 
				u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = arr.AuditLogonID) as LastLogonName
				from  '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p
				ON p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)
--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
