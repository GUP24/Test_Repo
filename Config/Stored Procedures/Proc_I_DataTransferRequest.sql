
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_I_DataTransferRequest]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataTransferRequest]
GO
Create Procedure stp_I_DataTransferRequest
	@DataTransferJobID int = NULL,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int = NULL,
	@LogonEmail varchar(50) = NULL,
	@ServerID int,
	@AuditLogonID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/14/2002
	Created By			: Yogesh P
	Description				: This Procedure accepts the Data Transfer Request for processing

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON

	Select @DataTransferJobID =  isnull(max(DataTransferJobID),0) + 1 from CNF_DataTransfer
	
	Insert into CNF_DataTransfer(DataTransferJobID,EmployersID,ProductsID,OptionsID,LogonEmail,ServerID,AuditLogonID)
		Values(@DataTransferJobID,@EmployersID,@ProductsID,isnull(ltrim(str(@OptionsID)),NULL), isnull(ltrim(@LogonEmail),NULL),@ServerID,@AuditLogonID)
	
	If @@Error != 0 OR @@RowCount <= 0
		GOTO RollBackTransaction
	
	GOTO CommitandComplete
		
RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @DataTransferJobID
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
       
