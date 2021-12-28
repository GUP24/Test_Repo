SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_SegmentedCoverageAmount    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_SegmentedCoverageAmount]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_SegmentedCoverageAmount]
GO
/****** Object:  Stored Procedure dbo.stp_U_SegmentedCoverageAmount    Script Date: 05/01/2002 3:09:18 PM ******/
Create Procedure stp_U_SegmentedCoverageAmount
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
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/20/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the SegmentedCoverage Amount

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


Set @ProductsID = 118
Set @EmployersID  =2
Set @SegmentedCoverageAmountID = 19
Set @SegmentedCoverageRecordID = 19
Set @SegmentedCoverageName  = "Segmented Rule"
Set @CostAgeCoverageReduceRuleID = 9
Set @ProcessOrder =1
Set @SegmentedCoverageAmount = 3.456
Set @SalaryMultiple = 2
Set @AuditLogonID = 3333
Set @EmployerKey = "BAFF"

DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 


--Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @CoverageNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag  = 0
				Set @TableName = 'SegmentedCoverageAmount'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearSegmentedCoverageAmount'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
			/** The Unique Name Check should be for Segmented Rule other than the one under consideration **/	
			Set @cmd1 = N''+'  Select @CoverageNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where 
				ProductsID = '+ltrim(@ProductsID)+' and SegmentedCoverageName = "'+ltrim(@SegmentedCoverageName)+'" and SegmentedCoverageAmountID != '+ltrim(@SegmentedCoverageAmountID)
			Set @paramdef = N' @CoverageNameCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageNameCount Output
			
			If @CoverageNameCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	SegmentedCoverageName = '+isnull('"'+ltrim(@SegmentedCoverageName)+'"',@Str1)+',
			SegmentedCoverageAmount = '+isnull(ltrim(@SegmentedCoverageAmount),@Str1)+',
			SalaryMultiple = '+isnull(ltrim(@SalaryMultiple),@Str1)+',
			CostAgeCoverageReduceRuleID = '+isnull(str(ltrim(@CostAgeCoverageReduceRuleID)),@Str1)+',
			ProcessOrder = '+isnull(str(ltrim(@ProcessOrder)),@Str1)+',
			EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where SegmentedCoverageRecordID = '+ltrim(@SegmentedCoverageRecordID)
--					print @cmd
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
Grant Execute on stp_U_SegmentedCoverageAmount to configuser
GO
 

