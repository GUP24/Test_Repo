SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_ProductBillingCycle]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_ProductBillingCycle]
GO

Create Procedure stp_M_ProductBillingCycle
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@CycleFrequency int,
	@NbofWeekMonth int,
	@DateDays int,
	@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@IsConfigured tinyint = 0,
	@BillingCycleID int = NULL,
	@BillingCycleName varchar(50),
	@ReturnCode int Output,
	@NewID int Output

WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 1/17/2003
	Created By		: Yogesh
	Description		: This Procedure inserts\updates\deletes the specific billing cycle

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@ProductsID int
Declare	@EmployersID int
Declare	@OptionsID int
Declare	@CycleFrequency int
Declare	@NbofWeekMonth int
Declare	@DateDays int
Declare	@EmployerKey varchar(30)
Declare	@AuditLogonID int
Declare	@CNFServerInfoID int
Declare	@IsConfigured tinyint 
Declare	@ReturnCode int 

Set @ProductsID = 156
Set @EmployersiD=  17
Set @OptionsID = 903
Set @CycleFrequency = 1
Set @NbofWeekMonth = 2
Set @DateDays= 3
Set @AuditLogonID = 3
SET @CNFServerInfoID = 1
SET @IsCOnfigured = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @Str1 varchar(10)

Declare @CycleCount int
Declare @RuleCount int
Declare @Result int
Declare @BillingCycleNameCount varchar(50)
Declare @TransactionName varchar(50)

Set @TransactionName = object_name(@@ProcID)

Set @Str1 = 'NULL'
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' Select @CycleCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where ProductsID = '+ltrim(@ProductsID)+'
	and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @CycleCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@CycleCount Output
	
	If @IsConfigured > 1 and @IsConfigured < 4
		BEGIN
			If @CycleCount  = 0
				BEGIN
					If @BillingCycleID is NULL OR @BillingCycleID = 0
						BEGIN
							Set @cmd1 = N''+' Select @BillingCycleID = isnull(max(BillingCycleID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle '
							Set @paramdef = N' @BillingCycleID int Output '
							Exec sp_executesql @cmd1,@paramdef,@BillingCycleID Output
						END
					Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle  Where BillingCycleName = "'+ltrim(@BillingCycleName)+'" and
					EmployersID = '+ltrim(@EmployersID)+' and BillingCycleID != '+ltrim(@BillingCycleID)
					Set @paramdef = N' @Result int Output '
					Exec sp_executesql @cmd1,@paramdef,@Result Output
					
					If @Result > 0
						BEGIN
							Set @ReturnCode = 3
							Set @NewID=  0
							GOTO ReturnResult
						END
					
					Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle(ProductsID,OptionsID,EmployersID,CycleFrequency,NbofWeek_Month,DateDays,
					EmployerKey,AuditLogonID,BillingCycleID,BillingCycleName)
					Values('+ltrim(@ProductsID)+','+ltrim(@OptionsID)+','+ltrim(@EmployersID)+','+ltrim(@CycleFrequency)+','+ltrim(@NbofWeekMonth)+','+ltrim(@DateDays)+',
					 '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+ltrim(@BillingCycleID)+',"'+ltrim(@BillingCycleName)+'")'
				END
			Else If @CycleCount > 0
				BEGIN
					Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle  Where BillingCycleName = "'+ltrim(@BillingCycleName)+'" and
					EmployersID = '+ltrim(@EmployersID)+' and BillingCycleID != '+ltrim(@BillingCycleID)
					Set @paramdef = N' @Result int Output '
					Exec sp_executesql @cmd1,@paramdef,@Result Output
					
					If @Result > 0
						BEGIN
							Set @ReturnCode = 3
							Set @NewID=  0
							GOTO ReturnResult
						END

					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle
						Set CycleFrequency = '+ltrim(@CycleFrequency)+',NbofWeek_Month = '+ltrim(@NbofWeekMonth)+',
						DateDays = '+ltrim(@DateDays)+' , EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+', 
						AuditLogonID = '+ltrim(@AuditLogonID)+' , BillingCycleName = "'+ltrim(@BillingCycleName)+'"
						Where EmployersID= '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+'  and 
						OptionsID = '+ltrim(@OptionsID)
					
				END
		END
	Else If @IsConfigured = 4
		If @CycleCount > 0
			BEGIN
				Set @cmd1 = N''+' Select @RuleCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule WHere EmployersID = '+ltrim(@EmployersID)+' and 
				ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
				Set @paramdef = N' @RuleCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@RuleCount Output
				
				If @RuleCount > 0
					BEGIN
						Set @ReturnCode = 2
						-- ttweb 4794 yp-7/29/2003
						Set @NewID = 0
						GOTO ReturnResult
					END
				Else
					BEGIN
						Set @cmd= 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+' and
						OptionsID = '+ltrim(@OptionsID)
					END 
			END
	Exec (@cmd)
	If @@Error != 0
		GOTO RollbackTransaction
	
	GOTO CommitandComplete

RollbackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	Set @NewID = @BillingCycleID
	Set @ReturnCode = 1
	GOTO ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION @TransactionName
	Set @NewID = @BillingCycleID	
	Set @ReturnCode = 0
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_ProductBillingCycle to configuser
GO
