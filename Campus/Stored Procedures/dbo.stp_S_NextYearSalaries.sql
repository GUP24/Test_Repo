/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearSalaries
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearSalaries
	@PersonsID int

AS

SET NOCOUNT ON

SELECT	*
FROM	NextYearSalaries
WHERE	PersonsID = @PersonsID
