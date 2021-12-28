/******************************************************************************************
PROCEDURE NAME:	stp_I_DataExtractAdmin
AUTHOR:		Carlis Knight
DATE CREATED:	8/1/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_I_DataExtractAdmin
	@intAdministrationID INT,
	@intDataExtractsID INT,
	@intEmployersID INT,
	@intAuditLogonID INT
AS

INSERT INTO	DataExtractAdmin(AdministrationID, DataExtractsID, EmployersID, AuditLogonID)
VALUES(@intAdministrationID,@intDataExtractsID,@intEmployersID,@intAuditLogonID)
