SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_PersonStatusList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PersonStatusList]
GO
Create Procedure stp_S_PersonStatusList
	@EmployersID int ,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/17/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Person Status Information for the Employer

	Modification Date	: 1/9/2003
	Modified By		: Yogesh P
	Description		: Added new fields as a part of Version 5.0
**/
/** There needs to be a clarification regarding the System level PersonStatus, whether they are configurable for the Employer**/
/** Test Variable Definition
Declare @EmployersID INT
Declare @CNFServerInfoID int

--Set  @EmployersID = 1
Set @CNFServerInfoID = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

/**	If @EmployersID is NULL OR @EmployersID  <= 0 
		Set @cmd = 'Select eePersonStatusID,EmployersID = NULL,Description as SysPersonStatusName,
										PersonStatusName = NULL,EmployerKey = NULL,
									AuditLogonID = NULL,IsConfigured = 0,LastLogonName = NULL
									 from '+ltrim(@CampDBName)+'.dbo.eePersonStatus Order By eePersonStatusID'
	Else**/
	
	/**On 01/28/2003**/
	/** Extra . "eps..AuditLogonID" at **/
	/**ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = eps..AuditLogonID) as LastLogonName**/
	
		Set @cmd = 'Select eep.eePersonStatusID,eps.EmployersID,eep.Description as SysPersonStatusName,
								eps.PersonStatusName,eps.EmployerKey,eps.DataChangeDate,eep.PersonStatusTypeFlag,
								eps.DisableLogonFlag,eps.ManageByAdminFlag,eps.ReceiveEmailFlag,eps.ReceiveDefaultFlag,
								eps.AuditLogonID,Case ISNULL(eps.EmployersID,0) when 0 then 0 Else 1 End as IsConfigured,
								Case(Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus
											Where EmployersID = '+ltrim(@EmployersID)+') When eps.DataChangeDate then 1 Else 0 End as IsLastUpdated,
								(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l 
								ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = eps.AuditLogonID) as LastLogonName
								from '+ltrim(@CampDBName)+'.dbo.eePersonStatus eep 
								LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus eps
								on eep.eePersonStatusID = eps.eePersonStatusID and eps.EmployersID = '+ltrim(@EmployersID)+'
								Order By eep.Description '
	--Print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_PersonStatusList to configuser
GO
 
