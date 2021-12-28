CREATE PROCEDURE stage.sp_Util_JobInfo_By_JobQueueID      
        (      
        @intJobsQueueID  as int      
        )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will return relavent job information based on 
          JobQueueID
      
Inputs  :   JobsQueueID      
         
        
Returns :   None      
      
Authors : Richard W Collins	01/13/2015
      
History: 
      
Notes:        
      
Sample:      
      
DECLARE  @intJobsQueueID int      
      
SET   @intJobsQueueID = 84381      
      
EXEC   sp_Util_JobInfo_By_JobQueueID  @intJobsQueueID      
      
      
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
DECLARE @intJobsID int 
/*      
      
DECLARE @intJobsQueueID int      
SET  @intJobsQueueID = 84381      
      
*/      

CREATE TABLE #mjqinfo
(
  mapJobsLogID  int,
  mapFileLoadLogID  int,
  LogDateTime  varchar(25),
  TestMode  int,
  ArchiveFileLoadLogID  int,
  OutboundChangesOnly  int,
  LogPO  int,
  FunctionID  int,
  FunctionName  varchar(50),
  LogProcessDesc  varchar(100),
  LogErrorDEsc  varchar(255),
  Status  int,
  Minutes  decimal(18,2),
  BusinessRule  varchar(255),
  mapPO  int,
  mapProcessDesc  varchar(100),
  mapPOActive bit
      )
   
   
SELECT @intJobsID = mapJobsID
FROM mapJobsQueue
WHERE mapJobsQueueID = @intJobsQueueID

      INSERT INTO #mjqinfo
      (
       mapJobsLogID , 
      mapFileLoadLogID ,
        LogDateTime ,
        TestMode ,
        ArchiveFileLoadLogID ,
        OutboundChangesOnly ,
        LogPO ,
        FunctionID ,
        FunctionName ,
        LogProcessDesc ,
        LogErrorDEsc ,
        Status ,
        Minutes ,
  BusinessRule,
  mapPOActive
  )
SELECT      

[mapJobsLogID],
  JL.[mapFileLoadLogID],      
  CAST(JL.[DataChangeDate]  as varchar) as LogDateTime,      
  [TestMode],      
  ISNULL(mfll.[ArchiveFileLoadLogID],-1) as [ArchiveFileLoadLogID],       
  [OutboundChangesOnly],      
  JL.[ProcessOrder] as LogPO,       
  F.[mapFunctionsID] as [FunctionID]  ,   
 SUBSTRING(ISNULL(F.FunctionName,JL.[mapFunctionsID]),1,100) as FunctionName,      
  SUBSTRING(JL.[ProcessDescription],1,255) as LogProcessDesc    , 
  SUBSTRING([ErrorDescription],1,255) as LogErrorDEsc,       
  JL.[Status],       
  Convert(Decimal(18,2),[TickCount]/60000) as [Minutes]   ,
  SUBSTRING(MBR.SQLorSP,1,255),
  1
  
FROM mapJobsQueue MJQ  
LEFT JOIN mapJobsLog JL ON MJQ.mapJobsQueueID = JL.mapJobsQueueID
  LEFT JOIN mapFileLoadLog mfll ON mfll.[mapFileLoadLogID] = JL.[mapFileLoadLogID]        
  LEFT JOIN mapFunctions F on JL.mapFunctionsID = F.mapFunctionsID
LEFT JOIN mapProcessOrder MPO ON MJQ.mapJobsID = MPO.mapJobsID  
  AND MPO.ProcessOrder = JL.[ProcessOrder]  
LEFT JOIN mapBusinessRules MBR ON MPO.Value = MBR.mapBusinessRulesID 
   
WHERE MJQ.mapJobsQueueID = @intJobsQueueID

INSERT INTO #mjqinfo
(
   mapJobsLogID,
   mapPO,
   mapProcessDesc,
   FunctionID,
   FunctionName,
   [Status],
   LogPO,
   mapPOActive
)
SELECT -1,ProcessOrder,ProcessDescription,mpo.mapFunctionsID,mf.functionname,null,-9999,ActiveProcess FROM mapProcessOrder mpo
inner join mapFunctions mf
  on mf.mapFunctionsID = mpo.mapFunctionsID
where mapJobsID = @intJobsID
and ProcessOrder NOT IN (SELECT LogPO from #mjqinfo)

UPDATE t
set mapPO = ProcessOrder,
    mapProcessDesc = ProcessDescription
   
from #mjqinfo t
inner join  mapProcessOrder mpo
on mpo.ProcessOrder = t.LogPO
where mpo.mapJobsID =  @intJobsID

SELECT 
LogDateTime,[Status] AS Status,
mapPOActive as Active,
LogPO,
mapPO,
FunctionID, 
FunctionName, 
SubString(LogProcessDesc,1,30) as LogProDesc,
LogErrorDesc,
Minutes,BusinessRule as BusRule,
mapFileLoadLogID, ArchiveFileLoadLogID, TestMode, OutboundChangesOnly
from #mjqinfo
order by mapPO ASC
        
        
DROP TABLE #mjqinfo

IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
      
  GOTO ERRORHANDLER      
 END      
      
      
RETURN      
      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'      
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
