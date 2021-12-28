CREATE PROCEDURE [stage].[sp_ASO_AutoSchedule]
(
	@intJobID int,
	@intClientID int
)
AS
/*************************************************************************
Purpose :	Automatically adjust Mapper schedule and period length for ASO
			reports
Inputs	:	none
Returns	:	none
Created	:	07/10/2012
History	:	

Jeremy Gannaway			07/27/2012
	-Changed strategy for scheduling jobs to only schedule jobs	for the 
	current day.
			
Jeremy Gannaway			08/21/2012
	-Added code to set the WaitingOnEvent flag when scheduling jobs.  For 
	these jobs we need to be sure the BAS DW cycle has completed before 
	jobs can run.
	
Jeremy Gannaway			01/20/2012			QC #170991
	-Added code to handle new columns and consider reporting service type 
	when scheduling
	
Jeremy Gannaway			06/28/2013
	-Added code to space out scheduling by 10 seconds per job instead of 
	scheduling all jobs at once.	

Jeremy Gannaway			09/17/2013
	-Added code to space out scheduling to 30 seconds per job and also to
	start jobs at 5:30AM ET on weekdays	
	
Jeremy Gannaway			12/27/2013
	-Moved Sunday ScheduledTime to 7AM from 7PM
*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @dtNow DATETIME = GETDATE()
DECLARE @intASOEmployersID INT = 300
DECLARE @intJobLogID INT
DECLARE @intTestMode INT = 1
DECLARE @vcRegValue VARCHAR(255)
DECLARE @vcSrType VARCHAR(255)
declare @runDate datetime
declare @RunDatePopulated bit = 0

BEGIN TRY

                
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobRunDate',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))                        
End                        
Else                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),Cast (@vcRegValue As DateTime),112))    
 set @RunDatePopulated = 1                    
End                        
                        
Set @vcRegValue = NULL                        
                         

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
 Clear Report Table
*************************************************************************/
TRUNCATE TABLE AutoSchedBASReport

/*************************************************************************
 Get Report Parameters For Jobs
*************************************************************************/
SELECT DISTINCT
	Policy.mapJobsID,
	Policy.mapEmployersID,
	Policy.Value as Policy,
	REPLACE(PayGroup.Value,'''','') as PayGroup,
	CONVERT(DATE, EffDate.Value) as EffectiveDate,
	ISNULL(Rstype.Value, '') as ReportingServiceType
INTO #tmpJobParms
FROM mapJobsRegistry Policy
	INNER JOIN mapJobs mj
		ON Policy.mapJobsID = mj.mapJobsID
	INNER JOIN mapJobsRegistry EffDate
		ON Policy.mapJobsID = EffDate.mapJobsID	
		AND EffDate.KeyValue = 'EffectiveDate'		
	LEFT JOIN mapJobsRegistry PayGroup
		ON Policy.mapJobsID = PayGroup.mapJobsID	
		AND PayGroup.KeyValue = 'PayGroup'
	LEFT JOIN mapJobsRegistry Rstype
		ON Policy.mapJobsID = Rstype.mapJobsID	
		AND Rstype.KeyValue = 'ReportingServiceType'			
WHERE Policy.KeyValue = 'Policy'
	AND Policy.mapEmployersID = @intASOEmployersID
	AND EffDate.Value IS NOT NULL
	AND mj.ActiveJob = 1		
	
/*************************************************************************
 Get Jobs That Will Be Scheduled To Run Today
*************************************************************************/
INSERT INTO AutoSchedBASReport (
	 mapJobID
	,mapEmployersID
	,Policy
	,PayGroup
	,Division
	,ReportID
	,ReportPeriodBeginDate
	,ReportPeriodEndDate
	,PeriodLength
	,PeriodEndOffset
	,RunDate
	,ReportLastUpdated
	,SundayIndicator
	,ReportScheduled
	,ReportNotInMapper
	,ReportType
	,ReportingServiceType)
SELECT DISTINCT
	T.mapJobsID,
	T.mapEmployersID,
	A.POL,
	A.PAYGRP,
	A.DIV,
	A.RPT,
	A.BGNDT,
	A.ENDDT,
	A.CALC_PER_LENGTH,
	DATEDIFF(d, CALC_SCHED_DATE, ENDDT),
	A.CALC_SCHED_DATE,
	A.LAST_UPDATE as ReportLastUpdate,
	A.SUNDAY_IND as SundayIndicator,
	1,
	0,
	A.RTYPE,
	A.RSTYPE
FROM #tmpJobParms T
	INNER JOIN AutoSchedBAS A
		ON T.Policy = A.POL
		AND ISNULL(T.PayGroup, A.PAYGRP) = A.PAYGRP
		AND T.ReportingServiceType = A.RSTYPE
WHERE CALC_SCHED_DATE = CONVERT(varchar, @runDate, 101)
	AND CALC_PER_LENGTH > 0
	AND CONVERT(DATE, @runDate) > T.EffectiveDate

/*************************************************************************
 Get Reports That Aren't Present In Mapper
*************************************************************************/
INSERT INTO AutoSchedBASReport (
	 mapJobID
	,mapEmployersID
	,Policy
	,PayGroup
	,Division
	,ReportID
	,ReportPeriodBeginDate
	,ReportPeriodEndDate
	,PeriodLength
	,PeriodEndOffset
	,RunDate
	,ReportLastUpdated
	,SundayIndicator
	,ReportScheduled
	,ReportNotInMapper
	,ReportType
	,ReportingServiceType)
SELECT DISTINCT
	NULL,
	NULL,
	B.POL,
	B.PAYGRP,
	B.DIV,
	B.RPT,
	B.BGNDT,
	B.ENDDT,
	B.CALC_PER_LENGTH,
	DATEDIFF(d, B.CALC_SCHED_DATE, B.ENDDT),
	B.CALC_SCHED_DATE,
	B.LAST_UPDATE as ReportLastUpdate,
	B.SUNDAY_IND as SundayIndicator,
	0,
	1,
	B.RTYPE,
	B.RSTYPE
FROM AutoSchedBAS B
WHERE CALC_SCHED_DATE = CONVERT(varchar, @runDate, 101)
	AND CALC_PER_LENGTH > 0
	AND RPT NOT IN (SELECT DISTINCT ReportID
					FROM AutoSchedBASReport)

/*************************************************************************
 Check for any instance of a job that is scheduled to run more than once
*************************************************************************/			
IF EXISTS(
	SELECT mapJobID 
	FROM AutoSchedBASReport
	WHERE ReportScheduled = 1
		AND ScheduleErrorCode IS NULL
	GROUP BY mapJobID
	HAVING COUNT(*) > 1
)
BEGIN
	SET @varMessage = 'There is at least one job that will be scheduled to run more than once today!'
	RAISERROR(@varMessage, 16, 1)
END

IF (@intTestMode = 0)
BEGIN
	/*************************************************************************
	 Update PeriodEndOffset For Reports That Will Be Scheduled
	*************************************************************************/
	UPDATE Offset
	SET Value = S.PeriodEndOffset,
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule'
	FROM mapJobsRegistry Offset
		INNER JOIN AutoSchedBASReport S
			ON Offset.mapJobsID = S.mapJobID
			AND Offset.KeyValue = 'PeriodEndOffset'
	WHERE S.ScheduleErrorCode IS NULL

	/*************************************************************************
	 Update PeriodLength For Reports That Will Be Scheduled
	*************************************************************************/
	UPDATE PL
	SET Value = CONVERT(varchar, S.PeriodLength),
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_ASO_AutoSchedule'
	FROM mapJobsRegistry PL
		INNER JOIN AutoSchedBASReport S
			ON PL.mapJobsID = S.mapJobID
			AND PL.KeyValue = 'PeriodLength'
	WHERE S.ScheduleErrorCode IS NULL
	
	/*************************************************************************
	 Get last BAS DW cycle date and set WaitingOnEvent flag to 1 if the previous
	 day's cycle isn't finished (so jobs need to wait on the cycle to finish
	 before running today).  Otherwise, leave the WaitingOnEvent flag as null 
	 because the BAS DW cycle has finished for jobs scheduled today, meaning
	 jobs are safe to run now.
	*************************************************************************/	
	DECLARE @dtBasCycle DATETIME
	DECLARE @bitWaitingOnEvent BIT
	DECLARE @intEventID INT

	SELECT @dtBasCycle = CONVERT(DateTime, Value)
	FROM mapJobsRegistry
	WHERE mapJobsID = 1607
		AND KeyValue = 'CurrentBatchCycle'

	IF (DATEDIFF(dd, @dtBasCycle, CONVERT(VARCHAR, @runDate, 101)) > 1)
	BEGIN
		SET @bitWaitingOnEvent = 1
		SET @intEventID = 2 --mapEventID 2 = BAS DW Cycle	
	END


	create table #ScheduledJobs
	(
		ScheduledJobsID	int identity(1,1),
		mapJobID		int,
		AlternateQueue	int
	)

	insert into #ScheduledJobs
	select mapJobID,
		0 as AlternateQueue
	from AutoSchedBASReport
	WHERE ReportScheduled = 1
		AND ScheduleErrorCode IS NULL

	update #ScheduledJobs
	set AlternateQueue = ScheduledJobsID % 4

	update mapJobs
	set mapInterfaceTypeID = mapInterfaceTypeID - 900
	from mapJobs
	where mapInterfaceTypeID >= 900
		and mapemployersid = 300

	update mapJobs
	set mapInterfaceTypeID = mapInterfaceTypeID - 600
	from mapJobs
	where mapInterfaceTypeID >= 600
		and mapemployersid = 300
	
	update mapJobs
	set mapInterfaceTypeID = mapInterfaceTypeID - 300
	from mapJobs
	where mapInterfaceTypeID >= 300
		and mapemployersid = 300

	update mapJobs
	set mapInterfaceTypeID = mapInterfaceTypeID + (300 * AlternateQueue)
	from mapJobs
		inner join #ScheduledJobs
			on mapJobs.mapJobsID = #ScheduledJobs.mapJobID
	where mapemployersid = 300

	delete
	from mapJobsRegistry 
	where mapJobsRegistry.KeyValue = 'JobRunDate'
	and exists (select *
					from #ScheduledJobs s
					where mapJobsRegistry.mapJobsID = s.mapJobID)

	INSERT INTO mapJobsRegistry                   
	   (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)                    
	SELECT                 
	 mapEmployersID, mapJobID, 'JobRunDate', case
					when @RunDatePopulated = 1
						then convert(varchar(20),@runDate,101)
					else
						null
				end, GetDate(), 'MCC'      
	FROM AutoSchedBASReport
	WHERE ReportScheduled = 1
		AND ScheduleErrorCode IS NULL		         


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
		mapEmployersID,						--mapEmployersID
		mapJobID,							--mapJobID
		CONVERT(varchar, @runDate, 101),	--ScheduledDate
		CASE								--ScheduledTime
			WHEN DATENAME(DW, @runDate) = 'SUNDAY' THEN CONVERT(VARCHAR, DATEADD(SECOND, (ROW_NUMBER() OVER (ORDER BY mapJobID))*5 ,CONVERT(DATETIME, '01:00:01')), 108)
			ELSE CONVERT(VARCHAR, DATEADD(SECOND, (ROW_NUMBER() OVER (ORDER BY mapJobID))*5 ,CONVERT(DATETIME, '01:00:01')), 108)
		END,
		10,									--mapJobsFrequencyTypeID
		100,								--Status
		0,									--ReSchedule
		0,									--TablesID
		@bitWaitingOnEvent,					--WaitingOnEvent
		@intEventID,						--mapEventID
		GETDATE(),							--DataChangeDate
		'sp_ASO_AutoSchedule'				--AuditLogonID
	FROM AutoSchedBASReport
	WHERE ReportScheduled = 1
		AND ScheduleErrorCode IS NULL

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
		@intClientID,						--mapEmployersID
		case
			when AlternateQueue = 1
				then 7381
			when AlternateQueue = 2
				then 7387
			when AlternateQueue = 3
				then 7388
		end,							--mapJobID
		CONVERT(varchar, @runDate, 101),	--ScheduledDate
		CASE								--ScheduledTime
			WHEN DATENAME(DW, @runDate) = 'SUNDAY' THEN CONVERT(VARCHAR, DATEADD(SECOND, (max(ScheduledJobsID) + 1) *5 ,CONVERT(DATETIME, '01:00:01')), 108)
			ELSE CONVERT(VARCHAR, DATEADD(SECOND, (max(ScheduledJobsID) + 1) *5 ,CONVERT(DATETIME, '01:00:01')), 108)
		END,
		10,									--mapJobsFrequencyTypeID
		100,								--Status
		0,									--ReSchedule
		0,									--TablesID
		@bitWaitingOnEvent,					--WaitingOnEvent
		@intEventID,						--mapEventID
		GETDATE(),							--DataChangeDate
		'sp_ASO_AutoSchedule'				--AuditLogonID
	FROM #ScheduledJobs
	WHERE AlternateQueue != 0
	group by AlternateQueue


END




/*************************************************************************
 Add Data From AutoSchedBAS Table To The AutoSchedBASLog Table
*************************************************************************/
INSERT INTO AutoSchedBASLog
SELECT @intJobLogID,
  @dtNow,
  *
FROM AutoSchedBAS

/*************************************************************************
 Add Data From AutoSchedBASReport Table To The AutoSchedBASReportLog Table
*************************************************************************/
INSERT INTO AutoSchedBASReportLog
SELECT @intJobLogID,
  @dtNow,
  *
FROM AutoSchedBASReport

/*************************************************************************
 Update FileCreator FileNames
*************************************************************************/
EXEC sp_br_UpdateJobFileName  @intClientID, @intJobID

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
GO
EXEC DBA.StageToDBO
GO