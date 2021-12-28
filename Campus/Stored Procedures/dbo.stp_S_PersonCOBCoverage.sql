/******************************************************************************************
PROCEDURE NAME:	stp_S_PersonCOBCoverage
AUTHOR:		Carlis Knight
DATE CREATED:	10/29/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_PersonCOBCoverage
	@PersonsID int

AS

SELECT	*
FROM	PersonCOBCoverage
WHERE	PersonsID = @PersonsID
