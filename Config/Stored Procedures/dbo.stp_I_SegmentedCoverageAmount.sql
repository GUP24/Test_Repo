SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_SegmentedCoverageAmount    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_SegmentedCoverageAmount]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_SegmentedCoverageAmount]
GO
/****** Object:  Stored Procedure dbo.stp_I_SegmentedCoverageAmount    Script Date: 05/01/2002 3:06:57 PM ******/
Create Procedure stp_I_SegmentedCoverageAmount
	@SegmentedCoverageRecordID int = Null,
	@SegmentedCoverageAmountID int =  Null,
	@EmployersID int,
	@SegmentedCoverageName varchar(100) = Null,
	@SegmentedCoverageAmount decimal(18,8) = Null,
	@SalaryMultiple decimal(18,8) = Null,
	@CostAgeCoverageReduceRuleID int = Null,
	@ProcessOrder int = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@ProductsID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/19/2002
	Created By		: Yogesh P 
	Description		:  This Procedure creates a new segmented rule.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@SegmentedCoverageRecordID int 
Declare	@SegmentedCoverageAmountID int 
Declare	@EmployersID int
Declare	@SegmentedCoverageName varchar(100) 
Declare	@SegmentedCoverageAmount decimal(18,8)
Declare	@SalaryMultiple decimal(18,8)
Declare	@CostAgeCoverageReduceRuleID int 
Declare	@ProcessOrder int 
Declare	@EmployerKey varchar(30) 
Declare	@AuditLogonID int
Declare	@ReturnCode int 
Declare	@NewID int 
Declare 	@ProductsID int

Set @ProductsID = 108
Set @EmployersID  =2
--Set @SegmentedCoverageAmountID = 2
Set @SegmentedCoverageName  = "TS"
Set @CostAgeCoverageReduceRuleID = 9
Set @ProcessOrder =1
Set @SegmentedCoverageAmount = 11
Set @SalaryMultiple = 2
Set @AuditLogonID = 3333
Set @EmployerKey = "K"

DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 


--Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 0
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewSegCvgRecordID int
Declare @NewSegCvgAmountID int
Declare @SegCoverageNameCount int
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'SegmentedCoverageAmount'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearSegmentedCoverageAmount'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
			/** Added this condition to handle multiple values for the same Segmented Rule -- 1/2/2003-- Yogesh **/
			If @SegmentedCoverageAmountID is NULL Or @SegmentedCoverageAmountID = 0
				BEGIN
					Set @cmd1 = N''+'select @NewSegCvgAmountID = max(MaxID) from (select isnull(max(SegmentedCoverageAmountID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.SegmentedCoverageAmount 
						union select isnull(max(SegmentedCoverageAmountID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount) As MaxIDs'				
					Set @paramdef = N' @NewSegCvgAmountID int Output '
					Exec sp_executesql @cmd1,@paramdef,@NewSegCvgAmountID Output

					If @NewSegCvgAmountID is NULL
						Set @NewSegCvgAmountID = 1
				END
			Else
				Set @NewSegCvgAmountID = @SegmentedCoverageAmountID
				
	
			Set @cmd1 = N''+'select @NewSegCvgRecordID = max(MaxID) from (select isnull(max(SegmentedCoverageRecordID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.SegmentedCoverageAmount 
				union select isnull(max(SegmentedCoverageRecordID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount) As MaxIDs'				
			Set @paramdef = N' @NewSegCvgRecordID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewSegCvgRecordID Output

			If @NewSegCvgRecordID is NULL
				Set @NewSegCvgRecordID = 1

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(SegmentedCoverageRecordID,SegmentedCoverageAmountID,EmployersID,ProductsID,
				SegmentedCoverageName,SegmentedCoverageAmount,SalaryMultiple,CostAgeCoverageReduceRuleID,
				ProcessOrder,EmployerKey,AuditLogonID )
			Values	('+ltrim(@NewSegCvgRecordID)+','+ltrim(@NewSegCvgAmountID)+','+ltrim(@EmployersID)+','+ltrim(@ProductsID)+',
			'+isnull('"'+ltrim(@SegmentedCoverageName)+'"',@Str1)+','+isnull(ltrim(@SegmentedCoverageAmount),@Str1)+',
			'+isnull(ltrim(@SalaryMultiple),@Str1)+',	'+isnull(str(ltrim(@CostAgeCoverageReduceRuleID)),@Str1)+',
			'+isnull(str(ltrim(@ProcessOrder)),@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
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
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewSegCvgAmountID
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_SegmentedCoverageAmount to configuser
GO
 

