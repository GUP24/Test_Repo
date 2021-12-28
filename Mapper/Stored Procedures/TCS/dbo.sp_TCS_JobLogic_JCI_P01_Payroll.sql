CREATE PROCEDURE stage.sp_TCS_JobLogic_JCI_P01_Payroll    
(  
 @intClientID    as int,       
 @intJobID      as int,    
 @intSystemID  as int,    
 @intJobRunLogID  as int,    
 @intTestMode    as int,      
 @intAuditMode    as int,      
 @intTrackChanges as int      
)    
AS    
    
/******************************************************************    
Purpose : This Proc will run job-specific logic for the JCI P01    
    
Inputs  :   ClientID    
   JobID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : Jeremy Gannaway   12/22/2010    
    
History: Jeremy Gannaway   08/23/2013  QC# 181518    
   -Modified Reporting Period Date Logic to be more flexible    
   to work with for Holiday Processing    
       
   Jeremy Gannaway   09/25/2013  QC# 183149    
   -Modified EARNING_CODE mapping    
   -Removed unneeded tables/fields in joins    
       
   Jeremy Gannaway   01/02/2014    
   -Modified logic for @PayPeriodEndDate    
    
   Seamus Cunningham   06/20/2014    
   -QC-193517:  
   -Add logic for DataIOIndividualAgreement  
   -Policy 00466768 except divs 0026 and 0027  
       
   Seamus Cunningham   01/08/2014        
   -QC-195126:      
   -Add logic for DataIOIndividualAgreement      
   -Policy 00562041 except divs 0152 and 0153
   
   Gopala		03/17/2017
   -QC-207336
   -Updated policies to be excluded in the file (0029, 0158 & 0159)
Notes:      
    
*******************************************************************/    
    
DECLARE @intError    int    
DECLARE @varMessage    varchar(255)    
DECLARE @varSPName    varchar(50)    
    
DECLARE @varStoredProc   varchar(200)    
DECLARE @varLogMsg    varchar(500)    
DECLARE @vcRegValue    varchar(255)     
    
DECLARE @dtRunDate    datetime    
DECLARE @ReportingEndDate  datetime    
DECLARE @ReportingStartDate  datetime    
DECLARE @PayPeriodEndDate  datetime    
    
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intClientID  = 20022    
 SET  @intJobID    = 1460    
 SET  @intJobRunLogID  = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 0    
*/    
    
SET @varStoredProc = object_name(@@PROCID)    
    
/******************************************************************    
  Set Run Date    
*******************************************************************/    
SET @varLogMsg = 'Set Run Date'    
    
EXEC sp_mapGetDBRegValue @intClientID,    
    @intJobID,    
    'JobRunDate',    
    @vcRegValue OUTPUT    
    
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)    
BEGIN    
 SET @dtRunDate = GETDATE()    
END    
ELSE    
BEGIN    
 SET @dtRunDate = CONVERT(DATETIME, @vcRegValue)    
END    
    
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120)    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
    
/******************************************************************    
  Set Reporting Period Dates    
*******************************************************************/    
SET @varLogMsg = 'Set Reporting Period Dates'    
      
SET @ReportingEndDate = CONVERT(DATETIME, CONVERT(DATE, @dtRunDate)) + '23:59:59.997'    
SET @ReportingEndDate = DATEADD(DAY, -1, @ReportingEndDate)    
    
EXEC sp_mapGetDBRegValue @intClientID,     
  @intJobID,     
  'LastRunDate',     
  @vcRegValue Output     
      
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)     
BEGIN    
 SET @ReportingStartDate = DATEADD(DAY,-7, CONVERT(DATE, @dtRunDate))    
END    
ELSE    
BEGIN    
 SET @ReportingStartDate = CONVERT(DATE, @vcRegValue)    
END    
    
--If current rundate is Monday, then use prior Saturday    
--Else use next Saturday    
SET @PayPeriodEndDate =      
 CASE     
  WHEN DATENAME(WEEKDAY, @dtRunDate) = 'Monday'     
  THEN DATEADD(DAY, 5, (DATEADD(WEEK, DATEDIFF(WEEK, 0, @dtRunDate) - 1,0)))    
  ELSE DATEADD(WEEK, 1, DATEADD(DAY, 5, (DATEADD(WEEK, DATEDIFF(WEEK, 0, @dtRunDate) - 1,0))))    
 END    
    
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @ReportingStartDate, 120) + ' - ' + CONVERT(VARCHAR, @ReportingEndDate, 120)    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
    
/******************************************************************    
  Detail Record Mapping    
*******************************************************************/    
     
SET @varLogMsg = 'Detail Record Mapping'     
    
SELECT DISTINCT    
   CP.SubscriberID as KeyField1      -- KeyField1 (SubscriberID)    
  ,CP.ClaimID as KeyField2       -- KeyField2 (ClaimID)    
  ,CP.ClaimPaymentID as KeyField3      -- KeyField3 (ClaimPaymentID)    
  ,RTRIM(LTRIM(ICI.EmployeeId)) As SSN --EmployeeId    
--  ,IsNull (dw.EmployeeIdentifier,RTRIM(LTRIM(ICI.EmployeeId))) As SSN --EmployeeId    
  ,'2613' AS EARNING_CODE    
  --,CASE            -- CHECK_NUMBER    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 7 THEN '0'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 14 THEN '1'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 21 THEN '2'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 28 THEN '3'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 35 THEN '4'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 42 THEN '5'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 49 THEN '6'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 56 THEN '7'    
  -- WHEN DATEDIFF(dd, CPD.BeginDate, @PayPeriodEndDate) <= 63 THEN '8'    
  -- ELSE '9'       
  --END AS CHECK_NUMBER
  ,'0' AS CHECK_NUMBER    
  ,CPD.ComponentAmount AS DOLLARS      -- DOLLARS    
INTO #tmpData    
FROM DataIOClaimPayment CP    
 INNER JOIN DataIOClaimPaymentDetail CPD    
  ON  CP.ClaimID = CPD.ClaimID    
  AND CP.ClaimPaymentID = CPD.ClaimPaymentID    
  AND CP.mapJobID = CPD.mapJobID    
 INNER JOIN DataIOMember ME    
  ON CP.MemberID = ME.MemberID    
  AND CP.mapJobID = ME.mapJobID    
 INNER JOIN DataIOInsuredClaimInfo ICI    
  ON  CP.ClaimID = ICI.ClaimID    
  AND CP.mapJobID = ICI.mapJobID    
  --QC-193517: Join DataIOIndividualAgreement --------------------------   
 Left Join DataIOIndividualAgreement IA    
 On CP.ClaimID = IA.ClaimID    
 And CP.mapJobID = IA.mapJobID    
 -----------------------------------------------------------------------  
 --Left Outer Join dwMapRecord8 dw    
 -- On dw.mapJobID = CP.mapJobID    
 -- And dw.TaxpayerIdentifier = REPLACE(ME.SSN, '-', '')    
WHERE CP.mapJobID = @intJobID    
 AND CPD.ComponentAmount IS NOT NULL    
 AND CPD.ComponentCode IN ('BB','PSS','RBB','PER','EO','SD','ESTSD','OVPR')    
  --QC-193517: Add to WHERE --------------------------------------------  
 AND NOT (IA.PolicyID = '00466768' AND IA.DivisionID in ('0026', '0027', '0029', '0158', '0159'))  
 -----------------------------------------------------------------------  
--QC-195126: Add to WHERE --------------------------------------------      
 AND NOT (IA.PolicyID = '00562041' AND IA.DivisionID in ('0152', '0153'))      
 -----------------------------------------------------------------------    
INSERT INTO DataIOGeneric    
  ([mapJobID]    
  ,[mapJobRunLogID]    
  ,[mapDirectionFlag]    
  ,[mapSystemID]    
  ,[mapClientID]    
  ,[mapRecordType]    
  ,[mapActionCode]    
  ,[mapErrorCode]    
      
  ,[KeyField1]    
  ,[KeyField2]    
  ,[KeyField3]    
  ,[Field1]    
  ,[Field2]    
  ,[Field3]    
  ,[Field4]    
  ,[Field5]    
  ,[Field6]    
  ,[Field7]    
  ,[Field8]    
  ,[Field9]    
  ,[Field10]    
  ,[Field11]    
  ,[Field12])    
SELECT DISTINCT    
   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'DT'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,NULL            -- [mapErrorCode]    
      
  ,KeyField1           -- KeyField1 (SubscriberID)    
  ,KeyField2           -- KeyField2 (ClaimID)    
  ,KeyField3           -- KeyField3 (ClaimPaymentID)    
  ,REPLACE(CONVERT(varchar, @PayPeriodEndDate, 101), '/', '') -- PAY_PERIOD_END_DATE    
  ,SSN            -- SSN    
  ,'N'            -- SHIFT    
  ,EARNING_CODE          -- EARNING_CODE    
  ,CHECK_NUMBER          -- CHECK_NUMBER    
  ,SUM(DOLLARS)          -- DOLLARS    
 ,'0'            -- HOURS    
  ,'0.00'            -- RATE    
  ,NULL            -- GL_ACCT_CD    
  ,'N'            -- GROSS_UP_FLAG    
  ,NULL            -- RUNID    
  ,CHAR(13)           -- Addid to preserve trailing delimiter    
FROM #tmpData    
GROUP BY KeyField1, KeyField2, KeyField3, SSN, EARNING_CODE, CHECK_NUMBER    
ORDER BY SSN, CHECK_NUMBER    
    
DROP TABLE #tmpData    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END           
    
/******************************************************************    
  Trailer Record Mapping    
*******************************************************************/    
     
SET @varLogMsg = 'Trailer Record Mapping'     
    
DECLARE @DetailRecords int    
DECLARE @Dollars Decimal(10,2)    
    
SELECT @DetailRecords = COUNT(*)    
FROM DataIOGeneric    
WHERE mapJobID = @intJobID    
 AND mapJobRunLogID = @intJobRunLogID    
 AND mapRecordType = 'DT'    
     
SELECT @Dollars = SUM(CONVERT(Decimal(10,2), Field6))    
FROM DataIOGeneric    
WHERE mapJobID = @intJobID    
 AND mapJobRunLogID = @intJobRunLogID    
 AND mapRecordType = 'DT'    
    
DECLARE @key varchar(30)    
    
SELECT @key = convert(varchar, getdate(), 121)    
    
SELECT @key = REPLACE(@key, '-','')    
SELECT @key = REPLACE(@key, ' ','')    
SELECT @key = REPLACE(@key, ':','')    
SELECT @key = REPLACE(@key, '.','')    
    
INSERT INTO DataIOGeneric    
  ([mapJobID]    
  ,[mapJobRunLogID]    
  ,[mapDirectionFlag]    
  ,[mapSystemID]    
  ,[mapClientID]    
  ,[mapRecordType]    
  ,[mapActionCode]    
  ,[mapErrorCode]    
      
  ,[KeyField1]    
  ,[KeyField2]    
  ,[KeyField3]    
  ,[Field1]    
  ,[Field2]    
  ,[Field3]    
  ,[Field4])    
SELECT   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'TR'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,NULL            -- [mapErrorCode]    
      
  ,@key            -- [KeyField1]    
  ,@key            -- [KeyField2]    
  ,@key            -- [KeyField3]    
  ,@DetailRecords          -- NBR OF DETAIL RECORDS    
  ,@Dollars           -- SUM OF DOLLARS    
  ,'0'            -- SUM OF HOURS    
  ,'0.00'            -- SUM OF RATE    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END          
     
/******************************************************************    
  Set LastRunDate Registry Key For Next Run    
*******************************************************************/    
SET @varLogMsg = 'Set LastRunDate Registry Key For Next Run'     
    
UPDATE mapJobsRegistry    
SET Value = CONVERT(VARCHAR, @dtRunDate, 101),    
 DataChangeDate = GETDATE(),    
 AuditLogonID = 'sp_TCS_JobLogic_JCI_P01_Payroll'    
WHERE mapJobsId = @intJobID    
 And KeyValue = 'LastRunDate'    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END          
    
RETURN    
    
ERRORHANDLER:    
 --Get the SP Name
 SELECT @varSPName = object_name(@@PROCID)    
    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'    
   ELSE 'General Error at ' + Cast(@intError as varchar)    
  END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
     
 /*************************************************************************    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0    
     
     
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN    
 Go
 
 Exec dba.StageToDbo
 Go
 
 