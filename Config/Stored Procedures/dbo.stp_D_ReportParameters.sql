SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_ReportParameters    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_ReportParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_ReportParameters]
GO


/****** Object:  Stored Procedure dbo.stp_D_ReportParameters    Script Date: 05/01/2002 3:05:48 PM ******/

Create Procedure stp_D_ReportParameters
	@ReportParameterID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes the Report Parameter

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
Declare @cmd varchar(500)

Set @ReturnCode = -1
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ReportsParameters
				Where ReportParameterID = '+ltrim(@ReportParameterID)

	Exec (@cmd)

	If @@Error != 0 
		Set @ReturnCode = 1
	Else
		Set @ReturnCode = 0
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

