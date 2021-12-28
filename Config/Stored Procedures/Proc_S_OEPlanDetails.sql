SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEPlanDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEPlanDetails]
GO

Create Procedure stp_S_OEPlanDetails
	@OEPlanInfoID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/9/2002
	Created By			: Yogesh P
	Description				:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select oep.OEEmployerPlanInfoID,oep.EmployersID,oep.PlanLogicalName,oep.PlanStartDate,oep.PlanEndDate,oep.EnrollmentStartDate,oep.EnrollmentEndDate,oep.OEFlag,oep.AuditLogonID,
		oep.EmployerKey,(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
		INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oep.AuditLogonID) as LastLogonName
		from '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo oep WHere oep.OEEmployerPlanInfoID = '+ltrim(@OEPlanInfoID)
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

