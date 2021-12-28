SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CNFClientList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CNFClientList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFClientList]
GO


/****** Object:  Stored Procedure dbo.stp_S_CNFClientList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_CNFClientList
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the Client List

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
	SET NOCOUNT ON
	Select CNFClientID,CNFClientName from CNF_ClientSetupInfo Order By CNFClientName
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

