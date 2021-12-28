CREATE PROCEDURE [dbo].[sp_JobLogic_bSwift_BelcanP01_2017]                                                                                                                                            
      (                                                                                                                                              
       @intClientID    as int,                                                                                                                                               
       @intJobID      as int,                                                                                                                                            
       @intSystemID  as int,                                                                                                                                            
       @intJobRunLogID  as int,                                                                                                                                            
       @intTestMode    as int,                                                                                                                                              
       @intAuditMode    as int,                                                                                                                                              
       @intTrackChanges as int                                                                                                                                              
      )                    
                    
AS                    
                    
/******************************************************************                                                                                                                                            
Purpose :                    
                    
Returns : None                                                                                                                                            
                                                                                                                                            
Authors : P Killalea 06/Nov/2014                                                                                                                                           
                                                                                                                                            
History:  Richard W Collins    QC #204650     12/2/2015          
          Added logic to use PlanYear from Registry versus hard coding value                                            
          Added mapJobDataConfig tables to replace CAR tables.          
                               
    Larry Huse - QC 205049       
   Added registry keys for JobConfigDetail values.       
          
    Ray Shannon - QC206847 03/01/2017       
   Update Deduction Amount and Year Max for 2017 PlanIDs (206691,206692,206693)            
                                 
Notes:                                                                                                       
                                                                                 
Example: EXECUTE [sp_JobLogic_bSwift_BelcanP01_2015]   7006 ,3645  ,3  ,-1  ,0  ,0  ,1                                                                               
*******************************************************************/                                                       
                                                                                   
DECLARE @intError    int                                                                    
DECLARE @varMessage    varchar(255)                                                         
DECLARE @varSPName    varchar(50)                                                                                                   
DECLARE @varStoredProc   varchar(200)                                
DECLARE @varLogMsg    varchar(500)                                                                                                                                                                                                                         
            
DECLARE @vcRegValue VARCHAR(255)                              
                 
/*                                             
 DECLARE @intClientID  int                                                                
 DECLARE @intJobID   int                                                                                                                                    
 DECLARE @intJobRunLogID  int                                                                                                                                          
 DECLARE @intTestMode  int                                                                                                                
 DECLARE @intAuditMode  int                                                                                                                                            
 DECLARE @intTrackChanges int                                                                                                                                            
                                                                                                     
 SET  @intClientID  = 7006                                                                                                                                         
 SET  @intJobID    = 3645                                                                                                                                    
 SET  @intJobRunLogID  = -1                                                                                                                                            
 SET  @intTestMode   = 1                                                                                                                                            
 SET  @intAuditMode  = 0                                                                                                       
 SET  @intTrackChanges = 0                                                                                                                                            
*/                                                                                                                                            
                                                                                                                                    
BEGIN TRY                                                                                                                                            
                                                                    
SET @varSPName = 'sp_JobLogic_bSwift_BelcanP01_2013'                                                
                    
DECLARE @PlanYear varchar(25) = '2015'                 
          
-- QC #204721          
          
SET @vcRegValue = NULL          
          
-- Return Plan Year if Defined in mapJobsRegistry          
EXEC sp_mapGetDBRegValue @intClientID,                                                                     
   @intJobID,                                                                     
   'PlanYear',                                                                    
   @vcRegValue OUTPUT              
                                                         
                                                                       
SET @PlanYear = ISNULL(@vcRegValue,'2015')          
          
          
               
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                   
            
declare @JobConfigIDBelcanPlanMapping varchar(255) = '94'          
         
SET @vcRegValue = NULL          
          
-- Return Plan Year if Defined in mapJobsRegistry          
EXEC sp_mapGetDBRegValue @intClientID,                                                                     
   @intJobID,                                                                     
   'JobConfigIDBelcanPlanMapping',                                                                    
   @vcRegValue OUTPUT              
                                           
                                                                       
SET @JobConfigIDBelcanPlanMapping = ISNULL(@vcRegValue,'94')          
               
          
declare @JobConfigIDBelcanClassCode varchar(255) = '95'          
          
SET @vcRegValue = NULL          
          
-- Return Plan Year if Defined in mapJobsRegistry          
EXEC sp_mapGetDBRegValue @intClientID,                                                                     
   @intJobID,                                                                     
   'JobConfigIDBelcanClassCode',                                                                    
   @vcRegValue OUTPUT              
                                                         
                                                                       
SET @JobConfigIDBelcanClassCode = ISNULL(@vcRegValue,'95')          
          
declare @JobConfigIDBelcanGroupMapping varchar(255) = '96'          
          
SET @vcRegValue = NULL          
          
-- Return Plan Year if Defined in mapJobsRegistry          
EXEC sp_mapGetDBRegValue @intClientID,                                                                     
   @intJobID,                                                                     
   'JobConfigIDBelcanGroupMapping',                                                                    
   @vcRegValue OUTPUT              
                                                         
                                                                       
SET @JobConfigIDBelcanGroupMapping = ISNULL(@vcRegValue,'96')          
          
                        
-- END QC #204721          
            
/******************************************************************                                                               
  Add Fields to HSA using MED Plans to obtain TierID                   
  -- QC #204650             
*******************************************************************/                                                    
                                                     
SET @varLogMsg = 'Add Fields to HSA using MED Plans to obtain TierID'                 
            
            
UPDATE DI                        
               
SET DI.Field2 = HSA.Field4,                        
DI.Field5 = HSA.Field5,                        
DI.Field7 = HSA.Field6             
          
FROM DataIOGenericBSWIFT DI                        
INNER JOIN DataIOGenericBSWIFT MED                        
 ON MED.KeyField2 = '84383'                         
 AND DI.KeyField1 = MED.KeyField1                        
INNER JOIN mapJobDataConfig HSA                        
 ON ISNULL(HSA.Field2,0)  = ISNULL(MED.Field51,0)                     
 AND HSA.Field3 = MED.Field52                        
 AND HSA.Field1 = '84384'    -- TODO Need this to not be hard coded                    
 AND HSA.mapJobDataConfigDetailID = @JobConfigIDBelcanPlanMapping               
 and HSA.Field7 = @PlanYear                   
WHERE DI.mapRecordType = 'HSA'           
AND MED.mapRecordType = 'Standard'           
AND DI.mapJobID = @intJobID            
          
             
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                   
            
/******************************************************************                                                               
  Update Fields 6, 8, 9                        
*******************************************************************/                                                    
                                                     
SET @varLogMsg = 'Update Fields 6, 8, 9'                   
          
Update DI                                                      
          
SET                                                       
Field6 = CASE                    
 WHEN EEDED.Field2 = 1 AND ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                     
 WHEN EEDED.Field2 = 1 AND ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                  
 WHEN EEDED.Field2 = 2                    
 THEN CAST(MC.PayPeriodCost1 AS DECIMAL(12,2))                       
 WHEN EEDED.Field2 = 3                    
 THEN CAST(MC.PayPeriodCost2 AS DECIMAL(12,2))                    
 WHEN EEDED.Field2 = 4                    
 THEN '0.00'                    
 ELSE '0.00'                
END,                                  
                                                                                                        
Field8 = CASE                    
 WHEN ERDED.Field2 = 5 AND ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                    
 WHEN ERDED.Field2 = 5 AND ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                    
 WHEN ERDED.Field2 = 6                     
 THEN '0.00'                 
 ELSE '0.00'                   
END,                                  
                                                                                                     
Field9 = CASE                    
 WHEN YRMAX.Field2 = 7                     
 THEN '0.00'                    
 WHEN YRMAX.Field2 = 8                     
 THEN CAST(MC.ChoiceAmt1 AS DECIMAL(12,2))                    
 WHEN YRMAX.Field2 = 9                     
 THEN CAST(MC.ChoiceAmt2 AS DECIMAL(12,2))                  
 ELSE '0.00'                  
END                           
          
FROM DataIOGenericBSWIFT DI                                 
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                              
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                      
LEFT JOIN mapJobDataConfig EEDED ON DI.Keyfield2 = EEDED.Field1 AND DI.mapJobID = EEDED.MapJobID AND EEDED.Field2 IN ('1','2','3','4')  AND EEDED.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                     
  
LEFT JOIN mapJobDataConfig ERDED ON DI.Keyfield2 = ERDED.Field1 AND DI.mapJobID = ERDED.MapJobID AND ERDED.Field2 IN ('5','6')  AND ERDED.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                 
LEFT JOIN mapJobDataConfig YRMAX ON DI.Keyfield2 = YRMAX.Field1 AND DI.mapJobID = YRMAX.MapJobID AND YRMAX.Field2 IN ('7','8','9') AND YRMAX.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                 
                   
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')            
          
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                                    
                    
-- END QC #204650                  
          
/*          
          
Update DI                                                      
                                                                                        
SET                                                       
Field6 = CASE                    
 WHEN EEDED.GroupID = 1 AND ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                     
 WHEN EEDED.GroupID = 1 AND ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                    
 WHEN EEDED.GroupID = 2                    
 THEN CAST(MC.PayPeriodCost1 AS DECIMAL(12,2))                       
 WHEN EEDED.GroupID = 3                    
 THEN CAST(MC.PayPeriodCost2 AS DECIMAL(12,2))                    
 WHEN EEDED.GroupID = 4                    
 THEN '0.00'                    
 ELSE '0.00'                
END,                                  
                                                                                                        
Field8 = CASE                    
 WHEN ERDED.GroupID = 5 AND ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                    
 WHEN ERDED.GroupID = 5 AND ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                    
 WHEN ERDED.GroupID = 6                     
 THEN '0.00'                 
 ELSE '0.00'                   
END,                                  
                                                                                                     
Field9 = CASE                    
 WHEN YRMAX.GroupID = 7                 
 THEN '0.00'                    
 WHEN YRMAX.GroupID = 8                     
 THEN CAST(MC.ChoiceAmt1 AS DECIMAL(12,2))                    
 WHEN YRMAX.GroupID = 9                     
 THEN CAST(MC.ChoiceAmt2 AS DECIMAL(12,2))                  
 ELSE '0.00'                  
END            
FROM DataIOGenericBSWIFT DI                                 
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                              
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                      
LEFT JOIN CARBelcanGroupMapping EEDED ON DI.Keyfield2 = EEDED.PlanID AND DI.mapJobID = EEDED.MapJobID AND EEDED.GroupID IN ('1','2','3','4')  AND EEDED.Year = @PlanYear                         
LEFT JOIN CARBelcanGroupMapping ERDED ON DI.Keyfield2 = ERDED.PlanID AND DI.mapJobID = ERDED.MapJobID AND ERDED.GroupID IN ('5','6')  AND ERDED.Year = @PlanYear                 
LEFT JOIN CARBelcanGroupMapping YRMAX ON DI.Keyfield2 = YRMAX.PlanID AND DI.mapJobID = YRMAX.MapJobID AND YRMAX.GroupID IN ('7','8','9') AND YRMAX.Year = @PlanYear                 
                    
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')                                            
   */           
          
          
/**********************************        
********* BEGIN QC206847         
********* Ray Shannon 12/01/2016        
********* Update Deduction Amount and Year Max for 2017 PlanIDs (206691,206692,206693)        
**********************************/        
Update DI                                           
SET                                                  
 DI.Field6 = MC.PayPeriodCost1,        
 DI.Field9 = MC.ChoiceAmt1                     
        
FROM DataIOGenericBSWIFT DI                                 
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                              
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                      
        
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')             
AND ISNull(DI.Field6,'0.00') = '0.00' AND ISNull(DI.Field9,'0.00') = '0.00'        
AND DI.KeyField2 in (206691,206693)        
        
Update DI                                           
SET                                                    
 DI.Field6 = MC.PayPeriodCost2,        
 DI.Field9 = MC.ChoiceAmt2                     
        
FROM DataIOGenericBSWIFT DI                                 
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                              
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                      
        
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')            
AND ISNull(DI.Field6,'0.00') = '0.00' AND ISNull(DI.Field9,'0.00') = '0.00'        
AND DI.KeyField2 in (206692)        
        
      
  
/******************************************************************                                                               
  Update Fields 6, 8, 9  for DENTAL PlanID 206709   Cost Mapping - ISD                                            
*******************************************************************/                                                    
                                                     
SET @varLogMsg = 'Update Fields 6, 8, 9'                   
          
Update DI                                                      
          
SET                                                       
Field6 = CASE                    
 WHEN ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                     
 WHEN ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                                
 ELSE '0.00'                
END,                                  
                                                                                                        
Field8 = CASE                    
 WHEN ME.PayCycleCode IN ('533','534')                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                    
 WHEN ME.PayCycleCode = '4'                     
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                    
 ELSE '0.00'                   
END,                                  
                                                                                                     
Field9 = '0.00'  --Yearly Max                 
                         
          
FROM DataIOGenericBSWIFT DI                                 
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                              
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                      
LEFT JOIN mapJobDataConfig EEDED ON DI.Keyfield2 = EEDED.Field1 AND DI.mapJobID = EEDED.MapJobID AND EEDED.Field2 IN ('1','2','3','4')  AND EEDED.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                      
 
LEFT JOIN mapJobDataConfig ERDED ON DI.Keyfield2 = ERDED.Field1 AND DI.mapJobID = ERDED.MapJobID AND ERDED.Field2 IN ('5','6')  AND ERDED.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                 
LEFT JOIN mapJobDataConfig YRMAX ON DI.Keyfield2 = YRMAX.Field1 AND DI.mapJobID = YRMAX.MapJobID AND YRMAX.Field2 IN ('7','8','9') AND YRMAX.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                 
                   
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA') AND DI.KeyField2 in (206709)              
          
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg             
  
/* END QC206847 */           
          
END TRY                                                                                                                                 
                                                                                                                           
BEGIN CATCH                                                                                                                                            
 --Get the SP name                                                                                                                   
   SELECT @varSPName = object_name(@@procid)                                                                                                                                          
                    
   -- Store the Error Message in the var                                                                                                                                          
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                    
                    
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
