SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_DynamicColumnsList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DynamicColumnsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DynamicColumnsList]
GO


/****** Object:  Stored Procedure dbo.stp_S_DynamicColumnsList    Script Date: 05/01/2002 3:08:17 PM ******/

CREATE Procedure stp_S_DynamicColumnsList
	@EmployersID int,
	@FunctionalityID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of DynamicColumns for an Employer.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @FunctionalityID int
Declare @CNFServerInfoID int

Set @EmployersID = 2
Set @FunctionalityID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @FunctionalityID  = 1
		set @cmd = ' Select eed.eeDynamicColumnsID,eed.Name,eed.RequiredFlag,eed.eeDynamicTablesID,
				d.Caption,d.ColumnOrder,d.ForPersonViewable,d.ForPersonHidden,d.ForPersonUpdateable,d.ForManagerViewable,
				d.ForManagerHidden,d.ForManagerUpdateable,d.ForManagerInsertable,eeft.FieldType,d.ValidatedByASP,d.EmployerKey,d.AuditLogonID,
				d.DataChangeDate,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
					where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 	where CNFLogonID = d.AuditLogonID)) as LastLogonName
				from ('+ltrim(@CampDBName)+'.dbo.eeDynamicColumns  eed 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFieldType eeft ON eed.eeFieldTypeID = eeft.eeFieldTypeID) 
				LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns d  
					ON  eed.eeDynamicColumnsID = d.eeDynamicColumnsID and d.EmployersID = '+ltrim(@EmployersID)+'
				 Where eed.eeDynamicColumnsID NOT IN (7,60) Order by eed.eeDynamicTablesID,eed.eeDynamicColumnsID,d.ColumnOrder'
	Else if @FunctionalityID = 2
		set @cmd = 'Select eed.eeDynamicColumnsID,eed.Name,eed.RequiredFlag,eed.eeDynamicTablesID,
				d.Caption,d.ColumnOrder,d.ForPersonViewable,d.ForPersonHidden,d.ForPersonUpdateable,d.ForManagerViewable,
				d.ForManagerHidden,d.ForManagerUpdateable,d.ForManagerInsertable,eeft.FieldType,d.ValidatedByASP,d.EmployerKey,d.AuditLogonID,
				d.DataChangeDate,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
					where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 	where CNFLogonID = d.AuditLogonID)) as LastLogonName
				from ('+ltrim(@CampDBName)+'.dbo.eeDynamicColumns  eed 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFieldType eeft ON eed.eeFieldTypeID = eeft.eeFieldTypeID) 
				LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.DynamicColumns d  
					ON  eed.eeDynamicColumnsID = d.eeDynamicColumnsID and d.EmployersID = '+ltrim(@EmployersID)+'
				Where eed.eeDynamicTablesID = 2  and eed.eeDynamicColumnsID NOT IN (7,60) Order by eed.eeDynamicColumnsID,d.ColumnOrder'

	Exec (@cmd)

END






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

