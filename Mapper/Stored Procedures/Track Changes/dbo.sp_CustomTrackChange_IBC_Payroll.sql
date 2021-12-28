create procedure stage.sp_CustomTrackChange_IBC_Payroll  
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
  
Authors : Richard W Collins  11/24/2014  
  
History :  
  
Notes :  New Feed QC #198005
  
*******************************************************************/  
  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
DECLARE @vcRegValue  varchar(255)  
DECLARE @varSPName  varchar(200)  
DECLARE @varMessage  varchar(200)  
DECLARE @dtRunDate  datetime  
DECLARE @dtePayrollBeginDate  DATETIME                                                        
DECLARE @dtePayrollEndDate    DATETIME   
DECLARE @intDaysInJobPeriod as int = 7
/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
 DECLARE @intJobRunLogID int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intClientID  = 20023  
 SET  @intJobID   = 3703  
 SET  @intJobRunLogID = -1  
 SET  @intTestMode  = 0  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 1  
*/  
  
SET @varStoredProc = 'sp_CustomTrackChange_IBC_Payroll'  
  
BEGIN TRY  

IF (@intTrackChanges=1)  
BEGIN  
  
 /******************************************************************  
   Get Run Date  
 *******************************************************************/  
 SET @varLogMsg = 'Get Run Date'  
  
 
EXEC sp_Util_BAS_PayPeriodDates @intClientID,
                                @intJobID,
                                @intDaysInJobPeriod,  --# of days in period
                                0,  -- do not update LastRunDate
                                @dtRunDate OUTPUT,
                                @dtePayrollBeginDate OUTPUT, 
                                @dtePayrollEndDate OUTPUT
                                
  
 SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 101)  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  
 /*************************************************************************  
   Maintain Closed Date  
   -If status changes from Open -> Closed set Field40 to RunDate  
   -Else If status changes from Closed -> Open clear out Field40  
   -Else If status is Closed on a New Record set Field40 to RunDate  
 *************************************************************************/  
 SET @varLogMsg = 'Create Temp Table With Archive Data'  
   
 SELECT KeyField2, Field26, Field40 INTO #tmpArchive  
 FROM ArchiveDataIOGenericBAS   
 WHERE mapJobID = @intJobID  
  AND mapRecordType = 'D'
   
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 CREATE NONCLUSTERED INDEX IDX_t ON #tmpArchive (KeyField2) INCLUDE (Field26, Field40)  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
   
 SET @varLogMsg = 'Maintain Closed Date'  
  
 UPDATE D  
 SET Field40 =  
   CASE  
    WHEN AD.Field26 = 'Open' AND D.Field26 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))  
    WHEN AD.Field26 = 'Closed' AND D.Field26 = 'Open' THEN NULL      
    WHEN AD.Field26 IS NULL AND D.Field26 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))  
    ELSE AD.Field40  
   END  
 FROM DataIOGenericBAS D  
  LEFT JOIN #tmpArchive AD  
   ON D.KeyField2 = AD.KeyField2
 WHERE D.mapJobID = @intJobID  
   AND D.mapRecordType = 'D'
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
   
 /*************************************************************************  
   Error Out Closed Claims  
   -If current status is Closed and Field78 is older than 2 weeks, error out  
 *************************************************************************/  
 SET @varLogMsg = 'Error Out Closed Claims'  
  
 UPDATE D  
 SET mapErrorCode = 99  
 FROM DataIOGenericBAS D  
 WHERE D.mapJobId = @intJobID    
  AND D.mapRecordType = 'D'
  AND D.mapErrorCode IS NULL  
  AND D.Field26 = 'Closed'   
  AND DATEDIFF(DAY, CONVERT(DATE, D.Field40), @dtRunDate) >= 14  
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
 

   
 DROP TABLE #tmpArchive  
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
