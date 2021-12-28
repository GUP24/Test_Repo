SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_StartHereCustomizeMessageList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_StartHereCustomizeMessageList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_StartHereCustomizeMessageList]
GO
/****** Object:  Stored Procedure dbo.stp_S_StartHereCustomizeMessageList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_StartHereCustomizeMessageList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/30/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a List of Custom Messages defined for the Employer

	Modification Date	:
	Modified By			:
	Description			:
**/
/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int

Set @EmployersID  = 1
SET @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select shcm.EmployersID,shcm.CustomizeMessageID,shcm.EmployersID,shcm.eeStartHereMessageID,
			eeshm.StartHereMessageDescription,eeshm.DefaultMessage,shcm.CustomizeMessage,
			shcm.EmployerKey,shcm.DataChangeDate,shcm.AuditLogonID,
			Case (Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.StartHereCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+')
			When shcm.DataChangeDate then 1 Else 0 End as IsLastUpdated,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
			INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = shcm.AuditLogonID) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.StartHereCustomizeMessage shcm INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeStartHereMessage eeshm 
			ON shcm.eeStartHereMessageID = eeshm.eeStartHereMessageID Where shcm.EmployersID = '+ltrim(@EmployersID)+' Order By shcm.eeStartHereMessageID'
		--print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

