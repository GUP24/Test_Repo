Create Procedure stage.sp_CustomTrackChange_Corbis_Commuter (      
 @intClientID  as int,      
 @intJobID   as int,      
 @intJobRunLogID  as int,      
 @intTestMode  as int,      
 @intAuditMode  as int,      
 @intTrackChanges as int)      
      
As Begin      
      
/******************************************************************      
Purpose : To Eliminate termed changes from appearing on the file      
      
Returns : None      
      
Authors : Ray Shannon 13 April 2016 QC# 205146      
      
History :       
      
Notes : Gets called from Core Logic and is a named parameter in the registry.      
      
*******************************************************************/      
Begin Try    
    
 Declare @varStoredProc varchar(200)      
 Declare @varLogMsg  varchar(500)      
 Declare @vcRegValue  varchar(255)      
 Declare @varSPName  varchar(200)      
 Declare @varMessage  varchar(200)      
 Declare @varCount  Int      
 Declare @RunDate  DateTime      
 Declare @sRunDate  VarChar(8)      
      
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
      
 Set @varStoredProc = 'sp_CustomTrackChange_Corbis_Commuter'      
      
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
      
        
      
  /*************************************************************************      
  Error out reported Termed Employees      
  *************************************************************************/       
  Set  @varLogMsg = 'Error out reported Termed Employees'      
      
  Update DIO      
   Set mapErrorCode = 97      
   From DataIOGenericBSWIFT DIO      
   Inner Join ArchiveDataIOGenericBSWIFT ADIO      
    On ADIO.mapJobId = DIO.mapJobId      
    --And DIO.mapRecordType = ADIO.mapRecordType      
    And ADIO.KeyField1 = DIO.KeyField1      
    And ADIO.KeyField2 = DIO.KeyField2      
    And ADIO.KeyField3 = DIO.KeyField3      
   Where DIO.mapJobID = @intJobID      
     AND ISNULL(ADIO.Field14,'') <> ''      
     AND DIO.mapActionCode = 'C'
     AND ADIO.mapErrorCode is null      
            
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
End Try    
    
Begin Catch      
      
    /*************************************************************************      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor      
  *************************************************************************/      
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
      
    RAISERROR(@varMessage, 16, 1)      
End Catch    
End  


go
dba.stagetodbo
go
