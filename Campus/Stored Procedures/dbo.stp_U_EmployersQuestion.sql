/******************************************************************************************
PROCEDURE NAME:	stp_U_EmployersQuestion
AUTHOR:		Carlis Knight
DATE CREATED:	2/23/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_U_EmployersQuestion
	@eeQuestionID int,
	@ProductsID int,
	@QuestionText varchar(255),
	@ConfirmationPageFlag tinyint,
	@AuditLogonID int

AS

SET NOCOUNT ON

UPDATE	EmployersQuestion
SET		QuestionText = @QuestionText,
		ConfirmationPageFlag = @ConfirmationPageFlag,
		AuditLogonID = @AuditLogonID
WHERE	eeQuestionID = @eeQuestionID
		AND ProductsID = @ProductsID