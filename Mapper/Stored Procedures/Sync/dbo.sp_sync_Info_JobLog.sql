CREATE PROCEDURE stage.sp_sync_Info_JobLog      
        (      
        @intJobsID  as int      
        )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will       
      
Inputs  :   EmployersID      
   JobID      
        
Returns :   None      
      
Authors : Christopher Richards  $Date      
      
History: Thuy Bui     06/17/2004  Modified      
              Get new fields that were added.      
                    
   Richard W Collins   05/15/2006  Modified      
              Per TD #1319 (BAEDI) and ITG #37427      
              Enhancements to MCC         
              * Added mapFileLoadLogID, FunctionID and Minutes              
                    
   Richard W Collins   12/19/2007  Modified      
              Per TD #2715 (BAEDI) and ITG #69392      
              * added ArchiveFileLoadLogID to query      
      
   Gaye Finn     12/02/2010  Modified to display reaults in DESC order      
       
       
  Gaye Finn     05/17/2012  Modified to display JobsQueueID    
      
Notes:        
      
Sample:      
      
DECLARE  @intJobsID int      
      
SET   @intJobsID = xxx      
      
EXEC   sp_sync_Info_JobLog  @intJobsID      
      
      
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
/*      
      
DECLARE @intJobsID int      
SET  @intJobsID = xxx      
      
*/      
      
SELECT      
[mapJobsQueueID],    
[RunID],       
  JL.[mapFileLoadLogID],      
  CAST([DataChangeDate]  as varchar) as DataChangeDate,      
  [TestMode],      
  ISNULL(mfll.[ArchiveFileLoadLogID],-1) as [TC-LoadLogID],       
  [NextYearMode],      
  [OutboundChangesOnly],      
  [AuditMode],      
  [SourceServerAddressID],      
  [DestServerAddressID],      
  [ProcessOrder],       
  F.[mapFunctionsID],      
  ISNULL(F.FunctionName,JL.[mapFunctionsID]) as FunctionName,      
  [ProcessDescription],       
  [ErrorCode],       
  [ErrorDescription],       
  [Status],       
  Convert(Decimal(18,2),[TickCount]/60000) as [Minutes],      
  [TickCount]    
FROM mapJobsLog JL      
  LEFT JOIN mapFileLoadLog mfll ON mfll.[mapFileLoadLogID] = JL.[mapFileLoadLogID]        
  LEFT JOIN mapFunctions F on JL.mapFunctionsID = F.mapFunctionsID      
        
WHERE JL.mapJobsID = @intJobsID      
ORDER BY      
  [mapJobsLogID] DESC      
        
      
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
