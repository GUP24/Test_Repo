CREATE PROCEDURE stage.sp_CustomTrackChange_NYLife_Lifecare_FMLA_PushReport          
(          
 @intClientID  as int,          
 @intJobID   as int,          
 @intJobRunLogID  as int,          
 @intTestMode  as int,          
 @intAuditMode  as int,          
 @intTrackChanges as int          
)          
AS Begin          
/******************************************************************          
Purpose :                    
Returns : None          
Authors : Seamus Cunningham         4/4/2017
Reviewer:
History :          
Notes :      
*******************************************************************/          

DECLARE @varStoredProc varchar(200)          
DECLARE @varLogMsg  varchar(500)          
DECLARE @vcRegValue  varchar(255)          
DECLARE @varSPName  varchar(200)          
DECLARE @varMessage  varchar(200)          

/*          
 DECLARE @intClientID  int          
 DECLARE @intJobID   int          
 DECLARE @intJobRunLogID int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          

 SET  @intClientID  = 22034          
 SET  @intJobID   = 5078          
 SET  @intJobRunLogID = -1          
 SET  @intTestMode  = 0          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 1          
*/          
         
SET @varStoredProc = 'sp_CustomTrackChange_NYLife_Lifecare_FMLA_PushReport'          

BEGIN TRY          

IF (@intTrackChanges=1)          
BEGIN       
   
 /*************************************************************************          
Compare Changes in RTW Status
Ie, When RTWDateTypeCode changes to any of the following 'P','V','C'
 *************************************************************************/ 
 UPDATE D  
 SET D.Field6 =         
 Case When Len(D.Field6) > 1 then  
 D.Field6 + ', ' + 'RTW Status'
 else ' RTW Status' end 

 FROM DataIOGenericFMLA D          
 Left Join ArchiveDataIOGenericFMLA AD          
   ON D.mapJobID = AD.mapJobID          
   AND D.KeyField1 = AD.KeyField1          
   AND D.KeyField2 = AD.KeyField2          
   AND D.KeyField3 = AD.KeyField3          
 WHERE D.mapJobId = @intJobID
 and IsNull(D.Field19,'') <> ''
 and IsNull(D.Field18,'') <> ''
 and IsNull(D.Field19,'') <> IsNull(AD.Field19,'')

  /*************************************************************************          
Compare Changes in Period End Date & Period Begin Date
Ie, When Period Date change, identify if it is Begin or End  
 *************************************************************************/ 
 UPDATE D  
 SET D.Field6 =  Replace(D.Field6,'Period Date',       

 Case 
 When IsNull(D.Field16,'') <> IsNull(AD.Field16,'') and IsNull(D.Field17,'') <> IsNull(AD.Field17,'') then 'Period End Date, Period Begin Date'
 When IsNull(D.Field16,'') <> IsNull(AD.Field16,'') then 'Period Begin Date'
 When IsNull(D.Field17,'') <> IsNull(AD.Field17,'') then 'Period End Date'
 End 
 )

 FROM DataIOGenericFMLA D 
          
 Left Join ArchiveDataIOGenericFMLA AD          
   ON D.mapJobID = AD.mapJobID          
   AND D.KeyField1 = AD.KeyField1          
   AND D.KeyField2 = AD.KeyField2          
   AND D.KeyField3 = AD.KeyField3      
       
 WHERE D.mapJobId = @intJobID
 and (
 IsNull(D.Field16,'') <> IsNull(AD.Field16,'')
 or
 IsNull(D.Field17,'') <> IsNull(AD.Field17,'')
 )

 /*************************************************************************          
Compare Changes in CHANGES IN FMLA/STATE LEAVE STATUS:
Ie, When Leave Period Status, Period Status Reason or Leave Period Schedule Type Change
 *************************************************************************/ 
 UPDATE D  
 SET D.Field6 =  Replace(D.Field6,'Status Reason',       
 Case 
 When IsNull(D.Field12,'') <> IsNull(AD.Field12,'') And IsNull(D.Field20,'') <> IsNull(AD.Field20,'') And IsNull(D.Field21,'') <> IsNull(AD.Field21,'') then 'Period Status, Status Reason, Schedule Type'
 When IsNull(D.Field20,'') <> IsNull(AD.Field20,'') And IsNull(D.Field21,'') <> IsNull(AD.Field21,'') then 'Period Status, Status Reason'
 When IsNull(D.Field12,'') <> IsNull(AD.Field12,'') And IsNull(D.Field21,'') <> IsNull(AD.Field21,'') then 'Status Reason, Schedule Type'
 When IsNull(D.Field12,'') <> IsNull(AD.Field12,'') And IsNull(D.Field20,'') <> IsNull(AD.Field20,'') then 'Period Status, Schedule Type'
 When IsNull(D.Field12,'') <> IsNull(AD.Field12,'') then 'Schedule Type'
 When IsNull(D.Field20,'') <> IsNull(AD.Field20,'') then 'Period Status'
 When IsNull(D.Field21,'') <> IsNull(AD.Field21,'') then 'Status Reason'
 End 
 )

 FROM DataIOGenericFMLA D 
          
 Left Join ArchiveDataIOGenericFMLA AD          
   ON D.mapJobID = AD.mapJobID          
   AND D.KeyField1 = AD.KeyField1          
   AND D.KeyField2 = AD.KeyField2          
   AND D.KeyField3 = AD.KeyField3      
       
 WHERE D.mapJobId = @intJobID
 and (
 IsNull(D.Field12,'') <> IsNull(AD.Field12,'')
 or
 IsNull(D.Field20,'') <> IsNull(AD.Field20,'')
 or
 IsNull(D.Field21,'') <> IsNull(AD.Field21,'')
 )
  
/*************************************************************************          
Compare Changes in Were Report Reason not showing
 *************************************************************************/ 

  UPDATE D  
	SET D.Field6 =
	
	Case When D.mapActionCode = 'N' Then 'New Period' Else
	
	Case When IsNull (D.Field15,'') <> IsNull (AH.Field15,'') Then 'LastDayWorked, ' Else '' End
	+ Case When IsNull (D.Field17,'') <> IsNull (AH.Field17,'') Then 'Period End Date, ' Else '' End
	+ Case When IsNull (D.Field16,'') <> IsNull (AH.Field16,'') Then 'Period Begin Date, ' Else '' End
	+ Case When IsNull (D.Field20,'') <> IsNull (AH.Field20,'') Then 'Period Status, ' Else '' End
	+ Case When IsNull (D.Field21,'') <> IsNull (AH.Field21,'') Then 'Status Reason, ' Else '' End
	+ Case When IsNull (D.Field12,'') <> IsNull (AH.Field12,'') Then 'Schedule Type, ' Else '' End
	+ Case When IsNull (D.Field70,'') <> IsNull (AH.Field70,'') Then 'Leave Status, ' Else '' End
	+ Case When IsNull (D.Field18,'') <> IsNull (AH.Field18,'') Then 'RTW Date, ' Else '' End
	+ Case When IsNull (D.Field19,'') <> IsNull (AH.Field19,'') Then 'RTW Status, ' Else '' End
	+ Case When IsNull (D.Field11,'') <> IsNull (AH.Field11,'') Then 'Leave Reason, ' Else '' End
	
	End

  FROM DataIOGenericFMLA D 

  Left Join ArchiveDataIOGenericFMLA AH          
	ON D.mapJobID = AH.mapJobID          
	AND D.KeyField1 = AH.KeyField1          
	AND D.KeyField2 = AH.KeyField2          
	AND D.KeyField3 = AH.KeyField3 

  WHERE D.mapJobId = @intJobID
	and IsNull(D.Field6,'') = ''

/*************************************************************************          
If Report Reason still not showing, Error out
 *************************************************************************/ 
 
 UPDATE D 
 SET D.mapErrorCode = 98          
 FROM DataIOGenericFMLA D          
  WHERE D.mapJobId = @intJobID          
  AND D.mapActionCode = 'C'  
  AND D.mapErrorCode IS NULL     
  AND IsNull(D.Field6,'') = ''

 /*************************************************************************          
  Keep count of the number of times a closed claim has been on file          
  -If status changes from Open -> Closed set the Count (Field69) to 1          
  -Else If status changes from Closed -> Open reset the Count (Field69)          
  -Else increment the Count (Field69) by 1          
 *************************************************************************/           

SET @varLogMsg = ' Keep count of the number of times a closed claim has been on file'          

Declare @OpenValue as Varchar(2) = 'O'
Declare @CloseValue as Varchar(2) = 'C'

 UPDATE D          
 SET Field69 =           
  CASE           
   --For status changes, set constants          
   WHEN D.mapActionCode = 'C'           
   THEN          
    CASE           
     WHEN AD.Field70 = @OpenValue AND D.Field70 = @CloseValue  THEN '1'          
     WHEN AD.Field70 = @CloseValue  AND D.Field70 = @OpenValue THEN NULL              
    END          

	--For New-Records 
	WHEN D.mapActionCode = 'N' AND D.Field70 = @CloseValue 
	THEN CONVERT(VARCHAR, CONVERT(INT, ISNULL( AD.Field69, '0')) + 1) 

   --For non-changes          
   WHEN D.mapActionCode IS NULL AND D.Field70 = @CloseValue       
   THEN CONVERT(VARCHAR, CONVERT(INT, ISNULL( AD.Field69, '0')) + 1)          
  END         
 FROM DataIOGenericFMLA D          
  left JOIN ArchiveDataIOGenericFMLA AD          
   ON D.mapJobID = AD.mapJobID          
   AND D.KeyField1 = AD.KeyField1          
   AND D.KeyField2 = AD.KeyField2          
   AND D.KeyField3 = AD.KeyField3          
 WHERE D.mapJobId = @intJobID          

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
 /*************************************************************************          
  Error closed claims that have appeared more than 1 times - mapErrorCode 90           
 *************************************************************************/           

 SET @varLogMsg = 'Error closed claims that have appeared more than 1 times - mapErrorCode 90'          

 UPDATE D          
 SET mapErrorCode = 90          
 FROM DataIOGenericFMLA D          
 WHERE D.mapJobId = @intJobID          
  AND D.mapActionCode IS NULL          
  AND D.Field70 = @CloseValue         
  AND CONVERT(INT, D.Field69) > 1          

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
           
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

End

go
dba.stagetodbo
go
