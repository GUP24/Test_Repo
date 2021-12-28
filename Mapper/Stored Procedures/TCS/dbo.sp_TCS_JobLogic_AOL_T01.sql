CREATE PROCEDURE stage.sp_TCS_JobLogic_AOL_T01              
(                
 @intEmployersID   as int,                 
 @intJobsID      as int,                
 @intLogLoadID    as int,                
 @intTestMode    as int,    
 @intAuditMode  as int,              
 @intTrackChanges as int              
)                
              
AS              
              
/******************************************************************              
Purpose : This Proc will run job-specific logic for AOL          
              
Inputs  : EmployersID              
    JobID              
    LoadLogID              
    TestMode              
               
Returns :   None              
              
Authors :   G Finn  QC102738  11/03/2010              
              
History:    F De Jesus QC#162339  6/15/2012         
              
Notes:                
              
Sample:              
              
DECLARE @intEmployersID  int              
DECLARE @intJobsID   int              
DECLARE @intLogLoadID  int              
DECLARE @intTestMode  int              
              
SET  @intEmployersID  = 22021          
SET  @intJobsID    = 1443             
SET  @intLogLoadID   = -1              
SET  @intTestMode   = 1              
              
EXEC  [dbo].[sp_TCS_JobLogic_AOL_T01]    @intEmployersID,               
               @intJobsID,              
               @intLogLoadID,              
               @intTestMode           
*******************************************************************/              
              
DECLARE @intError   int              
DECLARE @varMessage   varchar(255)              
DECLARE @varSPName   varchar(50)              
DECLARE @varStoredProc  varchar(200)              
DECLARE @varLogMsg   varchar(200)              
    
DECLARE @varCustomerNumber varchar(255)              
    
SET NOCOUNT ON              
              
SET @varStoredProc = 'sp_TCS_JobLogic_AOL_T01'        
    
    
EXEC sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT     
     
/*****************************************************************************              
 TCS Mapping - STD/LTD Coverage Record Mapping             
******************************************************************************/               
SET @varLogMsg = 'TCS Mapping - STD/LTD Coverage Record Mapping'       
    
INSERT INTO DataOutTCSCoverage    
(    
  mapEmployersID    
 ,mapJobsID    
 ,RecordType    
 ,CustomerNumber    
 ,EmployeeID    
 ,Product    
 ,Policy    
 ,Division    
 ,PolicyEligibilityGroupClass    
 ,Choice    
 ,EffectiveDateofEmployeeCoverage   
 ,CoverageTerminationDate  
 ,Earnings    
 ,EarningsPeriod    
 ,EmployeePostTaxContribution      
)    
SELECT DISTINCT    
  @intEmployersID                      --mapEmployersID    
 ,@intJobsID                       --mapJobsID    
 ,'03'                         --RecordType    
 ,ISNULL(@varCustomerNumber,'330286764')                 --CustomerNumber    
 ,DI.Field1                            
 ,'0469'                         --Product    
 ,'00564770'                        --Policy    
 ,CASE  
  WHEN (DI.Field28) = 'PAT' THEN '0025'     
  ELSE ISNULL(RIGHT(DI.Field49,4),'0999') --Division,  
  END                          --Division,    
 ,CASE                          --PolicyEligibilityGroupClass    
  WHEN LEFT(DI.Field22,2) = '25' THEN '002'  ELSE '001'    
  END                 
 ,'01'                          --Choice    
 ,SUBSTRING(DI.Field44, 6, 2) + '/' + SUBSTRING(DI.Field44, 9, 2) + '/' + SUBSTRING(DI.Field44, 1, 4)  --EffectiveDateofEmployeeCoverage    
 ,NULL                          --Coverage Termination Date 
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/52),9,2),'.',''),' ','0')        --Earnings    
 ,'WK'                          --EarningsPeriod    
 ,ISNULL(LEFT(CAST(Field46 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')         --EmployeePostTaxContribution    
FROM     
 DataInGeneric DI    
WHERE     
 DI.mapEmployersID = @intEmployersID    
AND     
 DI.mapJobsID = @intJobsID    
  
UNION  
  
SELECT DISTINCT    
  @intEmployersID                       --mapEmployersID    
 ,@intJobsID                        --mapJobsID    
 ,'03'                          --RecordType    
 ,ISNULL(@varCustomerNumber,'330286764')                 --CustomerNumber    
 ,DI.Field1                         --Employee ID  
 ,'0038'                         --Product    
 ,'00564767'                        --Policy    
 ,CASE  
  WHEN (DI.Field28) = 'PAT' THEN '0025'     
  ELSE ISNULL(RIGHT(DI.Field49,4),'0999') --Division,  
  END                          --Division,    
 ,CASE                          --PolicyEligibilityGroupClass    
  WHEN LEFT(DI.Field22,2) = '25' THEN '003'  ELSE '001'    
  END                 
 ,'01'                          --Choice    
 ,SUBSTRING(DI.Field44, 6, 2) + '/' + SUBSTRING(DI.Field44, 9, 2) + '/' + SUBSTRING(DI.Field44, 1, 4)  --EffectiveDateofEmployeeCoverage    
 ,SUBSTRING(DI.Field45, 6, 2) + '/' + SUBSTRING(DI.Field45, 9, 2) + '/' + SUBSTRING(DI.Field45, 1, 4)  --Coverage Termination Date                          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/12),9,2),'.',''),' ','0')        --Earnings    
 ,'MO'                          --EarningsPeriod    
 ,ISNULL(LEFT(CAST(Field46 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')         --EmployeePostTaxContribution    
FROM     
 DataInGeneric DI    
WHERE     
 DI.mapEmployersID = @intEmployersID    
AND     
 DI.mapJobsID = @intJobsID    
    
UNION  
  
SELECT DISTINCT    
  @intEmployersID                       --mapEmployersID    
 ,@intJobsID                        --mapJobsID    
 ,'03'                          --RecordType    
 ,ISNULL(@varCustomerNumber,'330286764')                 --CustomerNumber    
 ,DI.Field1                         --Employee ID  
 ,'0043'                         --Product    
 ,'00586425'                        --Policy    
 ,CASE  
  WHEN (DI.Field28) = 'PAT' THEN '0025'     
  ELSE ISNULL(RIGHT(DI.Field49,4),'0999') --Division,  
  END                     --Division,    
 ,'001'                          --PolicyEligibilityGroupClass    
 ,'01'                          --Choice    
 ,SUBSTRING(DI.Field44, 6, 2) + '/' + SUBSTRING(DI.Field44, 9, 2) + '/' + SUBSTRING(DI.Field44, 1, 4)  --EffectiveDateofEmployeeCoverage    
 ,NULL                          --Coverage Termination Date                          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/52),9,2),'.',''),' ','0')        --Earnings   
 ,'WK'                          --EarningsPeriod    
 ,ISNULL(LEFT(CAST(Field46 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')         --EmployeePostTaxContribution    
FROM     
 DataInGeneric DI    
WHERE     
 DI.mapEmployersID = @intEmployersID    
AND     
 DI.mapJobsID = @intJobsID      
AND  
 DI.Field42 = 'NJ'  
    
   
  
UNION  
  
SELECT DISTINCT    
  @intEmployersID                       --mapEmployersID    
 ,@intJobsID                        --mapJobsID    
 ,'03'                          --RecordType    
 ,ISNULL(@varCustomerNumber,'330286764')                 --CustomerNumber    
 ,DI.Field1                         --Employee ID  
 ,'0008'                         --Product    
 ,'00564771'                        --Policy    
 ,CASE  
  WHEN (DI.Field28) = 'PAT' THEN '0025'     
  ELSE '0001'   
  END                             --Division,    
 ,'001'                          --PolicyEligibilityGroupClass    
 ,'01'                          --Choice    
 ,SUBSTRING(DI.Field44, 6, 2) + '/' + SUBSTRING(DI.Field44, 9, 2) + '/' + SUBSTRING(DI.Field44, 1, 4)  --EffectiveDateofEmployeeCoverage    
 ,NULL                          --Coverage Termination Date                          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/52),9,2),'.',''),' ','0')        --Earnings   
 ,'WK'                          --EarningsPeriod    
 ,ISNULL(LEFT(CAST(Field46 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')         --EmployeePostTaxContribution    
FROM     
 DataInGeneric DI    
WHERE     
 DI.mapEmployersID = @intEmployersID    
AND     
 DI.mapJobsID = @intJobsID      
AND  
 DI.Field42 = 'NY'  
  
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR             
    
    
    
  
/*****************************************************************************              
 Update Trailer Record Counts    
******************************************************************************/          
         
SET @varLogMsg = 'Update Trailer Record Counts'       
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
              
RETURN              
              
              
ERRORHANDLER:              
 --Get the SP Name              
SELECT @varSPName = OBJECT_NAME(@@PROCID)


              
 -- Store the Error Message in the var              
 SELECT @varMessage =               
  CASE @intError              
   WHEN 10 THEN 'Error at ' + @varLogMsg              
   ELSE 'General Error at #' + Cast(@intError as varchar)              
  END              
              
 --This will Raise the Error with the SP Name :: Error Message Set Above              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')              
               
 /*************************************************************************              
  Log Error and Conclude Job Logging to mapDataProcessorMonitor              
 *************************************************************************/              
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0              
               
               
 RAISERROR(@varMessage, 16, 1)              
              
 RETURN  

go
dba.stagetodbo
go
