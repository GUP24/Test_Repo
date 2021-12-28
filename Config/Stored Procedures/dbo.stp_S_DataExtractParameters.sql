SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractParameters]
GO

Create Procedure dbo.stp_S_DataExtractParameters
	@DataExtractsID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/4/2004
	Created By		: Carlis Knight
	Description		: This Procedure returns the List of Data Extract Parameters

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
	Select dataExtractParameterID,eeParametersID,parameterName,parameterDisplayName,
		parameterHiddenFlag,parameterDisplayOrder,p.dataChangeDate,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 	
		where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
		where CNFLogonID = p.AuditlogonID)) as LastLogonName
	From '+ltrim(@CampDBName)+'.dbo.dataExtractParameters p
	Where dataExtractsID = '+ltrim(@DataExtractsID)+ '
	Order By parameterDisplayOrder'
Exec (@cmd)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_DataExtractParameters to ConfigUser
GO
 

