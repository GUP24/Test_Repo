SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_ReportsDescriptions    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_ReportsDescriptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_ReportsDescriptions]
GO
/****** Object:  Stored Procedure dbo.stp_U_ReportsDescriptions    Script Date: 05/01/2002 3:09:18 PM ******/
CREATE Procedure stp_U_ReportsDescriptions
	@ReportsID int = NULL,
	@EmployersID int = 0,
	@ReportName varchar(100),
	@ReportPageTitle varchar(100),
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReportDescription varchar(1000),
	@CustomReportFlag tinyint = 0,
	@ReportFileName varchar(50) = NULL,	
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the Reports information.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@ReportsID int
DECLARE	@EmployersID int
DECLARE	@ReportName varchar(100)
DECLARE	@ReportPageTitle varchar(100)
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReportDescription varchar(1000)
DECLARE	@CustomReportFlag tinyint
DECLARE	@ReturnCode int
DECLARE	@NewID int 

Set @ReportsID = 33
Set @EmployersID =  4
Set @ReportName = "Default-Test"
Set @ReportPageTitle = "Default"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @ReportDescription = "Defaulted"
Set @CustomReportFlag = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @CustomReportFlag in (1,2)
				BEGIN
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions
					Set	ReportName = "'+ltrim(@ReportName)+'",	ReportDescription = "'+ltrim(@ReportDescription)+'",
					ReportPageTitle = "'+ltrim(@ReportPageTitle)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
					AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	ReportsID = '+ltrim(@ReportsID)+' and EmployersID = Case '+ltrim(@CustomReportFlag)+' When 2 then 0 Else
					'+ltrim(@EmployersID)+' End and GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
				END
			Else If @CustomReportFlag = 0
				BEGIN
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Reports
					Set	ReportName = "'+ltrim(@ReportName)+'",ReportFileName = "'+ltrim(@ReportFileName)+'",
					ReportDefaultDescription = "'+ltrim(@ReportDescription)+'",DefaultReportPageTitle = "'+ltrim(@ReportPageTitle)+'",
					EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	ReportsID = '+ltrim(@ReportsID)
				END
--			print @cmd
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
Grant Execute on stp_U_ReportsDescriptions to configuser
GO
 
