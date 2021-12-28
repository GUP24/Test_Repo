/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearOptionsByProductsID
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearOptionsByProductsID
	@ProductsID int

AS

SELECT	*
FROM	NextYearOptions
WHERE	ProductsID = @ProductsID
ORDER BY OptionProcessOrder