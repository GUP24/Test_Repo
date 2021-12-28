CREATE procedure [STAGE].[sp_get_JobsRegistry_Row_For_Job]
(
	@intJobID int,
	@varKeyValue varchar(255)
)
AS      

/******************************************************************      
Purpose :	This Proc will return the jobs registry row for the 
			specified JobID and KeyValue
			
Authors :	Jeremy Gannaway		06/04/2012

History	:       

exec sp_get_JobsRegistry_Row_For_Job -1, 'RestoreArchiveFromLoadLogID'
*******************************************************************/      

SELECT *
FROM mapJobsRegistry
WHERE mapJobsID = @intJobID
	AND KeyValue = @varKeyValue

RETURN  
  
GO

EXEC DBA.StageToDBO

GO
