IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_U_CampusTask]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_U_CampusTask]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


CREATE PROCEDURE dbo.stp_U_CampusTask
	(@taskID int,@nextRunTime datetime,@lastRunTime datetime,@lastRunStatus int,@auditLogonID int)

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_U_CampusTask
	-- Purpose	: Updates the nextRunTime,lastRunTime, and lastRunStatus for a task
	-- Created By	: Carlis Knight
	-- Created On	: 9/14/2004

-- Modifications	:
Date			Name			Description

**********************************************************************************************************************************************/
SET NOCOUNT ON

Update 	campusTask
Set 	nextRunTime = @nextRunTime,
	lastRunTime = @lastRunTime,
	lastRunStatus = @lastRunStatus,
	dataChangeDate = getDate(),
	auditLogonID = @auditLogonID
Where 	taskID = @taskID

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

