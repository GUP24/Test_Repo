create procedure stage.sp_CustomTrackChange_MGM (  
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
  
Authors : Ray Shannon 09/09/2016 QC#206573  
  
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
  
 Set @varStoredProc = 'sp_CustomTrackChange_MGM'  
  
 Begin Try  
  /*************************************************************************  
  Error out reported spouse terminations  
  *************************************************************************/   
  Set  @varLogMsg = 'Error out reported spouse terminations'  
  
  Update DIO  
   Set mapErrorCode = '99'  
  From DataIOGenericMGM DIO  
  Inner join ArchiveDataIOGenericMGM A  
   On A.mapJobId = DIO.mapJobId  
   And A.KeyField1 = DIO.KeyField1  
   And A.KeyField2 = DIO.KeyField2  
   And A.KeyField3 = DIO.KeyField3  
  Where DIO.mapJobID = @intJobID   
   And DIO.Field12 Is Not Null  
   And A.Field12 Is Not Null  
   And DIO.Field16 = 'SP'  
     
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 End Try  
  
 Begin Catch  
    --Get the SP Name  
    SELECT @varSPName = OBJECT_NAME(@@PROCID)  
  
    -- Store the Error Message in the var  
    Select @varMessage = ERROR_MESSAGE()  
  
    --This will Raise the Error with the SP Name :: Error Message Set Above  
    Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
  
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
