CREATE PROCEDURE stage.sp_get_ReportData_JobsRun_OverTime
(
	@varPresetPeriod VARCHAR(25),
	@varBusinessAreas VARCHAR(1000),
	@dtBegin DATE,
	@dtEnd DATE,
	@dtBeginPrev DATE,
	@dtEndPrev DATE,
	@bitCompareLastYear BIT,
	@bitComparePreviousPeriod BIT,
	@intDataPointLimit INT
)

AS

/*************************************************************************
Purpose :	
Inputs	:	
Returns	:	
Created	:	07/03/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @varGrouping VARCHAR(10)

BEGIN TRY
/*************************************************************************
 Get Job IDs
*************************************************************************/

CREATE TABLE #tmpJobs (mapJobsID INT)

INSERT INTO #tmpJobs
SELECT mjl.mapJobsID
FROM (SELECT DISTINCT mapJobsID
	  FROM mapJobsLog) mjl
	LEFT JOIN mapJobs mj
		ON mjl.mapJobsID = mj.mapJobsID
	LEFT JOIN mapInterfaceTypes it
		ON ISNULL(mj.mapInterfaceTypeID, -1) = it.mapInterfaceTypeID
WHERE it.mapBusinessAreaID in (SELECT CONVERT(INT, items) FROM Split(@varBusinessAreas, ','))

CREATE NONCLUSTERED INDEX IDX_1 ON #tmpJobs (mapJobsID ASC)

/*************************************************************************
 Determine Grouping
*************************************************************************/
SELECT @varGrouping = 
CASE 
	WHEN DATEDIFF(DD, @dtBegin, @dtEnd) + 1 <= @intDataPointLimit THEN 'days'
	WHEN DATEDIFF(MM, @dtBegin, @dtEnd) + 1 <= @intDataPointLimit THEN 'months'
	ELSE 'years' 
END

/*************************************************************************
 Prepare temp table
*************************************************************************/
CREATE TABLE #tmp
(
	rn INT IDENTITY(1,1),
	DisplayGroup VARCHAR(20),
	GroupValue DATE,
	GroupValuePrevious DATE,
	RunCount INT DEFAULT(0),
	RunCountLastYear INT DEFAULT(0),
	RunCountPrevious INT DEFAULT(0),
	AggregateCode VARCHAR(20) DEFAULT('')
);

CREATE NONCLUSTERED INDEX IDX_1 ON #tmp (GroupValue)

IF (@varGrouping = 'days')
BEGIN

	WITH DateSequence( dt, dt2 ) AS
	(
		SELECT @dtBegin, @dtBeginPrev
		UNION ALL
		SELECT CASE WHEN dt < @dtEnd THEN DATEADD(DD, 1, dt) END , CASE WHEN dt2 < @dtEndPrev THEN DATEADD(DD, 1, dt2) END
		FROM DateSequence
		WHERE dt < @dtEnd OR dt2 < @dtEndPrev
	)
	
	INSERT INTO #tmp (DisplayGroup, GroupValue, GroupValuePrevious)
	SELECT 
		DATENAME(MM, dt) + ' ' + CONVERT(VARCHAR, DATEPART(dd, dt)) + ', ' + CONVERT(VARCHAR, DATEPART(yy, dt)),
		CONVERT(DATE, dt),
		CONVERT(DATE, dt2)
	FROM DateSequence
	ORDER BY dt
	OPTION (MAXRECURSION 0)	
END
ELSE IF (@varGrouping = 'months')
BEGIN

	WITH DateSequence( dt, dt2 ) AS
	(
		SELECT DATEADD(dd,-(DAY(@dtBegin)-1),@dtBegin), DATEADD(dd,-(DAY(@dtBeginPrev)-1),@dtBeginPrev)
		UNION ALL
		SELECT DATEADD(mm, 1, dt), DATEADD(MM, 1, dt2)
		FROM DateSequence
		WHERE dt < DATEADD(dd,-(DAY(@dtEnd)-1),@dtEnd)
	)
	
	INSERT INTO #tmp (DisplayGroup, GroupValue, GroupValuePrevious)
	SELECT 
		DATENAME(MM, dt) + ' ' + CONVERT(VARCHAR, DATEPART(yy, dt)),	
		CONVERT(DATE, dt),
		CONVERT(DATE, dt2)
	FROM DateSequence
	ORDER BY dt
	OPTION (MAXRECURSION 0)	
END
ELSE IF (@varGrouping = 'years')
BEGIN
	
	WITH DateSequence( dt, dt2 ) AS
	(
		SELECT DATEADD(YEAR, DATEDIFF(YEAR, 0, @dtBegin), 0), DATEADD(YEAR, DATEDIFF(YEAR, 0, @dtBeginPrev), 0)
		UNION ALL
		SELECT DATEADD(yy, 1, dt), DATEADD(yy, 1, dt2)
		FROM DateSequence
		WHERE dt < DATEADD(YEAR, DATEDIFF(YEAR, 0, @dtEnd), 0)
	)
	
	INSERT INTO #tmp (DisplayGroup, GroupValue, GroupValuePrevious)
	SELECT 
		CONVERT(VARCHAR, DATEPART(yy, dt)), 
		CONVERT(DATE, dt),
		CONVERT(DATE, dt2)
	FROM DateSequence
	ORDER BY dt
	OPTION (MAXRECURSION 0)
END

/*************************************************************************
 Get Report Data
*************************************************************************/
UPDATE t
SET RunCount = y.RunCount
FROM #tmp t
	INNER JOIN
	(
		SELECT RunDay, COUNT(*) as RunCount
		FROM
		(
			SELECT
				 RunID
				,mjl.mapJobsID
				,mjl.mapJobsQueueID
				,MIN(CONVERT(DATE, 
				 CASE @varGrouping
					WHEN 'days' THEN DataChangeDate
					WHEN 'months' THEN DATEADD(dd,-(DAY(DataChangeDate)-1),DataChangeDate)
					WHEN 'years' THEN DATEADD(YEAR, DATEDIFF(YEAR, 0, DataChangeDate), 0)
				 END)) as RunDay
			FROM mapJobsLog mjl
				INNER JOIN #tmpJobs t
					ON mjl.mapJobsID = t.mapJobsID
			WHERE CONVERT(DATE, DataChangeDate) >= @dtBegin 
				AND CONVERT(DATE, DataChangeDate) <= @dtEnd
			GROUP BY RunID, mjl.mapJobsID, mjl.mapJobsQueueID
		) x
		Group BY RunDay
	) y
	ON t.GroupValue = y.RunDay

IF (@bitCompareLastYear = 1)
UPDATE t
SET RunCountLastYear = y.RunCount
FROM #tmp t
	INNER JOIN
	(
		SELECT DATEADD(yy, 1, RunDay) as RunDay, COUNT(*) as RunCount
		FROM
		(
			SELECT
				 RunID
				,mjl.mapJobsID
				,mjl.mapJobsQueueID
				,MIN(CONVERT(DATE, 
				 CASE @varGrouping
					WHEN 'days' THEN DataChangeDate
					WHEN 'months' THEN DATEADD(dd,-(DAY(DataChangeDate)-1),DataChangeDate)
					WHEN 'years' THEN DATEADD(YEAR, DATEDIFF(YEAR, 0, DataChangeDate), 0)
				 END)) as RunDay
			FROM mapJobsLog mjl
				INNER JOIN #tmpJobs t
					ON mjl.mapJobsID = t.mapJobsID
			WHERE CONVERT(DATE, DataChangeDate) >= DATEADD(yy, -1, @dtBegin) 
				AND CONVERT(DATE, DataChangeDate) <= DATEADD(yy, -1, @dtEnd)
			GROUP BY RunID, mjl.mapJobsID, mjl.mapJobsQueueID
		) x
		GROUP BY RunDay
	) y
	ON t.GroupValue = y.RunDay

IF (@bitComparePreviousPeriod = 1)
UPDATE t
SET RunCountPrevious = b.RunCount
FROM #tmp t
	INNER JOIN
	(
		SELECT RunDay, COUNT(*) as RunCount
		FROM
		(
			SELECT
				 RunID
				,mjl.mapJobsID
				,mjl.mapJobsQueueID
				,MIN(CONVERT(DATE, 
				 CASE @varGrouping
					WHEN 'days' THEN DataChangeDate
					WHEN 'months' THEN DATEADD(dd,-(DAY(DataChangeDate)-1),DataChangeDate)
					WHEN 'years' THEN DATEADD(YEAR, DATEDIFF(YEAR, 0, DataChangeDate), 0)
				 END)) as RunDay
			FROM mapJobsLog mjl
				INNER JOIN #tmpJobs t
					ON mjl.mapJobsID = t.mapJobsID
			WHERE CONVERT(DATE, DataChangeDate) >= @dtBeginPrev 
				AND CONVERT(DATE, DataChangeDate) <= @dtEndPrev
			GROUP BY RunID, mjl.mapJobsID, mjl.mapJobsQueueID
		) a
		GROUP BY RunDay
	) b
	ON t.GroupValuePrevious = b.RunDay

/*************************************************************************
 Mark Greatest Change
*************************************************************************/
UPDATE t
SET AggregateCode = '*'
FROM #tmp t
	INNER JOIN
	(
		SELECT TOP 1 t2.RunCount - t1.RunCount as Change, t1.DisplayGroup
		FROM #tmp t1
			INNER JOIN #tmp t2
				ON t1.rn = t2.rn - 1
		ORDER BY ABS(t2.RunCount - t1.RunCount) DESC
	) c
	ON t.DisplayGroup = c.DisplayGroup
	
UPDATE t
SET AggregateCode = '**'
FROM #tmp t
	INNER JOIN
	(
		SELECT TOP 1 t2.RunCount - t1.RunCount as Change, t2.DisplayGroup
		FROM #tmp t1
			INNER JOIN #tmp t2
				ON t1.rn = t2.rn - 1
		ORDER BY ABS(t2.RunCount - t1.RunCount) DESC
	) c
	ON t.DisplayGroup = c.DisplayGroup

/*************************************************************************
 Return Data
*************************************************************************/
SELECT *
FROM #tmp
ORDER BY rn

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
