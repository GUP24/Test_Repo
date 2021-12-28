/******************************************************************************************
PROCEDURE NAME:	stp_S_HSADependencyProducts
AUTHOR:		Carlis Knight
DATE CREATED:	2/27/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_HSADependencyProducts
	@OptionsID int

AS

SELECT	PrimaryProductID
FROM	DependencyProducts dp
		INNER JOIN Products p on dp.PrimaryProductID = p.ProductsID
WHERE	DependencyOptionsID = @OptionsID
		AND eeProductTypeID = 14
