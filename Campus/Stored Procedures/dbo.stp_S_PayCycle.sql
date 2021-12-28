/******************************************************************************************
PROCEDURE NAME:	stp_S_PayCycle
AUTHOR:		Carlis Knight
DATE CREATED:	3/5/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_PayCycle
	@PayCycleID int

AS

SET NOCOUNT ON

SELECT	*
FROM	PayCycle
WHERE	PayCycleID = @PayCycleID