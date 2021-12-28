Create Procedure stage.sp_TCS_JobLogic_UNUM_Payroll          
      (          
       @intClientID    as int,          
       @intJobID      as int,          
       @intSystemID  as int,          
       @intJobRunLogID  as int,          
       @intTestMode    as int,          
       @intAuditMode    as int,          
       @intTrackChanges as int          
      )          
          
As         
          
--EXEC DBA.STAGETODBO            
          
/******************************************************************          
Purpose : This Proc will run job-specific logic for UNUM_Payroll          
          
Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges          
          
Returns : None          
          
Authors : Patrick Killalea 10/May/2011          
          
History: Jeremy Gannaway  08/24/2011          
   - Added logic to pull the minimum begindate from          
   DataIOComponentPayeeHst since this table has multiple          
   rows per claim          
          
Notes:          
          
*******************************************************************/          
          
 Declare @intError int          
 Declare @varMessage varchar(255)          
 Declare @varSPName varchar(50)          
          
 Declare @varStoredProc varchar(200)          
 Declare @varLogMsg  varchar(500)          
 Declare @varDWGroupID varchar(20)          
 Declare @key   varchar(30)          
 Declare @DetailRecords int          
 DECLARE @iRowCount INT          
          
 /*          
  Declare @intClientID  int          
  Declare @intJobID   int          
  Declare @intJobRunLogID  int          
  Declare @intTestMode  int          
  Declare @intAuditMode  int          
  Declare @intTrackChanges int          
          
  Set  @intClientID  = 20036          
  Set  @intJobID    = 1596          
  Set  @intJobRunLogID  = -1          
  Set  @intTestMode   = 1          
  Set  @intAuditMode  = 0          
  Set  @intTrackChanges = 0          
 */          
          
 Begin Try  
         
 Set @varStoredProc = 'sp_TCS_JobLogic_UNUM_Payroll';          
          
--Update records with new date if History date less than date being used          
SET @varLogMsg = 'Update Field5 - STD_100_Begin_Dt'          
          
UPDATE          
  DataIOGen          
  SET          
   Field5 =          
   (CASE          
  WHEN ISNULL(CPO_PYE.BeginDate,'9999-01-01') < ISNULL(HST.BeginDate,'9999-01-01')          
   THEN REPLACE(CONVERT(VARCHAR(10),CPO_PYE.BeginDate,102),'.','-')          
   ELSE REPLACE(CONVERT(VARCHAR(10),HST.BeginDate,102),'.','-')          
   END)          
          
  FROM          
   DataIOGeneric_1 DataIOGen          
   LEFT JOIN ( SELECT DISTINCT ClaimID, AdvicetoPayServiceBenefitPercent, MIN(BeginDate) as BeginDate          
    FROM DataIOComponentPayeeHst          
    WHERE mapJobID = @intJobID          
    AND AdvicetoPayServiceBenefitPercent = 100          
    GROUP BY ClaimID, AdvicetoPayServiceBenefitPercent) HST          
   ON DataIOGen.KeyField2 = HST.ClaimID          
   LEFT JOIN DataIOComponentPayee CPO_PYE          
   ON DataIOGen.KeyField2 = CPO_PYE.ClaimID          
   AND          
   DataIOGen.mapJobID = CPO_PYE.mapJobID          
   AND          
   CPO_PYE.AdvicetoPayServiceBenefitPercent=100          
          
  WHERE          
   DataIOGen.mapJobID = @intJobID          
          
          
SET @iRowCount = @@ROWCOUNT          
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
          
--Update records with new date if History date less than date being used          
SET @varLogMsg = 'Update Field6 - STD_70_Begin_Dt'          
          
UPDATE          
  DataIOGen          
  SET          
   Field6 =          
   (CASE          
  WHEN ISNULL(CPO_PYE.BeginDate,'9999-01-01') < ISNULL(HST.BeginDate,'9999-01-01')          
   THEN REPLACE(CONVERT(VARCHAR(10),CPO_PYE.BeginDate,102),'.','-')          
   ELSE REPLACE(CONVERT(VARCHAR(10),HST.BeginDate,102),'.','-')          
   END)          
          
  FROM          
   DataIOGeneric_1 DataIOGen          
   LEFT JOIN ( SELECT DISTINCT ClaimID, AdvicetoPayServiceBenefitPercent, MIN(BeginDate) as BeginDate          
    FROM DataIOComponentPayeeHst          
    WHERE mapJobID = @intJobID          
    AND AdvicetoPayServiceBenefitPercent = 70          
    GROUP BY ClaimID, AdvicetoPayServiceBenefitPercent) HST          
   ON DataIOGen.KeyField2 = HST.ClaimID          
   LEFT JOIN DataIOComponentPayee CPO_PYE          
   ON DataIOGen.KeyField2 = CPO_PYE.ClaimID          
   AND          
   DataIOGen.mapJobID = CPO_PYE.mapJobID          
   AND          
   CPO_PYE.AdvicetoPayServiceBenefitPercent=70          
          
  WHERE          
   DataIOGen.mapJobID = @intJobID           
          
          
SET @iRowCount = @@ROWCOUNT          
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
          
          
          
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
