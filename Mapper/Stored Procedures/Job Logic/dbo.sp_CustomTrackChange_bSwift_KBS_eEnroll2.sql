CREATE PROCEDURE [stage].[sp_CustomTrackChange_bSwift_KBS_eEnroll2]                                                
      (                                                
       @intClientID    as int,                                                
       @intJobID      as int,                                                
       @intJobRunLogID  as int,                                                
       @intTestMode    as int,                                                
       @intAuditMode    as int,                                                
       @intTrackChanges as int                                                
      )                                                
                                                
                                                
AS                                              
                                            
--EXEC DBA.STAGETODBO                                                
                                                
                     
/******************************************************************                          
Purpose : This proc will update a records EffectiveDate where they have an ActionCode of 'N'              
    Update Termination Dates when Plans or Employees are term'd or changed                  
                          
Inputs  :   ClientID                          
   JobID                          
   LoadLogID                          
   TestMode                          
   AuditMode                          
   TrackChanges                          
                            
Returns :   None                          
                          
Authors : Patrick Killalea   01/23/2013                          
                          
History :                     
                          
Notes :                          
                          
*******************************************************************/                                               
                                                
                                                
DECLARE @varStoredProc   varchar(200)                                                
DECLARE @varLogMsg    varchar(500)                                                
DECLARE @vcRegValue    varchar(255)                                                
DECLARE @varSPName  varchar(200)                                                
DECLARE @varMessage  varchar(200)                                                
DECLARE @iRowCount INT                                                
/*                                                
 DECLARE @intClientID  int                                                
 DECLARE @intJobID   int                                                
 DECLARE @intJobRunLogID  int                                                
 DECLARE @intTestMode  int                                                
 DECLARE @intAuditMode  int                                                
 DECLARE @intTrackChanges int                                                
                                                
 SET  @intClientID  = 7039                                               
 SET  @intJobID    = 2812                                                
 SET  @intJobRunLogID  = -1                                                
 SET  @intTestMode   = 0                                                
 SET  @intAuditMode  = 0                                                
 SET  @intTrackChanges = 1                                                
*/                                                
                                     
                                               
BEGIN TRY                                                
SET @varStoredProc = 'sp_CustomTrackChange_bSwift_KBS_eEnroll2'                                                
                                      
IF (@intTrackChanges=1)                                                
BEGIN                                     
                                    
                          
--Update MemberID                      
                          
SET @varLogMsg = 'Update EffectiveDate'       
                          
Update DataIO                      
SET                       
DataIO.EffectiveDate = CONVERT(varchar, ME.HireDate, 101)                     
                   
FROM DataIOeEnroll DataIO                      
INNER JOIN DataIOMember ME                      
ON DataIO.MemberID = ME.MemberID                      
AND DataIO.MapJobID = ME.MapJobID                      
                      
WHERE DataIO.MapJobID = @intJobID AND DataIO.mapActionCode = 'N'            
      
             
--Update TobaccoChangeDate if TobaccoUserFlag changes      
      
SET @varLogMsg = 'Update TobaccoChangeDate'                          
        
Update DataIOeEnroll                      
SET                       
TobaccoChangeDate = CONVERT(varchar, GETDATE(), 101)     
WHERE     
MapJobID = @intJobID     
AND Tobacco='Y'    
AND mapActionCode='N'        
        
                          
Update DataIO                      
SET                       
DataIO.TobaccoChangeDate = CONVERT(varchar, GETDATE(), 101)     
FROM DataIOeEnroll DataIO                      
INNER JOIN ArchiveDataIOeEnroll ARC                      
ON DataIO.MemberID = ARC.MemberID                      
AND DataIO.MapJobID = ARC.MapJobID       
WHERE DataIO.MapJobID = @intJobID AND ARC.Tobacco != DataIO.Tobacco       
                                              
                
--Update Term Date and Reason                
                
SET @varLogMsg = 'Update Term Date and Reason'                          
                          
Update DataIO                      
SET                       
DataIO.TermDate = CONVERT(varchar, ME.TerminationDate, 101),                
DataIO.TermReason = (CASE  WHEN MA.TerminationReason = 16 THEN 'DC'  WHEN MA.TerminationReason = 4 THEN 'DT' WHEN MA.TerminationReason IN (8,5,17,20) THEN 'IN' WHEN MA.TerminationReason = 6 THEN 'LO' WHEN MA.TerminationReason = 2 THEN 'RT'     
WHEN MA.TerminationReason = 12 THEN 'SS' WHEN MA.TerminationReason = 1 THEN 'TE' WHEN MA.TerminationReason = 3 THEN 'LO' WHEN MA.TerminationReason IN (7,9,10,11,13,14,15,16,18,19,21,22) THEN 'TE'                
END   )                 
                      
FROM DataIOeEnroll DataIO                      
INNER JOIN DataIOMember ME                      
ON DataIO.MemberID = ME.MemberID                      
AND DataIO.MapJobID = ME.MapJobID                   
LEFT JOIN DataIOMemberAdditionalInfo MA                 
ON ME.MemberID  = MA.MemberID                
AND ME.mapJobID  = MA.mapJobID                
AND MA.mapErrorCode IS NULL                   
                      
WHERE DataIO.MapJobID = @intJobID AND DataIO.mapActionCode = 'T'                   
                                               
                 
                
 --Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                          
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
AND DataIO.mapActionCode IN ('T','C')                 
                          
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
AND DataIO.mapActionCode IN ('T','C')                              
                        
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
AND DataIO.mapActionCode IN ('T','C')                          
                        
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
AND DataIO.mapActionCode IN ('T','C')                          
                        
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
AND DataIO.mapActionCode IN ('T','C')                          
                        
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
AND DataIO.mapActionCode IN ('T','C')                         
                
                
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                
                                                
                               
   RAISERROR(@varMessage, 16, 1)                                                
                                                
 END CATCH; 