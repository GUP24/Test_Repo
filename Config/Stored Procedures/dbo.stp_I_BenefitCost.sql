SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_BenefitCost    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_BenefitCost]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_BenefitCost]
GO
/****** Object:  Stored Procedure dbo.stp_I_BenefitCost    Script Date: 05/01/2002 3:06:55 PM ******/
Create Procedure dbo.stp_I_BenefitCost
	@FormulaValuesID int = NULL,
	@Premium decimal(18,8) = 0,
	@EmployeeCost decimal(18,8) = 0,
	@AnnualFactor decimal(18,8) = 0,
	@RatePer decimal(18,8) = 0,
	@EmployersID int,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@FormulaValuesTmpID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@Credits decimal(18,8) = 0,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	:  3/27/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in the Current\Next Year Cost tables

	Modification Date	: 3/1/2004 
	Modified By		: yogesh
	Description		: added new field "Credits" to the list
**/

/** Test Variable Definition
Declare	@FormulaValuesID int 
DECLARE	@Premium decimal(18,8) 
DECLARE	@EmployeeCost decimal(18,8)
DECLARE	@AnnualFactor decimal(18,8) 
DECLARE	@RatePer decimal(18,8)
DECLARE	@EmployersID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@FormulaValuesTmpID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @premium = 2
Set @EmployeeCost = 3
Set @AnnualFactor = 1
Set @EmployersID = 2
Set @AuditLogonID = 3333
Set @FormulaValuesTmpID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 0

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewFormulaValuesID int
Declare @Status int
Declare @TransactionName varchar(50)
Declare @FVTableName varchar(50)
Declare @FVCTableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET  XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			if @NYFlag = 0
				BEGIN
					Set @FVTableName = 'FormulaValues'
					Set @FVCTableName = 'FormulaValuesCosts'
				END
			Else if @NYFlag = 1
				BEGIN
					Set @FVTableName = 'NextYearFormulaValues'
					Set @FVCTableName = 'NextYearFormulaValCosts'
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
				
				Exec stp_CheckBenefitCost @FormulaValuesTmpID,@NYFlag,@CNFServerInfoID,@Status Output

				If @Status != 0 
					BEGIN
						Set @NewID = 0
						Set @ReturnCode = 3
						GOTO ReturnResult
					END
			
					Set @cmd1 = N''+' select @NewFormulaValuesID = max(MaxID) from (select isnull(max(FormulaValuesID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.FormulaValues 
							union select isnull(max(FormulaValuesID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValues) As MaxIDs'
					Set @paramdef = N' @NewFormulaValuesID int Output '
					Exec sp_executesql @cmd1,@paramdef,@NewFormulaValuesID Output

					If @NewFormulaValuesID is null
						Set @NewFormulaValuesID  = 1

			BEGIN TRANSACTION @TransactionName

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVCTableName)+'
				(FormulaValuesID,Premium,EmployeeCost,AnnualFactor,RatePer,
				EmployersID,EmployerKey,AuditLogonID,Credits )
				Values	('+ltrim(@NewFormulaValuesID)+','+isnull(ltrim(@Premium),0)+','+isnull(ltrim(@EmployeeCost),0)+',
				'+isnull(ltrim(@AnnualFactor),0)+','+isnull(ltrim(@RatePer),0)+',
				'+ltrim(@EmployersID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+isnull(ltrim(@Credits),0)+' )'
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			Set @cmd = ""

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVTableName)+'
				(FormulaValuesID,ProductsID,KeyCombinationID,eeTableKeysID,KeyValue,EmployersID,EmployerKey,AuditLogonID)
				Select '+ltrim(@NewFormulaValuesID)+',CNFProductsID,CNFKeyCombinationID,CNFeeTableKeysID,CNFKeyValue,
				CNFEmployersID,'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' from
				CNF_FormulaValuesTmp Where CNFFormulaValuesTmpID = '+ltrim(@FormulaValuesTmpID)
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

RollBackTransaction:
	if @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	if @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	Set @NewID = @NewFormulaValuesID
ReturnResult:
Set XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
