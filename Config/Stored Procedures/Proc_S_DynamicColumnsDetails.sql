SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DynamicColumnsDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DynamicColumnsDetails]
GO

Create Procedure stp_S_DynamicColumnsDetails
	@EmployersID int,
	@FunctionID int,
--	@UserTypeFlag tinyint,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/23/2002
	Created By			: Yogesh P
	Description			: This procedure returns the dynamic configuration for a specific role

	Modification Date	: 1/9/2003
	Modified By			: Yogesh
	Description			: Ordered the data by ColumnOrder

	Modification Date	: 1/13/2003
	Modified By			: Yogesh P
	Description			:  The resultset also includes information whether the flags are required or not
	
	Modification Date	: 3/11/2003
	Modified By			: Yogesh P
	Description			:  returns the DataChangeDate,LastLogonName in the recordset
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(5500)
Declare @WhereClause varchar(100)
Declare @ConfigDBName varchar(50)
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID,@ConfigDBName Output
	
	If @FunctionID = 1
		Set @WhereClause = ' and d.CNFeeTableID = 1'
	Else If @FunctionID = 2
		Set @WhereClause = ' and d.CNFeeTableID = 2'
	Else If @FunctionID = 3
		Set @WhereClause = ' and d.CNFeeTableID = 3'
	/** 3/11/2003  START**/
	Set @cmd =  'Select  Distinct d.CNFeeDynamicColumnsID,d.CNFEmployersID,d.CNFCaption,d.CNFColumnOrder,d.CNFeeTableID,
	eed.RequiredFlag,eeft.FieldType,d.CNFValidatedByASP,d.CNFEmployerKey,
	l4.ForViewableFlag as ForViewable0Flag,l4.ForInsertableFlag as ForInsertable0Flag,l4.ForUpdateableFlag as ForUpdateable0Flag,l4.UserTypeFlag as UserType0Flag,							
	l.ForViewableFlag as ForViewable1Flag,l.ForInsertableFlag as ForInsertable1Flag,l.ForUpdateableFlag as ForUpdateable1Flag,l.UserTypeFlag as UserType1Flag,
	l1.ForViewableFlag as ForViewable2Flag,l1.ForInsertableFlag as ForInsertable2Flag,l1.ForUpdateableFlag as ForUpdateable2Flag,l1.UserTypeFlag as UserType2Flag,
	l2.ForViewableFlag as ForViewable3Flag,l2.ForInsertableFlag as ForInsertable3Flag,l2.ForUpdateableFlag as ForUpdateable3Flag,l2.UserTypeFlag as UserType3Flag,
	l3.ForViewableFlag as ForViewable4Flag,l3.ForInsertableFlag as ForInsertable4Flag,l3.ForUpdateableFlag as ForUpdateable4Flag,l3.UserTypeFlag as UserType4Flag,
	isnull(csc.CNFInsertFlag,0) as InsertRequiredFlag,isnull(csc.CNFUpdateFlag,0) as UpdateRequiredFlag,isnull(csc.CNFViewFlag,0) as ViewRequiredFlag,
	(Select Distinct top 1 max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where EmployersID = '+ltrim(@EmployersID)+') as DataChangeDate,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = 
	(Select top 1 AuditLogonID from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where DataChangeDate = 
	(Select Distinct top 1 max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where EmployersID = '+ltrim(@EmployersID)+'))) as LastLogonName
	From ('+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns d INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eed ON eed.eeDynamicColumnsID = d.CNFeeDynamicColumnsID
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFieldType eeft ON eed.eeFieldTypeID = eeft.eeFieldTypeID) 
	LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns dc ON dc.eeDynamicColumnsID = d.CNFeeDynamicColumnsID  and dc.EmployersID = d.CNFEmployersID 
	LEFT  JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns l ON dc.eeDynamicColumnsID = l.eeDynamicColumnsID and dc.EmployersID = l.EmployersID  and l.UserTypeFlag = 1
	LEFT JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns l1 ON dc.eeDynamicColumnsID = l1.eeDynamicColumnsID and dc.EmployersID = l1.EmployersID  and l1.UserTypeFlag = 2
	LEFT JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns l2 ON dc.eeDynamicColumnsID = l2.eeDynamicColumnsID and dc.EmployersID = l2.EmployersID  and  l2.UserTypeFlag = 3
	LEFT JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns l3 ON dc.eeDynamicColumnsID = l3.eeDynamicColumnsID and dc.EmployersID = l3.EmployersID  and  l3.UserTypeFlag = 4
	LEFT JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns l4 ON dc.eeDynamicColumnsID = l4.eeDynamicColumnsID and dc.EmployersID = l4.EmployersID  and  l4.UserTypeFlag = 0
	LEFT OUTER JOIN (CNF_StatusColumns csc INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus eps ON csc.CNFeePersonStatusID = eps.eePersonStatusID and 
	eps.EmployersID = '+ltrim(@EmployersID)+') ON csc.CNFeeDynamicColumnsID = d.CNFeeDynamicColumnsID
	Where d.CNFEmployersID =  '+ltrim(@EmployersID)+' '+ltrim(@WhereClause)+' Order By d.CNFColumnOrder '
/** 3/11/2003 END**/
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_DynamicColumnsDetails  to  configuser
GO
 

