SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployerBillingCycle]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployerBillingCycle]
GO

Create Procedure stp_M_EmployerBillingCycle
	@ProductsID int,
	@EmployersID int,
	@OptionsID int,
	@CycleFrequency int,
	@NbofWeekMonth int,
	@DateDays int,
	@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@DeleteFlag tinyint = 0,
	@BillingCycleID int = NULL,
	@BillingCycleName varchar(50),
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/17/2003
	Created By		: Yogesh
	Description		: This Procedure inserts\updates\deletes the specific billing cycle

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @Str1 varchar(10)

Declare @CycleCount int
Declare @RuleCount int
Declare @Result int
Declare @PreBillingCycleName varchar(50)
Declare @TransactionName varchar(50)

Set @TransactionName = object_name(@@ProcID)
Set @Str1 = 'NULL'
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = N''+' Select @CycleCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where ProductsID = '+ltrim(@ProductsID)+'
	and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @CycleCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@CycleCount Output
	
	If @DeleteFlag != 4
		BEGIN
			If @CycleCount  = 0
				BEGIN
					If @BillingCycleID is NULL OR @BillingCycleID = 0
						BEGIN
							Set @cmd1 = N''+' Select @BillingCycleID = isnull(max(BillingCycleID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployerBillingCycle '
							Set @paramdef = N' @BillingCycleID int Output '
							Exec sp_executesql @cmd1,@paramdef,@BillingCycleID Output
						END
					Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerBillingCycle  Where BillingCycleName = "'+ltrim(@BillingCycleName)+'" and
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
					Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerBillingCycle  Where BillingCycleName = "'+ltrim(@BillingCycleName)+'" and
					EmployersID = '+ltrim(@EmployersID)+' and BillingCycleID != '+ltrim(@BillingCycleID)
					Set @paramdef = N' @Result int Output '
					Exec sp_executesql @cmd1,@paramdef,@Result Output
					
					If @Result > 0
						BEGIN
							Set @ReturnCode = 3
							Set @NewID=  0
							GOTO ReturnResult
						END
				
					Set @cmd1 = N''+' Select Distinct @BillingCycleName  = BillingCycleName from '+ltrim(@CampDBName)+'.dbo.EmployerBillingCycle Where BillingCycleID = '+ltrim(@BillingCycleID)
					Set @paramdef = N' @PreBillingCycleName varchar(50) Output '
					Exec sp_executesql @cmd1,@paramdef,@PreBillingCycleName Output
					
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle
						Set CycleFrequency = '+ltrim(@CycleFrequency)+',NbofWeek_Month = '+ltrim(@NbofWeekMonth)+',
						DateDays = '+ltrim(@DateDays)+'EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+', 
						AuditLogonID = '+ltrim(@AuditLogonID)+' , BillingCycleName = "'+ltrim(@BillingCycleName)+'"
						Where EmployersID= '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+'  and 
						OptionsID = '+ltrim(@OptionsID)
					
					If  @PreBillingCycleName != @BillingCycleName 
						BEGIN
							BEGIN TRANSACTION @TransactionName						
							
							Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.EmployerBillingCycle
								Set BillingCycleName = "'+ltrim(@BillingCycleName)+'"
							Where BillingCycleID = '+ltrim(@BillingCycleID)
							
							Exec (@cmd)
							If @@Error  != 0
								GOTO RollbackTransaction
						END
								
				END
		END
	Else
		If @CycleCount > 0
			BEGIN
				Set @cmd1 = N''+' Select @RuleCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule WHere EmployersID = '+ltrim(@EmployersID)+' and 
				ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
				Set @paramdef = N' @RuleCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@RuleCount Output
				
				If @RuleCount > 0
					BEGIN
						Set @ReturnCode = 2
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
Grant Execute on stp_M_EmployerBillingCycle to configuser
GO
