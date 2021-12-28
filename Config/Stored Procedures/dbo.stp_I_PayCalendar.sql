SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_PayCalendar    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_PayCalendar]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_PayCalendar]
GO
/****** Object:  Stored Procedure dbo.stp_I_PayCalendar    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_PayCalendar
	@PayCalendarID int = NULL,
	@PayCycleID int,	
	@PayrollSnapDate smalldatetime,
	@PayrollFeedDate smalldatetime,
	@PayYearDate smalldatetime,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@EmployersID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as

/** On 02/05/2003 **/
/** Parameter @EmployersID moved from position 11 to 10 based on the parameter from object **/

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		:  This Procedure inserts a New PayCalendar in the Campus Database

	Modification Date	: 1/8/2003
	Modified By		: Yogesh
	Description		: Added EmployersID to the List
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


Set @PayCycleID = 3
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
Declare @NewPayCalendarID int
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
				Set @TableName = 'PayCalendar'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearPayCalendar'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID= 0
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+' Select @NewPayCalendarID = max(MaxID) from (select isnull(max(PayCalendarID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.PayCalendar 
					union select isnull(max(PayCalendarID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearPayCalendar) As MaxIDs'
			Set @paramdef = N' @NewPayCalendarID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewPayCalendarID Output
			/** Added EmployersID to the Parameter List **/
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			(PayCalendarID,PayCycleID,PayrollSnapDate,PayrollFeedDate,PayYearDate,EmployersID,EmployerKey,
			AuditLogonID ) Values	('+ltrim(@NewPayCalendarID)+','+ltrim(@PayCycleID)+',"'+ltrim(@PayrollSnapDate)+'",
			"'+ltrim(@PayrollFeedDate)+'","'+ltrim(@PayYearDate)+'",'+ltrim(@EmployersID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
--					print @cmd
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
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
	Set @NewID = @NewPayCalendarID
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_PayCalendar to configuser
GO
 

