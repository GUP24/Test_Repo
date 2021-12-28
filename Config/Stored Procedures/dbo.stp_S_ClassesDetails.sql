SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ClassesDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ClassesDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesDetails    Script Date: 05/01/2002 3:08:17 PM ******/
Create Procedure stp_S_ClassesDetails
	@EmployersID int,
	@eeClassID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure gets the details of a specific class defined by an employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @eeClassID int
Declare @CNFServerInfoID int

Set @EmployersID = 2
Set @eeClassID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

/** On 01/28/2003 **/
/** Extra . **/
/** and l.CNFLogonID = cls..AuditLogonID) as LastLogonName **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 	'Select cls.eeClassID,cls.EmployersID,cls.ClassName,convert(varchar(50),cls.eeClassID)'+'+"-"+'+'eecl.Name as "SystemClassName",
			cls.AuditLogonID,cls.EmployerKey,cls.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID 
			and l.CNFLogonID = cls.AuditLogonID) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.Classes cls INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeClasses eecl
			ON cls.eeClassID  = eecl.eeClassID where cls.EmployersID = '+ltrim(@EmployersID)+' and cls.eeClassID = '+ltrim(@eeClassID)
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

