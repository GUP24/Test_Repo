SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersList    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure dbo.stp_S_EmployersList
	@CNFLogonID int,
	@CNFServerInfoID int,
	@ParamID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/4/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Clients efined for the specific Group on a particular server.

	Modification Date	: 3/1/2004
	Modified By		: 
	Description		:
**/
/** The ParamID defines what information is required by the ASP pages. There are three possibilities
	1. only the Templates List , 
	2. only the Clients List
	3. both the templates and Clients list
	**/
	
/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @CNFLogonID int
Declare @ParamID int
Set @CNFServerInfoID = 2
Set @CNFLogonID = 2
Set @ParamID = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(5000)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @ParamID = 0  -- only the Clients list
		Set @cmd = 'Select e.EmployersID, e.GroupEmployerID,ge.GroupEmployerName,csi.CNFClientName,csi.CNFContactFirstName,
				csi.CNFContactMiddleName,csi.CNFContactLastName,csi.CNFContactEmail,csi.CNFContactPhone,e.TemplateFlag  from
				CNF_ClientSetupInfo csi INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON csi.CNFClientID = e.ConfigID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON e.GroupEmployerID = ge.GroupEmployerID
				Where csi.CNFClientID IN (Select CNFClientID from CNF_ClientGroups 
					Where  CNFGroupID = (Select CNFGroupID from CNF_Logon Where CNFLogonID = '+ltrim(@CNFLogonID)+')) and 
					e.TemplateFlag = 0 Order By csi.CNFClientName '
	Else If @ParamID = 1  -- only the Templates List
		Set @cmd = 'Select e.EmployersID, e.GroupEmployerID,ge.GroupEmployerName, csi.CNFClientName,csi.CNFContactFirstName,
				csi.CNFContactMiddleName,csi.CNFContactLastName,csi.CNFContactEmail,csi.CNFContactPhone,e.TemplateFlag  from
				CNF_ClientSetupInfo csi INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON csi.CNFClientID = e.ConfigID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON e.GroupEmployerID = ge.GroupEmployerID				
				Where csi.CNFClientID IN (Select CNFClientID from CNF_ClientGroups 
					Where  CNFGroupID = (Select l.CNFGroupID from CNF_Logon l  INNER JOIN CNF_LOGONROLES lr ON
							l.CNFLogonID = lr.CNFLogonID  where l.CNFLogonID  = '+ltrim(@CNFLogonID)+')) 
				and e.TemplateFlag = 1 Order By csi.CNFClientName ' -- The TemplateDesigner Role is no more available
	Else if @ParamID =  2 -- the complete list
		Set @cmd = 'Select e.EmployersID,e.GroupEmployerID, ge.GroupEmployerName, csi.CNFClientName,csi.CNFContactFirstName,
				csi.CNFContactMiddleName,csi.CNFContactLastName,csi.CNFContactEmail,csi.CNFContactPhone,e.TemplateFlag  from
				CNF_ClientSetupInfo csi INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON csi.CNFClientID = e.ConfigID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON e.GroupEmployerID = ge.GroupEmployerID				
				Where csi.CNFClientID IN (Select CNFClientID from CNF_ClientGroups 
					Where  CNFGroupID = (Select CNFGroupID from CNF_Logon Where CNFLogonID = '+ltrim(@CNFLogonID)+')) and 
					e.TemplateFlag = 1  UNION
				Select e.EmployersID, e.GroupEmployerID, ge.GroupEmployerName, csi.CNFClientName,csi.CNFContactFirstName,
				csi.CNFContactMiddleName,csi.CNFContactLastName,csi.CNFContactEmail,csi.CNFContactPhone,e.TemplateFlag  from
				CNF_ClientSetupInfo csi INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON csi.CNFClientID = e.ConfigID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON e.GroupEmployerID = ge.GroupEmployerID				
				Where csi.CNFClientID IN (Select CNFClientID from CNF_ClientGroups 
					Where  CNFGroupID = (Select CNFGroupID from CNF_Logon Where CNFLogonID = '+ltrim(@CNFLogonID)+')) and 
					e.TemplateFlag = 0 Order By csi.CNFClientName, ge.GroupEmployerName '
	--Print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

