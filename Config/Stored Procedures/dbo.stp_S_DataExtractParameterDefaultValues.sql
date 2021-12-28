SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractParameterDefaultValues]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractParameterDefaultValues]
GO

Create Procedure stp_S_DataExtractParameterDefaultValues
	@DataExtractsID int,
	@EmployersID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/9/2004
	Created By		: Carlis Knight
	Description		: This Procedure returns the List of Data Extract Parameter Default Values

	Modification Date	: 3/14/2005
	Modified By		: yogesh
	Description		: changed the field length of @cmd as it was failing when trying to access the remote server. TD 3483
	
	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

SET NOCOUNT ON
Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

Set @cmd = '
	Select dv.dataExtractParameterID,defaultValue,
		parameterDisplayName,dv.dataChangeDate,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 	
		where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
		where CNFLogonID = dv.AuditlogonID)) as LastLogonName
	From '+ltrim(@CampDBName)+'.dbo.dataExtractParameterDefaultValue dv
		JOIN '+ltrim(@CampDBName)+'.dbo.dataExtractParameters p
		ON dv.dataExtractParameterID=p.dataExtractParameterID
	Where dataExtractsID = '+ltrim(@DataExtractsID)+ ' and
		employersID = '+ltrim(@employersID)+ '
	Order By parameterDisplayOrder'
exec (@cmd)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

