SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFClientGroupsList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFClientGroupsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFClientGroupsList]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFClientGroupsList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFClientGroupsList
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Clients belonging to a Group

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
	SET NOCOUNT ON
	Select cg.CNFClientGroupID,cg.CNFClientID,csi.CNFClientName,cg.CNFGroupID,g.CNFGroupName
		From CNF_ClientGroups cg
		INNER JOIN CNF_ClientSetupInfo  csi ON cg.CNFClientID = csi.CNFClientID
		INNER JOIN CNF_Groups g ON cg.CNFGroupID = g.CNFGroupID
	Order By CNFGroupName,CNFClientName
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

