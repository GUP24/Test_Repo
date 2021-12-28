IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_CampusTask]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_CampusTask]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_CampusTask

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_S_CampusTask
	-- Purpose	: Returns the task list or the sleep time if no tasks are scheduled to run
	-- Created By	: Carlis Knight
	-- Created On	: 9/14/2004

-- Modifications	:
Date			Name			Description
12/01/2004		Carlis Knight		Remove SleepTime from procedure since it will no longer be a service
05/09/2005		Carlis Knight		Rewrite as part of 6.6 modifications
05/30/2006		Carlis Knight		TD #5971 - Reset lastRunStatus if frequency = 2
**********************************************************************************************************************************************/

-- Begin Variable Declaration Section
DECLARE @tblCampusTask Table(
	taskID int,
	frequency int,
	frequencyIntervalMin int,
	nextRunTime datetime,
	processOrder int,
	lastRunStatus int,
	dependencyTaskID int,
	taskAction varchar(100))

DECLARE @tblCampusTaskProcess Table(
	TaskID int,
	ProcessID int,
	Process varchar(100))

-- End Variable Declaration Section
BEGIN
	SET NOCOUNT ON

	UPDATE 	campusTask
	SET	lastRunStatus = 2,
		dataChangeDate = getDate(),
		auditLogonID = -5
	WHERE	datediff(mi,lastRunTime,getDate()) >= 30 AND lastRunStatus = 1 AND Frequency = 2

	UPDATE 	campusTask
	SET	nextRunTime = dateadd(d,1,nextRunTime),
		lastRunStatus = 2,
		dataChangeDate = getDate(),
		auditLogonID = -5
	WHERE	datediff(d,nextRunTime,getDate()) >= 1 AND lastRunStatus = 1 AND Frequency != 2

	INSERT INTO @tblCampusTask
	SELECT 	taskID,frequency,frequencyIntervalMin,nextRunTime,processOrder,lastRunStatus,dependencyTaskID,taskAction
	FROM 	campusTask
	WHERE 	nextRunTime <= getdate() 
		AND (lastRunStatus in (0,2) OR lastRunStatus IS NULL) 
		AND frequency != 0
	ORDER BY nextRunTime,processOrder

	INSERT INTO @tblCampusTaskProcess
	SELECT	ctp.TaskID, ProcessID, Process
	FROM 	CampusTaskProcess ctp
		INNER JOIN @tblCampusTask t ON ctp.TaskID = t.TaskID
	ORDER BY ctp.ProcessOrder

	SELECT 	taskID,frequency,frequencyIntervalMin,nextRunTime,processOrder,lastRunStatus,dependencyTaskID,taskAction
	FROM 	@tblCampusTask

	SELECT 	TaskID, ProcessID, Process
	FROM 	@tblCampusTaskProcess 

	SELECT	ctpp.ProcessID, ProcessParameter, FieldType, DataSize, ParameterDirection, ParameterValue
	FROM 	CampusTaskProcessParameters ctpp
		INNER JOIN eeFieldType ee ON ctpp.eeFieldTypeID = ee.eeFieldTypeID
		INNER JOIN @tblCampusTaskProcess t ON ctpp.ProcessID = t.ProcessID
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
