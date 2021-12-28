SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_I_EmployersOptionWaitingRule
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
	@ReturnCode int Output,
	@NewID int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2009
	Created By		: Subhash
	Description		: This Procedure inserts a new Option waiting rule in the Campus Database.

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

Set @eeEventsID = 8
Set @ProductsID = 108
Set @EmployersID = 2
Set @RangeClassIDFrom = 1
Set @RangeClassIDTo = 1
Set @EffectiveWaitingRuleID = 2
Set  @TerminateFlag = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 0

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewWaitingRuleID int
Declare @TableName varchar(50)
Declare @EWRTableName varchar(50)
Declare @EmployerWaitingRuleID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'EmployersOptionWaitingRule'
					Set @EWRTableName = 'EmployersWaitingRule'
				END
			Else If @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearEmployersOptionWaitingRule'
					Set @EWRTableName = 'NextYearEmployersWaitingRule'
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END

				Set @cmd1 = N''+' select @NewWaitingRuleID = max(MaxID) from (select isnull(max(EmployersOptionWaitingRuleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.EmployersOptionWaitingRule 
					union select isnull(max(EmployersOptionWaitingRuleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearEmployersOptionWaitingRule) As MaxIDs'
				Set @paramdef = N' @NewWaitingRuleID int Output '
				Exec sp_executesql @cmd1,@paramdef,@NewWaitingRuleID Output

				If @NewWaitingRuleID is NULL
					Set @NewWaitingRuleID = 1

				
				set @cmd1=''
				Set @cmd1 = N''+' select @EmployerWaitingRuleID = EmployerWaitingRuleID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@EWRTableName)+'
					Where ProductID='+ltrim(@ProductsID)+' and eeEventID='+ltrim(@eeEventsID)
				Set @paramdef = N' @EmployerWaitingRuleID int Output '
				Exec sp_executesql @cmd1,@paramdef,@EmployerWaitingRuleID Output
				
						
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(EmployersOptionWaitingRuleID,OptionsID,EmployersID, EmployerWaitingRuleID,	
				RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID, EmployerKey,AuditLogonID) 
				Values('+ltrim(@NewWaitingRuleID)+','+ltrim(@OptionsID)+','+ltrim(@EmployersID)+','+ltrim(@EmployerWaitingRuleID)+','
				+ltrim(@RangeClassIDFrom)+','+ltrim(@RangeClassIDTo)+','+ltrim(@EffectiveWaitingRuleID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	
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
	Set @NewID = @NewWaitingRuleID
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

