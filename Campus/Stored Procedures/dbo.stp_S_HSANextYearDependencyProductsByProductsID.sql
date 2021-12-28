/******************************************************************************************
PROCEDURE NAME:	stp_S_HSANextYearDependencyProductsByProductsID
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_HSANextYearDependencyProductsByProductsID
	@ProductsID int

AS

DECLARE @PrimaryProductID int

SELECT	@PrimaryProductID = PrimaryProductID
FROM	NextYearDependencyProducts dp
		INNER JOIN NextYearProducts p on dp.PrimaryProductID = p.ProductsID
WHERE	DependencyProductID = @ProductsID
		AND eeProductTypeID = 14

if (@PrimaryProductID IS NULL)
	SELECT 0
else
	SELECT @PrimaryProductID
