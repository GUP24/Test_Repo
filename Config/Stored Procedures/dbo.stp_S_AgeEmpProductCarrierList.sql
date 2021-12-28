SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierList    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeEmpProductCarrierList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeEmpProductCarrierList]
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierList    Script Date: 05/01/2002 3:08:16 PM ******/
CREATE Procedure dbo.stp_S_AgeEmpProductCarrierList
		@EmployersID int,
		@NYFlag tinyint = 0,
		@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/24/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List  of AgeProductCarriers defined

	Modification Date	: 3/1/2004
	Modified By		: Yogesh
	Description		: added 5.5 related changes
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)

BEGIN
	
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @TableName = 'AgeEmpProductCarrier'
			Set @ProductsTableName = 'Products'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearAgeEmpProductCarrier'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set @TableName = 'AgeProductCarrier'
			Set @ProductsTableName = 'Products'
		END

	Set @cmd = ' Select Distinct aepc.ProductsID, p.ProductName,aepc.CarriersID,c.Name as CarrierName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier Where
				ProductsID =aepc.ProductsID and CarriersID = aepc.CarriersID) as NYFlag,
				AgeCalculationFlag
			 from 	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  aepc 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON aepc.ProductsID = p.ProductsID and aepc.EmployersID = p.EmployersID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Carriers c  ON c.CarriersID = aepc.CarriersID
				Where aepc.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

