SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/**if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEScheduleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEScheduleDetails]**/

/**----------------------------------------------------------------NOT IN USE----------------------------------------------------------**/
GO
/**Create Procedure stp_S_OEScheduleDetails
	@OEEmployerPlanInfoID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

	*********COMMENT INFORMATION*******
	Creation Date 		: 7/22/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a list of schedules defined for the Plan	

	Modification Date	:
	Modified By		:
	Description		:


 Test Variable Definition
End Test Variable Definition 

Declare @CampDBName varchar(50)
Declare @cmd varchar(3000)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select epi.OEEmployerPlanInfoID,epi.EmployersID,epi.PlanLogicalName,epi.PlanStartDate,epi.PlanEndDate,epi.OEFlag,epi.EmployerKey,epi.DataChangeDate as PlanDataChangeDate,epi.AuditLogonID as PlanAuditLogonID,
	oes.OESchedulesID,oes.eeClassID,c.ClassName,oes.EmployersID,oes.EmployersLocationID,el.Name as LocationName,oes.OEEmployerPlanInfoID,oes.BeginDate,oes.EndDate,
	oes.EmployerKey as OEScheduleEmployerKey,oes.DataChangeDate as OEScheduleDataChangeDate,oesp.OEScheduleProductsID,oesp.ProductsID,p.ProductName,
	Case (Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.OESchedules Where OEEmployerPlanInfoID = epi.OEEmployerPlanInfoID) When oes.DataChangeDate then 1 Else 0 End as IsLastUpdated,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
	INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = epi..AuditLogonID) as PlanLastLogonName,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
	INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oes..AuditLogonID) as ScheduleLastLogonName
	From '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo epi INNER JOIN '+ltrim(@CampDBName)+'.dbo.OESchedules oes ON epi.OEEmployerPlanInfoID = oes.OEEmployerPlanInfoID 
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts oesp ON  oes.OESchedulesID = oesp.OESchedulesID 
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes c on oes.eeClassID  = c.eeClassID and oes.EmployersID = c.EmployersID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersLocation el on oes.EmployersID = el.EmployersID and oes.EmployersLocationID = el.EmployersLocationID
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON p.ProductsID = oesp.ProductsID
	Where epi.OEEmployerPlanInfoID = '+ltrim(@OEEmployerPlanInfoID)+'  Order By  oes.OESchedulesID,el.Name,c.ClassName,p.ProductName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

**/