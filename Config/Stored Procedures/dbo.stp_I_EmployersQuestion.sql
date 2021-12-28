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
	@AuditLogonID int,
	@CNFServerInfoID int

AS

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(2000)

SET NOCOUNT ON
EXEC stp_S_CampusDatabaseName @CNFServerInfoID ,@CampDBName OUTPUT

SET @cmd = ltrim(@CampDBName) + N'.dbo.stp_I_EmployersQuestion ' + ltrim(@eeQuestionID) + N',' + ltrim(@EmployersID)
		 + N',' + ltrim(@ProductsID) + N',' + ltrim(@QuestionText) + N',' + ltrim(@ConfirmationPageFlag) + N',' + ltrim(@AuditLogonID)

EXEC sp_executesql @cmd