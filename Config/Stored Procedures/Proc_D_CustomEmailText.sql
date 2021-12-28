SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_CustomEmailText]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_CustomEmailText]
GO

Create Procedure stp_D_CustomEmailText
	@EmailTemplateID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh
	Description		: This Procedure deletes all records from the CustomText table for the specfic email

	Modification Date	: 3/3/2003
	Modified By		: yogesh
	Description		: This procedure has been modified to delete the Email Parameters that may have been customized with
	the text
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @TransactionName varchar(50)

Set @ReturnCode = 1
Set @TransactionName = Object_Name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	BEGIN TRANSACTION @TransactionName
	
	/** 3/3/2003 START**/
	Set @cmd = ' Delete from '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters Where EmailTemplateID  ='+ltrim(@EmailTemplateID)
	
	Exec (@cmd)
	
	If @@Error != 0 
		GOTO RollbackTransaction
	/** 3/3/2003 END**/
	Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmailTemplateText Where EmailTemplateID = '+ltrim(@EmailTemplateID)

	Exec (@cmd)

/** 3/3/2003 START**/
	If @@Error != 0
		GOTO RollbackTransaction
	
	GOTO CommitandComplete

RollbackTransaction:
	If @@TranCount > 0
		Rollback Transaction @TransactionName
	Set @ReturnCode = -1
	GOTO ReturnResult
CommitandComplete:
	If @@TranCount > 0
		Commit Transaction @TransactionName
	Set @ReturnCode = 0
ReturnResult:
/** 3/3/2003 END **/
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_D_CustomEmailText to configuser
GO
