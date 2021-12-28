SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_PayCycle    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_PayCycle]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_PayCycle]
GO
/****** Object:  Stored Procedure dbo.stp_U_PayCycle    Script Date: 05/01/2002 3:09:18 PM ******/
Create Procedure stp_U_PayCycle
		@PayCycleID int,
		@EmployersID int,
		@PayCycleName varchar(100),
		@NbofPayChecks int,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an existing PayCycle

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

Set @PayCycleID = 5
Set @EmployersID = 4
Set @PayCycleName = "Tested"
Set @NbofPayChecks = 1
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'PayCycle'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearPayCycle'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
				Set	PayCycleName = "'+ltrim(@PayCycleName)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+' Where	PayCycleID = '+ltrim(@PayCycleID)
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
Grant Execute on stp_U_PayCycle to configuser
GO
 

