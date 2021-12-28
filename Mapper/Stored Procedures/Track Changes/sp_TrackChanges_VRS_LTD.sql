CREATE PROCEDURE [STAGE].[sp_TrackChanges_VRS_LTD]                                      
        (                                        
          @intClientID   as int,                                         
          @intJobID    as int,                                            
          @intJobRunLogID  as int,                                        
          @intTestMode   as int,                                        
          @intAuditMode   as int,                                    
          @intTrackChanges  as int                                             
        )                                        
                                      
                                      
AS                                      
    --EXEC DBA.STAGETODBO                                
/******************************************************************                                      
Purpose : This Proc will perform post-track change logic to the                                     
   VRS LTD                                   
                                      
Inputs  :   ClientID                                      
   JobID                                      
   LoadLogID                                      
   TestMode                                      
   AuditMode                                      
   TrackChanges                                     
                                      
Returns :   None                                      
                                      
Authors : Patrick Killalea   03/28/2012                                    
                                      
History:                                       
                                      
Notes:                                       
                                    
Example: EXEC dbo.[sp_TrackChanges_VRS_LTD] @intClientID=20019,                                     
              @intJobID=1993,                                     
              @intJobRunLogID =-1,                                    
              @intTestMode=0,                                    
              @intAuditMode=0,                                    
              @intTrackChanges=1                                    
                                                  
*******************************************************************/                                      
                                      
DECLARE @intError   int                                      
DECLARE @varMessage   varchar(2000)                                      
DECLARE @varSPName   varchar(100)                                      
DECLARE @varLogMsg   varchar(255)                                    
 DECLARE @vcRegValue   varchar(255)                    
                   
 DECLARE @dtPayStart   datetime                                            
DECLARE @dtPayEnd   datetime                                            
DECLARE @runDate   datetime                      
                  
                                   
SET  @varSPName = 'sp_TrackChanges_VRS_LTD'                                  
                  
                  
                  
                  
                  
/******************************************************************                                            
  Set Run Date                                            
*******************************************************************/                                             
SET @varLogMsg = 'Set Run Date'                                             
                                            
EXEC sp_mapGetDBRegValue @intClientID,                                             
       @intJobID,                                             
       'JobRunDate',                                            
      @vcRegValue OUTPUT                                 
                                                   
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                            
BEGIN                                            
 SET @runDate = CAST(GETDATE() AS DATE)                                         
END                                            
ELSE                                            
BEGIN                                         
 SET @runDate = CONVERT(date, @vcRegValue)                                            
END            
                                            
SET @vcRegValue = NULL                                            
                                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                             
            IF @@ERROR != 0             
 BEGIN                                              
  SET @intError = 1                                              
  GOTO ERRORHANDLER                                              
 END                               
                                          
/******************************************************************                                          
  Get Reporting Period Dates                                      
*******************************************************************/                                          
                                           
SET @varLogMsg = 'Get Reporting Period Dates'                                           
                                          
SET @vcRegValue = NULL                                          
                                          
SET @dtPayStart = DATEADD(dd,-(DAY(DATEADD(mm,1,@runDate))-1),DATEADD(mm,-1,@runDate))                                         
SET @dtPayEnd = DATEADD(dd, -DAY(DATEADD(m,1,@runDate)), DATEADD(m,0,@runDate))                                           
                                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                           
                                          
                  
                                
/*************************************************************************                                          
  Add 01 Term Records                                       
*************************************************************************/                                 
                  
                  
SET @varLogMsg = 'ADD 01 Term Records'                    
                  
UPDATE DataIOGenericBAS                    
   SET mapDataChangeDate = GetDate()                    
      ,mapJobID = @intJobID                    
      ,mapJobRunLogID = @intJobRunLogID                    
      ,mapDirectionFlag = '0'                    
      ,mapClientID = @intClientID                    
      ,mapRecordType = 'TERMS'                    
      ,KeyField3 = '01'                    
      ,Field1 =  'B'                    
      ,Field2 =  '30001'                    
      ,Field3=CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2)                      
      ,Field4 =  REPLACE(ME.SSN,'-','')                    
      ,Field5 =  NULL                    
      ,Field6 =  '01'                    
      ,Field7 =  UPPER(ME.Address1)                    
      ,Field8 =  UPPER(ME.Address2)                    
      ,Field9 =  UPPER(ME.City)                    
      ,Field10 =  ME.State                     
      ,Field11 =  LEFT(ME.Zip,5)                    
      ,Field12 =  SUBSTRING(ME.Zip,6,4)                    
FROM DataIOGenericBAS GEN                                
INNER JOIN DataIOMember ME                                            
  ON GEN.KeyField1= ME.MemberID                                           
  AND GEN.mapJobID = ME.mapJobID                     
                       
WHERE ME.mapJobID = @intJobID                                
AND ME.mapErrorCode IS NULL                                
AND GEN.mapActionCode = 'T'                      
                    
                                 
                  
                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
              
                                
                                
                                
/*************************************************************************                                          
  Add 40 Change Records                                       
*************************************************************************/                                 
                  
                  
SET @varLogMsg = 'Add 40 Change Records     '                    
                               
  INSERT INTO DataIOGenericBAS                                           
 (            
  [mapJobID]                                                      
 ,[mapJobRunLogID]                                               
 ,[mapDirectionFlag]                                                      
 ,[mapSystemID]                                                      
 ,[mapClientID]                                                      
 ,[mapRecordType]                                                      
 ,[mapActionCode]                                                      
 ,[mapErrorCode]                                     
 ,[KeyField1]                              
 ,[KeyField2]                                                      
 ,[KeyField3]                                                      
 ,[Field1]                                          
 ,[Field2]                                          
 ,[Field3]                                          
 ,[Field4]                                          
 ,[Field5]                                          
 ,[Field6]                     
 ,[Field7]                                          
 ,[Field8]                                          
 ,[Field9]                                       
 ,[Field10]                                          
 ,[Field11]                                          
 ,[Field12]                                          
 ,[Field13]                               
 ,[Field14]                                          
 ,[Field15]                                     
 ,[Field16]                 
                                        
                                          
)                                                      
(SELECT DISTINCT                                        
  @intJobID       -- [mapJobID]                                                      
 ,@intJobRunLogID        -- [mapJobRunLogID]                                                      
 ,0            -- [mapDirectionFlag]                                                      
 ,Gen.mapSystemID         -- [mapSystemID]                                   
 ,@intClientID         -- [mapClientID]                                                      
 ,'40'           -- [mapRecordType]                                                      
 ,'N'           -- [mapActionCode]                                                      
 ,NULL           -- [mapErrorCode]                           
 ,GEN.KeyField1      -- KeyField1                                         
 ,GEN.KeyField2       -- KeyField2                                          
 ,'40'        -- KeyField3                                          
 ,'D'                                                
 ,'30001'                                            
 ,Gen.Field3                 
 ,Gen.Field4                    
 ,Arc.Field5                  
 ,Arc.Field6                  
 ,'40'                                      
 ,NULL                  
,CASE WHEN Gen.Field5 <> Arc.Field5 THEN Gen.Field5 ELSE NULL END                  
,CASE WHEN Gen.Field30 <> Arc.Field30 THEN Gen.Field30 ELSE NULL END                  
,CASE WHEN Gen.Field27 <> Arc.Field27 THEN Gen.Field27 ELSE NULL END                  
,NULL                  
,Gen.Field28                  
,Gen.Field29                  
,NULL                  
 ,CONVERT(VARCHAR(10),@dtPayEnd ,12)                
                
                                       
FROM DataIOGenericBAS GEN                                
                                 
INNER JOIN                                   
ArchiveDataIOGenericBAS ARC ON GEN.KeyField1 = Arc.KeyField1 AND GEN.KeyField2 = Arc.KeyField2 AND GEN.KeyField3 = Arc.KeyField3 AND GEN.mapJobId=ARC.mapJobID                  
WHERE                   
 ISNULL(GEN.mapActionCode,'A') = 'C'       
 AND    
 Gen.mapRecordType='D' 
 AND
                
 Gen.mapJobID=@intJobID                  
 )                  
                                                
                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                
                                
                                
                                
/*************************************************************************                                        
  Create 1501 Data Records                                        
*************************************************************************/                                         
                        
SET @varLogMsg = 'Create 1501 Data Records'                                        
                                        
INSERT INTO DataIOGenericBAS                                         
 ([mapJobID]                                                    
 ,[mapJobRunLogID]                                             
 ,[mapDirectionFlag]                                                    
 ,[mapSystemID]                                                    
 ,[mapClientID]                  
 ,[mapRecordType]                                                    
 ,[mapActionCode]                                                    
 ,[mapErrorCode]                      
 ,[KeyField1]                            
 ,[KeyField2]                                                    
 ,[KeyField3]                                                    
 ,[Field1]                                        
 ,[Field2]                     
 ,[Field3]                                        
 ,[Field4]                                        
 ,[Field5]                                        
 ,[Field6]                                        
 ,[Field7]                                        
 ,[Field8]                                        
 ,[Field9]                                        
 ,[Field10]                                        
 ,[Field11]                                        
 ,[Field12]                                        
 ,[Field13]                                        
 ,[Field14]                                        
 ,[Field15]                                   
 ,[Field16]                                    
 ,[Field17]                                  
 ,[Field18]                               
 ,[Field19]                         
 ,[Field20]                                      
 ,[Field21]               
 ,[Field22]                              
 ,[Field23]          
            
                                        
                                        
)                                                    
(
SELECT DISTINCT                                      
  @intJobID       -- [mapJobID]                                                    
 ,@intJobRunLogID     -- [mapJobRunLogID]                                                    
 ,0         -- [mapDirectionFlag]                                                    
 ,GEN.mapSystemID     -- [mapSystemID]                                 
 ,GEN.mapClientID     -- [mapClientID]                                                    
 ,'1501'       -- [mapRecordType]                                                    
 ,NULL        -- [mapActionCode]                                                    
 ,NULL        -- [mapErrorCode]                         
 ,GEN.KeyField1      -- KeyField1                                       
 ,GEN.KeyField2      -- KeyField2                                        
 ,'1501'       -- KeyField3                                        
 ,GEN.Field1           
 ,GEN.Field2                
 ,GEN.Field3                                       
 ,GEN.Field4                                      
 ,GEN.Field5                                          
 ,GEN.Field6                        
 ,GEN.Field7                
 ,GEN.Field8                
 ,GEN.Field9                          
 ,GEN.Field10                                    
 ,GEN.Field11                              
 ,GEN.Field12                                    
 ,GEN.Field13                              
 ,GEN.Field14                                
 ,GEN.Field15                                       
 ,GEN.Field16                                    
 ,GEN.Field17                                  
 ,GEN.Field18                               
 ,GEN.Field19                         
 ,GEN.Field20                                      
 ,GEN.Field21               
 ,GEN.Field22                              
 ,GEN.Field23              
                  
FROM DataIOGenericBAS GEN                                
                                 
INNER JOIN                                   
ArchiveDataIOGenericBASHistory HST ON GEN.KeyField1 = HST.KeyField1 AND GEN.KeyField2 = HST.KeyField2 AND HST.KeyField3 = GEN.KeyField3 AND GEN.mapJobId=HST.mapJobID  AND HST.Field3 < GEN.Field3               
WHERE                   
 GEN.mapRecordType='D'           
 AND          
 Gen.mapActionCode='N'          
AND                   
 Gen.mapJobID=@intJobID             
AND
CAST(GEN.Field26 AS DATE)>= DATEADD(MONTH,-7,GETDATE())

UNION ALL

--Include Changes to Credible Comp

SELECT DISTINCT                                      
  @intJobID       -- [mapJobID]                                                    
 ,@intJobRunLogID     -- [mapJobRunLogID]                                                    
 ,0         -- [mapDirectionFlag]                                                    
 ,GEN.mapSystemID     -- [mapSystemID]                                 
 ,GEN.mapClientID     -- [mapClientID]                                                    
 ,'1501'       -- [mapRecordType]                                                    
 ,NULL        -- [mapActionCode]                                                    
 ,NULL        -- [mapErrorCode]                         
 ,GEN.KeyField1      -- KeyField1                                       
 ,GEN.KeyField2      -- KeyField2                                        
 ,'1501'       -- KeyField3                                        
 ,GEN.Field1           
 ,GEN.Field2                
 ,GEN.Field3                                       
 ,GEN.Field4                                      
 ,GEN.Field5                                          
 ,GEN.Field6                        
 ,GEN.Field7                
 ,GEN.Field8                
 ,GEN.Field9                          
 ,GEN.Field10                                    
 ,GEN.Field11                              
 ,GEN.Field12                                    
 ,GEN.Field13             
 ,GEN.Field14                                
 ,GEN.Field15                                       
 ,GEN.Field16                                    
 ,GEN.Field17                                  
 ,GEN.Field18                               
 ,GEN.Field19                         
 ,GEN.Field20                                      
 ,GEN.Field21               
 ,GEN.Field22                              
 ,GEN.Field23              
                  
FROM DataIOGenericBAS GEN        
INNER JOIN                                   
ArchiveDataIOGenericBAS ARC  ON GEN.KeyField1 = ARC.KeyField1 AND GEN.KeyField2 = ARC.KeyField2 AND ARC.KeyField3 = GEN.KeyField3 AND GEN.mapJobId=ARC.mapJobID              
WHERE                   
GEN.mapRecordType='D' 
AND                   
Gen.mapJobID=@intJobID 
AND 
ARC.Field8 <> GEN.Field8   

 )                
                                  
                    
                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                       
                               
                               
                                               
                                
/* *************************************************************************                                            
  Create 1501 Control Header Record                                            
*************************************************************************/                                    
                      
                      
--SET @varLogMsg = 'Create 1501 Control Header Record'                                            
                                
                                                          
--INSERT INTO DataIOGenericBAS                                  
-- ([mapDataChangeDate],                                   
-- [mapJobID],                                   
-- [mapJobRunLogID],                                   
-- [mapDirectionFlag],                                   
-- [mapSystemID],                                   
-- [mapClientID],                                   
-- [mapRecordType],                                   
-- [KeyField1],                                   
-- [KeyField2],                                   
-- [KeyField3],                                   
-- [Field1],                                   
-- [Field2],                                   
-- [Field3],                                   
-- [Field4],                                   
-- [Field5],                                   
-- [Field6],                                   
-- [Field7],                                   
-- [Field8],                                   
-- [Field9],                                   
-- [Field10],                                   
-- [Field11],                                   
-- [Field12],                                   
-- [Field13],                                   
-- [Field14],                      
-- [Field15]                                 
--)                                  
--(SELECT DISTINCT                               
-- GETDATE(),                                     
-- @intJobID,                                     
-- @intJobRunLogID,                                    
-- '0',                                     
--  1,                                     
-- @intClientID,                    
-- '1501-2',                                     
-- 'H',                                     
-- 'H',                                     
-- '1501-2',                                     
-- '2',                                     
-- '30001',                                     
-- CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2),  -- Payroll Date                                       
-- RIGHT('00000000000' + ISNULL((SELECT CAST(SUM(ISNULL(CAST(Field8 AS BIGINT),0)) AS VARCHAR) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = '1501'),0),11),                                      
-- RIGHT('00000000000' + ISNULL((SELECT CAST(SUM(ISNULL(CAST(Field8 AS BIGINT),0)) AS VARCHAR) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = '1501'),0),11),                                      
          
-- '00000000000',                         
-- REPLACE((STR(ISNULL((SELECT COUNT(*) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = '1501'),0),7)),' ','0'),                         
-- '00000000000',                                     
-- '00000000000',                                     
-- '00000000000',                                     
-- '0000000',                                     
-- '0000000',                           
-- '0000000',                                     
-- '0000000',                      
-- NULL             
                               
--)                    
                                          
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                           
                                       
                                            
                                                      
                                                  
                                
--/* *************************************************************************                                            
--  Determine the % Discrepency between the Total Amounts for this run against the last run          
--  and store it on the row for later                                       
--*************************************************************************/                                    
                      
--SET @varLogMsg = 'Determine the % Discrepency between the Total Amounts '                                 
                                
                                
-- UPDATE DataIOGenericBAS                    
--   SET            
--      Field20 =  (CAST(Arc.Field4 AS FLOAT)-CAST(Gen.field4 AS FLOAT))/CAST(Arc.Field4 AS FLOAT)*100        
                     
--FROM DataIOGenericBAS GEN                                
--INNER JOIN ArchiveDataIOGenericBAS ARC                                         
--  ON GEN.mapRecordType= ARC.mapRecordType     AND Gen.KeyField1=Arc.KeyField1         
--  AND GEN.mapJobID = ARC.mapJobID                     
                       
--WHERE Gen.mapRecordType='1'           
--AND Gen.mapJobID=   @intJobID        
                                           
                                
           
           
           
           
                                
                                
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                 
                                
              
                   
                                    
RETURN                                    
                        
ERRORHANDLER:                                      
  --Get the SP Name                                    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


                                    
 -- Store the Error Message in the var                                    
 SELECT @varMessage =                                     
  CASE @intError                                    
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                                    
   ELSE 'General Error at ' + Cast(@intError as varchar)                       
  END                                    
                                    
 --This will Raise the Error with the SP Name :: Error Message Set Above                                  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                    
                                     
 /*************************************************************************                                    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor                                    
 *************************************************************************/                                    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                    
                                     
                                     
 RAISERROR(@varMessage, 16, 1)                                    
                                    
 RETURN 

go
dba.stagetodbo
go
