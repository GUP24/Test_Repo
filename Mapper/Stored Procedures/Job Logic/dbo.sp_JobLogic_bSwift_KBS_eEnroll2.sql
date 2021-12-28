CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_KBS_eEnroll2]                        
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
Purpose : Update MemberID's and Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                         
          Update Spouse information              
          Update PlanID information for a number of fields specific to each PlanID   
          Update AddType Field  
                     
Inputs  :   ClientID                        
   JobID                        
   LoadLogID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns :   None                        
                        
Authors : Patrick Killalea   01/23/2013                       
                        
History : P Killalea 07/01/2013  
   Modified to change AddType Field             
                        
Notes :                        
                        
*******************************************************************/                        
                        
DECLARE @intError    int                        
DECLARE @varMessage    varchar(255)                        
DECLARE @varSPName    varchar(50)                        
                        
DECLARE @varStoredProc   varchar(200)                        
DECLARE @varLogMsg    varchar(200)     
  
DECLARE @vcRegValue     varchar(255)                      
DECLARE @intArchiveLoadLogID  int     
  
DECLARE @dteLastRunDate  DATETIME                        
          
BEGIN TRY                                          
SET @varStoredProc = 'sp_JobLogic_bSwift_KBS_eEnroll2'                        
                        
SET NOCOUNT ON    
  
                        
-- Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                  
SET @varLogMsg = 'Update MemberCoverage Data'                  
                  
UPDATE DataIO                  
SET                   
DataIO.BenefitID1 = 'LM'                  
,DataIO.PlanCode1 = '5.0N02'                  
,DataIO.BenefitTermDate1 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount1 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate1 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID                  
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81769                
AND DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL             
                  
UPDATE DataIO                  
SET                  
DataIO.BenefitID2 = 'LS'                    
,DataIO.PlanCode2 = '5.AN47'                   
,DataIO.BenefitTermDate2 = CONVERT(varchar, MC.CoverageEndDate, 101)                   
,DataIO.BenefitSelectionAmount2 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate2 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                     
                
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID   
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81771            
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL                     
                
UPDATE DataIO                  
SET                     
DataIO.BenefitID3 = 'LC'                  
,DataIO.PlanCode3 = '5.0M04'                  
,DataIO.BenefitTermDate3 = CONVERT(varchar, MC.CoverageEndDate, 101)                   
,DataIO.BenefitSelectionAmount3 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate3 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID                  
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81773               
AND DataIO.mapJobID = @intJobID           
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                  
DataIO.BenefitID4 = 'AM'                  
,DataIO.PlanCode4 = '5.0S17'                  
,DataIO.BenefitTermDate4 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount4 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate4 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID                  
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81794                 
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                  
DataIO.BenefitID5 = 'AS'                  
,DataIO.PlanCode5 = '5.0L02'                  
,DataIO.BenefitTermDate5 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount5 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate5 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID                  
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81831                
AND DataIO.mapJobID = @intJobID           
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                    
DataIO.BenefitID6 = 'AC'                  
,DataIO.PlanCode6 = '5.0L23'                  
,DataIO.BenefitTermDate6 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount6 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate6 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnroll DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID                  
AND DataIO.mapJobID = MC.mapJobID                  
WHERE MC.PlanID = 81832               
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
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg     
  
  
-- Update ADDType Field  
  
SET @varLogMsg = 'Update ADDType Field'                  
                  
EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'RestoreArchiveFromLoadLogID',                    
       @vcRegValue OUTPUT                    
                           
SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)                                  
                  
SET @dteLastRunDate = ISNULL((SELECT loadDateTime FROM mapFileLoadLog WHERE mapfileloadlogid=@intArchiveLoadLogID),GETDATE())    
    
                  
UPDATE DataIO                                
SET                           
 DataIO.ADDType = CASE WHEN (ME.HireDate > @dteLastRunDate) THEN 'O' ELSE NULL END              
FROM DataIOeEnroll DataIO                          
INNER JOIN DataIOMember ME                          
ON DataIO.mapJobID = ME.mapJobID                           
AND DataIO.SubscriberID = ME.SubscriberID           
                       
WHERE                 
DataIO.mapJobID = @intJobID                               
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg          
                                  
              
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