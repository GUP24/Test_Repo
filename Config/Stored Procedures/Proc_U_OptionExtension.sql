SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_OptionExtension]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OptionExtension]
GO

Create Procedure stp_U_OptionExtension
	@ProductsID int,
	@OptionsID int,
	@EmployersID int,
	@AgeReduceRuleID int = NULL,
	@CostAgeReduceRuleID int = NULL,
	@SegmentedCoverageAmountRuleID int  = NULL,
	@NYFlag tinyint = 0,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/13/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the Options with the associated Rules

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@ProductsID int
DECLARE	@OptionsID int
DECLARE @EmployersID int
Declare	@AgeReduceRuleID int
Declare @CostAgeReduceRuleID int 
Declare	@SegmentedCoverageAmountRuleID int
Declare	@NYFlag tinyint
Declare	@AuditLogonID int
Declare	@CNFServerInfoID int
Declare	@ReturnCode int

Set @ProductsID = 3
Set @EmployersID = 1
Set @OptionsID = 4
Set @AgeReduceRuleID =6
Set @CostAgeReduceRuleID = 0
Set @SegmentedCoverageAmountRuleID = 0
Set @NYFlag = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

Declare @OptionTableName varchar(50)
Declare @SegmentedCoverageAmountRuleFlag tinyint
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	If @NYFlag = 0
		Set @OptionTableName ='Options'
	Else If @NYFlag = 1
		Set @OptionTableName = 'NextYearOptions'

	If @SegmentedCoverageAmountRuleID is NULL OR @SegmentedCoverageAmountRuleID  = 0
		Set @SegmentedCoverageAmountRuleFlag = 0
	Else
		Set @SegmentedCoverageAmountRuleFlag = 1
		
	Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' Set 
	AgeReduceRuleID = '+isnull(ltrim(str(@AgeReduceRuleID)),0)+',CostAgeReduceRuleID = '+isnull(ltrim(str(@CostAgeReduceRuleID)),0)+',
	SegmentedCoverageAmountRuleID = '+isnull(ltrim(str(@SegmentedCoverageAmountRuleID)),0)+',SegmentedCoverageAmountFlag = '+isnull(ltrim(str(@SegmentedCoverageAmountRuleFlag)),0)+',
	AuditLogonID = '+ltrim(@AuditLogonID)+' Where OptionsID = '+ltrim(@OptionsID)+' and ProductsID= '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
--	print @cmd
	Exec (@cmd)
	
	If @@Error != 0
		GOTo RollbackTransaction

	GOTO CommitandComplete

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	GOTO ReturnResult
ReturnResult:
--	Select @ReturnCode
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_OptionExtension to configuser
GO
 

