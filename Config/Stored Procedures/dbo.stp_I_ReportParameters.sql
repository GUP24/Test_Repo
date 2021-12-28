SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportParameters    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_ReportParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_ReportParameters]
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportParameters    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_ReportParameters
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
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: The Procedure Insert Parameters for a Report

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

Set @eeParametersID = 2
Set @ReportsID = 33
Set @ParameterName = "Test"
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
Declare @NewReportParametersID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Select @NewReportParametersID = isnull(max(ReportParameterID),0) + 1 
					from '+ltrim(@CampDBName)+'.dbo.ReportsParameters'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NewReportParametersID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewReportParametersID OUTPUT
--			Select @NewReportParametersID 

/** On 02/19/2003 **/
/** ParameterProcessOrder,DefaultValue,UsedInReportFlag, **/
/** '+isnull(ltrim(str(@ParameterProcessOrder)),0)+','+isnull('"'+ltrim(@DefaultValue)+'"',@Str1)+', **/
/** DefaultValue removed from table **/
/** Please verify the reason **/

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.ReportsParameters
						(ReportParameterID,eeParametersID,ReportsID,
						ParameterName,ParameterHiddenFlag,ParameterDisplayOrder,
						ParameterProcessOrder,UsedInReportFlag,
						EmployerKey,AuditLogonID)
					Values ('+ltrim(@NewReportParametersID)+','+ltrim(@eeParametersID)+',
						'+ltrim(@ReportsID)+',"'+ltrim(@ParameterName)+'",
						'+isnull(ltrim(str(@ParameterHiddenFlag)),0)+','+isnull(ltrim(str(@ParameterDisplayOrder)),0)+',
						'+isnull(ltrim(str(@ParameterProcessOrder)),0)+','+isnull(ltrim(str(@UsedInReportFlag)),0)+',
						'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

			--print @cmd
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
		Set @NewID = @NewReportParametersID
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute On stp_I_ReportParameters To configuser
GO
