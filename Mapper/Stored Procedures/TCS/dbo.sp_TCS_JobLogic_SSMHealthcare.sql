CREATE PROCEDURE stage.sp_TCS_JobLogic_SSMHealthcare                                                                                                                                                                          
      (                                                                                                                                                                            
       @intEmployersID    as int,                                                                                                                                                                             
       @intJobsID      as int,                                                                                                                       
       @intLogLoadID  as int,                                                                                                                                                                          
       @intTestMode    as int,                                                                                                                                                                            
       @intAuditMode    as int,                                                                                                                                                                            
       @intTrackChanges as int                                                                                                                                                                            
      )                                                                                                                                                                                
                                   
AS                                                                                                                                                                          
       
BEGIN
/******************************************************************                                                                                                                                                                          
Purpose : This Proc will update Coverage Data for SSM Healthcare                                                                                                                                                                       
                                                                                                                                                                          
Returns : None                                                                                                                                                                          
                                                                                                                                                                          
Authors : P Killalea 04/04/2014                                                                                                                                                                        
                                          
History:  P Killalea 04/11/2014                 
    Added logic to update CoverageTerminationDate per updated ISD             
    P Killalea 04/30/2014            
 Added Product 0469 to PEG mapping table      
 
 	  Gopala  12/15/2016
 	 	Added additional mapping for PolicyEligibilityGroupClass and EffectiveDateofEmployeeCoverage (QC # 206851)
                                     
Notes:   
                                                       
Example: EXECUTE [sp_TCS_JobLogic_SSMHealthcare]   @intEmployersID ,@intJobsID  ,3  ,-1  ,0  ,0  ,1                                      
*******************************************************************/                                                                                     
                                                                                                   
DECLARE @intError    int                                                                                                  
DECLARE @varMessage    varchar(255)                                                                                                 
DECLARE @varSPName    varchar(50)                                                                                                                                 
                                                                                                                                                                          
DECLARE @varStoredProc   varchar(200)                                                                                                                                
DECLARE @varLogMsg    varchar(500)                                                                                                                                                                    
                                                                                                                                                                 
                                                                                                                                                                        
DECLARE @vcRegValue VARCHAR(255)                                                                                                                                                                             
                                                                                                                                                              
                                                                                                                                            
/*                                                                                                                       
 DECLARE @intEmployersID  int                                                                                                                     
 DECLARE @intJobsID   int                                                                                                                                                                          
 DECLARE @intLogLoadID  int                                                                                                                                                                        
 DECLARE @intTestMode  int                                                                                                                                              
 DECLARE @intAuditMode  int                                                                                                                                                                          
 DECLARE @intTrackChanges int                                                                                                                                                                          
                                                                                                                                   
 SET  @intEmployersID  = @intEmployersID                                                                                                                                                                       
 SET  @intJobsID    = @intJobsID                                                                             
 SET  @intLogLoadID  = -1                                          
 SET  @intTestMode   = 1                   
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                                    
*/                                           
                                                                                    
BEGIN TRY                                   
                                               
 Set @varSPName = 'sp_TCS_JobLogic_SSMHealthcare'                                                    
                                                        
/***********************************************************************                                                                   
  Update Coverage Fields                                                                              
************************************************************************/                                                                                     
      
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add EMTO/SISTD Division data'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET Division =           
                 
CASE                          
  WHEN DO.Product = '0469' THEN DI.Field23                           
END                    
                    
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID                      
                  
WHERE DO.mapJobsID = @intJobsID AND DO.Product = '0469'                        
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------       
      
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add LTD Division data'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET Division =           
                 
CASE                          
  WHEN DO.Product = '0015' THEN LTD.PROD15                 
  WHEN DO.Product = '0038' THEN LTD.PROD38                 
END                    
                    
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID            
INNER JOIN CARSSMHealthcareLTDDivision LTD ON LTD.LTDFlexNumber = DI.Field25                  
                  
WHERE DO.mapJobsID = @intJobsID AND DO.Product IN ('0015','0038')                           
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------        
      
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add STD Division data'                                                                              
--------------------------------------------------------------------------------------                    
          
UPDATE DO                                             
SET Division =           
                 
CASE                          
  WHEN DO.Product = '0016' THEN STD.PROD16                          
END                    
                    
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID            
INNER JOIN CARSSMHealthcareSTDDivision STD ON STD.STDFlexNumber = DI.Field30                  
                  
WHERE DO.mapJobsID = @intJobsID AND DO.Product = '0016'                         
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------      
    
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add PolicyEligibilityGroupClass data'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET PolicyEligibilityGroupClass =                    
CASE                   
  WHEN DO.Product = '0016' THEN '001'              
  WHEN DO.Product = '0469' THEN PEG.PEGNumber                    
  WHEN DO.Product = '0015' THEN PEG.PEGNumber                          
END                    
                    
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID                  
LEFT JOIN CARSSMHealthcarePEGLookup PEG ON DO.Product = PEG.Product AND DO.Division = PEG.Division AND DO.mapJobsID = PEG.mapJobID                  
                  
WHERE DO.mapJobsID = @intJobsID AND PEG.Division IS NOT NULL                            
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------                     
        
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add PolicyEligibilityGroupClass data'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET PolicyEligibilityGroupClass =           
                 
CASE                          
  WHEN DO.Product = '0038' AND DI.Field24 = 'P' THEN '003'                  
  WHEN DO.Product = '0038' AND DI.Field24 IN ('R','E') THEN '104'                  
END                    
                    
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID                        
                  
WHERE DO.mapJobsID = @intJobsID AND DO.Product = '0038'                           
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------          

--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add PolicyEligibilityGroupClass data - 0016'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET PolicyEligibilityGroupClass =  '003'         
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID AND Replace(DI.Field2,'-','') = DO.EmployeeID                        
                  
WHERE DO.mapJobsID = @intJobsID AND DO.Product = '0016' 
AND  DI.FIELD23 IN ('0144', '0244','0344')
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------          

--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Update EffectiveDateofEmployeeCoverage data - 0016'                                                                              
--------------------------------------------------------------------------------------                    

UPDATE DO    
SET EffectiveDateofEmployeeCoverage = Convert (Varchar,Cast ('1/1/2017' As Datetime), 101)      
FROM DataOutTCSCoverage DO                  
INNER JOIN DataInGeneric DI ON DI.mapJobsID = DO.mapJobsID 	AND Replace(DI.Field2,'-','') = DO.EmployeeID  
								AND DI.Field23 IN ('0144','0244','0344')    
								AND Cast(DI.Field33 As Datetime) < Cast('1/1/2017' As Datetime) 
WHERE DO.mapJobsID = @intJobsID AND DO.Product = '0016'                         

--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------          
                    
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Add EmployeePostTaxContribution data'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET EmployeePostTaxContribution =                    
CASE WHEN DO.Product = '0038' AND DO.Division IN ('0032','0033') AND DO.PolicyEligibilityGroupClass = '003' THEN '099999'                    
  WHEN DO.Product IN ('0015','0469') THEN '000000'                    
  WHEN DO.Product = '0016' THEN '100000'          
  ELSE '000000'                    
END                    
                    
FROM DataOutTCSCoverage DO                    
                      
WHERE DO.mapJobsID = @intJobsID                             
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------                                   
                
--------------------------------------------------------------------------------------                                                                                   
SET @varLogMsg = 'Set CoverageTerminationDate to NULL if date = 12/31/9999'                                                                              
--------------------------------------------------------------------------------------                    
                                                            
UPDATE DO                                             
SET CoverageTerminationDate = NULL                    
                    
FROM DataOutTCSCoverage DO                    
                      
WHERE DO.mapJobsID = @intJobsID                 
AND CoverageTerminationDate = '12/31/9999'                          
                    
--------------------------------------------------------------------------------------                                                    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg                         
--------------------------------------------------------------------------------------                 
                                                            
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
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                                                           
                                                                                                             
                      
   RAISERROR(@varMessage, 16, 1)                        
                                                                                                                                              
   END CATCH; 
   
 
End


go
dba.stagetodbo
go
