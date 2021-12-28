IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_eeCommentTypeList]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_eeCommentTypeList]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_eeCommentTypeList

AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_eeCommentTypeList
	-- Purpose	: Select all values from eeCommentType for a dropdown list box
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/29/2005

	-- Modifications:

Date			Name			Description

**********************************************************************************************************************************************/

BEGIN
	SET NOCOUNT ON
	
	SELECT 	eeCommentTypeID, CommentType
	FROM	eeCommentType 
	WHERE	eeCommentTypeID NOT IN (3,4,5)
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
