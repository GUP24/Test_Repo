/******************************************************************************************
PROCEDURE NAME:	stp_I_EmployersQuestion
AUTHOR:		Carlis Knight
DATE CREATED:	2/24/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_I_EmployersQuestion
	@eeQuestionID int,
	@EmployersID int,
	@ProductsID int,
	@QuestionText varchar(255),
	@ConfirmationPageFlag tinyint,
	@AuditLogonID int

AS

SET NOCOUNT ON

INSERT	INTO EmployersQuestion VALUES(@eeQuestionID,@EmployersID,@ProductsID,@QuestionText,@ConfirmationPageFlag,getdate(),@AuditLogonID)
