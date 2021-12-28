/******************************************************************************************
PROCEDURE NAME:	stp_S_Product
AUTHOR:		Carlis Knight
DATE CREATED:	11/26/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_Product
	@ProductsID int

AS

SELECT	*
FROM	Products
WHERE	ProductsID = @ProductsID
