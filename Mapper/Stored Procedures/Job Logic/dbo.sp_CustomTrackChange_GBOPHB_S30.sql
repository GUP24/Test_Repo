--EXEC DBA.StageToDbo                
Create Procedure [stage].[sp_CustomTrackChange_GBOPHB_S30] (                  
  @intClientID    as int,                  
  @intJobID      as int,                  
  @intJobRunLogID  as int,                  
  @intTestMode    as int,                  
  @intAuditMode    as int,                  
  @intTrackChanges as int)                  
                  
As Begin                  
                  
/******************************************************************                  
Purpose :                 
                
Set the ChangeType Field                
Update the MemberID/Prior Division for changed records.                  
                  
Returns : None                  
                  
Authors : Gaye Finn 03/07/2013                 
                  
History:                  
                  
G Finn 04/03/2013 Big Fix to error Terms already reported (qc#175937)                  
                  
Notes:                  
                  
*******************************************************************/                  
                  
Declare @varStoredProc   varchar(200)                  
Declare @varLogMsg    varchar(500)                  
Declare @varSPName  varchar(200)                  
Declare @varMessage  varchar(200)                  
Declare @iRowCount Int                  
Declare @vcRegValue varchar(255)                  
                  
/*                  
 Declare @intClientID int                  
 Declare @intJobID int                  
 Declare @intJobRunLogID int                  
 Declare @intTestMode  int                  
 Declare @intAuditMode  int                  
 Declare @intTrackChanges int                  
                  
 Set  @intClientID  = 7024                  
 Set  @intJobID    = 2884                  
 Set  @intJobRunLogID  = -1                  
 Set  @intTestMode   = 0                  
 Set  @intAuditMode  = 0                  
 Set  @intTrackChanges = 1                  
*/                  
                  
Begin Try                  
                  
Set @varStoredProc = 'sp_CustomTrackChange_GBOPHB_S30'                  
                  
                  
                  
/******************************************************************                  
Exclude New Terms                
*******************************************************************/                  
Set @varLogMsg = 'Exclude New Terms'                  
                  
Update DataIOeEnroll                  
Set mapErrorCode = 100                
Where                 
mapJobID = @intJobID                  
AND                
mapActionCode='N'                
AND                
TermReason IS NOT NULL                
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                   
                  
                  
                  
/******************************************************************                  
Update Change Type Field                
*******************************************************************/                  
Set @varLogMsg = 'Update Change Type Field'                  
                  
Update DataIOeEnroll                  
 Set ChangeType =                 
 Case                 
 When D.mapActionCode = 'N' Then 'NEW'                 
 When ME.EmploymentStatusCode = 0 Then 'TERM'                
 When D.TermReason = 'IN' Then 'INELIGIBLE'                 
 When D.Class <> A.Class Then 'CLASS'                 
 When D.SpouseCoverage <> A.SpouseCoverage OR D.ChildCoverage <> A.ChildCoverage Then 'DEP COVERAGE'                 
 When D.Salary <> A.Salary Then 'SALARY'                
 ELSE 'OTHER'                
 End                  
From DataIOeEnroll D                 
INNER JOIN DataIOMember ME                           
ON ME.mapJobID = D.mapJobID                          
AND ME.MemberID = D.MemberID                     
LEFT JOIN ArchiveDataIOeEnroll A                  
 On A.mapJobID = D.mapJobID                 
  And A.SubscriberID = D.SubscriberID                  
  And A.MemberID = D.MemberID                 
Where D.mapJobID = @intJobID                  
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                 
                  
                  
/******************************************************************                  
Update Prior Division                  
*******************************************************************/                  
Set @varLogMsg = 'Update Prior Division'                  
                  
Update DataIOeEnroll                  
 Set PriDiv = A.Division                  
From DataIOeEnroll D                  
Inner Join ArchiveDataIOeEnroll A                  
 On A.mapJobID = D.mapJobID                  
  And A.SubscriberID = D.SubscriberID                  
  And A.MemberID = D.MemberID                  
Where D.mapJobID = @intJobID                  
 And D.mapActionCode = 'C'                  
 And D.Division <> A.Division                  
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                  
                  
                  
/******************************************************************                  
Update New Member ID                  
*******************************************************************/                  
Set @varLogMsg = 'Update New Member ID Field from Archive'                  
                  
Update DataIOeEnroll                  
 Set                 
 NewMemberID = A.eeMemberID                  
From DataIOeEnroll D                  
Inner Join ArchiveDataIOeEnroll A                  
 On A.mapJobID = D.mapJobID                  
  And A.SubscriberID = D.SubscriberID                  
  And A.MemberID = D.MemberID                  
Where D.mapJobID = @intJobID                  
 And D.mapActionCode = 'C'                  
 And D.eeMemberID <> A.eeMemberID                  
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                   
            
            
            
                       
/******************************************************************                        
Error out Members with no Class                     
*******************************************************************/                        
Set @varLogMsg = 'Error out Members with no Class'                      
                          
UPDATE DataIOeEnroll                      
SET                      
mapErrorCode=99                    
WHERE                      
mapJobID=@intJobID AND Class IS NULL and mapActionCode='N'                         
                       
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                      
          
          
          
                  
/******************************************************************                  
Update Class for TERMS               
*******************************************************************/                  
Set @varLogMsg =' Update Class for TERMS '                  
                  
Update DataIOeEnroll                  
 Set Class = A.Class          
From DataIOeEnroll D                  
Inner Join ArchiveDataIOeEnroll A                  
 On A.mapJobID = D.mapJobID                  
  And A.SubscriberID = D.SubscriberID                  
  And A.MemberID = D.MemberID                  
Where D.mapJobID = @intJobID                  
 And D.TermReason IS NOT NULL           
 And D.Class IS NULL          
              
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
          
      
      
--/*************************************************************************                                        
--    Run Track Changes Again                                       
--*************************************************************************/                                
--SET @varLogMsg = 'Need to run track changes again to include Class Changes'                             
                                 
--EXEC [dbo].[sp_BATL_TrackChange_Standard] @intClientID,@intJobID,0,@intJobRunLogID, @intTestMode,@intAuditMode,0                              
                             
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                              
      
          
          
          
/******************************************************************                  
Error Out Terms already reported                  
*******************************************************************/                  
Set @varLogMsg = 'Error Out Terms already reported'                  
                  
Update DataIOeEnroll                  
 Set mapErrorCode = 99      
From DataIOeEnroll D                  
Inner Join ArchiveDataIOeEnroll A                  
 On A.mapJobID = D.mapJobID                  
  And A.SubscriberID = D.SubscriberID                  
  And A.MemberID = D.MemberID                  
Where D.mapJobID = @intJobID                  
 And D.TermReason IS NOT NULL                
 And A.TermReason IS NOT NULL             
                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
          
                  
End Try                  
                  
Begin Catch                  
 -- Store the Error Message in the var                  
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                  
                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                  
 Set @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')                  
                  
 --Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                  
                  
 RAISERROR(@varMessage, 16, 1)                  
                  
End Catch                  
                  
End 