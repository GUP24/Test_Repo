/******************************************************************************************
PROCEDURE NAME:	stp_S_EmployersEvents
AUTHOR:		Carlis Knight
DATE CREATED:	10/26/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_EmployersEvents
	@EmployersID int,
	@eeEventsID int

AS

SELECT	*
FROM	EmployersEvents
WHERE	EmployersID = @EmployersID
		AND eeEventsID = @eeEventsID