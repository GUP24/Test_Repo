CREATE PROCEDURE stage.sp_Event_Campera_Billing_Engine    
(   
	@intClientID int, 
	@intJobID    int
)    
    
AS
    
/******************************************************************    
Purpose :	This Proc will clear the WaitingOnEvent flag for jobs in 
			mapJobsQueue when the Campera Billing Engine completes 
			(mapEventID = 6).		
    
Authors	:	Jeremy Gannaway  06/13/2013
    
History	:	
  
Notes	:	
*******************************************************************/    
SET NOCOUNT ON

DECLARE @intError			int    
DECLARE @varMessage			varchar(2000)    
DECLARE @varSPName			varchar(100)    
DECLARE @varLogMsg			varchar(255)    
DECLARE	@vcRegValue			varchar(255)

DECLARE @intEventID			int = 6

BEGIN TRY

/******************************************************************  
  Get JobQueueIDs that will be modified 
*******************************************************************/  

SELECT mapJobsQueueID INTO #tmpIDs
FROM mapJobsQueue
WHERE WaitingOnEvent = 1
	AND mapEventID = @intEventID
	AND DATEPART(MONTH, CONVERT(DATETIME, ScheduledDate)) = DATEPART(MONTH, GETDATE())
	AND DATEPART(YEAR, CONVERT(DATETIME, ScheduledDate)) = DATEPART(YEAR, GETDATE())
 
/******************************************************************  
  Update mapFileCreator SQLStatement
  
  Create SQL query that selects the jobs that will have the 
  WaitingOnEvent flag cleared. Then insert into the SQLStatement 
  column in mapFileCreator. This will create a file containing the 
  jobs that were affected.
*******************************************************************/   
  
SET  @varLogMsg = 'Update mapFileCreator SQLStatement'    

DECLARE @sqlHeader VARCHAR(200), @sql VARCHAR(8000)
SET @sqlHeader = 'SELECT ''JobID'',''JobName'',''ScheduledDate'',''ScheduledTime'';'

SELECT @sql = COALESCE(@sql + CHAR(13) + CHAR(10) + ' UNION ' + CHAR(13) + CHAR(10), '') 
	+ 'SELECT '''
	+ CONVERT(VARCHAR, mj.mapJobsID) + ''' , ''' 
	+ mj.JobName + ''' , ''' 
	+ mjq.ScheduledDate + ''' , ''' 
	+ mjq.ScheduledTime + ''' ' 
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID
	INNER JOIN mapJobs mj
		ON mjq.mapJobsID = mj.mapJobsID

IF (@sql IS NOT NULL) 
	SET @sql = @sqlHeader + CHAR(13) + CHAR(10) + CHAR(13) + CHAR(10) + @sql
ELSE
	SET @sql = @sqlHeader

UPDATE mfc
SET SqlStatement = @sql,
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_Campera_Billing_Engine'
FROM mapFileCreator mfc
WHERE mapJobsID = @intJobID
	AND ProcessOrder = 1

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
  
/******************************************************************  
  Clear WaitingOnEvent Flag  
*******************************************************************/   
  
SET  @varLogMsg = 'Clear WaitingOnEvent Flag'   
  
UPDATE mjq
SET WaitingOnEvent = 0,
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_Campera_Billing_Engine'
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID

DROP TABLE #tmpIDs
    
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
      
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
