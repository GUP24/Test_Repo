SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportsDescriptions    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_ReportsDescriptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_ReportsDescriptions]
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportsDescriptions    Script Date: 05/01/2002 3:06:57 PM ******/
Create Procedure stp_I_ReportsDescriptions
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
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure Inserts data in the Reports and ReportsDescriptions table if it is a Custom Report.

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

--Set @ReportsID = 1
Set @EmployersID =  4
Set @ReportName = "Default"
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
Declare @NewReportsID int
Declare @ReportGenericSpecificFlag tinyint
Declare @ReportSpecificEmployerID int
Declare @UniqueKey varchar(8)
Declare @GroupEmployerID int
Declare @GroupEmployerFlag tinyint
Declare @TransactionName varchar(50)
Declare @ReportIDCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	Set XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			
			Set @cmd1 = N''+' Select @GroupEmployerID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+''
			Set @paramdef = N' @GroupEmployerID int Output '
			Exec sp_executesql @cmd1,@paramdef,@GroupEmployerID Output
			
			If @ReportsID is NULL
				BEGIN
					Set @cmd = 'Select @NewReportsID = isnull(max(ReportsID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.Reports'
					Set @paramdef = N' @NewReportsID int OUTPUT'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Exec sp_executesql @cmd1,@paramdef,@NewReportsID Output
				END
			Else 
				Set @NewReportsID = @ReportsID

			--Select @NewReportsID
			If @NewReportsID is NOT NULL
				BEGIN

					If @CustomReportFlag in (1,2)
						BEGIN
							BEGIN TRANSACTION @TransactionName
							If @CustomReportFlag = 1
								BEGIN
									Set @ReportGenericSpecificFlag = 1
									Set @ReportSpecificEmployerID = @EmployersID
									Set @GroupEmployerFlag = 0
								END
							Else If @CustomReportFlag = 2
								BEGIN
									Set @ReportGenericSpecificFlag = 0
									Set @ReportSpecificEmployerID = 0
									Set @GroupEmployerFlag = 1
								END						
							
							Set @cmd = ""
							Set @cmd1 = ""
							Set @paramdef = ""
							
							Set @cmd1 = N''+' Select @ReportIDCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Reports Where ReportsID = '+ltrim(@NewReportsID)
							Set @paramdef = N' @ReportIDCount int Output'
							Exec sp_executesql @cmd1,@paramdef,@ReportIDCount Output
							
							If @ReportIDCount = 0
								BEGIN
									Set @cmd = 'Select @UniqueKey = UniqueKey from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
									Set @cmd1 = N''+ltrim(@cmd)+''
									Set @paramdef = N' @UniqueKey varchar(8) Output '
									Exec sp_executesql @cmd1, @paramdef, @UniqueKey Output

									Set @ReportFileName = @UniqueKey +'_'+ ltrim(@NewReportsID) + '_' + ltrim(convert(varchar(10),getdate(),112))+ '.rpt'

									Set @cmd = ""
									Set @cmd1 = ""
									Set @paramdef = ""
									--Select @ReportFileName
									Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Reports
											(ReportsID,ReportName,ReportFileName,ReportGenericSpecificFlag,GroupEmployerFlag,
											ReportSpecificEmployerID,DefaultReportPageTitle,ReportDefaultDescription,
											EmployerKey,AuditLogonID)
											Values('+ltrim(@NewReportsID)+',"'+ltrim(@ReportName)+'",
											"'+ltrim(@ReportFileName)+'",'+ltrim(@ReportGenericSpecificFlag)+','+ltrim(@GroupEmployerFlag)+','+ltrim(@ReportSpecificEmployerID)+',
											"'+ltrim(@ReportPageTitle)+'","'+ltrim(@ReportDescription)+'",
											'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

									--print @cmd
											Exec (@cmd)

											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
										
											Set @cmd = ""
										END

									If @CustomReportFlag = 2
										Set @EmployersID = 0

									Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions
											(ReportsID,EmployersID,ReportName,ReportPageTitle,GroupEmployerID,
											ReportDescription,EmployerKey,AuditLogonID)
											Values('+ltrim(@NewReportsID)+','+ltrim(@EmployersID)+',
											"'+ltrim(@ReportName)+'","'+ltrim(@ReportPageTitle)+'",'+ltrim(@GroupEmployerID)+',
											"'+ltrim(@ReportDescription)+'",'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
											'+ltrim(@AuditLogonID)+' )'
									--Print @cmd
									Exec (@cmd)

									If @@Error != 0  OR @@RowCount <= 0 
										GOTO RollbackTransaction
									If (@cmd is Null) OR (@cmd = "")
										GOTO RollbackTransaction

									Goto CommitandComplete
										
						END
					Else If @CustomReportFlag = 0
						BEGIN
							/* Inserts a Generic Report in the System */
							Set @ReportGenericSpecificFlag = 0
							Set @ReportSpecificEmployerID = 0
							Set @GroupEmployerFlag = 0

							Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Reports
							(ReportsID,ReportName,ReportFileName,ReportGenericSpecificFlag,GroupEmployerFlag,
							ReportSpecificEmployerID,DefaultReportPageTitle,ReportDefaultDescription,
							EmployerKey,AuditLogonID)
							Values('+ltrim(@NewReportsID)+',"'+ltrim(@ReportName)+'",
							"'+ltrim(@ReportFileName)+'",'+ltrim(@ReportGenericSpecificFlag)+','+ltrim(@GroupEmployerFlag)+','+ltrim(@ReportSpecificEmployerID)+',
							"'+ltrim(@ReportPageTitle)+'","'+ltrim(@ReportDescription)+'",
							'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	
							--print @cmd
							Exec (@cmd)

							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
								
								GOTO CommitandComplete
						END
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	If @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	If @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	Set @NewID = @NewReportsID
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_ReportsDescriptions to configuser
GO
 
