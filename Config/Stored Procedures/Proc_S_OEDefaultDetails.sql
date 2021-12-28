SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultDetails]
GO

Create Procedure stp_S_OEDefaultDetails
	@ProductsID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/14/2002
	Created By			: Yogesh P
	Description			: This Procedure returns the OEDefault details of a specific Product

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

/** On 02/02/2003 **/
/** INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oe..AuditLogonID) as LastLogonName **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

/** On 02/12/2003 **/
/** 
Set @cmd = 'Select oe.ProductsID,p.ProductName,oe.OEDefaultOptionID,o.OptionName,oe.OEDefaultCoverageID,ocl.CoverageName,oe.OEDefaultCoverageAmount,
		oe.OEDefaultLastYearOptionFlag,oe.CYtoNYEOIRuleFlag,oe.EmployerKey,oe.DataChangeDate,oe.AuditLogonID,
		IsConfigured = 1,oe.EmployersID,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
		INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oe.AuditLogonID) as LastLogonName
		from '+ltrim(@CampDBName)+'.dbo.OEDefaults oe INNER  JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON oe.ProductsID = p.ProductsID and oe.ProductsID = '+ltrim(@ProductsID)+'
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON oe.OEDefaultOptionID = o.OptionsID 
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels ocl ON oe.OEDefaultOptionID = ocl.OptionsID and oe.OEDefaultCoverageID = ocl.eeCoverageLevelsID '
		
**/

	Set @cmd = 'Select oe.ProductsID,p.ProductName,oe.OEDefaultCoverageFlag,oe.CYtoNYEOIRuleFlag,oe.EmployerKey,oe.DataChangeDate,oe.AuditLogonID,
		IsConfigured = 1,oe.EmployersID,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
		INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = oe.AuditLogonID) as LastLogonName
		from '+ltrim(@CampDBName)+'.dbo.OEDefaults oe INNER  JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON oe.ProductsID = p.ProductsID and oe.ProductsID = '+ltrim(@ProductsID)
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

