SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployerCostFieldsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployerCostFieldsList]
GO
Create Procedure stp_S_EmployerCostFieldsList
	@EmployersID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/19/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of available eeCostFields and the ones that are configured for the specific employer

	Modification Date	: 3/3/2003
	Modified By		: yogesh
	Description		: The procedure has an additional parameter to handle the CY or NY configuration
**/

/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@CNFServerInfoID int

Set @EmployersID = 1
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @WhereClause varchar(500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	/** 3/3/2003 START **/
	If @NYFlag = 0
		Set @WhereClause = ' Where eec.eeCostFieldID < = 17  '
	Else If @NYFlag  = 1
		Set @WhereClause = ' Where eec.eeCostFieldID > 17 and eec.eeCostFieldID <= 25 '
	
	Set @cmd = ' Select Distinct eec.eeCostFieldID,
	Case (Select CNFeeDynamicColumnsID from CNF_CostFieldColumnsMap_SYS Where CNFeeCostFieldID = eec.eeCostFieldID) When 0 Then
	eec.eeCostFieldName Else
	(Select Distinct Caption from '+ltrim(@CampDBName)+'.dbo.DynamicColumns dc INNER JOIN CNF_CostFieldColumnsMap_SYS cfcm
	ON dc.eeDynamicColumnsID = cfcm.CNFeeDynamicColumnsID
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeCostField eecf ON cfcm.CNFeeCostFieldID = eecf.eeCostFieldID
	Where dc.EmployersID = '+ltrim(@EmployersID)+' and eecf.eeCostFieldID = eec.eeCostFieldID) End as eeCostFieldName,
	ecfc.CalculateCostFlag,ecfc.CalculateVolumeFlag,Case isnull(ecfc.EmployersID,0) When 0 then 0 Else 1 End as IsConfigured,
	ecfc.DataChangeDate,	
	Case (Select Distinct  max(DataChangeDate) from V50_Campus.dbo.EmployersCostFieldConfig Where EmployersID = 1) 
	When ecfc.DataChangeDate then 1 Else 0 End as IsLastDataChangeDate,(Select  CNFFirstName+'' ''+CNFLastName from CNF_UserInfo u 
	INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = ecfc.AuditLogonID) as LastLogonName
	from '+ltrim(@CampDBName)+'.dbo.eeCostField eec LEFT OUTER JOIN  '+ltrim(@CampDBName)+'.dbo.EmployersCostFieldConfig ecfc ON eec.eeCostFieldID = ecfc.eeCostFieldID and ecfc.EmployersID = '+ltrim(@EmployersID)+'
	 '+ltrim(@WhereClause)+' and ((Select CNFeeDynamicColumnsID from CNF_CostFieldColumnsMap_SYS Where CNFeeCostFieldID = eec.eeCostFieldID) = 0 or 
	(Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns dc INNER JOIN CNF_CostFieldColumnsMap_SYS cfcm
	ON dc.eeDynamicColumnsID = cfcm.CNFeeDynamicColumnsID
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeCostField eecf ON cfcm.CNFeeCostFieldID = eecf.eeCostFieldID
	Where dc.EmployersID = '+ltrim(@EmployersID)+' and eecf.eeCostFieldID = eec.eeCostFieldID) > 0) Order By eeCostFieldName '
	
	/** 3/3/2003 END**/
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmployerCostFieldsList to configuser
GO
