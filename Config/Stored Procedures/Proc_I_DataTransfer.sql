
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_I_DataTransferStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataTransferStatus]
GO
/***********************************************NOT IN USE**************************************************************/
/**Create Procedure stp_I_DataTransferStatus
	@EmployersID int,
	@ProductsID int,
	@AuditLogonID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

	*********COMMENT INFORMATION*******
	Creation Date 		:  7/25/2002
	Created By			: Yogesh P
	Description				: This Procedure inserts a record in the DataTransfer table for processing

	Modification Date	:
	Modified By		:
	Description		:


 Test Variable Definition

End Test Variable Definition 

Declare @RecCount int
BEGIN
	SET NOCOUNT ON
	Select @RecCount = count(*) from CNF_DataTransferStatus Where EmployersID = ltrim(@EmployersID) and ProductsID = ltrim(@ProductsID)
	
	If @RecCount  = 0
		Insert into CNF_DataTransferStatus(EmployersID,ProductsID,AuditLogonID)
			Values (ltrim(@EmployersID),ltrim(@ProductsID),ltrim(@AuditLogonID))
	Else
		BEGIN
			Set @ReturnCode = 2
			GOTO ReturnResult
		END
	
	Set @ReturnCode = 0

ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
       
**/