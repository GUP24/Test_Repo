SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_CNFGroups    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_CNFGroups]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_CNFGroups]
GO


/****** Object:  Stored Procedure dbo.stp_U_CNFGroups    Script Date: 05/01/2002 3:09:17 PM ******/

Create Procedure stp_U_CNFGroups
	@CNFGroupID int,
	@CNFGroupName varchar(50),
	@AuditLogonID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the GroupName in Configure

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
Declare @GroupNameCount int
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	
	Select @GroupNameCount = count(*) from CNF_Groups Where CNFGroupName = ltrim(@CNFGroupName) and CNFGroupID != ltrim(@CNFGroupID)
	
	If @GroupNameCount  = 0
		BEGIN
			Update CNF_Groups Set 	CNFGroupName = ltrim(@CNFGroupName),
			AuditLogonID = ltrim(@AuditLogonID) Where CNFGroupID = ltrim(@CNFGroupID)
		
			Set @ReturnCode = 0
		END
	Else
		Set @ReturnCode = 2
		
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_CNFGroups to configuser
GO
 


