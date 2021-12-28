/******************************************************************************************
PROCEDURE NAME:	stp_S_PersonSalaryValue
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_PersonSalaryValue
	@PersonsID int

AS

SET NOCOUNT ON


SELECT	psv.*, p.PayCycleID
FROM	PersonSalaryValue psv INNER JOIN Persons p on psv.PersonsID = p.PersonsID
WHERE	psv.PersonsID = @PersonsID
