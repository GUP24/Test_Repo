SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_PayCycle    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_PayCycle]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_PayCycle]
GO
/****** Object:  Stored Procedure dbo.stp_I_PayCycle    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_PayCycle
	@PayCycleID int = NULL,
	@EmployersID int,
	@PayCycleName  varchar(100),
	@NbofPayChecks int,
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
	Description		: This Procedure inserts a New PayCycle in the PayCycle table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@PayCycleID int
DECLARE	@EmployersID int
DECLARE	@PayCycleName  varchar(100)
DECLARE	@NbofPayChecks int
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int


Set @EmployersID = 4
Set @PayCycleName = "Test"
Set @NbofPayChecks = 2
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewPayCycleID int
Declare @TableName varchar(50)
Declare @PayCycleNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'PayCycle'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearPayCycle'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
				
				/* PayCycleName should be unique for an Employer */
				Set @cmd1 = N''+' Select @PayCycleNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
				 EmployersID = '+ltrim(@EmployersID)+' and PayCycleName = "'+ltrim(@PayCycleName)+'"'
				Set @paramdef = N' @PayCycleNameCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@PayCycleNameCount Output
				
				If @PayCycleNameCount > 0
					BEGIN
						Set @ReturnCode = 2
						Set @NewID= 0
						GOTO ReturnResult
					END
					
				Set @cmd1 = N''+' select @NewPaycycleID = max(MaxID) from (select isnull(max(PaycycleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.PayCycle
					union select isnull(max(PaycycleID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearPayCycle) As MaxIDs'
				Set @paramdef = N' @NewPayCycleID int Output '
				Exec sp_executesql @cmd1,@paramdef,@NewPaycycleID Output

				If @NewPaycycleID is NULL
					Set @NewPaycycleID = 1

				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(PayCycleID,EmployersID,PayCycleName,NbofPayChecks,EmployerKey,AuditLogonID )
				Values	('+ltrim(@NewPayCycleID)+','+ltrim(@EmployersID)+',"'+ltrim(@PayCycleName)+'",
				'+ltrim(@NbofPayChecks)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
--					print @cmd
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
	Set @NewID = @NewPayCycleID
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_Paycyle to configuser
GO
 

