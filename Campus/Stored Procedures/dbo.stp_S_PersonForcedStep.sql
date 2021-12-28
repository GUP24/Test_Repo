/******************************************************************************************
PROCEDURE NAME:	stp_S_PersonForcedStep
AUTHOR:		Carlis Knight
DATE CREATED:	10/24/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_PersonForcedStep
	@PersonsID 	int,
	@PlanYear int
AS

if (@PlanYear = 0)
	SELECT	*
	FROM	PersonForcedStep
	WHERE	PersonsID = @PersonsID
			AND eeEventsID IN (1,34)
else 
	SELECT	*
	FROM	PersonForcedStep
	WHERE	PersonsID = @PersonsID
			AND eeEventsID IN (2,31)
