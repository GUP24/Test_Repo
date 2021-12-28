/******************************************************************************************
PROCEDURE NAME:	stp_U_PersonForcedStepBySequenceID
AUTHOR:		Carlis Knight
DATE CREATED:	10/24/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_U_PersonForcedStepBySequenceID
	@SequenceID int,
	@StepID int,
	@AuditLogonID int
AS

UPDATE	PersonForcedStep 
SET		StepID  =  @StepID
		AuditLogonID = @AuditLogonID
WHERE	SequenceID = @SequenceID