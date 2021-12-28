/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearEmployersQuestion
AUTHOR:		Carlis Knight
DATE CREATED:	12/4/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearEmployersQuestion
	@ProductsID int,
	@eeASPScreen int = null

AS

SELECT	e.*, ee.KnockoutQuestionFlag
FROM	NextYearEmployersQuestion e
		INNER JOIN eeQuestion ee ON e.eeQuestionID = ee.eeQuestionID
WHERE	ProductsID = @ProductsID
		AND eeASPScreen = CASE WHEN @eeASPScreen IS NULL THEN eeASPScreen ELSE @eeASPScreen END
ORDER BY QuestionOrder
