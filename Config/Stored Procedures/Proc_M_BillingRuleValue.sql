
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_BillingRuleValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_BillingRuleValue]
GO
Create Procedure stp_M_BillingRuleValue
	@BillingRuleValueID int = NULL,
	@BillingRuleID int,
	@FromDay int,
	@ToDay int,
	@ProratedPercentage decimal,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@IsConfigured tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh P
	Description		: This Procedure inserts\Updates a BillingRuleValue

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
Declare @BillingValueCount int
Declare @iProcess int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @iProcess = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If len(@CampDBName) > 0
		BEGIN
			If @IsConfigured > 1 and @IsConfigured < 4
				BEGIN
					Set @cmd1 = 'Select @BillingValueCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.BillingRuleValue Where BillingRuleID = '+ltrim(@BillingRuleID)+'
					and FromDay = '+ltrim(@FromDay)+' and ToDay = '+ltrim(@ToDay)

					If @BillingRuleValueID > 0
						Set @cmd1 = @cmd1 + ' and BillingRuleValueID != '+ltrim(@BillingRuleValueID)

					Set @paramdef = N' @BillingValueCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@BillingValueCount Output

					If @BillingValueCount > 0
						BEGIN
							Set @ReturnCode = 2
							GOTO ReturnResult
						END
					
					/** On 02/19/2003 **/
					/** If Not @BillingRuleValueID > 0 **/
					
					If ((Not @BillingRuleValueID > 0) or (@BillingRuleValueID is null))
						BEGIN
							Set @cmd1 = N''+' Select @BillingRuleValueID = isnull(max(BillingRuleValueID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.BillingRuleValue '
							Set @paramdef = N' @BillingRuleValueID int Output'
							Exec sp_executesql @cmd1,@paramdef,@BillingRuleValueID Output
						END
				END
				
			If @IsConfigured = 2
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.BillingRuleValue(BillingRuleValueID,BillingRuleID,FromDay,ToDay,ProratedPercentage,AuditLogonID)
				Values ('+ltrim(@BillingRuleValueID)+','+ltrim(@BillingRuleID)+','+ltrim(@FromDay)+','+ltrim(@ToDay)+','+ltrim(@ProratedPercentage)+','+ltrim(@AuditLogonID)+' )'
			Else If @IsConfigured = 3
				Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.BillingRuleValue 
					Set FromDay = '+ltrim(@FromDay)+',ToDay  = '+ltrim(@ToDay)+',
					ProratedPercentage = '+ltrim(@ProratedPercentage)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where BillingRuleValueID = '+ltrim(@BillingRuleValueID)
			Else If @IsConfigured = 4
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.BillingRuleValue Where BillingRuleID = '+ltrim(@BillingRuleID)+' and BillingRuleValueID = '+ltrim(@BillingRuleValueID)
				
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
Grant Execute on stp_M_BillingRuleValue to configuser
GO
 

		  
		       
