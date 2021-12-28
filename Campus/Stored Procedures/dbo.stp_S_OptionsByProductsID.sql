/******************************************************************************************
PROCEDURE NAME:	stp_S_OptionsByProductsID
AUTHOR:		Carlis Knight
DATE CREATED:	12/4/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_OptionsByProductsID
	@ProductsID int

AS

SELECT	*
FROM	Options
WHERE	ProductsID = @ProductsID
ORDER BY OptionProcessOrder