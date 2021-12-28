SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeReduceRules    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_AgeReduceRules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_AgeReduceRules]
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeReduceRules    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure dbo.stp_U_AgeReduceRules
	@AgeReduceRulesID int,
	@EmployersID int,
	@ProductsID int,
	@AgeReduceRuleName varchar(50),
	@UseCovLevelFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@RuleTypeFlag tinyint = 0,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/18/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the existing AgeRule definition.

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		: added 5.5 changes
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1500)
Declare @paramdef nvarchar(100)
Declare @ProductTypeID  int
Declare @AgeRuleNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			Set @cmd1 =  N''+'Select @ProductTypeID = Case (Select count(*)  from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = '+ltrim(@ProductsID)+') When 0 then
			(Select  eeProductTypeID  from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = '+ltrim(@ProductsID)+') 
			Else (Select  eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = '+ltrim(@ProductsID)+') End'+''
			Set @paramdef = N' @ProductTypeID int Output '
			Exec sp_executesql @cmd1,@paramdef,@ProductTypeID Output
			
			If @ProductTypeID NOT IN (2,4)
				Set @UseCovLevelFlag = 0
				
			Set @cmd1 = ""
			Set @paramdef = ""
					
				/* This Checks whether there is an AgeRule defined for this Product with the same name. Same name is not allowed within a Product */
				Set @cmd1 = N''+' Select @AgeRuleNameCount = count(*) from '+ltrim(@CampDBName)+'.dbo.AgeReduceRules Where EmployersID = '+ltrim(@EmployersID)+' and
					ProductsID = '+ltrim(@ProductsID)+' and AgeReduceRuleName = "'+ltrim(@AgeReduceRuleName)+'" and AgeReduceRulesID != '+ltrim(@AgeReduceRulesID)
				Set @paramdef = N' @AgeRuleNameCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@AgeRuleNameCount Output

				If @AgeRuleNameCount > 0
					BEGIN
						Set @ReturnCode = 2
						GOTO ReturnResult
					END

			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.AgeReduceRules
			Set	AgeReduceRuleName = "'+ltrim(@AgeReduceRuleName)+'",UseCovLevelFlag = '+isnull(ltrim(str(@UseCovLevelFlag)),0)+',
			EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+',
			RuleTypeFlag = '+isnull(ltrim(str(@RuleTypeFlag)),0)+' Where	
			AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' and EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

