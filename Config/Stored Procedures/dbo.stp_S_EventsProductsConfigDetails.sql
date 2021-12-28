SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EventsProductsConfigDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EventsProductsConfigDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EventsProductsConfigDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_EventsProductsConfigDetails    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_EventsProductsConfigDetails
	@ProductsID int,
	@EmployersID int,
	@NYFlag tinyint,
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Definitions done for a Product.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)
Declare @NYEPCTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		BEGIN
			Set @TableName = 'EventsProductsConfig'
			Set @ProductsTableName = 'Products'
			Set @NYEPCTableName = 'NextYearEventsProductsConfig'
		END
	Else if @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearEventsProductsConfig'
			Set @ProductsTableName = 'NextYearProducts'
			Set @NYEPCTableName = 'NextYearEventsProductsConfig'
		END
	Else
		BEGIN
			Set @TableName = 'EventsProductsConfig'
			Set @ProductsTableName = 'Products'
			Set @NYEPCTableName = 'NextYearEventsProductsConfig'
		END

	Set @cmd = ' Select epc.EmployersID,epc.ProductsID,p.ProductName,p.eeProductTypeID,epc.eeEventsID, ee.EmployersEventName,eee.EventName,
			epc.ChangeAll,epc.ToOptOut,epc.FromOptOut,epc.IncreaseOption,epc.DecreaseOption,epc.IncreaseCoverage,
			epc.DecreaseCoverage,epc.EmployerKey,epc.DataChangeDate,epc.AuditLogonID,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@NYEPCTableName)+' Where ProductsID = epc.ProductsID and
						eeEventsID = epc.eeEventsID and EmployersID = epc.EmployersID) as NYFlag,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = epc.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' epc INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p
			ON epc.EmployersID = p.EmployersID and epc.ProductsID = p.ProductsID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEvents eee ON epc.eeEventsID = eee.eeEventsID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON epc.EmployersID = ee.EmployersID and epc.eeEventsID = ee.eeEventsID
		   	Where epc.EmployersID = '+ltrim(@EmployersID)+' and epc.ProductsID = '+ltrim(@ProductsID)+' Order by epc.productsid,epc.eeeventsid'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
