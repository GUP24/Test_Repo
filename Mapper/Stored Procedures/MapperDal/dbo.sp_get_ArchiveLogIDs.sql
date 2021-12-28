CREATE PROCEDURE stage.sp_get_ArchiveLogIDs
(
	@intJobID int
)
AS  
  
/******************************************************************  
Purpose	:	This Proc will get the RunLogIDs and their corresponding
			ArchiveLogIDs

Inputs  :	@intJobID - mapJobsID to filter results on
    
Returns :	
  
Authors :	Jeremy Gannaway		06/03/2012  
  
History	:    
 
Notes	:  

*******************************************************************/  
SELECT l.mapFileLoadLogID RunLogID, MAX(l.DataChangeDate) Date, l.TestMode, ISNULL(mfll.ArchiveFileLoadLogID,-1) ArchiveLogID
FROM mapJobsLog l
	LEFT JOIN mapFileLoadLog mfll 
		ON mfll.mapFileLoadLogID = l.[mapFileLoadLogID]	
WHERE l.mapJobsID = @intJobID
	AND l.mapFileLoadLogID IS NOT NULL
GROUP BY l.mapFileLoadLogID, l.TestMode, mfll.ArchiveFileLoadLogID
ORDER BY Date DESC

GO

EXEC	dba.StageToDBO

GO