SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_SubReports    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_SubReports]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_SubReports]
GO
/****** Object:  Stored Procedure dbo.stp_I_SubReports    Script Date: 05/01/2002 3:06:57 PM ******/
Create Procedure stp_I_SubReports
	@ReportsID int,
	@SubReportsID int = NULL,
	@SubReportName varchar(100),
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: This Procedure inserts a New Subreports for an Existing report
	Description		:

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

Set @ReportsID = 33
Set @SubReportName = "Test"
Set @AuditLogonID=  3333
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewSubReportsID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Select @NewSubReportsID = isnull(max(SubReportsID),0) + 1 from 
					'+ltrim(@CampDBName)+'.dbo.SubReports'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NewSubReportsID int Output'
			Exec sp_executesql @cmd1, @paramdef,@NewSubReportsID Output
--			Select @NewSubReportsID

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.SubReports
						(SubReportsID,ReportsID,SubReportName,
						EmployerKey,AuditLogonID)
					Values('+ltrim(@NewSubReportsID)+','+ltrim(@ReportsID)+',
					"'+ltrim(@SubReportName)+'",'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
					'+ltrim(@AuditLogonID)+' )'
	
--			print @cmd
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
		Set @NewID = @NewSubReportsID
	ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

