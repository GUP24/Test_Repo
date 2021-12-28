CREATE PROCEDURE [stage].[sp_JobLogic_Monitor_DirtyJobTableRecords]
(
	@intJobID int
)
AS

/*************************************************************************
Purpose :	Counts records in DataIO tables and stores them in
Inputs	:	
Returns	:	
Created	:	Jeremy Gannaway		07/25/2014		QC# 194053
History	:	

*************************************************************************/

BEGIN TRY

DECLARE @varSPName		VARCHAR(50)
DECLARE @varMessage		VARCHAR(50)
DECLARE @intRecord		INT = 1
DECLARE @varSql			VARCHAR(8000)
DECLARE @sql			TABLE (id INT IDENTITY(1,1), varSql VARCHAR(8000))
DECLARE @runningJobs	TABLE (jobId INT)
DECLARE @vcBodyTemplate VARCHAR(MAX) =
'<html>
<head>
    <style type="text/css">
        .datagrid table
        {
            border-collapse: collapse;
            border-left: 3px solid #4f81BD;
            border-right: 3px solid #4f81BD;
            text-align: left;
            width: 1024px;
            font-family: Verdana;
            font-size: 10pt;
        }
        .datagrid
        {
            background: #FFF;
            width: 800px;
        }
        .datagrid table td, .datagrid table th
        {
            padding: 3px 10px;
        }
        .datagrid table thead th
        {
            background-color: #4F81BD;
            color: #FFFFFF;
            font-weight: bold;
        }
        .datagrid table tbody td
        {
            color: #1F497D;
        }
        .datagrid table tbody .alt td
        {
            background: #DBE5F1;
            color: #1F497D;
        }
        .highlight
        {
            background: #FFFF00;
        }
    </style>
    <title>TCS Load Report Template</title>
</head>
<body>
    <div align="center">
        <div class="datagrid">
            <table>
                <thead>
                    <tr>
                        <th align="left">
                            JobID</th>
                        <th align="left">
                            [BizArea] Employer</th>
                        <th align="left">
                            [Interface Type] Job</th>
                        <th align="right">
                            ActiveJob</th>                        
                        <th align="right">
                            Last Run Date</th>                        
                        <th align="right">
                            Total Records</th>                        
                        <th align="right">
                            Record Count % Change</th>                        
                    </tr>
                </thead>
                <tbody>
$Rows$
                    <tr bgcolor="#4F81BD">
                        <td style="color: #FFFFFF; font-weight: bold;">Totals</td>
                        <td></td>
                        <td></td>
                        <td></td>
                        <td></td>
                        <td style="color: #FFFFFF; font-weight: bold;" align="right">$TotalRecords$</td>
                        <td></td>
                    </tr>                    
                </tbody>
            </table>
        </div>
    </div>
</body>
</html>'

DECLARE @vcRowTemplate VARCHAR(MAX) = 
'                    <tr$EvenRow$>
                        <td>$JobID$</td>
                        <td>$EmployerDisplay$</td>
                        <td>$JobDisplay$</td>
                        <td align="right">$ActiveJob$</td>
                        <td align="right">$LastRunDate$</td>
                        <td align="right">$JobRecordCount$</td>
                        <td align="right">$JobRecordPercentChange$</td>
                    </tr>'

DECLARE @vcRows VARCHAR(MAX) = ''
DECLARE @vcBody VARCHAR(MAX) = ''
DECLARE @intRecordNum INT = 1
DECLARE @intRecordCount INT

/****************************************************************
 Copy Previous Data Into Temp Table for Comparison Later
****************************************************************/
SELECT * INTO #tmpPrevious
FROM rptDirtyJobTableRecordDetail

/****************************************************************
 Clear Data
****************************************************************/
TRUNCATE TABLE rptDirtyJobTableRecordDetail

/****************************************************************
 Get a List of Running Jobs
 (Records for these jobs are expected to be present)
****************************************************************/
INSERT INTO @runningJobs
SELECT mapJobsID
FROM mapJobsQueue
WHERE Status IN (SELECT JobRunningStatus FROM mapQueueMonitor)

/****************************************************************
 Build Sql To Count Records 
****************************************************************/
INSERT INTO @sql
SELECT 
	'INSERT INTO rptDirtyJobTableRecordDetail (TableName, mapJobID, RecordCount, RecordCountPercentChange) ' +
	' SELECT ''' + TABLE_NAME + ''' as TableName, ' + 
	'' + COLUMN_NAME + ' as JobID, ' +
	' COUNT(*) as cnt, 0 ' + 
	' FROM ' + TABLE_NAME + ' t WITH (NOLOCK) ' +
	' GROUP BY ' + COLUMN_NAME + 
	' HAVING COUNT(*) > 0'
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_NAME LIKE 'DataIO%' OR TABLE_NAME = 'dwMapRecord8')
	AND TABLE_SCHEMA = 'DBO'
	AND TABLE_NAME NOT IN ('DataIOGeneric_SAVE','DataIOGenericMappingLookup')
	AND COLUMN_NAME IN ('mapJobsID', 'mapJobID')

/****************************************************************
 Execute Each Dynamic Sql Script
****************************************************************/
WHILE(@intRecord <= (SELECT COUNT(*) FROM @sql))
BEGIN
	SELECT @varSql = varSql
	FROM @sql
	WHERE id = @intRecord
	
	EXEC(@varSql)

	SET @intRecord = @intRecord + 1
END

/****************************************************************
 Populate JobLastRunBeginDate and JobLastRunEndDate 
****************************************************************/
;WITH LatestJobRuns AS
(
	SELECT 
		 core.mapJobsID
		,DATEADD(SECOND, -1 * (firstRun.TickCount/1000), firstRun.DataChangeDate) AS LastRunBeginDate
		,lastRun.DataChangeDate AS LastRunEndDate			
	FROM 
	(
		SELECT 
			mapJobsID, 
			RunID, 
			MIN(mapJobsLogID) AS FirstStep, 
			MAX(mapJobsLogID) AS LastStep,
			ROW_NUMBER() OVER(PARTITION BY mapJobsID ORDER BY RunID DESC) RowOrder
		FROM mapJobsLog
		GROUP BY mapJobsID, RunID
	) core
	
		INNER JOIN mapJobsLog firstRun
			ON core.FirstStep = firstRun.mapJobsLogID
		INNER JOIN mapJobsLog lastRun
			ON core.LastStep = lastRun.mapJobsLogID
	WHERE core.RowOrder = 1
)
UPDATE r
SET JobLastRunBeginDate = LastRunBeginDate,
	JobLastRunEndDate = LastRunEndDate
FROM rptDirtyJobTableRecordDetail r
	INNER JOIN LatestJobRuns l
		ON r.mapJobID = l.mapJobsID

/****************************************************************
 Remove Any Records That Are Associated With Running JobIDs
****************************************************************/
DELETE FROM rptDirtyJobTableRecordDetail
WHERE mapJobID IN (SELECT JobId FROM @runningJobs)

/****************************************************************
 Calculate RecordCountPercentChange
****************************************************************/
UPDATE r
SET RecordCountPercentChange =	CASE 
								WHEN ISNULL(t.RecordCount, 0) = 0 THEN 0	
								ELSE CONVERT(DECIMAL(18,4), (ISNULL(r.RecordCount, 0) - t.RecordCount * 1.00)/(t.RecordCount * 1.00))
							END
FROM rptDirtyJobTableRecordDetail r
	FULL JOIN #tmpPrevious t
		ON r.mapJobID = t.mapJobID
		AND r.TableName = t.TableName		
		AND ISNULL(r.JobLastRunBeginDate,'01/01/1900') <> ISNULL(t.JobLastRunBeginDate, '01/01/1900')

/****************************************************************
 Get Summary of Data
****************************************************************/
SELECT *, ROW_NUMBER() OVER (ORDER BY mapJobID) as RowNumber
INTO #tmpData
FROM
(
	SELECT DISTINCT
		r.mapJobID, 	
		SUM(RecordCount) OVER (PARTITION BY r.mapJobID) AS TotalRecords, 
		AVG(r.RecordCountPercentChange * 100.00) OVER (PARTITION BY r.mapJobID) as RecordCountPercentChange,
		ISNULL(CONVERT(varchar, r.JobLastRunBeginDate, 101), '') AS LastRunDate, 
		COALESCE(CONVERT(varchar, mj.ActiveJob), 'No Value - Job Deleted?') as ActiveJob,
		COALESCE('[' + RTRIM(ba.mapBusinessAreaShortName) + '] ' + RTRIM(me.EmployerName),'No Value - Job Deleted?') as Employer,
		COALESCE('[' + RTRIM(it.mapInterfaceTypeName) + '] ' + RTRIM(mj.JobName),'No Value - Job Deleted?') as Job

	FROM rptDirtyJobTableRecordDetail r
		LEFT JOIN mapJobs mj
			ON r.mapJobID = mj.mapJobsID
		LEFT JOIN mapEmployers me
			ON mj.mapEmployersID = me.mapEmployersID
		LEFT JOIN mapInterfaceTypes it
			ON mj.mapInterfaceTypeID = it.mapInterfaceTypeID
		LEFT JOIN mapBusinessAreas ba
			ON it.mapBusinessAreaID = ba.mapBusinessAreaID
) x
ORDER BY mapJobID

/****************************************************************
 Build HTML to Include in Email
****************************************************************/
SET @intRecordCount = (SELECT COUNT(*) FROM #tmpData)

WHILE (@intRecordNum <= @intRecordCount)
BEGIN
	SELECT @vcRows = @vcRows + 
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
			 @vcRowTemplate, '$JobID$', CONVERT(VARCHAR, mapJobID))
			,'$EmployerDisplay$', Employer)
			, '$JobDisplay$', Job)
			, '$ActiveJob$', CONVERT(VARCHAR, ActiveJob))
			, '$LastRunDate$', LastRunDate)
			, '$JobRecordCount$', CONVERT(VARCHAR, TotalRecords))
			, '$JobRecordPercentChange$', CONVERT(VARCHAR, CONVERT(DECIMAL(18,2), RecordCountPercentChange)) + ' %'  )
			, '$EvenRow$', CASE WHEN RowNumber % 2 = 0 THEN ' class="alt"' ELSE '' END) + CHAR(13)
	FROM #tmpData
	WHERE RowNumber = @intRecordNum
	
	SET @intRecordNum = @intRecordNum + 1
END

SELECT @vcBody = REPLACE(REPLACE(@vcBodyTemplate, '$Rows$', @vcRows), '$TotalRecords$', (SELECT CONVERT(VARCHAR, SUM(TotalRecords)) FROM #tmpData))

/****************************************************************
 Update Email Settings
****************************************************************/
UPDATE mapJobsEmailTo
SET Active = CASE WHEN EXISTS(SELECT 1 FROM #tmpData) THEN 1 ELSE 0 END,
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_JobLogic_Monitor_DirtyJobTableRecords'
WHERE mapJobsID = @intJobID

UPDATE mapJobsEmailBody
SET Content = @vcBody
WHERE emailBodyID = 41

/****************************************************************
 Clean Up Temp Tables
****************************************************************/
DROP TABLE #tmpData
DROP TABLE #tmpPrevious
	
END TRY
BEGIN CATCH

		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;