SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractDescriptionDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractDescriptionDetails]
GO

CREATE Procedure stp_S_DataExtractDescriptionDetails
	@DataExtractsID int,
	@CNFServerInfoID int,
	@EmployersID int = 0

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/20/2004
	Created By		: Carlis Knight
	Description		: This Procedure returns a List of DataExtracts Details

	Modification Date	: 3/14/2005
	Modified By		: yogesh
	Description		: changed the field length of @cmd as it was failing when trying to access the remote server. TD 3483

	Modification Date	: 
	Modified By		: 
	Description		: 
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3500)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	If (@EmployersID is NOT NULL and @EmployersID > 0)
		Set @cmd = 
		   'Select ded.DataExtractsID,ded.EmployersID,ded.DataExtractName,de.defaultDataExtractName,
			de.storedProcedure,de.DefaultDescription,ded.Description,ded.AuditLogonID,ded.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 	
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = ded.AuditlogonID)) as LastLogonName
		    From '+ltrim(@CampDBName)+'.dbo.DataExtractDescription ded
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.DataExtracts de ON de.DataExtractsID = ded.DataExtractsID
		    Where ded.DataExtractsID = '+ltrim(@DataExtractsID)+'
			and ded.EmployersID = '+ltrim(@EmployersID)
	Else
		Set @cmd = 
		   'Select de.DataExtractsID,EmployersID = NULL,DataExtractName = NULL,de.defaultDataExtractName,
			de.storedProcedure,de.DefaultDescription,Description = NULL,de.AuditLogonID,de.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo Where CNFUserInfoID  = 
			(Select CNFUserInfoID from CNF_Logon Where CNFLogonID = de.AuditlogonID)) as LastLogonName
		    From '+ltrim(@CampDBName)+'.dbo.DataExtracts de 
		    Where DataExtractsID = '+ltrim(@DataExtractsID)

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
