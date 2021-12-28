CREATE PROCEDURE [STAGE].[sp_ASO_AutoSchedule_Trial_Exceptions]
(
	@intJobID int,
	@intClientID int
)
AS
/*************************************************************************
Purpose :	This proc will schedule Trial reports that were errored out
Inputs	:	none
Returns	:	none
Created	:	Jeremy Gannaway		10/12/2012		QC# 164396
History	:	
*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @dtNow DATETIME = GETDATE()
DECLARE @intASOEmployersID INT = 300
DECLARE @intJobLogID INT
DECLARE @intTestMode INT = 1
DECLARE @vcRegValue VARCHAR(255)

BEGIN TRY
/*************************************************************************
 Get Job Log ID
*************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT

SET @intJobLogID = @vcRegValue

/*************************************************************************
 Get Test Mode
*************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'SchedulingOff',
							@vcRegValue OUTPUT

IF(@vcRegValue IS NOT NULL)
	SET @intTestMode = @vcRegValue

/*************************************************************************
 Get Jobs To Schedule
	-We're looking for trial reports that also have a final report that 
	has finished running
*************************************************************************/
SELECT A.mapJobID, A.mapEmployersID, A.PeriodEndOffset, A.PeriodLength, A.RunDate
INTO #tmpJobs
FROM AutoSchedBASReport A
WHERE A.ReportScheduled = 1
	AND A.TrialIndicator = 1
	AND A.ScheduleErrorCode = '99'
	AND (EXISTS (SELECT mapJobsID
				FROM mapJobsQueue mjq
				WHERE mjq.mapJobsID = A.mapJobID
					AND mjq.mapEmployersID = @intASOEmployersID
					AND mjq.Status = 0	
					AND mjq.AuditLogonID = 'sp_ASO_AutoSchedule'
					AND CONVERT(DateTime, mjq.ScheduledDate) = CONVERT(varchar, GETDATE(), 101))
			OR @intTestMode = 1)
	
IF (@intTestMode = 0)
BEGIN
	/*************************************************************************
	 Update PeriodEndOffset For Reports That Will Be Scheduled
	*************************************************************************/
	UPDATE Offset
	SET Value = S.PeriodEndOffset,
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule_Trial_Exceptions'
	FROM mapJobsRegistry Offset
		INNER JOIN #tmpJobs S
			ON Offset.mapJobsID = S.mapJobID
			AND Offset.KeyValue = 'PeriodEndOffset'

	/*************************************************************************
	 Update PeriodLength For Reports That Will Be Scheduled
	*************************************************************************/
	UPDATE PL
	SET Value = CONVERT(varchar, S.PeriodLength),
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule_Trial_Exceptions'
	FROM mapJobsRegistry PL
		INNER JOIN #tmpJobs S
			ON PL.mapJobsID = S.mapJobID
			AND PL.KeyValue = 'PeriodLength'
	
	/*************************************************************************
	 Update JobRunDate For Reports That Will Be Scheduled
		Trial Reports - Set to Report Run Date since it will be in future
	*************************************************************************/
	UPDATE RunDate
	SET Value = CONVERT(varchar, S.RunDate),				
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule_Trial_Exceptions'
	FROM mapJobsRegistry RunDate
		INNER JOIN #tmpJobs S
			ON RunDate.mapJobsID = S.mapJobID
			AND RunDate.KeyValue = 'JobRunDate'
	
	/*************************************************************************
	 Update Email Subject For Reports That Will Be Scheduled
		Trial Reports - Add 'Trial' to subject		
	*************************************************************************/
	UPDATE Email
	SET Value = REPLACE(Value, 'Report', 'Trial Report'),
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule_Trial_Exceptions'
	FROM mapJobsRegistry Email
		INNER JOIN #tmpJobs S
			ON Email.mapJobsID = S.mapJobID
			AND Email.KeyValue = 'EmailJobName'
	WHERE Value NOT LIKE '%Trial%'

	/*************************************************************************
	 Update FileName For Reports That Will Be Scheduled
		Trial Reports - Add 'Trial' to filename
	*************************************************************************/
	UPDATE mfc
	SET FileName = FileName + '_Trial',
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule_Trial_Exceptions'
	FROM mapFileCreator mfc
		INNER JOIN #tmpJobs S
			ON mfc.mapJobsID = S.mapJobID
	WHERE FileName NOT LIKE '%[_]Trial%'
	
	/*************************************************************************
	 Add Jobs to JobsQueue
	*************************************************************************/
	INSERT INTO mapJobsQueue
	(
		mapEmployersID,
		mapJobsID,
		ScheduledDate,
		ScheduledTime,
		mapJobsFrequencyTypeID,
		Status,
		ReSchedule,
		TablesID,
		WaitingOnEvent,
		mapEventID,
		DataChangeDate,
		AuditLogonID
	)
	SELECT DISTINCT
		mapEmployersID,							--mapEmployersID
		mapJobID,								--mapJobID
		CONVERT(varchar, GETDATE(), 101),		--ScheduledDate
		CONVERT(VARCHAR, getdate(), 108),		--ScheduledTime
		10,										--mapJobsFrequencyTypeID
		100,									--Status
		0,										--ReSchedule
		0,										--TablesID
		NULL,									--WaitingOnEvent
		NULL,									--mapEventID
		GETDATE(),								--DataChangeDate
		'sp_ASO_AutoSchedule_Trial_Exceptions'	--AuditLogonID
	FROM #tmpJobs
END

/*************************************************************************
 Mark Jobs That Were Scheduled
*************************************************************************/
UPDATE A
SET ScheduleErrorCode = '-99'
FROM AutoSchedBASReport A
	INNER JOIN #tmpJobs t		
		ON A.mapJobID = t.mapJobID
WHERE A.ReportScheduled = 1
	AND A.TrialIndicator = 1
	AND A.ScheduleErrorCode = '99'
	
DECLARE @intMaxLoadID INT

SELECT @intMaxLoadID = LogID
FROM AutoSchedBASReportLog

UPDATE A
SET ScheduleErrorCode = '-99'
FROM AutoSchedBASReportLog A
	INNER JOIN #tmpJobs t		
		ON A.mapJobID = t.mapJobID
WHERE A.ReportScheduled = 1
	AND A.TrialIndicator = 1
	AND A.ScheduleErrorCode = '99'
	AND A.LogID = @intMaxLoadID
	
/*************************************************************************
 Reschedule this Job if Other Exceptions Still Exist
*************************************************************************/
IF ((SELECT COUNT(*) FROM AutoSchedBASReport WHERE ScheduleErrorCode = '99') > 0)
BEGIN
	INSERT INTO mapJobsQueue
	(
		mapEmployersID,
		mapJobsID,
		ScheduledDate,
		ScheduledTime,
		mapJobsFrequencyTypeID,
		Status,
		ReSchedule,
		TablesID,
		WaitingOnEvent,
		mapEventID,
		DataChangeDate,
		AuditLogonID
	)
	SELECT
		@intClientID,											--mapEmployersID
		@intJobID,												--mapJobID
		CONVERT(VARCHAR, GETDATE(), 101),						--ScheduledDate
		CONVERT(VARCHAR, DATEADD(MINUTE, 15, GETDATE()), 108),	--ScheduledTime
		10,														--mapJobsFrequencyTypeID
		100,													--Status
		0,														--ReSchedule
		0,														--TablesID
		NULL,													--WaitingOnEvent
		NULL,													--mapEventID
		GETDATE(),												--DataChangeDate
		'sp_ASO_AutoSchedule_Trial_Exceptions'					--AuditLogonID
END

DROP TABLE #tmpJobs

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
