/******************************************************************************************
PROCEDURE NAME:	stp_I_PersonForcedStep
AUTHOR:		Carlis Knight
DATE CREATED:	10/24/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_I_PersonForcedStep
	@PersonsID int, 
	@EmployersID int, 
	@eeEventsID int, 
	@StepID int, 
	@AuditLogonID int
AS

INSERT INTO PersonForcedStep(PersonsID, EmployersID, eeEventsID, StepID, AuditLogonID)
VALUES(@PersonsID, @EmployersID, @eeEventsID, @StepID, @AuditLogonID)
