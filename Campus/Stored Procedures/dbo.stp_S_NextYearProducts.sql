/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearProducts
AUTHOR:		Carlis Knight
DATE CREATED:	8/27/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearProducts
	@EmployersID int

AS

SELECT	*
FROM	NextYearProducts
WHERE	EmployersID = @EmployersID
ORDER BY ProductName