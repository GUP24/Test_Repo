      --sp_BATL_CustomTrackChange                                        
    --EXEC DBA.STAGETODBO                                               
CREATE PROCEDURE [stage].sp_CustomTrackChange_PEBB_eEnroll                                                
      (                                                  
       @intClientID    as int,                                                  
       @intJobID      as int,                                                  
       @intJobRunLogID  as int,                                                  
       @intTestMode    as int,                                                  
       @intAuditMode    as int,                                                  
       @intTrackChanges as int                                                  
      )                                                  
                                                  
                                                  
AS                                                
                                              
                                             
                                                  
/******************************************************************                                                  
Purpose :                                                  
.........................  (Job Id# 1889)                                        
                                                  
Returns : None                                                  
                                                  
Authors : Gaye Finn 01/26/2012                             
                                                  
History:                                                  
                                                 
                                                  
Notes:                                                  
                                                  
*******************************************************************/                                                  
                                                  
                                                  
DECLARE @varStoredProc   varchar(200)                                                  
DECLARE @varLogMsg    varchar(500)                                                  
                                          
DECLARE @varSPName  varchar(200)                                                  
DECLARE @varMessage  varchar(200)                                                  
DECLARE @iRowCount INT                    
DECLARE @intPayrollCenterInfoSegmentID   INT                 
                                            
/*                                                  
 DECLARE @intClientID  int                                                  
 DECLARE @intJobID   int                                                  
 DECLARE @intJobRunLogID  int                                                  
 DECLARE @intTestMode  int                                                  
 DECLARE @intAuditMode  int                                                  
 DECLARE @intTrackChanges int                                                  
                                                  
 SET  @intClientID  = 2028                                                  
 SET  @intJobID    = 1889                                            
 SET  @intJobRunLogID  = -1                                                  
 SET  @intTestMode   = 0                                                  
 SET  @intAuditMode  = 0                                                  
 SET  @intTrackChanges = 1                                                  
*/                                                  
                                                  
BEGIN TRY                                                  
SET @varStoredProc = 'sp_CustomTrackChange_PEBB_eEnroll'                                                  
                                                  
IF (@intTrackChanges=1)                                                  
BEGIN      
                               
/************************************************************************************************                                    
   Update PRIDiv Field and set it to the previous division for Change Records                   
************************************************************************************************/                                         
                                                 
SET @varLogMsg = 'Update PRIDiv Field and set it to the previous division for Change Records'                                                  
                                                     
UPDATE DataIO                      
 SET DataIO.PriDiv = Arc.Division                      
FROM                       
 DataIOeEnroll DataIO                      
INNER JOIN                       
 ArchiveDataIOeEnroll Arc ON DataIO.MemberId = Arc.MemberId AND DataIO.mapJobID = Arc.mapJobID AND DataIO.Division <> Arc.Division                      
WHERE                       
 DataIO.mapActionCode = 'C'                      
AND                       
 DataIO.mapJobId=@intJobID                      
                      
                       
                                 
SET @iRowCount = @@ROWCOUNT                               
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                  
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
                         
                    
                  
                  
                  
   /************************************************************************************************                                    
   Update PRIDiv Field and set it to the previous division for New Employee Records                   
************************************************************************************************/                                         
SET @intPayrollCenterInfoSegmentID = 12                                                    
SET @varLogMsg = 'Update PRIDiv Field and set it to the previous division for New Employee Records '                                                  
                                                     
UPDATE DataIO                      
 SET DataIO.PriDiv = DivMap.Division                      
FROM                       
 DataIOeEnroll DataIO                      
INNER JOIN                           
 (SELECT EmployeeID, RecordID, REF02_Reference_Ident,Rank() OVER (PARTITION BY EmployeeID                                      
     ORDER BY RecordID ASC) AS ActivityRank  FROM DataIn834REF WHERE MAPJOBSID=@intJobID AND mapSegmentID=@intPayrollCenterInfoSegmentID  ) AS REF_NEGATIVE                          
ON DataIO.MemberId= REF_NEGATIVE.EmployeeID AND REF_NEGATIVE.ActivityRank=1               
LEFT JOIN                           
 carPEBBDivisionMap DivMap ON DivMap.AgencyNumber=SUBSTRING(REF_NEGATIVE.REF02_Reference_Ident,12,5)                  
WHERE                       
 DataIO.mapActionCode = 'N' AND DataIO.Division <> DivMap.Division                     
AND                       
 DataIO.mapJobId=@intJobID                      
                      
                       
                                 
SET @iRowCount = @@ROWCOUNT                               
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                  
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                  
              
              
              
              
              
 --/************************************************************************************************   
--   Determine if the Employee Benefits have changed                
--************************************************************************************************/                             
        
        
SET @varLogMsg = 'Determine if the Employee Benefits have changed '            
          
DECLARE @EmployeeBenefitChanges TABLE                
(                
mapRecordID bigint,               
EmployeeID VARCHAR(100),                
ActiveBenefitId  VARCHAR(25),        
ActivePlanId VARCHAR(25),        
ActiveBenefitQualifyingDate VARCHAR(25),        
ActiveBenefitSelectionAmount VARCHAR(25),        
TermBenefitId VARCHAR(25),        
TermPlanId VARCHAR(25),        
TermBenefitQualifyingDate VARCHAR(25),        
TermBenefitSelectionAmount VARCHAR(25),        
TermDate VARCHAR(25)        
)                
                          
                  
INSERT INTO @EmployeeBenefitChanges                
SELECT                
 DataIO.mapRecordID                
,DataIO.MemberID                
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitID1 ELSE DataIO.BenefitID2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.PlanCode1 ELSE DataIO.PlanCode2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitQualifyingDate1 ELSE DataIO.BenefitQualifyingDate2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitSelectionAmount1 ELSE DataIO.BenefitSelectionAmount2 END        
,CASE WHEN DataIO.BenefitTermDate1<>'' THEN DataIO.BenefitID1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>'' THEN DataIO.PlanCode1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitQualifyingDate1 ELSE ''  END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitSelectionAmount1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitTermDate1 ELSE '' END        
FROM                   
 DataIOeEnroll DataIO                  
           
WHERE                   
 ISNULL(DataIO.mapActionCode,'C') <> 'N'               
AND                   
 DataIO.mapJobId=@intJobID                    
                  
                  
 DECLARE @EmployeeBenefitChangesArchive TABLE                
(                
mapRecordID bigint,               
EmployeeID VARCHAR(100),                
ActiveBenefitId  VARCHAR(25),        
ActivePlanId VARCHAR(25),        
ActiveBenefitQualifyingDate VARCHAR(25),        
ActiveBenefitSelectionAmount VARCHAR(25),        
TermBenefitId VARCHAR(25),        
TermPlanId VARCHAR(25),        
TermBenefitQualifyingDate VARCHAR(25),        
TermBenefitSelectionAmount VARCHAR(25),        
TermDate VARCHAR(25)        
)                
                
                
                  
INSERT INTO @EmployeeBenefitChangesArchive                
SELECT                
 DataIO.mapRecordID                
,DataIO.MemberID                
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitID1 ELSE DataIO.BenefitID2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.PlanCode1 ELSE DataIO.PlanCode2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitQualifyingDate1 ELSE DataIO.BenefitQualifyingDate2 END        
,CASE WHEN DataIO.BenefitTermDate1='' THEN DataIO.BenefitSelectionAmount1 ELSE DataIO.BenefitSelectionAmount2 END        
,CASE WHEN DataIO.BenefitTermDate1<>'' THEN DataIO.BenefitID1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>'' THEN DataIO.PlanCode1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitQualifyingDate1 ELSE ''  END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitSelectionAmount1  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate1<>''  THEN DataIO.BenefitTermDate1 ELSE '' END        
FROM                   
 ArchiveDataIOeEnroll DataIO                  
        
WHERE                   
                   
 DataIO.mapJobId=@intJobID                               
          
           
           
                
UPDATE DataIO                    
 SET DataIO.mapActionCode = ISNULL(DataIO.mapActionCode,'') + 'eC'                
FROM                       
 DataIOeEnroll DataIO                      
INNER JOIN                       
@EmployeeBenefitChanges Ben ON  DataIO.mapRecordID=Ben.mapRecordID        
INNER JOIN         
@EmployeeBenefitChangesArchive BenArc ON BenArc.EmployeeID=Ben.EmployeeID        
WHERE        
(    
(    
Ben.ActiveBenefitId <>BenArc.ActiveBenefitId OR        
Ben.ActivePlanId <>BenArc.ActivePlanId OR        
Ben.ActiveBenefitQualifyingDate <>BenArc.ActiveBenefitQualifyingDate OR               
Ben.ActiveBenefitSelectionAmount <>BenArc.ActiveBenefitSelectionAmount    
)    
AND ISNULL(Ben.ActivePlanId,'')  <> ''    
)         
OR           
(    
(Ben.TermBenefitId <>BenArc.TermBenefitId OR        
Ben.TermPlanId <>BenArc.TermPlanId OR        
Ben.TermBenefitQualifyingDate <>BenArc.TermBenefitQualifyingDate OR        
Ben.TermBenefitSelectionAmount <>BenArc.TermBenefitSelectionAmount OR        
Ben.TermDate <>BenArc.TermDate )    
AND ISNULL(Ben.TermPlanId,'')  <> ''    
)    
              
              
 SET @iRowCount = @@ROWCOUNT                               
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                  
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                       
                      
        
        
        
--/************************************************************************************************                                    
--   Determine if the Spouse Benefits have changed                
--************************************************************************************************/                             
        
        
SET @varLogMsg = 'Determine if the Spouse Benefits have changed '            
          
DECLARE @SpouseBenefitChanges TABLE                
(                
mapRecordID bigint,               
EmployeeID VARCHAR(100),                
ActiveBenefitId  VARCHAR(25),        
ActivePlanId VARCHAR(25),        
ActiveBenefitQualifyingDate VARCHAR(25),        
ActiveBenefitSelectionAmount VARCHAR(25),        
TermBenefitId VARCHAR(25),        
TermPlanId VARCHAR(25),        
TermBenefitQualifyingDate VARCHAR(25),        
TermBenefitSelectionAmount VARCHAR(25),        
TermDate VARCHAR(25)        
)                
                
                
                  
INSERT INTO @SpouseBenefitChanges                
SELECT                
 DataIO.mapRecordID                
,DataIO.MemberID                
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitID3 ELSE DataIO.BenefitID4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.PlanCode3 ELSE DataIO.PlanCode4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitQualifyingDate3 ELSE DataIO.BenefitQualifyingDate4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitSelectionAmount3 ELSE DataIO.BenefitSelectionAmount4 END        
,CASE WHEN DataIO.BenefitTermDate3<>'' THEN DataIO.BenefitID3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>'' THEN DataIO.PlanCode3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitQualifyingDate3 ELSE ''  END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitSelectionAmount3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitTermDate3 ELSE '' END        
FROM                   
 DataIOeEnroll DataIO                  
           
WHERE                   
 ISNULL(DataIO.mapActionCode,'C') <> 'N'               
AND                   
 DataIO.mapJobId=@intJobID                    
                  
                  
 DECLARE @SpouseBenefitChangesArchive TABLE                
(                
mapRecordID bigint,               
EmployeeID VARCHAR(100),                
ActiveBenefitId  VARCHAR(25),        
ActivePlanId VARCHAR(25),        
ActiveBenefitQualifyingDate VARCHAR(25),        
ActiveBenefitSelectionAmount VARCHAR(25),        
TermBenefitId VARCHAR(25),        
TermPlanId VARCHAR(25),        
TermBenefitQualifyingDate VARCHAR(25),        
TermBenefitSelectionAmount VARCHAR(25),        
TermDate VARCHAR(25)        
)                
                
                
                  
INSERT INTO @SpouseBenefitChangesArchive                
SELECT                
 DataIO.mapRecordID                
,DataIO.MemberID                
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitID3 ELSE DataIO.BenefitID4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.PlanCode3 ELSE DataIO.PlanCode4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitQualifyingDate3 ELSE DataIO.BenefitQualifyingDate4 END        
,CASE WHEN DataIO.BenefitTermDate3='' THEN DataIO.BenefitSelectionAmount3 ELSE DataIO.BenefitSelectionAmount4 END        
,CASE WHEN DataIO.BenefitTermDate3<>'' THEN DataIO.BenefitID3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>'' THEN DataIO.PlanCode3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitQualifyingDate3 ELSE ''  END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitSelectionAmount3  ELSE '' END        
,CASE WHEN DataIO.BenefitTermDate3<>''  THEN DataIO.BenefitTermDate3 ELSE '' END        
FROM                   
 ArchiveDataIOeEnroll DataIO                  
        
WHERE                   
                   
 DataIO.mapJobId=@intJobID                               
          
SET @iRowCount = @@ROWCOUNT                               
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                  
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                     
          
           
                
UPDATE DataIO                    
 SET DataIO.mapActionCode = ISNULL(DataIO.mapActionCode,'') + 'spC'                
FROM                       
 DataIOeEnroll DataIO                      
INNER JOIN                       
@SpouseBenefitChanges Ben ON  DataIO.mapRecordID=Ben.mapRecordID        
INNER JOIN         
@SpouseBenefitChangesArchive BenArc ON BenArc.EmployeeID=Ben.EmployeeID        
WHERE        
(    
(Ben.ActiveBenefitId <>BenArc.ActiveBenefitId OR        
Ben.ActivePlanId <>BenArc.ActivePlanId OR        
Ben.ActiveBenefitQualifyingDate <>BenArc.ActiveBenefitQualifyingDate OR               
Ben.ActiveBenefitSelectionAmount <>BenArc.ActiveBenefitSelectionAmount     )    
AND ISNULL(Ben.ActivePlanId,'')  <> ''    
)    
OR           
(    
(    
Ben.TermBenefitId <>BenArc.TermBenefitId OR        
Ben.TermPlanId <>BenArc.TermPlanId OR        
Ben.TermBenefitQualifyingDate <>BenArc.TermBenefitQualifyingDate OR        
Ben.TermBenefitSelectionAmount <>BenArc.TermBenefitSelectionAmount OR        
Ben.TermDate <>BenArc.TermDate    )    
AND ISNULL(Ben.TermDate,'')  <> ''    
)    
              
              
        
        
        
        
        
        
        
        
        
        
        
        
        
                     
                       
                      
END                              
                                                  
END TRY                                                  
                                                  
BEGIN CATCH                                                  
                                                  
            
                                          
   -- Store the Error Message in the var                                              
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                
                                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                  
   SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')                                                  
                                                  
   /*************************************************************************                                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                  
                                                  
                                                  
   RAISERROR(@varMessage, 16, 1)                                                  
                                                  
 END CATCH; 