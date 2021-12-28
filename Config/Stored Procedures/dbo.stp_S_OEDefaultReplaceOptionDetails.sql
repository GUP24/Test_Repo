SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OEDefaultReplaceOptionDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultReplaceOptionDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultReplaceOptionDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_OEDefaultReplaceOptionDetails    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_OEDefaultReplaceOptionDetails
	@ProductsID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/29/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the ReplaceOptions Details

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @CNFServerInfoID int

Set @ProductsID = 16
Set @CNFServerInfoID  = 4
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select oro.ProductsID,p.ProductName,oro.OptionsID,
					Case isnull(o.OptionName,"") When "" Then (Select OptionName from '+ltrim(@CampDBName)+'.dbo.NextYearOptions Where OptionsID = oro.OptionsID)
						Else o.OptionName End as OptionName,oro.ReplaceOptionsID,nyo.OptionName as ReplaceOptionName,
					oro.EmployersID,oro.EmployerKey,oro.DataChangeDate,oro.AuditLogonID,IsConfigured = 1,
					Case (Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions Where ProductsID = '+ltrim(@ProductsID)+') When oro.DataChangeDate then 1 Else 0 End as IsLastUpdated,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = oro.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions oro 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON oro.ProductsID = p.ProductsID
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo ON oro.ReplaceOptionsID = nyo.OptionsID
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON oro.OptionsID = o.OptionsID
			Where oro.ProductsID = '+ltrim(@ProductsID)
--	print @cmd
	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_S_OEDefaultReplaceOptionDetails to configuser
GO
 
