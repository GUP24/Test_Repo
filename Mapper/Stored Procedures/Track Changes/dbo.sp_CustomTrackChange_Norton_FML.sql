Create Procedure stage.sp_CustomTrackChange_Norton_FML (                                                                        
 @intClientID  as int,                                                                        
 @intJobID   as int,                                                                        
 @intJobRunLogID  as int,                                                                        
 @intTestMode  as int,                                                                        
 @intAuditMode  as int,                                                                        
 @intTrackChanges as int)                                                                        
                                                                        
As Begin                                                                        
                                                                        
/******************************************************************                                                                        
Purpose :                                                                        
                                                                        
Returns : None                                                                        
                                                                        
Authors : Ray Shannon 17-August-2016                                                                        
                                                                        
History :                                                                        
                                                                        
Notes :                                                                        
                                                                        
*******************************************************************/                                                                        
                                                                        
 Declare @varStoredProc varchar(200)                                                                        
 Declare @varLogMsg  varchar(500)                                                                        
 Declare @vcRegValue  varchar(255)                                                                        
 Declare @varSPName  varchar(200)                                                                        
 Declare @varMessage  varchar(200)                                                                        
 Declare @varCount  Int                                                                        
 Declare @RunDate  DateTime                                                                        
 Declare @sRunDate  VarChar(8)                                                                        
 Declare @RowCount  Int                                                                        
                                                                        
 /*                                                                        
  DECLARE @intClientID  int                                                                        
  DECLARE @intJobID   int                                                                        
  DECLARE @intJobRunLogID int                                                                        
  DECLARE @intTestMode  int                                                                        
  DECLARE @intAuditMode  int                                                                        
  DECLARE @intTrackChanges int                                                                        
                                                                        
  SET  @intClientID  = 22054                                                                        
  SET  @intJobID   = 3060   
  SET  @intJobRunLogID = -1                 
  SET  @intTestMode  = 0                       
  SET  @intAuditMode  = 0                          
  SET  @intTrackChanges = 1                           
 */                                                                        
                                                             
 Set @varStoredProc = 'sp_CustomTrackChange_MaryKay_FML'                                                                        
                                         
 Begin Try                                                                        
                                                               
  If (@intTrackChanges=1)                                       
  Begin                                                                        
                                           
   /******************************************************************                                                      
     Set Run Date                                                                        
   *******************************************************************/                                                                         
   Set @varLogMsg = 'Set Run Date'                                                                         
                                                                        
   Exec sp_mapGetDBRegValue @intClientID,                                                                         
         @intJobID,                                            
         'JobRunDate',                                                                        
         @vcRegValue OUTPUT                                                 
                                                                                  
   If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                                                             
   Begin                                                                        
    Set @runDate = GetDate()                                                                        
   End                                                                        
   Else                                                                        
   Begin                                                                        
    Set @runDate = Convert (DateTime, @vcRegValue)                                                                        
   End                                                                        
                                                                        
   Set @sRunDate = Convert (VarChar(8),@RunDate,112)                                                                         
   Set @vcRegValue = NULL                                                                        
                                                     
   Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate                                                                        
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                        
                                                                        
   
                                                                 
  /*******************************************************************************************                                                                  
   ***** Error out the Pregnany Related (MAT) coverage closure (DEN)if the employee                                                           
   ***** goes into Bonding (PAR)coverage. Report the Bonfing Closure (DEN) - MAT..PAR..DEN                                                          
   *******************************************************************************************/                                                                  
                                                                     
      Set  @varLogMsg = 'Error out STD/STF if PLA/APF exists where enddate and effective date are equal'                                                                    
                                                                           
Update STF                                                                        
       Set mapErrorCode = 90                                                                        
                                                                          
      From DataIOGenericFMLA STF                                                                    
  Inner Join DataIOGenericFMLA APF                                                                        
On APF.mapJobId = STF.mapJobId                                                                        
     And APF.Field2 = STF.Field2                                                                 
     AND APF.KeyField2 in ('PLA')                                                                          
And APF.KeyField3 in ('APF')                          
     AND STF.KeyField2 in ('STD')                                                  
     And STF.KeyField3 in ('STF')                                                                        
     And APF.mapRecordType = 'D'                                                                        
     And APF.mapDirectionFlag = 0                                                                                                           
     And STF.mapErrorCode is null                                                  
                                                                                                                     
      Where STF.mapJobID = @intJobID                                                                        
  And STF.mapRecordType = 'D'                                                    
  And STF.mapDirectionFlag = 0                                                                        
  And STF.mapErrorCode Is Null                                                                        
  And STF.mapActionCode in ('N','C')                                                                                    
  And STF.KeyField3 In ('STF')                                                          
  And STF.KeyField1 = APF.KeyField1                          
  And STF.Field5 = APF.Field5                                                                
                                                                               
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                                                        
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               
                                                                         
   /*************************************************************************                                                                        
   Notes: If a new leave period is added as pending, AND  if we have already sent an approval,                                                                       
   we would not send a new row #4                                                                      
   *************************************************************************/                                                                         
   Set  @varLogMsg = 'New Pending Period already Approved'                                                                        
                                                                        
   Update D                                                                        
    Set mapErrorCode = 91,                                          
  Field40 = 90,                                                                        
  Field50 = @varLogMsg                                                                     
   From DataIOGenericFMLA D                                              
Inner Join ArchiveDataIOGenericFMLA A                                                                        
    On A.mapJobId = D.mapJobId                                                                        
    And A.Field2 = D.Field2                                            
    And A.KeyField2 In ('LOA')                                                                        
    And A.KeyField3 != 'PEN'                                                                      
    And A.mapRecordType = 'D'                                                                        
    And A.mapDirectionFlag = 0                                                                        
    --And IsNull (A.mapErrorCode,'')  Not In ('98','99')                                                                           
   Where D.mapJobID = @intJobID                                                                      
    And D.mapRecordType = 'D'                                                 
    And D.mapDirectionFlag = 0                                                                        
    And D.mapErrorCode Is Null                                                                        
    And D.mapActionCode In ('N')                   
    and d.KeyField3 = 'PEN'                                            
         
                                                                            
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                  
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                        
                   
                                                                         
                                                                      
   /*************************************************************************                       
   Notes: If there is a new approved leave period that is just an extension of the existing leave,                                                                       
   AND the Action/Reason code is the same as the last row that was sent, no new row will be sent.  #5                                                                      
   *************************************************************************/                 
                                                                        
    Set  @varLogMsg = 'Error out extension on approved leave where no change in Action/Reason on Archive'                                                                        
   Update D                               
   Set mapErrorCode = 92,                                                    
  Field40 = 97,                                                                        
  Field50 = @varLogMsg                       
   From DataIOGenericFMLA D                                                                        
   Inner Join ArchiveDataIOGenericFMLA A                                                                        
    On A.mapJobId = D.mapJobId                                         
    And A.Field2 = D.Field2                                                                         
    And A.KeyField2 = D.KeyField2                                                                       
    And A.KeyField3 = D.KeyField3                                                                        
    And A.mapRecordType = 'D'                                                                        
    And A.mapDirectionFlag = 0                                                                       
                                                                     
   Where D.mapJobID = @intJobID                                                                        
    And D.mapRecordType = 'D'                                                   
    And D.mapDirectionFlag = 0                                             
    And D.mapErrorCode Is Null                                                                        
    And D.mapActionCode = 'N'                                                                        
    And D.KeyField2 In ('LOA')                                                       
    And IsNull(D.Field1,'') = IsNull(A.Field1,'')                                                                        
    And IsNull(D.Field2,'') = IsNull(A.Field2,'')                                                                        
    And IsNull(D.Field3,'') = IsNull(A.Field3,'')                                                                        
    And IsNull(D.Field4,'') = IsNull(A.Field4,'')                                                                              
    And IsNull(D.Field6,'') = IsNull(A.Field6,'')                                                                        
    And IsNull(D.Field7,'') = IsNull(A.Field7,'')                                                                      
    And IsNull(D.Field8,'') = IsNull(A.Field8,'')                                                                      
    And IsNull(D.Field9,'') = IsNull(A.Field9,'')                                                    
    AND (CAST(D.Field5 as Date) >= CAST(A.Field5 as DATE))                                                     
                                                                            
                         
                                        
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                                              
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                 
                                                                 
                                                                  
  /*******************************************************************************************                                                                  
   ***** Error out the Pregnany Related (MAT) coverage closure (DEN)if the employee                                                           
   ***** goes into Bonding (PAR)coverage. Report the Bonfing Closure (DEN) - MAT..PAR..DEN                                                          
   *******************************************************************************************/                                                                  
                                                                     
      Set  @varLogMsg = 'If LOA/(MAT/DEN/PAR/DEN) record exists for the same Leave event - error out MAT DEN only'                                                                    
                                                                           
Update D                                                                        
       Set mapErrorCode = 97                                                                        
          
         From DataIOGenericFMLA D                                                                    
      Inner Join DataIOGenericFMLA M                                                                        
       On M.mapJobId = D.mapJobId                                                                        
       And M.Field2 = D.Field2                                                                 
       AND M.KeyField2 in ('STD')                                                                          
       And M.KeyField3 in ('STF')                                                  
       And D.KeyField3 in ('DEN')                                                                        
       And M.mapRecordType = 'D'                                                                        
       And M.mapDirectionFlag = 0                                                                    
-- AND M.mapActionCode in ('N','C')                                                                  
       And D.mapErrorCode is null                                                              
       --Inner Join DataIOGenericFMLA P                                                                        
       --On P.mapJobId = D.mapJobId                                                                        
       --And P.Field1 = D.Field1                                                                 
       --AND P.KeyField2 in ('LOA')                                                                          
       --And P.KeyField3 in ('BON')                                                  
       --And D.KeyField3 in ('DEN')                                                                 
       --And P.mapRecordType = 'D'                                                                        
    --And P.mapDirectionFlag = 0                                                                    
       --AND P.mapActionCode in ('N','C')                                                                  
       --And D.mapErrorCode is null                                                                      
                                                                                
      Where D.mapJobID = @intJobID                                                                        
       And D.mapRecordType = 'D'                                                                        
       And D.mapDirectionFlag = 0                                                                        
       And D.mapErrorCode Is Null                                                                        
       And D.mapActionCode in ('N','C')                                              
       And D.KeyField3 In ('DEN')                                                          
    And D.KeyField1 = M.KeyField1                                                                 
                                                                               
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                                                        
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                  
                                                      
                                                  
  /*******************************************************************************************                                            
   ***** Error out LOA DEN records that have had no previous rows sent  -- 29/07/2016                                                        
   *******************************************************************************************/                                                                  
                                   
      Set  @varLogMsg = 'Error out DEN rows with no previously sent rows (Approved/Appending)'                                                                    
                                                                           
Update D                                                                        
       Set mapErrorCode = 98                                                                        
  from DataIOGenericFMLA D                                      
  where mapJobID = @intJobID                                                
   AND D.KeyField3 = 'DEN'                                                
   AND NOT Exists (Select *                                                                                      
    From ArchiveDataIOGenericFMLAHistory A                                                                                      
    Where A.mapJobID = D.mapJobID                                                                                   
    AND A.Field2 = D.Field2   
    AND A.KeyField3 <> 'DEN')                                                     
                                                                               
                                  
      Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                                              
      Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                        
                                                      
                                                           
                                           
          
/*****************************************************************************************    
**************    
**************    
*****************************************************************************************/    
                                                                                
 END                                                                  
                                                                     
 End Try                                                                        
                                                
 Begin Catch                                                                        
    --Get the SP Name                                                                         
    SELECT @varSPName = OBJECT_NAME(@@PROCID)                               
                                                                        
    -- Store the Error Message in the var                                                                        
    SELECT @varMessage = ERROR_MESSAGE()                                                                        
                                                                        
    --This will Raise the Error with the SP Name :: Error Message Set Above                                                                        
    SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                        
                                                                        
    /*************************************************************************                                 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                        
  *************************************************************************/                                                                        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                        
                                                            
    RAISERROR(@varMessage, 16, 1)                      
 End Catch                                                                        
End  

GO
Exec Dba.StageToDbo
GO
  