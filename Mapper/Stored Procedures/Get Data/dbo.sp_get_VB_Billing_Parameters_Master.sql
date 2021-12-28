CREATE PROCEDURE stage.sp_get_VB_Billing_Parameters_Master
(	
	@intJobID int,        
	@intClientID int,
	@bitClearData int = 1
)

AS


/******************************************************************
Purpose :	This Proc will get all the jobs

Inputs  :   			

Returns :   None

Authors :	Jeremy Gannaway		08/02/2012

History:

Notes:

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_VB_Billing_Parameters @intJobID, @intClientID

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

BEGIN TRY
/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET @intJobRunLogID	= @vcRegValue

/******************************************************************
  Get Job Parameters
*******************************************************************/
SET @varLogMsg = 'Get Job Parameters'

SELECT DISTINCT v.mapJobID, mj.mapEmployersID, v.GroupID, mjr.Value as Frequency INTO #tmpParms
FROM mapJobVBGroup v
	INNER JOIN mapJobs mj
		ON v.mapJobID = mj.mapJobsID
	INNER JOIN mapEmployers me
		ON mj.mapEmployersID = mj.mapEmployersID
	INNER JOIN mapJobsRegistry mjr
		ON mjr.mapJobsID = v.mapJobID
		AND mjr.KeyValue = 'VBViewFrequencyCode'
WHERE v.Active = 1
	AND me.EmployerName LIKE 'VB%'

/******************************************************************
  Select Parameters
*******************************************************************/
SET @varLogMsg = 'Select Parameters'

SELECT	mapJobID, 
		mapEmployersID, 
		'''' + LTRIM(RTRIM(Frequency)) + '''', 
		GroupIDs = '''' + REPLACE ((SELECT RTRIM(LTRIM(t2.GroupID)) as 'data()'
							 FROM #tmpParms t2
							 WHERE t1.mapJobID = t2.mapJobID
							 FOR XML PATH ( '' ) ), ' ', ''',''') + ''''
FROM #tmpParms t1
GROUP BY t1.mapJobID, t1.mapEmployersID, t1.Frequency

/******************************************************************
  Clear Loading Tables
*******************************************************************/
IF(@bitClearData = 1)
BEGIN
	DELETE 
	FROM volDmCaseCustomizationChange
	WHERE mapJobID IN (SELECT DISTINCT mapJobID FROM #tmpParms)

	DELETE 
	FROM volDmPolicyCurrent
	WHERE mapJobID IN (SELECT DISTINCT mapJobID FROM #tmpParms)
END

DROP TABLE #tmpParms

END TRY
BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
