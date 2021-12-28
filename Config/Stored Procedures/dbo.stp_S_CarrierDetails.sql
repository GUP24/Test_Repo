SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CarrierDetails    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CarrierDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CarrierDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_CarrierDetails    Script Date: 05/01/2002 3:08:16 PM ******/

Create Procedure stp_S_CarrierDetails
	@CarriersID int,
	@CNFServerInfoID int
as

/** Test Variable Definition

Declare @CarriersID int
Declare @CNFServerInfoID int

Set @CarriersID = 1
Set @CNFServerInfoID =1 
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

Begin
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName Output

	Set @cmd = 'Select c.CarriersID,c.Name,c.Address,c.Address2,c.City,c.State,c.Zip,c.Country,c.Phone,c.Fax,c.Website,
				c.ContactFirstName,c.ContactMiddleName,c.ContactLastName,c.ContactPhone,
				c.ContactEmail,c.EmployerKey,c.AuditLogonID,c.DataChangeDate,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = c.AuditlogonID)) as LastLogonName
				from '+ltrim(@CampDBName)+'.dbo.Carriers c Where CarriersID = '+ltrim(@CarriersID)
	Exec (@cmd)

End



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_CarrierDetails to configuser
GO
 

