SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_ReportsList
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the List of Standard Reports

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select r.ReportsID,r.ReportName,r.DefaultReportPageTitle,r.ReportDefaultDescription
			from '+ltrim(@CampDBName)+'.dbo.Reports r Where
				ReportGenericSpecificFlag = 0 and GroupEmployerFlag = 0 Order By r.ReportName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ReportsList to configuser
GO
 

