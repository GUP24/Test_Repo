SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployerDependentRelation    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployerDependentRelation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployerDependentRelation]
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployerDependentRelation    Script Date: 05/01/2002 3:06:56 PM ******/
CREATE Procedure stp_I_EmployerDependentRelation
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
	Created By			: Yogesh P
	Description			: This Procedure Inserts a new record in the EmployerDependentRelation table of Campus

	Modification Date	: 7/2/2002
	Modified By			: Yogesh P
	Description			: This procedure now validates the Dependency of a particular Dependent Relation over the other .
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
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation
			(eeDependentRelationID, EmployersID,RelationshipName,EmployerKey,AuditLogonID)
			Values	('+ltrim(@eeDependentRelationID)+','+ltrim(@EmployersID)+',"'+ltrim(@RelationshipName)+'",
			'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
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
Grant Execute on stp_I_EmployerDependentRelation to configuser
GO
 

