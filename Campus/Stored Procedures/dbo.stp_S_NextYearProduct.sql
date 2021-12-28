/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearProduct
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearProduct
	@ProductsID int

AS

SELECT	*
FROM	NextYearProducts
WHERE	ProductsID = @ProductsID
