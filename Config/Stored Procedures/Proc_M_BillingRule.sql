SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_BillingRule]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_BillingRule]
GO

Create Procedure stp_M_BillingRule
	@BillingRuleID int = NULL,
	@BillingRuleName varchar(50),
	@EmployerKey varchar(50) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh 
	Description		: This Procedure inserts\updates the Billing Rule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @BillingCount int
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @iProcess int
Declare @Str1 varchar(10)

Set @iProcess = 1
Set @Str1  = 'Null'
BEGIN
	SET NOCOUNT ON	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' Select @BillingCount = count(*) from '+ltrim(@CampDBName)+'.dbo.BillingRule WHere BillingRuleName = "'+ltrim(@BillingRuleName)+'"'
	If @BillingRuleID > 0
		Set @cmd1 = @cmd1 + ' and BillingRuleID != '+ltrim(@BillingRuleID)
	Set @paramdef = N' @BillingCount int Output'
	
	Exec sp_executesql @cmd1,@paramdef,@BillingCount Output
	
	If @BillingCount > 0
		BEGIN
			Set @ReturnCode = 2
			Set @NewID = 0
			GOTO ReturnResult
		END
	/** On 02/19/2003 **/
	/** If (Not @BillingRuleID > 0) **/
	If ((Not @BillingRuleID > 0) or (@BillingRuleID is null))
		BEGIN
			Set @cmd1 = N''+' Select @BillingRuleID = isnull(max(BillingRuleID),0) + 1  from '+ltrim(@CampDBName)+'.dbo.BillingRule '
			Set @paramdef = N' @BillingRuleID int Output '
			Exec sp_executesql @cmd1,@paramdef,@BillingRuleID Output
			Set  @iProcess = 2
		END
		
	If @iProcess = 2
		Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.BillingRule(BillingRuleID,BillingRuleName,EmployerKey,AuditLogonID)
		Values ('+ltrim(@BillingRuleID)+',"'+ltrim(@BillingRuleName)+'", '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+')'
	Else If @iProcess = 1
		Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.BillingRule
			Set BillingRuleName = "'+ltrim(@BillingRuleName)+'",
			AuditLogonID = '+ltrim(@AuditLogonID)+',
			EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+'
		Where BillingRuleID= '+ltrim(@BillingRuleID)

	Exec (@cmd)
	If @@Error != 0 OR @@RowCount <= 0
		GOTO RollbackTransaction
	
	GOTO CommitandComplete
	
RollbackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	GOTO ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set  @NewID = @BillingRuleID
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_BillingRule to configuser
GO
