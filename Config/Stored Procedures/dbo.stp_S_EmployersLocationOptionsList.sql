SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersLocationOptionsList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersLocationOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersLocationOptionsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersLocationOptionsList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_EmployersLocationOptionsList
	@EmployersID int,
	@OptionsID int = Null,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/1/2002
	Created By		: YogeshP
	Description		: This Procedure returns the details of the EmploeyrsLocation Options

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)
Declare @TableName varchar(50)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		Set @TableName ='EmployersLocationOptions'			
	Else If @NYFlag = 1
		Set @TableName = 'NextYearEmpLocationOptions'
	Else 
		Set @TableName ='EmployersLocationOptions'			

	If (@OptionsID is Not Null)
		Set @cmd = 	'Select el.EmployersLocationID,el.Name,elo.OptionsID,elo.EmployerKey,elo.AuditLogonID,
					(Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where
						EmployersLocationID = el.EmployersLocationID and OptionsID = elo.OptionsID) as IsEmployersLocationOption,
					(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearEmpLocationOptions Where
						EmployersLocationID = el.EmployersLocationID and OptionsID = elo.OptionsID) as NYFlag,
					(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
					where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = elo.AuditlogonID)) as LastLogonName
					from '+ltrim(@CampDBName)+'.dbo.EmployersLocation el 
					LEFT OUTER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' elo  ON el.EmployersLocationID = elo.EmployersLocationID 
					and elo.OptionsID = '+ltrim(@OptionsID)+'
					Where el.EmployersID = '+ltrim(@EmployersID)+' Order by el.Name '
	Else
			Set @cmd = 	'Select el.EmployersLocationID,el.Name,OptionsID = NULL,EmployerKey = NULL,IsEmployersLocationOption = NULL,
					AuditLogonID = NULL, NYFlag = 0,LastLogonName = NULL
					from '+ltrim(@CampDBName)+'.dbo.EmployersLocation el
					Where el.EmployersID = '+ltrim(@EmployersID)+' Order By el.Name '
	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_S_EmployersLocationOptionsList to configuser
GO
 
