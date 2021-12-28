CREATE PROCEDURE stage.sp_CustomTrackChange_PresenceHealth_FMLA                    
(                    
 @intClientID  as int,                    
 @intJobID   as int,                    
 @intJobRunLogID  as int,                    
 @intTestMode  as int,                    
 @intAuditMode  as int,                    
 @intTrackChanges as int                    
)                    
                    
AS         
/******************************************************************                    
Purpose : Custom Track Changes for Presence Health                   
                    
Returns : None                    
                    
Authors : Seamus Cunningham  May/06/2015                          
                    
History :    Larry Huse 5/12/16 - QC #205708 - Added logic for erroring out certain cancelled leave status records.
                   
Notes :          
                    
*******************************************************************/                    
DECLARE @varLogMsg  varchar(500)                              
DECLARE @varSPName  varchar(200)                    
DECLARE @varMessage  varchar(200)           
         
SET @varSPName = OBJECT_NAME(@@PROCID)           
        
BEGIN TRY        
IF (@intTrackChanges=1)                    
 BEGIN              
 /**********************************************************************        
 If a new leave period is added as pending,         
 if we have already sent an approval, we would not send a new row,         
 unless the Reason for Leave would change the category to a different category/code.         
         
 For example if a leave row is sent for an approved leave that is Medical         
 and then a new leave period is added as pending and it is still Medical,         
 no new row would be sent for the extension.          
         
 If a leave row is sent for an approved leave that is Medical         
 and then a new period is added and it is WC then we would send a new row.         
 In this instance a new effective date would be sent        
 **********************************************************************/        
 SET @varLogMsg = 'Error out PENDING Leave Periods that have appeared as APPROVED with the same Reason for Leave'         
         
 UPDATE D                    
  SET mapErrorCode = 90           
 From DataIOGenericFMLA D        
  INNER JOIN ArchiveDataIOGenericFMLA AD                    
   ON D.mapJobID = AD.mapJobID        
   AND D.KeyField1 = AD.KeyField1         
   AND AD.Field9 = 'APPROVED'           
   AND D.Field8 = AD.Field8                   
 Where         
  D.MapjobId = @intJobID        
  AND D.Field9 = 'PENDING'        
  AND D.Field7 Not in ('RFL','LDN')      
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg       
    
	/* Larry Huse 5/12/16 - QC #205708 - Added following for cancelled leaves */

SET @varLogMsg = 'Delete CANCELLED Leave Periods that have have an effective date prior to 8/12/2015'         
         
	/* There is bad data for cancelled records prior to 8/12/2015 that cause duplicate
		rows during the archival process.  Only option is to delete the records instead
		of trying to error them out.  LSH 5/13/16 */
delete       
 From DataIOGenericFMLA        
 Where         
  MapjobId = @intJobID        
  AND Field9 = 'CANCELLED'  
  and mapErrorCode is null      
  AND convert(datetime,isnull(Field5,'99991231')) < '20150812'     
      
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg       

	/* Larry Huse 5/12/16 - QC #205708 - Added following for cancelled leaves */


 SET @varLogMsg = 'Error out CANCELLED Leave Periods that have appeared as APPROVED and the leave event is OPEN with the same Reason for Leave'         
         
 UPDATE D          
  SET mapErrorCode = 95           
 From DataIOGenericFMLA D        
  INNER JOIN ArchiveDataIOGenericFMLA AD                    
   ON D.mapJobID = AD.mapJobID        
   AND D.KeyField1 = AD.KeyField1         
   AND AD.Field9 = 'APPROVED'           
   AND D.Field8 = AD.Field8                   
 Where         
  D.MapjobId = @intJobID        
  AND D.Field9 = 'CANCELLED'        
  AND D.Field50 = 'O'      
  and D.mapErrorCode is null      
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg       



    
 /******************************************************************     
 If a Confirmed RTW date has been coded and is in the future,   
 we will not send that RFL row until the Confirmed RTW date until it is equal to or less than the reporting date  
 ******************************************************************/  
  SET @varLogMsg = 'Error out Confirmed RTW that have a future date'        
    
/* lsh 7/13/16 - Added mapJobID = @intJobID to where clause */

  UPDATE D                    
  SET mapErrorCode = 91  
    From DataIOGenericFMLA D    
    Where D.Field10 is not null  
	and D.MapjobId = @intJobID        
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
 /******************************************************************     
 No rows will be sent if the Last Day Worked has not been coded  
 ******************************************************************/  
  SET @varLogMsg = 'Error out if the Last Day Worked has not been coded'        

/* lsh 7/13/16 - Added mapJobID = @intJobID to where clause */

    
  UPDATE D                    
  SET mapErrorCode = 92  
    From DataIOGenericFMLA D    
    Where D.Field11 is not null  
	and D.MapjobId = @intJobID        
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
              
END                    
                    
END TRY         
BEGIN CATCH                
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
END CATCH; 

go
dba.stagetodbo
go
