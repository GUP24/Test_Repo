SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_CNFGroups    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_CNFGroups]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_CNFGroups]
GO


/****** Object:  Stored Procedure dbo.stp_I_CNFGroups    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_CNFGroups
	@CNFGroupID int,
	@CNFGroupName varchar(50),
	@AuditLogonID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a New Group in Configure

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
Declare @NewCNFGroupID int
Declare @GroupNameCount int

Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Select @GroupNameCount  = count(*) from CNF_Groups WHere CNFGroupName = ltrim(@CNFGroupName)
	
	If @GroupNameCount <= 0
		BEGIN
			Select @NewCNFGroupID = isnull(max(CNFGroupID),0) + 1 FROM CNF_Groups

			Insert into CNF_Groups (CNFGroupID,CNFGroupName,AuditLogonID)
			Values(ltrim(@NewCNFGroupID),ltrim(@CNFGroupName),ltrim(@AuditLogonID))

			Set @ReturnCode = 0
			Set @NewID = @NewCNFGroupID
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
		END

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_CNFGroups to configuser
GO
 


