
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_ProductBillingRule]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_ProductBillingRule]
GO
Create Procedure stp_M_ProductBillingRule
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@TerminatedBillingRuleID int,
	@EffectiveBillingRuleID int,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@IsConfigured tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 1/20/2003
	Created By		: Yogesh P
	Description		: This Procedure modifies the data related to the Product Billing Rule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @RuleCount int

Declare @Result int 
Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd1 = N''+' Select @RuleCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule Where EmployersID = '+ltrim(@EmployersID)+' 
			and ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
			Set @paramdef = N' @RuleCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@RuleCount Output
		
			If @IsConfigured > 1 and @IsConfigured < 4
				BEGIN
					If @RuleCount  = 0
						BEGIN
							Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule(EmployersID,ProductsID,OptionsID,TerminatedBillingRuleID,
							EffectiveBillingRuleID,EmployerKey,AuditLogonID) Values('+ltrim(@EmployersID)+','+ltrim(@ProductsID)+','+ltrim(@OptionsID)+',
							'+ltrim(@TerminatedBillingRuleID)+','+ltrim(@EffectiveBillingRuleID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
						END
					Else
						BEGIN
							Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule 
							SET TerminatedBillingRuleID = '+ltrim(@TerminatedBillingRuleID)+',
							EffectiveBillingRuleID = '+ltrim(@EffectiveBillingRuleID)+',
							EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
							AuditLogonID = '+ltrim(@AuditLogonID)+' Where ProductsID = '+ltrim(@ProductsID)+' and
							EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)
						END
				END
			Else if @IsConfigured = 4
				BEGIN
					If @RuleCount > 0
						Set @cmd	 = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)
				END
			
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
Grant Execute on stp_M_ProductBillingRule to configuser
GO       
