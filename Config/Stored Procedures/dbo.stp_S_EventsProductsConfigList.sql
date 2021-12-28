SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EventsProductsConfigList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EventsProductsConfigList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EventsProductsConfigList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EventsProductsConfigList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_EventsProductsConfigList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Events defined for the Products

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @NYFlag = 0
Set @CNFServerInfoID =  1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1600)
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
	Set @cmd = ' Select epc.ProductsID,p.ProductName,epc.eeEventsID, ee.EmployersEventName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@NYEPCTableName)+' Where ProductsID = epc.ProductsID and
						eeEventsID = epc.eeEventsID) as NYFlag,
			(Select UseClassFlag from '+ltrim(@CampDBName)+'.dbo.eeEvents Where eeEventsID = epc.eeEventsID) as UseClassFlag
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' epc INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p
			ON epc.EmployersID = p.EmployersID and epc.ProductsID = p.ProductsID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON epc.eeEventsID = ee.eeEventsID and 
				epc.EmployersID = ee.EmployersID
		   	Where epc.EmployersID = '+ltrim(@EmployersID)+' Order by p.ProductName,ee.EmployersEventName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
