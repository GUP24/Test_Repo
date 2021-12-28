SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_TransferMessageList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_TransferMessageList]
GO

Create Procedure stp_S_TransferMessageList
	@JobID int

WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By			:
	Description				:

	Modification Date	:
	Modified By			:
	Description				:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
	SET NOCOUNT ON
	Select dl.ErrorCode,Case dl.ErrorCode When 0 then dl.CustomErrorMessage Else cm.CNFMessage End AS Message from CNF_DataTransferLog dl LEFT OUTER JOIN CNF_CopyMessages_SYS cm ON  dl.ErrorCode = CNFMessageNumber
	Where dl.DataTransferJobID = ltrim(@JobID)	Order By dl.DataTransferLogID 
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

