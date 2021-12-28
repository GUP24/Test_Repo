/******************************************************************************************
PROCEDURE NAME:	stp_S_Employer
AUTHOR:		Carlis Knight
DATE CREATED:	10/24/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_Employer
	@EmployersID int

AS

SELECT	*
FROM	Employers
WHERE	EmployersID = @EmployersID