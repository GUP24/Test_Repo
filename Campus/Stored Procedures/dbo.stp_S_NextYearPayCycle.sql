/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearPayCycle
AUTHOR:		Carlis Knight
DATE CREATED:	3/5/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearPayCycle
	@PayCycleID int

AS

SET NOCOUNT ON

SELECT	*
FROM	NextYearPayCycle
WHERE	PayCycleID = @PayCycleID