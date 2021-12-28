SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEScheduleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEScheduleDetails]
GO
Create Procedure stp_S_OEScheduleDetails
	@OEEmployerPlanInfoID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/22/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a list of schedules defined for the Plan	

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: Removed EndCorrectDate from the query
**/

/** Test Variable Definition
End Test Variable Definition **/

/** On 02/02/2003 **/
/** INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oes..AuditLogonID) as LastLogonName **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3000)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select oes.OESchedulesID,oes.eeClassID,c.ClassName,oes.EmployersID,oes.EmployersLocationID,el.Name as LocationName,oes.OEEmployerPlanInfoID,oes.BeginDate,oes.EndDate,
	IsConfigured = 1,oes.EmployerKey ,oes.DataChangeDate,oes.AuditLogonID,	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
	INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oes.AuditLogonID) as LastLogonName
	From  '+ltrim(@CampDBName)+'.dbo.OESchedules oes INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes c on oes.eeClassID  = c.eeClassID and oes.EmployersID = c.EmployersID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersLocation el on oes.EmployersID = el.EmployersID and oes.EmployersLocationID = el.EmployersLocationID
	Where oes.OEEmployerPlanInfoID = '+ltrim(@OEEmployerPlanInfoID)+'  Order By  oes.OESchedulesID,el.Name,c.ClassName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_OEScheduleDetails to configuser
GO
 

