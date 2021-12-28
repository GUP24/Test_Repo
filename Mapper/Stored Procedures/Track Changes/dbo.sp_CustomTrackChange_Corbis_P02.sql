create procedure stage.sp_CustomTrackChange_Corbis_P02  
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
Purpose : Updates Field3 with RunDate for new DEPs  
    Updates Field11 with mapActionCode for DEPs  
    Updates Field2 with Record Count for the Trailer  
  
Returns : None  
  
Authors : Patrick Killalea 10/17/2013  
  
History : Jeremy Gannaway 10/24/2013  
    -Modified to look for mapActionCode A instead of N for new  
    records  
		  Patrick Killalea 03/03/2014
	-Commented out code which updates Field3 per QC#190269. This Field is now being filled in Dynamic Mapping.
  
Notes:  
  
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
  
 SET  @intClientID  = 7049  
 SET  @intJobID    = 3148  
 SET  @intJobRunLogID  = -1  
 SET  @intTestMode   = 0  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 1  
*/  
  
  
BEGIN TRY  
SET @varStoredProc = 'sp_CustomTrackChange_Corbis_P02'  
  
IF (@intTrackChanges=1)  
BEGIN  
 ----Update Field3 with RunDate where DEP is new  --PK (3/3/2014) Commented out this code per QC#190269
 --UPDATE DataIOGenericBSWIFT  
 --SET Field3 = CONVERT(VARCHAR(20),getdate(),101)  
 --WHERE mapJobID = @intJobID  
 -- AND mapActionCode = 'A'  
 -- AND mapRecordType ='D'  
  
 --Update Field11 with Action Code  
 UPDATE DataIOGenericBSWIFT  
 SET Field11 = mapActionCode  
 WHERE mapJobID = @intJobID  
  AND mapRecordType ='D'  
  
 --Update Field2 with Record Count for the Trailer  
 UPDATE DataIOGenericBSWIFT  
 SET Field2 = ( SELECT COUNT(mapRecordID)   
     FROM DataIOGenericBSWIFT   
     WHERE mapRecordType = 'D'   
      AND mapJobID = @intJobID  
      AND mapErrorCode IS NULL  
      AND mapActionCode IS NOT NULL)  
 WHERE mapJobID = @intJobID  
 AND mapRecordType ='T'  
  
 SET @iRowCount = @@ROWCOUNT  
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
END  
  
END TRY  
BEGIN CATCH  
   --Get the SP Name  
   SELECT @varSPName = OBJECT_NAME(@@PROCID)  
  
   -- Store the Error Message in the var  
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
  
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
