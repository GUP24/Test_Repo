/******************************************************************************************
PROCEDURE NAME:	stp_S_Products
AUTHOR:		Carlis Knight
DATE CREATED:	8/27/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_Products
	@EmployersID int

AS

SELECT	*
FROM	Products
WHERE	EmployersID = @EmployersID
ORDER BY ProductName
