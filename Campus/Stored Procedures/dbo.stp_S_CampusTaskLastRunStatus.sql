IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_CampusTaskLastRunStatus]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_CampusTaskLastRunStatus]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_CampusTaskLastRunStatus
	(@taskID int)

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_S_CampusTaskLastRunStatus
	-- Purpose	: Returns the lastRunStatus for a specified task.  This is for dependency task processing.
	-- Created By	: Carlis Knight
	-- Created On	: 9/14/2004

-- Modifications	:
Date			Name			Description

**********************************************************************************************************************************************/
SET NOCOUNT ON

Select 	lastRunStatus
From	campusTask
Where	taskID = @taskID

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

GO
