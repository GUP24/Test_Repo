SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmailText]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmailText]
GO

Create Procedure stp_M_EmailText
	@EmailTemplatesID int,
	@OrderNum int,
	@EmployersID int,
	@EmailText varchar(8000),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh 
	Description		: This Procedure is used to modify the text related to the email

	Modification Date	: 05/05/05
	Modified By		: Steven
	Description		: Change text length for 6.6
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(8000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmailTemplateText(EmailTemplateID,OrderNum,EmployersID,EmailText,AuditLogonID)
	Values ('+ltrim(@EmailTemplateSID)+','+ltrim(@OrderNum)+','+ltrim(@EmployersID)+',"'+@EmailText+'",'+ltrim(@AuditLogonID)+')'

	Exec (@cmd)
	If @@Error != 0
		GOTO RollbackTransaction
		
	GOTO CommitandComplete
	
RollbackTransaction:
	Set @ReturnCode = -1
	GOTO ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
END

GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_M_EmailText to configuser
GO
