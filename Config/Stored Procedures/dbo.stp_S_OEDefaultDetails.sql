SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OEDefaultDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_OEDefaultDetails    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_OEDefaultDetails
	@ProductsID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/29/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of the oedefaults 

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @CNFServerInfoID int

Set @ProductsID = 16
Set @CNFServerInfoID = 4
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select oe.ProductsID,p.ProductName,oe.OEDefaultOptionID,o.OptionName,oe.EmployersID,
				oe.OEDefaultCoverageID,ocl.CoverageName,oe.OEDefaultCoverageAmount,
				oe.OEDefaultLastYearOptionFlag,oe.CYtoNYEOIRuleFlag,oe.EmployerKey,
				oe.DataChangeDate,oe.AuditLogonID,IsConfigured = 1,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = oe.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.OEDefaults oe
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON oe.ProductsID = p.ProductsID
				LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON oe.OEDefaultOptionID = o.OptionsID
				LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels ocl ON oe.OEDefaultCoverageID = ocl.eeCoverageLevelsID and oe.OEDefaultOptionID = ocl.OptionsID
			Where oe.ProductsID = '+ltrim(@ProductsID)
	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

