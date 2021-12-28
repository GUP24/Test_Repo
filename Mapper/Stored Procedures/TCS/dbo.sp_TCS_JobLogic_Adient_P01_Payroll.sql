CREATE PROCEDURE stage.sp_TCS_JobLogic_Adient_P01_Payroll    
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
    
Authors : Larry Huse 2/12/2020 
    
History: 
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
 SET @dtRunDate = convert(datetime,convert(varchar(10),GETDATE(),112))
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
    
declare @FileNamePrefix varchar(255)

select @vcRegValue = Value
from mapJobsRegistry
where mapJobsID = @intJobID
and KeyValue = 'FileNamePrefix'

select @FileNamePrefix = isnull(@vcRegValue,'')


/******************************************************************    
  Detail Record Mapping    
*******************************************************************/    
     
SET @varLogMsg = 'Detail Record Mapping'     
    
SELECT DISTINCT    
   CP.SubscriberID as KeyField1      -- KeyField1 (SubscriberID)    
  ,CP.ClaimID as KeyField2       -- KeyField2 (ClaimID)    
  ,CP.ClaimPaymentID as KeyField3      -- KeyField3 (ClaimPaymentID)    
  ,isnull(RTRIM(LTRIM(ICI.EmployeeId)),rtrim(ltrim(Demo.EmployeeID))) As EmployeeID --EmployeeId    
  ,'2613' AS EARNING_CODE    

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
 Left Join DataIOIndividualAgreement IA    
 On CP.ClaimID = IA.ClaimID    
 And CP.mapJobID = IA.mapJobID    
 left join DataIOTCSDemo Demo
	on Demo.mapJobID = ICI.mapJobID
		and replace(Demo.EmployeeTaxpayerID,'-','') = replace(me.ssn,'-','')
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

 declare @CurrentTime varchar(10)

 select @CurrentTime = replace(convert(varchar(10),getdate(),108),':','')
 
 update mapJobsRegistry
 set Value = convert(varchar(10),@dtRunDate,112) + @CurrentTime
 where mapJobsID = @intJobID
 and KeyValue = 'FileName'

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
  ,[Field50])
SELECT DISTINCT    
   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'HD'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,NULL            -- [mapErrorCode]      
  ,'HD'
  ,'HD'
  ,'HD'
  ,'HEADR'
  ,'ADIENT'
  ,'ADIENT US'
  ,'UNUM'
  ,'2075753488'
  ,'shawnme@unum.com'
  ,@FileNamePrefix + convert(varchar(10),@dtRunDate,112) + @CurrentTime + '_USUNUM_HRMD01_WUT8G2I'
  ,convert(varchar(10),@dtRunDate,112)
  ,@CurrentTime
  ,'P'
  ,'01'
  ,'Unum Claim #'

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
  ,[Field12]
  ,[Field13]
  ,[Field14]
  ,[Field15]
  ,[Field16]
  ,[Field17]
  ,[Field18]
  ,[Field19]
  ,[Field50])
SELECT DISTINCT    
   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'DT'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,case
	when EmployeeID = ''
		then '75'
	else
		null
	end            -- [mapErrorCode]    
      
  ,KeyField1           -- KeyField1 (SubscriberID)    
  ,KeyField2           -- KeyField2 (ClaimID)    
  ,KeyField3           -- KeyField3 (ClaimPaymentID)    
  ,'P2010'
  ,right(replicate('0',7) +  EmployeeID,7)
  ,'US'
  ,''
  ,'INS'
  ,'2010'
  ,'2613'
  ,REPLACE(CONVERT(varchar, @PayPeriodEndDate, 112), '/', '') -- PAY_PERIOD_END_DATE    
  ,REPLACE(CONVERT(varchar, @PayPeriodEndDate, 112), '/', '') -- PAY_PERIOD_END_DATE    
  ,''
  ,''
  ,''
  ,''
  ,'2613'
  ,''
  ,''
  ,''
  ,SUM(DOLLARS)          -- DOLLARS    
  ,'USD'
  ,KeyField2
FROM #tmpData    
GROUP BY KeyField1, KeyField2, KeyField3, EmployeeID--, EARNING_CODE, CHECK_NUMBER    

    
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
    
SELECT @DetailRecords = COUNT(*)    
FROM DataIOGeneric    
WHERE mapJobID = @intJobID    
 AND mapJobRunLogID = @intJobRunLogID    
 AND mapRecordType = 'DT'    
 and isnull(mapErrorCode,'') != '75'
 
select @DetailRecords = @DetailRecords + 2
    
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
  ,[Field2])    
SELECT   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'TR'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,NULL            -- [mapErrorCode]    
      
  ,'TR'             -- [KeyField1]    
  ,'TR'             -- [KeyField2]    
  ,'TR'             -- [KeyField3]    
  ,'TRAIL'
  ,@DetailRecords          -- NBR OF DETAIL RECORDS    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
SELECT @DetailRecords = COUNT(*)    
FROM DataIOGeneric    
WHERE mapJobID = @intJobID    
 AND mapJobRunLogID = @intJobRunLogID    
 AND mapRecordType = 'DT'    
 and mapErrorCode = '75'
 
select @DetailRecords = @DetailRecords + 2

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
  ,[Field2])    
SELECT   @intJobID           -- [mapJobID]    
  ,@intJobRunLogID         -- [mapJobRunLogID]    
  ,0             -- [mapDirectionFlag]    
  ,@intSystemID          -- [mapSystemID]    
  ,@intClientID          -- [mapClientID]    
  ,'TR'            -- [mapRecordType]    
  ,NULL            -- [mapActionCode]    
  ,'75'            -- [mapErrorCode]    
      
  ,'TR75'             -- [KeyField1]    
  ,'TR75'             -- [KeyField2]    
  ,'TR75'             -- [KeyField3]    
  ,'TRAIL'
  ,@DetailRecords          -- NBR OF DETAIL RECORDS    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    

IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END          
     
--/******************************************************************    
--  Set LastRunDate Registry Key For Next Run    
--*******************************************************************/    
--SET @varLogMsg = 'Set LastRunDate Registry Key For Next Run'     
    
--UPDATE mapJobsRegistry    
--SET Value = CONVERT(VARCHAR, @dtRunDate, 101),    
-- DataChangeDate = GETDATE(),    
-- AuditLogonID = 'sp_TCS_JobLogic_JCI_P01_Payroll'    
--WHERE mapJobsId = @intJobID    
-- And KeyValue = 'LastRunDate'    
    
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
--IF @@ERROR != 0       
-- BEGIN      
--  SET @intError = 1      
--  GOTO ERRORHANDLER      
-- END          
    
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
 
 