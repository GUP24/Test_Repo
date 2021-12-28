SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_EmployersWaitingRule    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stage.stp_U_EmployersOptionWaitingRule
		@EmployersOptionWaitingRuleID int,
		@eeEventsID int,
		@ProductsID int,
		@EmployersID int,
		@RangeClassIDFrom int,
		@RangeClassIDTo int,
		@EffectiveWaitingRuleID int,
		@OptionsID int,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2009
	Created By		: Subhash
	Description		: This Procedure Updates the Employers Option Waiting Rule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

DECLARE	@EmployerWaitingRuleID int
DECLARE	@eeEventsID int
DECLARE	@ProductsID int
DECLARE	@EmployersID int
DECLARE	@RangeClassIDFrom int
DECLARE	@RangeClassIDTo int
DECLARE	@EffectiveWaitingRuleID int
DECLARE	@TerminateFlag tinyint 
DECLARE	@TerminateWaitingRuleID int 
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int

Set @EmployerWaitingRuleID = 967
Set @eeEventsID = 8
Set @ProductsID = 108
Set @EmployersID = 2
Set @RangeClassIDFrom = 1
Set @RangeClassIDTo = 1
Set @EffectiveWaitingRuleID = 2
Set  @TerminateFlag = 0
Set @EmployerKey = "Tested"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 0


End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @NewWaitingRuleID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersOptionWaitingRule'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmployersOptionWaitingRule'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	RangeClassIDFrom = '+ltrim(@RangeClassIDFrom)+',RangeClassIDTo = '+ltrim(@RangeClassIDTo)+',
			EffectiveWaitingRuleID = '+ltrim(@EffectiveWaitingRuleID)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+' 	Where	EmployersOptionWaitingRuleID = '+ltrim(@EmployersOptionWaitingRuleID)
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
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

 
