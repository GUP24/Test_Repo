/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearOptionsCvgLevels
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearOptionsCvgLevels
	@OptionsID int,
	@eeCoverageLevelsID int

AS

SELECT	*
FROM	NextYearOptionsCvgLevels
WHERE	OptionsID = @OptionsID
		AND eeCoverageLevelsID = @eeCoverageLevelsID
