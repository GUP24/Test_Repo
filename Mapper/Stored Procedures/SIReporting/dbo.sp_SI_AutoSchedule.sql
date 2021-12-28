CREATE PROCEDURE stage.sp_SI_AutoSchedule
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Automatically schedule SI Reports
Inputs	:	mapJobsID
			mapEmployersID
Returns	:	
Created	:	02/08/2013
History	:	

Jeremy Gannaway		07/08/2013		QC# 179856
-Modified to update blank policy numbers from the ociReportRequest table

Jeremy Gannaway		07/08/2013		QC# 180403
-Modified query to update policy numbers

*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intReportCount INT
DECLARE @intRecordID INT = 1
DECLARE @intTestMode INT = 1
DECLARE @mapQueueParameterID TABLE (ID int)
DECLARE @mapSiReportAuditLogID TABLE (ID int)
DECLARE @vcRegValue VARCHAR(255)
DECLARE @dtCycle DATE

CREATE TABLE #TmpReportsToRun
(
	 ID INT IDENTITY(1,1)
	,mapSiReportConfigID INT
	,BASRunDate DATE
	,ReportType VARCHAR(20)
	,PaylistReportType VARCHAR(20)
	,mapQueueParameterID BIGINT
)

BEGIN TRY

/*************************************************************************
 Update Policy numbers in mapSiReportConfig
*************************************************************************/
UPDATE rc
SET Policy = ISNULL(rr.PolicyNumber, '')
FROM mapSiReportConfig rc
	INNER JOIN
	(
		SELECT DISTINCT ReportID, PolicyNumber
		FROM ociReportRequest
	) rr
	ON rc.BASReportID = rr.ReportID
WHERE ISNULL(Policy, '') != rr.PolicyNumber
	AND Adhoc = 0

/*************************************************************************
 Get Test Mode
*************************************************************************/
SELECT @intTestMode = TestMode
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

/*************************************************************************
 Get BASRunDate
*************************************************************************/
SELECT @vcRegValue = Value
FROM mapJobsRegistry mjr
WHERE mapJobsID = @intJobID
	AND KeyValue = 'BASRunDate'
	
IF (ISDATE(@vcRegValue) = 0)
BEGIN
	SET @varMessage = 'The Value for the BASRunDate KeyValue in the Job Registry is invalid!'
	RAISERROR(@varMessage, 16, 1)
END

SET @dtCycle = CONVERT(DATE, @vcRegValue)

/*************************************************************************
 Get Reports to Schedule
*************************************************************************/
INSERT INTO #TmpReportsToRun (mapSiReportConfigID, BASRunDate, ReportType, PaylistReportType)
SELECT RC.mapSiReportConfigID, RR.RunDate, RC.ReportType, RC.PaylistReportType
FROM ociReportRequest RR
	INNER JOIN mapSiReportConfig RC
		ON RR.ReportID = RC.BASReportID
WHERE RR.RunDate = @dtCycle
	AND RC.Adhoc = 0
ORDER BY mapSiReportConfigID

/*************************************************************************
 Update BAS Run Date in mapSiReportConfig
*************************************************************************/
UPDATE RC
SET BASRunDate = t.BASRunDate	
FROM mapSiReportConfig RC
	INNER JOIN #TmpReportsToRun t
		ON RC.mapSiReportConfigID = t.mapSiReportConfigID

/*************************************************************************
 Loop Through Reports and Setup mapQueueParameters
*************************************************************************/
SELECT @intReportCount = COUNT(*) FROM #TmpReportsToRun

WHILE(@intRecordID <= @intReportCount)
BEGIN
	--Create mapSiReportAuditLogID
	INSERT INTO mapSiReportAuditLog (mapSiReportConfigID, BASRunDate)
	OUTPUT Inserted.mapSiReportAuditLogID INTO @mapSiReportAuditLogID
	SELECT mapSiReportConfigID, BASRunDate
	FROM #TmpReportsToRun 
	WHERE ID = @intRecordID
	
	--Create mapQueueParameterID
	INSERT INTO mapQueueParameterIdGenerator (DataChangeDate)
	OUTPUT Inserted.mapQueueParameterId INTO @mapQueueParameterID
	SELECT GETDATE()
	
	--Setup Parameters
	INSERT INTO mapQueueParameter 
	(	
		 mapQueueParameterId
		,mapQueueParameterTypeId
		,ParameterName
		,ParameterValue
		,ParameterSqlDataType
		,ValidateParameterValue
		,IsParameterValueSql
	)
	SELECT 	
		 (SELECT TOP 1 ID FROM @mapQueueParameterID)	--mapQueueParameterId
		,1												--mapQueueParameterTypeId
		,'intSiReportAuditLogID'						--ParameterName
		,(SELECT TOP 1 ID FROM @mapSiReportAuditLogID)	--ParameterValue
		,'int'											--ParameterSqlDataType
		,0												--ValidateParameterValue
		,0												--IsParameterValueSql
	FROM #TmpReportsToRun 
	WHERE ID = @intRecordID
	
	--Keep Up with mapQueueParameterIDs
	UPDATE #TmpReportsToRun
	SET mapQueueParameterID = (SELECT TOP 1 ID FROM @mapQueueParameterID)
	WHERE ID = @intRecordID
	
	DELETE @mapQueueParameterID
	DELETE @mapSiReportAuditLogID
	SET @intRecordID = @intRecordID + 1		
END

/*************************************************************************
 Add Reports to Queue
*************************************************************************/
IF (@intTestMode = 0)
BEGIN
	INSERT INTO mapJobsQueue
	(
		 mapEmployersID
		,mapJobsID
		,ScheduledDate
		,ScheduledTime
		,mapJobsFrequencyTypeID
		,Status
		,ReSchedule
		,TablesID
		,mapQueueParameterID
		,DataChangeDate
		,AuditLogonID
	)
	SELECT
		 mapEmployersID											--mapEmployersID
		,mapJobsID												--mapJobID
		,CONVERT(VARCHAR, GETDATE(), 101)						--ScheduledDate
		,CONVERT(VARCHAR, DATEADD(SECOND, rn, GETDATE()), 108)	--ScheduledTime
		,10														--mapJobsFrequencyTypeID
		,1														--Status
		,0														--ReSchedule
		,0														--TablesID
		,mapQueueParameterID									--mapQueueParameterID
		,GETDATE()												--DataChangeDate
		,'sp_SI_AutoSchedule'									--AuditLogonID
	FROM 
	   (SELECT MJ.mapEmployersID, MJ.mapJobsID, t.mapQueueParameterID, ROW_NUMBER() OVER (ORDER BY t.ID) as rn
		FROM #TmpReportsToRun t
			INNER JOIN mapSiReportMasterJob M
				ON T.ReportType = M.ReportType
				AND ISNULL(T.PaylistReportType,'') = ISNULL(M.PaylistReportType,'')
			INNER JOIN mapJobs MJ
				ON M.MasterJob = MJ.mapJobsID) x
	ORDER BY rn
END
ELSE
BEGIN
	SELECT
		 mapEmployersID											--mapEmployersID
		,mapJobsID												--mapJobID
		,CONVERT(VARCHAR, GETDATE(), 101)						--ScheduledDate
		,CONVERT(VARCHAR, DATEADD(SECOND, rn, GETDATE()), 108)	--ScheduledTime
		,10														--mapJobsFrequencyTypeID
		,1														--Status
		,0														--ReSchedule
		,0														--TablesID
		,mapQueueParameterID									--mapQueueParameterID
		,GETDATE()												--DataChangeDate
		,'sp_SI_AutoSchedule'									--AuditLogonID
	FROM 
	   (SELECT MJ.mapEmployersID, MJ.mapJobsID, t.mapQueueParameterID, ROW_NUMBER() OVER (ORDER BY t.ID) as rn
		FROM #TmpReportsToRun t
			INNER JOIN mapSiReportMasterJob M
				ON T.ReportType = M.ReportType
				AND ISNULL(T.PaylistReportType,'') = ISNULL(M.PaylistReportType,'')
			INNER JOIN mapJobs MJ
				ON M.MasterJob = MJ.mapJobsID) x
	ORDER BY rn
END

DROP TABLE #TmpReportsToRun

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
