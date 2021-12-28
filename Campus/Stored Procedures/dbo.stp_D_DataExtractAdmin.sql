/******************************************************************************************
PROCEDURE NAME:	stp_D_DataExtractAdmin
AUTHOR:		Carlis Knight
DATE CREATED:	8/1/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_D_DataExtractAdmin
	@intAdministrationID INT
AS

DELETE	DataExtractAdmin
WHERE	AdministrationID = @intAdministrationID
