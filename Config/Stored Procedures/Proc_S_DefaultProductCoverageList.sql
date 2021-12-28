SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DefaultProductCoverageList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DefaultProductCoverageList]
GO

/** On 02/11/2003 **/
/**
	missing "," after @EmployersID int
	@EmployersID int
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
**/
Create Procedure stp_S_DefaultProductCoverageList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/22/2003
	Created By		: Yogesh 
	Description		: This Procedure returns a list of Products that are configured for the Default Coverage

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @TableName varchar(50)
Declare @ProductTableName varchar(50)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @TableName = 'DefaultProductCoverage'
			Set @ProductTableName = 'Products'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearDefaultProductCoverage'
			Set @ProductTableName  = ' NextYearProducts'
		END
	
	/** On 02/13/2003 **/
	/** Add eeProductTypeID in the select list **/
	/**Set @cmd =  ' Select Distinct dc.ProductsID,p.ProductName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc INNER JOIN   **/
	/** Add where p.EmployersID = '+ltrim(@EmployersID)+'  in the select list**/
	Set @cmd =  ' Select Distinct dc.ProductsID,p.ProductName, p.eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc INNER JOIN 
	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p ON dc.ProductsID = p.ProductsID and dc.EmployersID = p.EmployersID
	where p.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName '

	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_DefaultProductCoverageList to configuser
GO
