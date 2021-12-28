SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFDynamicColumnsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFDynamicColumnsList]
GO

Create Procedure stp_S_CNFDynamicColumnsList
	@EmployersID int,
	@FunctionalityID int,
	@CNFServerInfoID int
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/23/2002
	Created By			: Yogesh P
	Description			: This procedure returns a list of configured dynamic information.

	Modification Date	: 1/9/2003
	Modified By			: Yogesh P
	Description			: Ordered the data by eeDynamicColumnsID

	Modification Date	: 1/13/2003
	Modified By			: Yogesh P
	Description			:  The resultset also includes information whether the flags are required or not

**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3500)
Declare @WhereClause varchar(100)
Declare @ConfigDBName varchar(50)
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID, @ConfigDBName Output
	If @FunctionalityID = 1
		Set @WhereClause = ' and eed.eeDynamicTablesID = 1 '
	Else If @FunctionalityID = 2
		Set @WhereClause = ' and eed.eeDynamicTablesID = 2 '
	Else If @FunctionalityID = 3
		Set @WhereClause = ' and eed.eeDynamicTablesID = 3 '
	
	/** Order by Required Flag **/
	
	Set @cmd = 'Select Distinct eed.eeDynamicColumnsID,eed.Name,eed.RequiredFlag,d.CNFEmployersID,
	d.CNFCaption,d.CNFColumnOrder,eeft.FieldType,d.CNFValidatedByASP,d.CNFEmployerKey,d.AuditLogonID,d.DataChangeDate,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
	where CNFLogonID = d.AuditlogonID)) as LastLogonName,Case ISNULL(d.CNFEmployersID,0) When 0 then 0 Else 1 End as IsConfigured,
	isnull(csc.CNFInsertFlag,0) as InsertRequiredFlag,isnull(csc.CNFUpdateFlag,0) as UpdateRequiredFlag,isnull(csc.CNFViewFlag,0) as ViewRequiredFlag				
	from ('+ltrim(@CampDBName)+'.dbo.eeDynamicColumns  eed INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFieldType eeft ON eed.eeFieldTypeID = eeft.eeFieldTypeID) 
	LEFT OUTER JOIN '+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns d  ON  eed.eeDynamicColumnsID = d.CNFeeDynamicColumnsID and d.CNFEmployersID = '+ltrim(@EmployersID)+'
	LEFT OUTER JOIN (CNF_StatusColumns csc INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus eps ON csc.CNFeePersonStatusID = eps.eePersonStatusID and 
	eps.EmployersID = '+ltrim(@EmployersID)+') ON csc.CNFeeDynamicColumnsID = eed.eeDynamicColumnsID
 	Where eed.eeDynamicColumnsID NOT IN (7,60) '+ltrim(@WhereClause)+'  Order by eed.eeDynamicColumnsID'
			 
			 --Order by eed.eeDynamicTablesID,eed.eeDynamicColumnsID,d.CNFColumnOrder'
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_CNFDynamicColumnsList to configuser
GO
 
