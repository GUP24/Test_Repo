SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_PayCalendar    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_PayCalendar]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_PayCalendar]
GO
/****** Object:  Stored Procedure dbo.stp_U_PayCalendar    Script Date: 05/01/2002 3:09:18 PM ******/
Create Procedure stp_U_PayCalendar
		@PayCalendarID int,
		@PayCycleID int,
		@PayrollSnapDate smalldatetime,
		@PayrollFeedDate smalldatetime,
		@PayYearDate smalldatetime,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@EmployersID int,
		@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: The Procedure updates the PayCalendar in the Campus database.

	Modification Date	: 1/8/2003
	Modified By		: Yogesh
	Description		: Added the EmployersID to the Parameters List
**/

/** Test Variable Definition


DECLARE	@PayCalendarID int 
DECLARE	@PayCycleID int
DECLARE	@PayrollSnapDate smalldatetime
DECLARE	@PayrollFeedDate smalldatetime
DECLARE	@PayYearDate smalldatetime
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int

Set @PayCalendarID =  92
Set @PayCycleID = 5
Set @PayrollSnapDate = "1/1/2002"
Set @PayrollFeedDate = "1/1/2002"
Set @PayYearDate = "1/1/2002"
Set @AuditLogonID = 2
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
				Set @TableName = 'PayCalendar'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearPayCalendar'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	PayrollSnapDate = "'+ltrim(@PayrollSnapDate)+'",PayrollFeedDate = "'+ltrim(@PayrollFeedDate)+'",
			PayYearDate = "'+ltrim(@PayYearDate)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	PayCalendarID = '+ltrim(@PayCalendarID)+'  and EmployersID  = '+ltrim(@EmployersID)
			--print @cmd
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
Grant Execute on stp_U_PayCalendar to configuser
GO
 

