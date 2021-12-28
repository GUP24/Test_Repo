Create Procedure stage.sp_CustomTrackChange_CocaColaBottling_ToReed_232 (  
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
  
Authors : Larry Huse TASK0263473 
  
History :  
  
Notes :  
  
*******************************************************************/  
  
 Declare @varStoredProc varchar(200)  
 Declare @varLogMsg  varchar(500)  
 Declare @vcRegValue  varchar(255)  
 Declare @varSPName  varchar(200)  
 Declare @varMessage  varchar(200)  
 Declare @varCount  Int  
  
 /*  
  DECLARE @intClientID  int  
  DECLARE @intJobID   int  
  DECLARE @intJobRunLogID int  
  DECLARE @intTestMode  int  
  DECLARE @intAuditMode  int  
  DECLARE @intTrackChanges int  
  
  SET  @intClientID  = 22064  
  SET  @intJobID   = 3606  
  SET  @intJobRunLogID = -1  
  SET  @intTestMode  = 0  
  SET  @intAuditMode  = 0  
  SET  @intTrackChanges = 1  
 */  
  
 Set @varStoredProc = object_name(@@procid)  
  
 Begin Try  
  /*************************************************************************  
  Error out records that opened and closed in same motnh  
  *************************************************************************/   
  --Set  @varLogMsg = 'Error out records that opened and closed in same motnh'  
    
  --Update D  
  -- Set mapErrorCode = 99  
  --From DataIOGenericBAS D  
  --Inner Join ArchiveDataIOGenericBAS A  
  -- On A.mapJobId = D.mapJobId  
  -- And D.mapRecordType = A.mapRecordType  
  -- And A.KeyField1 = D.KeyField1  
  -- And A.KeyField2 = D.KeyField2  
  -- And A.KeyField3 = D.KeyField3  
  --Where D.mapJobID = @intJobID  
  -- And D.mapRecordType = 'DT'  
  -- And D.mapDirectionFlag = 0  
  -- And D.mapErrorCode Is Null  
  -- And D.mapActionCode = 'C'  
  -- And D.Field8 = 'CLOSED'  
  -- And A.Field8 = 'CLOSED'  
  -- And A.Field6 Is Not Null  
     
  --Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)  
  --Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  
  /*************************************************************************  
  Mark Highlight Fields  
  *************************************************************************/   
  Set  @varLogMsg = 'Mark Highlight Fields'  
  
  Update D  
  
   Set Field20 = Case When D.mapActionCode = 'N' Then 'Field01' Else '' End  
      + Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') or D.mapActionCode = 'N' Then 'Field02' Else '' End  
      + Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') or D.mapActionCode = 'N' Then 'Field03' Else '' End  
      + Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') or D.mapActionCode = 'N' Then 'Field04' Else '' End  
      + Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') or D.mapActionCode = 'N' Then 'Field05' Else '' End  
      + Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') or D.mapActionCode = 'N' Then 'Field06' Else '' End  
      + Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') or D.mapActionCode = 'N' Then 'Field07' Else '' End  
      + Case When D.mapActionCode = 'N' Then 'Field08' Else '' End  
      + Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') or D.mapActionCode = 'N' Then 'Field09' Else '' End  
      + Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') or D.mapActionCode = 'N' Then 'Field10' Else '' End  
      + Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') or D.mapActionCode = 'N' Then 'Field11' Else '' End  
      + Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') or D.mapActionCode = 'N' Then 'Field12' Else '' End  
      + Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') or D.mapActionCode = 'N' Then 'Field13' Else '' End  
      + Case When D.mapActionCode = 'N' Then 'Field14' Else '' End  
      + Case When D.mapActionCode = 'N' Then 'Field15' Else '' End  
      + Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') or D.mapActionCode = 'N' Then 'Field16' Else '' End  
      + Case When D.mapActionCode = 'N' Then 'Field17' Else '' End  
        
  From DataIOGenericBAS_232 D  
  Left Join ArchiveDataIOGenericBAS_232 A  
   On A.mapJobId = D.mapJobId  
   And D.mapRecordType = A.mapRecordType  
   And A.KeyField1 = D.KeyField1  
   And A.KeyField2 = D.KeyField2  
   And A.KeyField3 = D.KeyField3  
  Where D.mapJobID = @intJobID  
   And D.mapRecordType = 'DT'  
   And D.mapDirectionFlag = 0  
   And D.mapErrorCode Is Null  
   And D.mapActionCode Is Not Null  
  
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  Set  @varLogMsg = 'Update Correction Identifier field'  
  
  update D
  set Field18 = case
					when D.mapActionCode = 'N'
						then 'N'
					when D.mapActionCode = 'C' and len(isnull(D.Field20,'')) > 0
						then 'C'
				end
  From DataIOGenericBAS_232 D  
  Where D.mapJobID = @intJobID  
   And D.mapRecordType = 'DT'  
   And D.mapDirectionFlag = 0  
   And D.mapErrorCode Is Null  

  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


 End Try  
   
 Begin Catch  
    --Get the SP Name
    SELECT @varSPName = object_name(@@PROCID)  
  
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
  
  go

  dba.stagetodbo
  go
