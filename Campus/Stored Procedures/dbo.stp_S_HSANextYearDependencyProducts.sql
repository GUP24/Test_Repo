/******************************************************************************************
PROCEDURE NAME:	stp_S_HSANextYearDependencyProducts
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_HSANextYearDependencyProducts
	@OptionsID int

AS

SELECT	PrimaryProductID
FROM	NextYearDependencyProducts dp
		INNER JOIN NextYearProducts p on dp.PrimaryProductID = p.ProductsID
WHERE	DependencyOptionsID = @OptionsID
		AND eeProductTypeID = 14
