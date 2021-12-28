SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_CNFClientGroups    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_CNFClientGroups]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_CNFClientGroups]
GO


/****** Object:  Stored Procedure dbo.stp_D_CNFClientGroups    Script Date: 05/01/2002 3:05:47 PM ******/

Create Procedure stp_D_CNFClientGroups
	@CNFClientGroupID int,
	@CNFClientID int,
	@CNFGroupID int,
	@AuditLogonID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure Deletes the CNFClientGroups

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Set @ReturnCode = 1
BEGIN

	If Exists( Select Count(*) from CNF_ClientGroups Where CNFClientGroupID = ltrim(@CNFClientGroupID) and
				CNFClientID = ltrim(@CNFClientID) and CNFGroupID = ltrim(@CNFGroupID))
		BEGIN
			Delete from CNF_ClientGroups 
				Where CNFClientID = ltrim(@CNFClientID) and CNFGroupID = ltrim(@CNFGroupID)
			Set @ReturnCode = 0
		END
	Else
		Set @ReturnCode = 1

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

