SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_ReportParameters    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_ReportParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_ReportParameters]
GO
/****** Object:  Stored Procedure dbo.stp_U_ReportParameters    Script Date: 05/01/2002 3:09:18 PM ******/
Create Procedure stp_U_ReportParameters
	@ReportParameterID int,	
	@eeParametersID int,
	@ReportsID int,
	@ParameterName varchar(50),
	@ParameterHiddenFlag tinyint = 0,
	@ParameterDisplayOrder tinyint = 0,
	@ParameterProcessOrder tinyint = 0,
	/**@DefaultValue varchar(1000) = NULL,**/
	@UsedInReportFlag int = 0,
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
	Description		: This Procedure updates an existing Parameter in Report

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@ReportParameterID int
DECLARE	@eeParametersID int
DECLARE	@ReportsID int
DECLARE	@ParameterName varchar(50)
DECLARE	@ParameterHiddenFlag tinyint 
DECLARE	@ParameterDisplayOrder tinyint 
DECLARE	@ParameterProcessOrder tinyint 
DECLARE	@DefaultValue varchar(1000) 
DECLARE	@UsedInReportFlag int 
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @ReportParameterID  = 82
Set @eeParametersID = 2
Set @ReportsID = 33
Set @ParameterName = "Tested"
Set @ParameterHiddenFlag = 0
Set @ParameterDisplayOrder = 1
Set @ParameterProcessOrder = 1
Set @UsedInReportFlag = 0
Set @AuditLogonID = 3333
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
		/** On 02/19/2003 **/
		/** DefaultValue = '+isnull('"'+ltrim(@DefaultValue)+'"',@Str1)+', **/
		/** DefaultValue removed from table **/
		/** Please verify the reason **/
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.ReportsParameters
					Set	ParameterName = "'+ltrim(@ParameterName)+'",
						ParameterHiddenFlag = '+isnull(ltrim(str(@ParameterHiddenFlag)),0)+',
						ParameterDisplayOrder = '+isnull(ltrim(str(@ParameterDisplayOrder)),0)+',
						ParameterProcessOrder = '+isnull(ltrim(str(@ParameterProcessOrder)),0)+',
						UsedInReportFlag = '+isnull(ltrim(str(@UsedInReportFlag)),0)+',
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	ReportParameterID = '+ltrim(@ReportParameterID)+' and ReportsID = '+ltrim(@ReportsID)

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
Grant Execute on stp_U_ReportParameters to configuser
GO
