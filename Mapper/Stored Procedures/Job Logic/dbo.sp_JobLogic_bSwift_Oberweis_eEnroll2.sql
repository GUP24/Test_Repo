CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Oberweis_eEnroll2]                              
 (                                
  @intClientID    as int,                                 
  @intJobID      as int,                              
  @intSystemID  as int,                               
  @intLogLoadID    as int,                                
  @intTestMode    as int,                                
  @intAuditMode    as int,                                
  @intTrackChanges as int                                
 )                                
                              
AS                              
                              
/******************************************************************                              
Purpose : Update Spouse information                    
          Update PlanID information for a number of fields specific to each PlanID                   
                             
Inputs  :   ClientID                              
   JobID                              
   LoadLogID                              
   TestMode                              
   AuditMode                              
   TrackChanges                              
                                
Returns :   None                              
                              
Authors : Patrick Killalea   11/16/2011                              
                              
History : Patrick Killalea   01/05/2012                     
   Update PlanID information for a number of fields specific to each PlanID      
   Update Term reason for DC                               
                   
Notes :                              
                              
*******************************************************************/                              
                              
DECLARE @intError    int                              
DECLARE @varMessage    varchar(255)                              
DECLARE @varSPName    varchar(50)                              
                              
DECLARE @varStoredProc   varchar(200)                              
DECLARE @varLogMsg    varchar(200)                              
                              
BEGIN TRY                                              
SET @varStoredProc = 'sp_JobLogic_bSwift_Oberweis_eEnroll2'                                              
                                    
IF (@intTrackChanges=1)                                              
BEGIN                
              
                              
SET NOCOUNT ON                    
                        
-- Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                        
SET @varLogMsg = 'Update MemberCoverage Data'                        
                        
UPDATE DataIO                        
SET                         
DataIO.BenefitID1 = 'LM'                        
,DataIO.PlanCode1 = '5.0N22'                        
,DataIO.BenefitTermDate1 = CONVERT(varchar, MC.CoverageEndDate, 101)                        
,DataIO.BenefitSelectionAmount1 = MC.CoverageAmount1                        
,DataIO.BenefitQualifyingDate1 = CONVERT(varchar, MC.CoverageBeginDate, 101)                       
                      
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 72095                      
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                   
                        
UPDATE DataIO                        
SET                        
DataIO.BenefitID2 = 'LS'                          
,DataIO.PlanCode2 = '5.AN47'                         
,DataIO.BenefitTermDate2 = CONVERT(varchar, MC.CoverageEndDate, 101)                         
,DataIO.BenefitSelectionAmount2 = MC.CoverageAmount1                        
,DataIO.BenefitQualifyingDate2 = CONVERT(varchar, MC.CoverageBeginDate, 101)                           
                      
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 72096                   
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                             
            
UPDATE DataIO                        
SET                           
DataIO.BenefitID3 = 'LC'                        
,DataIO.PlanCode3 = '5.0M04'                        
,DataIO.BenefitTermDate3 = CONVERT(varchar, MC.CoverageEndDate, 101)                         
,DataIO.BenefitSelectionAmount3 = MC.CoverageAmount1                 
,DataIO.BenefitQualifyingDate3 = CONVERT(varchar, MC.CoverageBeginDate, 101)                        
                        
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 72097                   
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                             
                      
UPDATE DataIO                        
SET                        
DataIO.BenefitID4 = 'AM'                        
,DataIO.PlanCode4 = '5.0S17'                        
,DataIO.BenefitTermDate4 = CONVERT(varchar, MC.CoverageEndDate, 101)                        
,DataIO.BenefitSelectionAmount4 = MC.CoverageAmount1                        
,DataIO.BenefitQualifyingDate4 = CONVERT(varchar, MC.CoverageBeginDate, 101)                        
                        
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 72721                   
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                            
                      
UPDATE DataIO                        
SET                        
DataIO.BenefitID5 = 'AS'                        
,DataIO.PlanCode5 = '5.0L02'                        
,DataIO.BenefitTermDate5 = CONVERT(varchar, MC.CoverageEndDate, 101)                        
,DataIO.BenefitSelectionAmount5 = MC.CoverageAmount1                        
,DataIO.BenefitQualifyingDate5 = CONVERT(varchar, MC.CoverageBeginDate, 101)                       
                      
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 72722                  
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                             
                      
UPDATE DataIO                        
SET                          
DataIO.BenefitID6 = 'AC'                        
,DataIO.PlanCode6 = '5.0L23'                        
,DataIO.BenefitTermDate6 = CONVERT(varchar, MC.CoverageEndDate, 101)                        
,DataIO.BenefitSelectionAmount6 = MC.CoverageAmount1                        
,DataIO.BenefitQualifyingDate6 = CONVERT(varchar, MC.CoverageBeginDate, 101)                        
                        
FROM DataIOeEnroll DataIO                        
INNER JOIN DataIOMemberCoverage MC                        
ON DataIO.MemberID = MC.MemberID                        
AND DataIO.mapJobID = MC.mapJobID                        
WHERE MC.PlanID = 73032                   
AND DataIO.mapJobID = @intJobID                 
AND MC.mapErrorCode IS NULL                            
                              
                              
-- Update Spouse Data                    
SET @varLogMsg = 'Update Spouse Data'                
                    
Update DataIO                          
SET                     
DataIO.SpouseFirstName = ME.NameFirst              
,DataIO.SpouseGDR = ME.GenderCode                    
,DataIO.SpouseDOB = CONVERT(varchar, ME.BirthDate, 101)                     
FROM DataIOeEnroll DataIO                    
INNER JOIN DataIOMember ME                    
ON DataIO.mapJobID = ME.mapJobID                     
AND DataIO.SubscriberID = ME.SubscriberID                    
WHERE DataIO.mapJobID = @intJobID                 
AND ME.RelationCode IN (7,8)                 
AND ME.mapErrorCode IS NULL        
    
    
--Update term reason for DC             
                      
Update DataIO                                
SET               
TermReason = 'DC'            
            
FROM DataIOeEnroll DataIO             
INNER JOIN DataIOMember EMP                                
ON DataIO.MemberID = EMP.MemberID                                
AND DataIO.MapJobID = EMP.MapJobID              
            
WHERE EMP.EmploymentStatusCode = 1 AND DataIO.TermDate IS NOT NULL AND DataIO.MapJobID = @intJobID       
    
                                          
                               
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                               
                              
                              
END                                           
                                              
                                              
END TRY                                              
                                 
 BEGIN CATCH                                              
                                              
                                  
                                              
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                                             
                                              
   -- Store the Error Message in the var                                 
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                              
                                              
   --This will Raise the Error with the SP Name :: Error Message Set Above                                              
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                              
                                              
   /*************************************************************************                                              
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                              
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                              
                                              
                                              
   RAISERROR(@varMessage, 16, 1)                                              
                                              
 END CATCH; 