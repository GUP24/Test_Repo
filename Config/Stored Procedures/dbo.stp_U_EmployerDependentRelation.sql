SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployerDependentRelation    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployerDependentRelation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployerDependentRelation]
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployerDependentRelation    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EmployerDependentRelation
	@eeDependentRelationID int,
	@EmployersID int,
	@RelationshipName varchar(50),
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,	
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002 
	Created By		: Yogesh P
	Description		: This Procedure updates an existing record in the EmployersDependentRelation table.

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

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation
					Set  	RelationshipName = "'+ltrim(@RelationshipName)+'",
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where EmployersID = '+ltrim(@EmployersID)+' and	eeDependentRelationID = '+ltrim(@eeDependentRelationID)
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

