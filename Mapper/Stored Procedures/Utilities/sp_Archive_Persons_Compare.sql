CREATE PROCEDURE [dbo].[sp_Archive_Persons_Compare]                                                
      (                                                
       @OldLog    as int,                                                
       @NewLog      as int,                                                
       @intJobID  as int                                            
      )                                                
                                                
                                                
AS    
  
--EXEC DBA.STAGETODBO  
  
/******************************************************************                                                
Purpose : This SP is used to look at 2 archive runs and compare them with the goal of showing Persons exclusive to one run                                         
                                                
Returns : None                                                
                                                
Authors : Patrick Killalea 13/Feb/2013                                                
                                                
History:                                                
                                                
Notes:                             
                                            
                                                
*******************************************************************/     
  
  
--DECLARE @OldLog INT  
--DECLARE @NewLog INT  
--DECLARE @intJobID INT  
  
--SET @OldLog = 150044 --Previous run's log ID  
--SET @NewLog = 151223 --Current run's log ID  
--SET @intJobID = 689 --JobID  
  
/*************************************************************************    
  View the jobs output   
*************************************************************************/    
  
--SELECT *  
--FROM DataOutPERAC05UnumESO  
--WHERE mapJobsID = @intJobID  
--AND  ActionFlag IS NOT NULL  
--AND  ErrorFlag  IS NULL  
--ORDER BY EELastName ASC  
  
/*************************************************************************    
  Count the archive records / Find Archive ID's  
*************************************************************************/    
  
--SELECT mapFileLoadLogID,COUNT(RecordID)  
--FROM ArchiveDataOutPERAC05UnumESOHistory  
--WHERE mapJobsID = @intJobID  
--GROUP BY mapFileLoadLogID  
--ORDER BY mapFileLoadLogID  
  
/*************************************************************************    
  Create temp table to store old personIDs  
*************************************************************************/    
  
CREATE TABLE #tempS20old (PersonsID INT)  
INSERT INTO #temps20old   
SELECT PersonsID FROM ArchiveDataOutPERAC05UnumESOHistory  
WHERE mapFileLoadLogID = @OldLog  
AND mapJobsID = @intJobID  
  
/*************************************************************************    
  Delete from temp table where match exists  
*************************************************************************/    
  
DELETE FROM #tempS20old  
WHERE PersonsID IN (SELECT personsID FROM ArchiveDataOutPERAC05UnumESOHistory WHERE mapFileLoadLogID = @NewLog)   
  
/*************************************************************************    
  Find out personids exclusive to old table   
*************************************************************************/    
  
SELECT * FROM #tempS20old

go
dba.stagetodbo
go
