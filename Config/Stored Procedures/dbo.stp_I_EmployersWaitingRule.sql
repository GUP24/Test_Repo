SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployersWaitingRule    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployersWaitingRule]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployersWaitingRule]
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployersWaitingRule    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_EmployersWaitingRule
	@EmployerWaitingRuleID int,
	@eeEventsID int,
	@ProductsID int,
	@EmployersID int,
	@RangeClassIDFrom int,
	@RangeClassIDTo int,
	@EffectiveWaitingRuleID int,
	@TerminateFlag tinyint = 0,
	@TerminateWaitingRuleID int = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a new waitingrules in the Campus Database.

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

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersWaitingRule'
			Else If @NYFlag = 1
				Set @TableName = 'NextYearEmployersWaitingRule'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END

				Set @cmd1 = N''+' select @NewWaitingRuleID = max(MaxID) from (select isnull(max(EmployerWaitingRuleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.EmployersWaitingRule 
					union select isnull(max(EmployerWaitingRuleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearEmployersWaitingRule) As MaxIDs'
				Set @paramdef = N' @NewWaitingRuleID int Output '
				Exec sp_executesql @cmd1,@paramdef,@NewWaitingRuleID Output

				If @NewWaitingRuleID is NULL
					Set @NewWaitingRuleID = 1
						
			-- This code changes the TerminateFlag based on the value in the Terminate Waiting Rule
			If @TerminateWaitingRuleID > 0 and @TerminateWaitingRuleID is NOT NULL
				Set @TerminateFlag = 1
			Else
				Set @TerminateFlag = 0

				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(EmployerWaitingRuleID,eeEventID,ProductID,EmployersID,	RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID,
				TerminateFlag,TerminateWaitingRuleID,EmployerKey,AuditLogonID)	Values('+ltrim(@NewWaitingRuleID)+','+ltrim(@eeEventsID)+','+ltrim(@ProductsID)+',
				'+ltrim(@EmployersID)+','+ltrim(@RangeClassIDFrom)+','+ltrim(@RangeClassIDTo)+','+ltrim(@EffectiveWaitingRuleID)+','+isnull(ltrim(str(@TerminateFlag)),0)+',
				'+isnull(ltrim(str(@TerminateWaitingRuleID)),0)+',	'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	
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
Grant Execute on stp_I_EmployersWaitingRule to configuser
GO
 
