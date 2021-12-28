SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_BenefitCost    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_BenefitCost]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_BenefitCost]
GO
/****** Object:  Stored Procedure dbo.stp_U_BenefitCost    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure dbo.stp_U_BenefitCost
		@FormulaValuesID int,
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
		@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date	: 3/27/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an existing Cost Definition 

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		: added 5.5 related changes
**/

/** Test Variable Definition

DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerKey = "CNFGCL"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @FVCTableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				Set @FVCTableName = 'FormulaValuesCosts'

			Else if @NYFlag = 1
				Set @FVCTableName = 'NextYearFormulaValCosts'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVCTableName)+' 
			Set	Premium = '+isnull(ltrim(@Premium),0)+',AnnualFactor = '+isnull(ltrim(@AnnualFactor),0)+',
			EmployeeCost = '+isnull(ltrim(@EmployeeCost),0)+',RatePer = '+isnull(ltrim(@RatePer),0)+',
			EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+',
			Credits = '+isnull(ltrim(@Credits),0)+' Where FormulaValuesID = '+ltrim(@FormulaValuesID)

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
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

