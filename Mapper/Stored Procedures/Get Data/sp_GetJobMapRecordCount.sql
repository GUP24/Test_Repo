CREATE PROCEDURE [dbo].[sp_GetJobMapRecordCount]                            
      (                                
       @intJobID      as int,   
       @bDisplayTableList as BIT,   
       @intRecordCount as int OUTPUT                       
      )                                
                              
                              
AS             
SET NOCOUNT ON                        
                              
/******************************************************************                              
Purpose : This Proc will count the number of table rows in a job                    
                            
Returns : The number of table rows in a job                             
                              
Authors : Patrick Killalea 04/May/2011                              
                                
History:  Patrick Killalea 07/June/2011                              
          Added 'Insert mapFieldFormats Counts' which will include mapFieldFormats tables on the count                          
                              
Notes:    NA                            
                              
*******************************************************************/                              
                              
                              
    
DECLARE @recordCount int    
DECLARE @recordPosition int    
DECLARE @dSQL varchar(8000)    
    
    
CREATE TABLE #tmpMapTables    
(    
 recordPosition int identity(1,1),    
 TName varchar(100),    
 TCol varchar(100),    
 Records int,     
)    
    
--Get mapxxx tables that have a mapJobID or mapJobsID    
INSERT INTO #tmpMapTables (TName, TCol, Records)    
SELECT sys.objects.name, sys.columns.name, 0    
    FROM sys.objects     
    JOIN sys.columns ON sys.objects.object_ID = sys.columns.object_ID    
--    JOIN systypes ON sys.columns.xtype=sys.types.xtype    
   WHERE sys.objects.type='U'    
 AND sys.objects.schema_id = 1    
 
 AND (sys.objects.name LIKE 'map%'
	 OR sys.objects.name LIKE 'Conversion'
	 OR sys.objects.name LIKE 'carVWBCCP'
	 OR sys.objects.name LIKE 'carJSLPayCycle'
	 OR sys.objects.name LIKE 'carGLTC' 
 )
 AND (sys.columns.name = 'mapJobID' or sys.columns.name = 'mapJobsID')     
 AND sys.objects.name NOT LIKE '%history'   
 AND sys.objects.name NOT IN     
  ('mapJobsQueue','mapJobsLog','mapDataProcessorMonitor','mapSyncLog',    
  'mapJobsRecent','mapSyncErrorRules','mapSSISLogs',    
  'mapFileCreatorTmp','mapLogChanges','mapJobsRunPrefs',    
  'mapJobsManualSteps','mapExecuteStatements','mapErrors',    
  'mapBusinessRulePerf','mapJobsArchiveLog','mapFileLoadLog',
  'mapJobsEmailRequests')   
    
ORDER BY sys.objects.name,sys.columns.column_id
    
SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpMapTables    
    
--Loop through each table and get record counts    
WHILE (@recordPosition <= @recordCount)    
BEGIN    
 SET @dSQL = 'UPDATE #tmpMapTables SET Records = (SELECT Count(*) FROM [$tbl$] WHERE $mapID$ = ' + CONVERT(varchar, @intJobID) + ') FROM #tmpMapTables WHERE TName = ''$tbl$'''    
 SET @dSQL = REPLACE(@dSQL, '$tbl$', (SELECT TName FROM #tmpMapTables WHERE recordPosition = @recordPosition))    
 SET @dSQL = REPLACE(@dSQL, '$mapID$', (SELECT TCol FROM #tmpMapTables WHERE recordPosition = @recordPosition))    
 EXEC (@dSQL)    
    
 SET @recordPosition = @recordPosition + 1    
END    

--Insert mapFieldFormats Counts
INSERT INTO #tmpMapTables (TName, TCol, Records)    
SELECT 'mapFieldFormats', 
       NULL, 
      (SELECT COUNT(*) 
       FROM mapJobsFileFormats mjff
           INNER JOIN mapFieldFormats mff
                  ON mjff.mapFileFormatsID = mff.mapFileFormatsID
      WHERE mjff.mapJobsID = @intJobID
            AND mjff.mapJobsID = (SELECT MIN(mapJobsID) FROM mapJobsFileFormats where mapFileFormatsID = mjff.mapFileFormatsID))
 
    
--Display record counts    
  
SET @intRecordCount = (SELECT SUM(Records) FROM #tmpMapTables)    
  
IF (@bDisplayTableList = 1)  
BEGIN  
SELECT TName, Records FROM #tmpMapTables
ORDER BY TName ASC
END  
  
SELECT @intRecordCount AS 'Total Count'  
    
DROP TABLE #tmpMapTables    


go
dba.stagetodbo
go
