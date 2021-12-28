SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeReduceRules    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_AgeReduceRules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_AgeReduceRules]
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeReduceRules    Script Date: 05/01/2002 3:06:55 PM ******/
Create Procedure dbo.stp_I_AgeReduceRules
	@AgeReduceRulesID int  = NULL,
	@EmployersID int,
	@ProductsID int,
	@AgeReduceRuleName varchar(50),
	@UseCovLevelFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@RuleTypeFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/18/2002
	Created By			: Yogesh P
	Description			: This procedure inserts a NewAgeReduceRules in the Campus Database

	Modification Date		: 7/3/2002
	Modified By			: Yogesh P
	Description			: This Procedure has been modified to handle Product Type 2/4
	
	Modification Date		: 3/1/2004
	Modified By			: Yogesh P
	Description			: changed to handle 5.5 release , new field added

**/

/** Test Variable Definition
DECLARE	@AgeReduceRulesID int  
DECLARE	@EmployersID int
DECLARE	@ProductsID int
DECLARE	@AgeReduceRuleName varchar(50)
DECLARE	@IsDefault tinyint 
DECLARE	@UseCovLevelFlag tinyint
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int
DECLARE	@NewID int 

Set @EmployersID = 2
Set @ProductsID = 118
Set @AgeReduceRuleName = "Test AgeRule"
Set @IsDefault = 0
Set @UseCovLevelFlag = 0
Set @EmployerKey = "T"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1


End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @NewAgeReduceRulesID int
Declare @ProductTypeID  int
Declare @AgeRuleNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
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
			 ProductsID = '+ltrim(@ProductsID)+' and AgeReduceRuleName = "'+ltrim(@AgeReduceRuleName)+'"'
			Set @paramdef = N' @AgeRuleNameCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@AgeRuleNameCount Output
			
			If @AgeRuleNameCount > 0
				BEGIN
					Set @ReturnCode = 2
					Set @NewID = 0
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+'Select @NewAgeReduceRulesID = isnull(max(AgeReduceRulesID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.AgeReduceRules '
			Set @paramdef = N' @NewAgeReduceRulesID int Output '
			Exec sp_executesql @cmd1, @paramdef, @NewAgeReduceRulesID Output

--			Select @NewAgeReduceRulesID
			If Not(@NewAgeReduceRulesID is null)
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.AgeReduceRules
						(AgeReduceRulesID,EmployersID,ProductsID,AgeReduceRuleName,
						 UseCovLevelFlag,EmployerKey,AuditLogonID,RuleTypeFlag)
						Values
						('+ltrim(@NewAgeReduceRulesID)+','+ltrim(@EmployersID)+','+ltrim(@ProductsID)+',
						"'+ltrim(@AgeReduceRuleName)+'",'+isnull(ltrim(str(@UseCovLevelFlag)),0)+',
						'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+isnull(ltrim(str(@RuleTypeFlag)),0)+' )'
	--				print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				
					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewAgeReduceRulesID
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

