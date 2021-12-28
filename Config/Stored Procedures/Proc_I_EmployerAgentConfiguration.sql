SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_I_EmployerAgentConfiguration]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployerAgentConfiguration]

GO

Create Procedure stp_I_EmployerAgentConfiguration
	@EmployersID int,
	@AgentWelcomePageFlag tinyint = 0,
	@SplashWelcomeMessageFlag tinyint = 0,
	@CurrentBenefitShowFlag tinyint =0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/17/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a new record in the EmployersAgentConfiguration table.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Table_Name
						(
						EmployerKey,
						AuditLogonID)
						Values
						(
						'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
						'+ltrim(@AuditLogonID)+' )'
	

			Exec (@cmd)

			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			Goto CommitandComplete

		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		Set @ReturnCode = 1
		Set @NewID = 0
		Goto ReturnResult

	CommitandComplete:
		Set @ReturnCode = 0
		Set @NewID = @New--ID
		GOTO ReturnResult

	ReturnResult:
END	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

