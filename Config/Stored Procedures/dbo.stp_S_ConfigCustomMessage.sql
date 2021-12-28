SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_ConfigCustomMessage    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ConfigCustomMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ConfigCustomMessage]
GO


/****** Object:  Stored Procedure dbo.stp_S_ConfigCustomMessage    Script Date: 05/01/2002 3:08:17 PM ******/
Create Procedure stp_S_ConfigCustomMessage
	@CNFMainID int,
	@CNFDisplayFlag int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/8/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Instructions that need to be displayed on the Page

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
SET NOCOUNT ON
	Select CNFNoteNum,CNFMessage,CNFDisplayOrder from CNF_ConfigCustomMessage 
			Where CNFMainID = @CNFMainID AND CNFDisplayFlag = @CNFDisplayFlag
	Order By CNFDisplayOrder

END




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

