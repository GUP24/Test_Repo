/******************************************************************************************
PROCEDURE NAME:	stp_S_OptionsCoverageLevels
AUTHOR:		Carlis Knight
DATE CREATED:	12/4/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_OptionsCoverageLevels
	@OptionsID int,
	@eeCoverageLevelsID int

AS

SELECT	*
FROM	OptionsCoverageLevels
WHERE	OptionsID = @OptionsID
		AND eeCoverageLevelsID = @eeCoverageLevelsID
