CREATE PROCEDURE stage.sp_MCC_UpdateJobMetrics

AS


/******************************************************************
Purpose :	This proc will update mapJobMetrics
		
Returns :   None

Authors	:	Bobby Viall		02/16/2010

History	:	

Notes	:
*******************************************************************/

BEGIN TRY
	DECLARE	@varMessage		varchar(255)
	DECLARE	@varSPName		varchar(50)
	DECLARE	@intCount	int
	

	-- Active jobs in Mapper
	SELECT	@intCount	= count(DISTINCT j.mapJobsID)
	FROM	mapJobs j
	INNER JOIN mapJobsQueue q
		ON	j.mapJobsID	= q.mapJobsID
	WHERE	j.ActiveJob	= 1
		
	UPDATE	mapJobMetrics
	SET		PeriodEnding	= GetDate(),
			Measurement		= @intCount,
			DataChangeDate	= GetDate(),
			AuditLogonID	= 'MCC'
	WHERE	Parameter		= 'TOTAL Active Jobs'


	-- Actively scheduled jobs in Mapper for this month	
	SELECT	@intCount	= count(DISTINCT j.mapJobsID)
	FROM	mapJobs j
	INNER JOIN mapJobsQueue q
		ON	j.mapJobsID	= q.mapJobsID
	WHERE	j.ActiveJob	= 1
		AND	YEAR(CAST(q.ScheduledDate AS datetime))		= YEAR(GetDate())
		AND	MONTH(CAST(q.ScheduledDate AS datetime))	= MONTH(GetDate())

	IF(	EXISTS(	SELECT * FROM mapJobMetrics WHERE Parameter = 'Actively Scheduled Jobs per Month' AND YEAR(PeriodEnding) = YEAR(GetDate()) AND MONTH(PeriodEnding) = MONTH(GetDate())))
		BEGIN
			UPDATE	mapJobMetrics
			SET		PeriodEnding			= GetDate(),
					Measurement				= @intCount,
					DataChangeDate			= GetDate(),
					AuditLogonID			= 'MCC'
			WHERE	Parameter				= 'Actively Scheduled Jobs per Month'
				 AND YEAR(PeriodEnding)		= YEAR(GetDate()) 
				 AND MONTH(PeriodEnding)	= MONTH(GetDate())
		END
	ELSE
		BEGIN
			INSERT INTO	mapJobMetrics
					(Parameter, PeriodEnding, Measurement, DataChangeDate, AuditLogonID)
			SELECT	'Actively Scheduled Jobs per Month', GetDate(), @intCount, GetDate(), 'MCC'
		END


	-- Newly scheduled active jobs in Mapper for this month	
	SELECT	@intCount	= count(*)
	FROM	mapJobs mj
	INNER JOIN mapJobsQueue mq
		ON	mj.mapJobsID	= mq.mapJobsID
	INNER JOIN (	SELECT	q.mapJobsID, q.ScheduledDate, q.ScheduledTime, q.mapJobsQueueID, RANK() OVER (PARTITION BY q.mapJobsID
					ORDER BY CAST(q.ScheduledDate AS datetime), CAST(q.ScheduledTime AS datetime)) AS TimingRank
					FROM	mapJobsQueue q
			)	AS Latest
		ON	mq.mapJobsQueueID		= Latest.mapJobsQueueID
	WHERE	mj.ActiveJob		= 1
		AND	Latest.TimingRank	= 1
		AND	YEAR(CAST(mq.ScheduledDate AS datetime))	= YEAR(GetDate())
		AND	MONTH(CAST(mq.ScheduledDate AS datetime))	= MONTH(GetDate())

	IF(	EXISTS(	SELECT * FROM mapJobMetrics WHERE Parameter = 'Newly Scheduled Jobs per Month' AND YEAR(PeriodEnding) = YEAR(GetDate()) AND MONTH(PeriodEnding) = MONTH(GetDate())))
		BEGIN
			UPDATE	mapJobMetrics
			SET		PeriodEnding			= GetDate(),
					Measurement				= @intCount,
					DataChangeDate			= GetDate(),
					AuditLogonID			= 'MCC'
			WHERE	Parameter				= 'Newly Scheduled Jobs per Month'
				 AND YEAR(PeriodEnding)		= YEAR(GetDate()) 
				 AND MONTH(PeriodEnding)	= MONTH(GetDate())
		END
	ELSE
		BEGIN
			INSERT INTO	mapJobMetrics
					(Parameter, PeriodEnding, Measurement, DataChangeDate, AuditLogonID)
			SELECT	'Newly Scheduled Jobs per Month', GetDate(), @intCount, GetDate(), 'MCC'
		END


END TRY

BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()
	
	RAISERROR(@varMessage, 16, 1)

	END CATCH;

go
dba.stagetodbo
go
