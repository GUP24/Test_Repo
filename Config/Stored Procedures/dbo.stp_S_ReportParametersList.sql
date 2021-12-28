SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportParametersList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportParametersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportParametersList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportParametersList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_ReportParametersList
	@EmployersID int = NULL,
	@CNFServerInfoID int,
	@ReportsID int  = NULL
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Parameters defiend for the Report

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If (@EmployersID is NOT NULL OR @EmployersID > 0) AND (@ReportsID is NULL OR @ReportsID = 0)
		Set @cmd = 'Select rp.ReportParameterID,rp.eeParametersID,eep.ParameterName as SysParameterName,
		rp.ParameterName,rp.ReportsID,rd.ReportName,
		eep.DependsOn as DependencyParameter1,
		eep.DependsOn1 as DependencyParameter2,
		eep.DependsOn2 as DependencyParameter3,
		from '+ltrim(@CampDBName)+'.dbo.ReportsParameters rp
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeParameters eep ON rp.eeParametersID = eep.eeParametersID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions rd ON rd.ReportsID = rp.ReportsID
		Where rd.EmployersID = '+ltrim(@EmployersID)+' Order By rp.ReportsID,rd.ReportName '
	Else If (@ReportsID is NULL OR @ReportsID > 0) AND (@EmployersID is NOT NULL OR @EmployersID = 0)
		Set @cmd = 'Select rp.ReportParameterID,rp.eeParametersID,eep.ParameterName as SysParameterName,
		rp.ParameterName,rp.ReportsID,r.ReportName,
		eep.DependsOn as DependencyParameter1,
		eep.DependsOn1 as DependencyParameter2,
		eep.DependsOn2 as DependencyParameter3,
		from '+ltrim(@CampDBName)+'.dbo.ReportsParameters rp
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeParameters eep ON rp.eeParametersID = eep.eeParametersID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.Reports r ON rp.ReportsID = r.ReportsID
		Where rp.ReportsID = '+ltrim(@ReportsID)+' Order By ReportName'
	
		Exec (@cmd)
		
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ReportParametersList to configuser
GO
 

