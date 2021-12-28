SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescriptionsList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportsDescriptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportsDescriptionsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescriptionsList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_ReportsDescriptionsList
	@EmployersID int,
	@CustomFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of reports defined for an Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@CustomFlag tinyint 
DECLARE	@CNFServerInfoID int

Set @EmployersID = 4
Set @CustomFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @WhereClause varchar(500)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @CustomFlag = 0
		Set @WhereClause =' or (rd.EmployersID = 0  and rd.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID = '+ltrim(@EmployersID)+' )) '
	Else If @CustomFlag = 1
		Set @WhereClause = '  and ((r.ReportGenericSpecificFlag = 1 and r.ReportSpecificEmployerID = '+ltrim(@EmployersID)+' ) OR (r.ReportGenericSpecificFlag = 0 and r.GroupEmployerFlag = 1)) '
		
		Set @cmd = 'Select rd.ReportsID,rd.ReportName,r.ReportName as SysReportName,r.ReportFileName,
				rd.GroupEmployerID,ge.GroupEmployerName,
				rd.ReportDescription,rd.ReportPageTitle,
				Case r.ReportGenericSpecificFlag When 0 then Case GroupEmployerFlag When 0 then 0 When 1 Then 2 End
					When 1 then 1 End as CustomFlag
				from '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions rd
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Reports r ON r.ReportsID = rd.ReportsID
				Left OUTER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON rd.GroupEmployerID = ge.GroupEmployerID
				Where (rd.EmployersID = '+ltrim(@EmployersID)+'  and rd.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID = '+ltrim(@EmployersID)+' ))  '+ltrim(@WhereClause)+'
				Order By rd.ReportName'
	--print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

