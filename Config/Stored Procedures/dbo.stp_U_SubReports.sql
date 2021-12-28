SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_SubReports    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_SubReports]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_SubReports]
GO
/****** Object:  Stored Procedure dbo.stp_U_SubReports    Script Date: 05/01/2002 3:09:18 PM ******/
Create Procedure stp_U_SubReports
	@ReportsID int,
	@SubReportsID int = NULL,
	@SubReportName varchar(100),
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an existing SubReport

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
declare		@ReportsID int
declare		@SubReportsID int 
DECLARE	@SubReportName varchar(100)
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @SubReportsID = 7
Set @ReportsID = 33
Set @SubReportName = "Tested-SubReports"
Set @AuditLogonID=  3333
Set @CNFServerInfoID = 1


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
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.SubReports
					Set	SubReportName = "'+ltrim(@SubReportName)+'",
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	SubReportsID = '+ltrim(@SubReportsID)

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
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

