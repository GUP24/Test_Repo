/******************************************************************************************
PROCEDURE NAME:	stp_S_HSADependencyProductsByProductsID
AUTHOR:		Carlis Knight
DATE CREATED:	2/27/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_HSADependencyProductsByProductsID
	@ProductsID int

AS

DECLARE @PrimaryProductID int

SELECT	@PrimaryProductID = PrimaryProductID
FROM	DependencyProducts dp
		INNER JOIN Products p on dp.PrimaryProductID = p.ProductsID
WHERE	DependencyProductID = @ProductsID
		AND eeProductTypeID = 14

if (@PrimaryProductID IS NULL)
	SELECT 0
else
	SELECT @PrimaryProductID
