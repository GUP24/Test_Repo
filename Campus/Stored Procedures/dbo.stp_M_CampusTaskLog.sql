CREATE PROCEDURE dbo.stp_M_CampusTaskLog
	@vAction varchar(20),
	@intLogID int = Null,
	@intTaskID int = Null,
	@intRecordsProcessed int = Null

AS
/********************************************************************************
FOR:		stp_M_CampusTaskLog
CAMPUS VERSION: 6.6
DATE CREATED:	[05/25/2005]
AUTHOR: 	Carlis Knight
PURPOSE:	Update CampusTaskLog with the new status of the job.  This is used
		to monitor the tasks.

DATE		MODIFIED BY		DESCRIPTION
04/01/2008	Leland Von Hollen	Updated to include new fields and functionality for Tracking Performance
***********************************************************************************/

SET NOCOUNT ON

-- Begin INPUT variable definition 
-- @vAction = 'JobBegin' -- The process is beginning
-- @vAction = 'TaskBegin' -- A new task is starting to execute - LogID and TaskID is included as INPUT variable
-- @vAction = 'JobEnd' -- The processing has completed - LogID is included as INPUT variable
-- End INPUT variable definition
 
If (@vAction = 'JobBegin')
	BEGIN
		INSERT 	INTO CampusTaskLog (JobBegin)
		VALUES 	(getdate())

		SELECT	@@IDENTITY AS LogID
	END

Else If (@vAction = 'TaskBegin')
	BEGIN
		UPDATE	CampusTaskLog
		SET	TaskID = @intTaskID,
			TaskBegin = getdate(),
			TaskProcessBegin = Null,
			TaskEnd = Null,
			RecordsProcessed = Null
		WHERE	LogID = @intLogID

		SELECT @intLogID AS LogID
	END

Else If (@vAction = 'TaskProcessBegin')
	BEGIN
		UPDATE	CampusTaskLog
		SET	TaskID = @intTaskID,
			TaskProcessBegin = getdate()
		WHERE	LogID = @intLogID

		SELECT @intLogID AS LogID
	END

Else If (@vAction = 'TaskEnd')
	BEGIN
		UPDATE	CampusTaskLog
		SET	TaskID = @intTaskID,
			TaskEnd = getdate(),
			RecordsProcessed = @intRecordsProcessed
		WHERE	LogID = @intLogID

		SELECT @intLogID AS LogID
	END

Else If (@vAction = 'JobEnd')
	BEGIN
		UPDATE	CampusTaskLog
		SET	TaskID = Null,
			TaskBegin = Null,
			TaskProcessBegin = Null,
			TaskEnd = Null,
			RecordsProcessed = Null,
			JobEnd = getdate()
		WHERE	LogID = @intLogID

		SELECT @intLogID AS LogID
	END






