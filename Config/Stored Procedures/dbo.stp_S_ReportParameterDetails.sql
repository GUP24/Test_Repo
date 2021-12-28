SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportParameterDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportParameterDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportParameterDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportParameterDetails    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_ReportParameterDetails
	@ReportsID int,
	@EmployersID int = NULL,	
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific Report

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ReportsID int
Declare @CNFServerInfoID int
Declare @EmployersID int

Set @EmployersID = 1
Set @ReportsID = 3
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @WhereClause varchar(500)
Declare @PreEmployersID int

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @EmployersID is NULL OR @EmployersID = 0
		Set @WhereClause  = 'INNER JOIN '+ltrim(@CampDBName)+'.dbo.Reports r ON r.ReportsID = rp.ReportsID
		Where rp.ReportsID = '+ltrim(@ReportsID)
	Else
		Set @WhereClause = 'INNER JOIN '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions r ON r.ReportsID = rp.ReportsID
			Where rp.ReportsID = '+ltrim(@ReportsID)+'  and r.EmployersID = '+ltrim(@EmployersID)

	If @EmployersID is NULL OR @EmployersID = 0
		Set @PreEmployersID = 0
	Else
		Set @PreEmployersID = @EmployersID
		/** On 02/19/2003 **/
		/** rp.ParameterHiddenFlag,rp.ParameterDisplayOrder,rp.ParameterProcessOrder,rp.DefaultValue, **/
		/** rp.DefaultValue removed **/
		
	Set @cmd = 'Select rp.ReportParameterID,rp.eeParametersID,rp.ParameterName,eep.ParameterName as SysParameterName,
			eep.ParameterDescription as SysParameterDescription,rp.ReportsID,r.ReportName,
			Case '+ltrim(@PreEmployersID)+' When 0 then  
			(Select ReportDefaultDescription from '+ltrim(@CampDBName)+'.dbo.Reports Where ReportsID = '+ltrim(@ReportsID)+')
			Else (Select ReportDescription from '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions Where ReportsID = '+ltrim(@ReportsID)+' and EmployersID = '+isnull(ltrim(@EmployersID),0)+')
			 End as "ReportDescription",
			rp.ParameterHiddenFlag,rp.ParameterDisplayOrder,rp.ParameterProcessOrder,
			rp.UsedInReportFlag,rp.EmployerKey,rp.DataChangeDate,rp.AuditLogonID,
			eep.DependsOn as DependencyParameter1,
			eep.DependsOn1 as DependencyParameter2,
			eep.DependsOn2 as DependencyParameter3,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = rp.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.ReportsParameters rp 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeParameters eep ON eep.eeParametersID = rp.eeParametersID '+ltrim(@WhereClause)+'  Order By rp.DataChangeDate '
	--		print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ReportParameterDetails to configuser
GO
 

