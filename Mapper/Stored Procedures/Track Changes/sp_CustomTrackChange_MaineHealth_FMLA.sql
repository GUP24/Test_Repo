Create procedure stage.sp_CustomTrackChange_MaineHealth_FMLA          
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
Purpose :          
          
Returns : None          
          
Authors : Seamus Cunningham  02/07/2014          
Reviewer: Sean Macklin   02/07/2014     
          
History :          
          
Notes :  Modified from: sp_CustomTrackChange_MaineHealth_P01        
          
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
          
 SET  @intClientID  = 22057          
 SET  @intJobID   = 3322          
 SET  @intJobRunLogID = -1          
 SET  @intTestMode  = 0          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 1          
*/          
          
SET @varStoredProc = 'sp_CustomTrackChange_MaineHealth_FMLA'          
          
BEGIN TRY          
          
IF (@intTrackChanges=1)          
BEGIN          
 /*************************************************************************          
  Keep count of the number of times a closed claim has been on file          
  -If status changes from Open -> Closed set the Count (Field40) to 1          
  -Else If status changes from Closed -> Open reset the Count (Field40)          
  -Else increment the Count (Field40) by 1          
 *************************************************************************/           
 SET @varLogMsg = ' Keep count of the number of times a closed claim has been on file'          
           
 UPDATE D          
 SET Field40 =           
  CASE           
   --For status changes, set constants          
   WHEN D.mapActionCode = 'C'           
   THEN          
    CASE           
     WHEN AD.Field19 = 'OP' AND D.Field19 = 'CL' THEN '1'          
     WHEN AD.Field19 = 'CL' AND D.Field19 = 'OP' THEN NULL              
    END          
              
   --For non-changes track up 21 times         
   WHEN D.mapActionCode IS NULL AND D.Field19 = 'CL' and isnull(AD.Field40,0) >= 25 THEN 25
   WHEN D.mapActionCode IS NULL AND D.Field19 = 'CL' and isnull(AD.Field40,0) < 25  THEN CONVERT(VARCHAR, CONVERT(INT, ISNULL( AD.Field40, '0')) + 1)      
       
  END          
 FROM DataIOGenericFMLA D          
  INNER JOIN ArchiveDataIOGenericFMLA AD          
   ON D.mapJobID = AD.mapJobID          
   AND D.KeyField1 = AD.KeyField1          
   AND D.KeyField2 = AD.KeyField2          
   AND D.KeyField3 = AD.KeyField3          
 WHERE D.mapJobId = @intJobID          
           
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
  
/*********************************************************************************          
 update closed count where KeyField3 has changed (Closed but No Intermittent hours reporting)          
*********************************************************************************/  
 SET @varLogMsg = 'Update2 (closed count)'  
    
 UPDATE D          
 SET 
	D.Field40 = AD2.CountCL,
	mapErrorCode = 91   

FROM DataIOGenericFMLA D

INNER JOIN 
	 (
	 Select 
	 AD.mapJobID,
	 AD.KeyField1, 
	 AD.KeyField2,
	 Max(isnull(AD.Field40,0)) as CountCL 
	 from ArchiveDataIOGenericFMLA AD 
	 WHERE AD.mapJobId = @intJobID  
	  and AD.Field19 = 'CL'
	  Group By AD.mapJobID, AD.KeyField1, AD.KeyField2 
	 ) AD2
    ON D.mapJobID = AD2.mapJobID          
   AND D.KeyField1 = AD2.KeyField1          
   AND D.KeyField2 = AD2.KeyField2 
  
 WHERE D.mapJobId = @intJobID  
 and D.mapActionCode = 'N'
 and D.Field12 = 'Intermittent'
 and D.Field19 = 'CL'
 and D.Field23 is NULL
 and D.Field40 is NULL

 Set @varLogMsg = @varLogMsg + ' - ' + cast(@@RowCount as varchar)
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg             

 /*************************************************************************          
  Error closed claims that have appeared more than 21 times - mapErrorCode 90           
 *************************************************************************/           
 SET @varLogMsg = 'Error closed claims that have appeared more than 21 times - mapErrorCode 90'          
           
 UPDATE D          
 SET mapErrorCode = 90 , 
Field2 = Null            
 FROM DataIOGenericFMLA D          
 WHERE D.mapJobId = @intJobID          
  AND D.mapActionCode IS NULL 
  AND D.Field19 = 'CL'          
  AND CONVERT(INT, D.Field40) > 21          
    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
           
-- /*************************************************************************          
-- Error out new records that are closed - mapErrorCode 91           
-- *************************************************************************/           
-- SET @varLogMsg = 'Error out new records that are closed - mapErrorCode 91'          
--           
-- UPDATE D          
-- SET mapErrorCode = 91,          
-- Field40 = '21'          
-- FROM DataIOGenericFMLA D          
-- WHERE D.mapJobId = @intJobID          
--  AND D.mapActionCode = 'N'           
--  AND D.Field19 = 'CL'          
-- 
-- EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          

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
