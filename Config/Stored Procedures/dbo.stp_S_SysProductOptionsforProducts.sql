SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_SysProductOptionsforProducts    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_SysProductOptionsforProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_SysProductOptionsforProducts]
GO


/****** Object:  Stored Procedure dbo.stp_S_SysProductOptionsforProducts    Script Date: 05/01/2002 3:08:19 PM ******/

Create Procedure stp_S_SysProductOptionsforProducts
	@ProductsID int,
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of SysProductsOptions

	Modification Date	:
	Modified By		:
	Description		:
**/
/** NOT IN USE***/
/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int
Declare @NYFlag int
Declare @ProductsID int

Set @ProductsID = 7
Set @NYFlag = 0
Set @EmployersID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @TableName varchar(50)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		Set @TableName = 'Products'
	Else If @NYFlag = 1
		Set @TableName = 'NextYearProducts'
	Else
		Set  @TableName = 'Products'

	Set @cmd = 'Select p.ProductsID,eep.CarriersProductsID,eep.CarriersProductsName as CarrierProductName,
					eepo.CarriersOptionsID,eeo.CarriersOptionsName as CarrierOptionName,eeo.CarriersID,c.Name as CarrierName
			from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' p 
				INNER JOIN  '+ltrim(@CampDBName)+'.dbo.CarriersProducts eep ON p.eeProductTypeID = eep.eeProductTypeID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.CarriersProductsOptions eepo ON eepo.CarriersProductsID = eep.CarriersProductsID 
				INNER JOIN ('+ltrim(@CampDBName)+'.dbo.CarriersOptions  eeo INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersCarriersOptions eco
								ON eeo.CarriersOptionsID = eco.CarriersOptionsID and eco.EmployersID = '+ltrim(@EmployersID)+'
							INNER JOIN '+ltrim(@CampDBName)+'.dbo.Carriers c ON eeo.CarriersID = c.CarriersID)  
			ON eeo.CarriersOptionsID = eepo.CarriersOptionsID
			Where p.EmployersID = '+ltrim(@EmployersID)+' and p.ProductsID = '+ltrim(@ProductsID)+' Order By p.ProductsID'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

