CREATE PROCEDURE stage.sp_get_ReportData_CRA_Reports_Monthly_Metrics
(
	@intJobID INT,
	@intClientID INT
)

AS

/*************************************************************************
Purpose :	Returns monthly metrics for SI and ASO reports
Inputs	:	
Returns	:	
Created	:	09/12/2014
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)
DECLARE @vcRegValue varchar(255)

DECLARE @dtRunDate	DATETIME
DECLARE @dtBegin	DATETIME
DECLARE @dtEnd		DATETIME

BEGIN TRY
/*************************************************************************
 Get Override Parameters
*************************************************************************/
--JobRunDate
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT

IF(ISDATE(@vcRegValue) = 1)
	SET @dtRunDate = CONVERT(DATETIME, @vcRegValue)
ELSE
	SET @dtRunDate = GETDATE()

--ReportBeginDate
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ReportBeginDate', @vcRegValue OUTPUT

IF(ISDATE(@vcRegValue) = 1)
	SET @dtBegin = CONVERT(DATETIME, @vcRegValue)
ELSE
	SET @dtBegin = DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtRunDate)-1, 0) 

--ReportEndDate
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ReportEndDate', @vcRegValue OUTPUT

IF(ISDATE(@vcRegValue) = 1)
	SET @dtEnd = CONVERT(DATETIME, @vcRegValue) + '23:59:59.997'
ELSE
	SET @dtEnd = DATEADD(MONTH, DATEDIFF(MONTH, -1, @dtRunDate)-1, -1) + '23:59:59.997'

/*************************************************************************
 Select Report Data
*************************************************************************/
SELECT ReportType, RecipientType, COUNT(*) AS ReportCount, CONVERT(VARCHAR, @dtBegin, 121) as ReportBeginDate, CONVERT(VARCHAR, @dtEnd, 121) as ReportEndDate
FROM 
(
	SELECT 
		CASE 
			WHEN Adhoc = 1 THEN 'SI-Report - Adhoc' 
			ELSE 'SI-Report - Automated' 
		END AS ReportType, 
		CASE 
			WHEN Adhoc = 1 THEN 'Internal' 
			ELSE CASE 
					WHEN EmailAddress LIKE '%unum.com' THEN 'Internal' 
					ELSE 'External' 
				 END 
		END AS RecipientType
	FROM mapSiReportAuditLog al
		INNER JOIN 
		(
			SELECT mapSiReportConfigID, mapSiReportRecipientID, Adhoc, ROW_NUMBER() OVER (PARTITION BY mapSiReportConfigID ORDER BY DataChangeDate DESC) AS rn
			FROM mapSiReportConfigHistory
			WHERE DataChangeDate < @dtEnd
		) rc 
			ON al.mapSiReportConfigID = rc.mapSiReportConfigID 
			AND rc.rn = 1
		LEFT JOIN 
		(
			SELECT mapSiReportRecipientID, EmailAddress, ROW_NUMBER() OVER (PARTITION BY mapSiReportRecipientID ORDER BY DataChangeDate DESC) AS rn
			FROM mapSiReportRecipientHistory
			WHERE DataChangeDate < @dtEnd
		) rr 
			ON rc.mapSiReportRecipientID = rr.mapSiReportRecipientID 
			AND rr.rn = 1
	WHERE ExecutionStartTime BETWEEN @dtBegin AND @dtEnd 
		AND ExecutionEndTime IS NOT NULL
) x
GROUP BY ReportType, RecipientType

UNION

SELECT 'ASO Banking - Automated' AS ReportType, RecipientType, COUNT(*) AS ReportCount, CONVERT(VARCHAR, @dtBegin, 121) as ReportBeginDate, CONVERT(VARCHAR, @dtEnd, 121) as ReportEndDate
FROM (
	SELECT DISTINCT 
		RunID, 
		CASE 
			WHEN EmailAddress LIKE '%unum.com' THEN 'Internal' 
			ELSE 'External' 
		END AS RecipientType, EmailAddress
	FROM mapJobsLog mjl
		INNER JOIN mapJobs mj 
			ON mjl.mapJobsID = mj.mapJobsID
		INNER JOIN 
		(
			SELECT *, ROW_NUMBER() OVER (PARTITION BY EmailAddress ORDER BY DataChangeDate DESC) rn
			FROM mapJobsEmailToHistory
			WHERE mapJobsID IN (SELECT mapJobsID FROM mapJobs WHERE mapEmployersID = 300) AND DataChangeDate < @dtEnd
		) em 
			ON em.mapJobsID = mj.mapJobsID 
			AND em.rn = 1 
			AND em.Active = 1 
			AND em.eeEmailTypesID = 6
	WHERE mj.mapEmployersID = 300 
		AND mjl.DataChangeDate BETWEEN @dtBegin AND @dtEnd
	) x
GROUP BY RecipientType
ORDER BY ReportType DESC, RecipientType DESC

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
