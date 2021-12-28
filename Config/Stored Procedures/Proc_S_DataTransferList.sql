SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataTransferList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataTransferList]
GO

Create Procedure stp_S_DataTransferList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare 	@EmployersID int
Declare 	@CNFServerInfoID int

Set @EmployersID = 6
Set @CNFServerInfoID = 1
End Test Variable Definition **/

/** On 02/02/2003 **/
/** INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = d..AuditLogonID) as LogonName  **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	Set @cmd = ' Select d.DataTransferJobID as JobID,d.ProductsID,p.ProductName,d.OptionsID,(Select OptionName from '+ltrim(@CampDBName)+'.dbo.Options Where OptionsID = d.OptionsID) as OptionName,
		Case d.TransferStatus When 0 then "In Progress" When 1 then " Transfer Failed"
		When 2 then "Transfer Successful" End as TransferStatusMessage ,d.AuditLogonID,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
		INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = d.AuditLogonID) as LogonName 
		from CNF_DataTransfer d INNER JOIN '+ltrim(@CampDBName)+'.dbo.Products p ON d.ProductsID = p.ProductsID 
		Where d.EmployersID = '+ltrim(@EmployersID)+'
		Order By p.ProductName,OptionName '
	Exec (@cmd)
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

