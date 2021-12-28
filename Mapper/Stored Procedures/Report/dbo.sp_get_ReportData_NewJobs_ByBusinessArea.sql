CREATE PROCEDURE stage.sp_get_ReportData_NewJobs_ByBusinessArea
(
	@varPresetPeriod VARCHAR(25),
	@varBusinessAreas VARCHAR(1000),
	@dtBegin DATE,
	@dtEnd DATE,
	@dtBeginPrev DATE,
	@dtEndPrev DATE,
	@bitCompareLastYear BIT,
	@bitComparePreviousPeriod BIT
)

AS

/*************************************************************************
Purpose :	
Inputs	:	
Returns	:	
Created	:	09/07/2014
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @varGrouping VARCHAR(10)

BEGIN TRY
/*************************************************************************
 Get Job IDs
*************************************************************************/

CREATE TABLE #tmpJobs (mapJobsID INT, FirstRunDate DATETIME, mapBusinessAreaID INT, mapBusinessAreaName varchar(50))

INSERT INTO #tmpJobs (mapJobsID, FirstRunDate, mapBusinessAreaID)
SELECT mjl.mapJobsID, mjl.FirstRunDate, it.mapBusinessAreaID
FROM (SELECT DISTINCT mapJobsID, MIN(DataChangeDate) as FirstRunDate
	  FROM mapJobsLog
	  GROUP BY mapJobsID) mjl
	LEFT JOIN mapJobs mj
		ON mjl.mapJobsID = mj.mapJobsID
	LEFT JOIN mapInterfaceTypes it
		ON ISNULL(mj.mapInterfaceTypeID, -1) = it.mapInterfaceTypeID
WHERE it.mapBusinessAreaID in (SELECT CONVERT(INT, items) FROM Split(@varBusinessAreas, ','))

CREATE NONCLUSTERED INDEX IDX_1 ON #tmpJobs (mapJobsID ASC)

UPDATE t
SET mapBusinessAreaName = ba.mapBusinessAreaName
FROM #tmpJobs t
	INNER JOIN mapBusinessAreas ba
		ON t.mapBusinessAreaID = ba.mapBusinessAreaID

/*************************************************************************
 Prepare temp table
*************************************************************************/
CREATE TABLE #tmp
(
	rn INT IDENTITY(1,1),
	DisplayGroup VARCHAR(50),
	GroupValue INT,
	RunCount INT DEFAULT(0),
	RunCountLastYear INT DEFAULT(0),
	RunCountPrevious INT DEFAULT(0),
	AggregateCode VARCHAR(20) DEFAULT('')
);

CREATE NONCLUSTERED INDEX IDX_1 ON #tmp (GroupValue)

/*************************************************************************
 Get Report Data
*************************************************************************/

INSERT INTO #tmp (DisplayGroup, GroupValue, RunCount)
SELECT mapBusinessAreaName, mapBusinessAreaID, COUNT(*) as RunCount
FROM #tmpJobs		
WHERE CONVERT(DATE, FirstRunDate) >= CONVERT(DATE, @dtBegin)
	AND CONVERT(DATE, FirstRunDate) <= CONVERT(DATE, @dtEnd)
GROUP BY mapBusinessAreaID, mapBusinessAreaName
ORDER BY RunCount DESC

IF (@bitCompareLastYear = 1)
UPDATE t
SET RunCountLastYear = x.RunCount
FROM #tmp t
	INNER JOIN
	(		
		SELECT mapBusinessAreaName, mapBusinessAreaID, COUNT(*) as RunCount
		FROM #tmpJobs
		WHERE CONVERT(DATE, FirstRunDate) >= DATEADD(yy, -1, CONVERT(DATE, @dtBegin)) 
				AND CONVERT(DATE, FirstRunDate) <= DATEADD(yy, -1, CONVERT(DATE, @dtEnd))
		GROUP BY mapBusinessAreaID, mapBusinessAreaName
	) x
		ON t.GroupValue = x.mapBusinessAreaID

IF (@bitComparePreviousPeriod = 1)
UPDATE t
SET RunCountPrevious = x.RunCount
FROM #tmp t
	INNER JOIN
	(		
		SELECT mapBusinessAreaName, mapBusinessAreaID, COUNT(*) as RunCount
		FROM #tmpJobs
		WHERE CONVERT(DATE, FirstRunDate) >= CONVERT(DATE, @dtBeginPrev) 
				AND CONVERT(DATE, FirstRunDate) <= CONVERT(DATE, @dtEndPrev)
		GROUP BY mapBusinessAreaID, mapBusinessAreaName
	) x
		ON t.GroupValue = x.mapBusinessAreaID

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
