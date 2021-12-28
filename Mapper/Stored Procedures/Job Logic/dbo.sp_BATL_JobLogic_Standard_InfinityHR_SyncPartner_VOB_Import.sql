CREATE PROCEDURE stage.sp_BATL_JobLogic_Standard_InfinityHR_SyncPartner_VOB_Import        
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
Purpose : This Proc will run job logic for standard Sync Parter InfinityHR - VOB files        
        
Inputs  :  ClientID        
    JobID        
    TestMode        
    AuditMode        
    TrackChanges        
        
Returns :  None        
        
Authors :  Richard W. Collins   QC #206420 8/25/2016        
          
        
History :         
        
Notes :        
        
*******************************************************************/        
        
DECLARE @intError    int        
DECLARE @varMessage    varchar(255)        
DECLARE @varSPName    varchar(50)        
        
DECLARE @varStoredProc   varchar(200)        
DECLARE @varLogMsg    varchar(500)        
DECLARE @vcRegValue    varchar(255)        
DECLARE @varChangesOnly  varchar(255)        
DECLARE @VBUseChangeView  varchar(255)          
DECLARE @runDate   datetime        
DECLARE @varPlanYear as varchar(50)        
        
        
/*        
DECLARE @intClientID  int        
DECLARE @intJobID   int        
DECLARE @intJobRunLogID  int        
DECLARE @intTestMode  int        
DECLARE @intAuditMode  int        
DECLARE @intTrackChanges int        
DECLARE @intSystemID  int        
        
SET  @intClientID  = 30000        
SET  @intJobID    = 2364        
SET  @intJobRunLogID  = -1        
SET  @intTestMode   = 1        
SET  @intAuditMode  = 0        
SET  @intTrackChanges = 0        
SEt  @intSystemID  = 3        
        
exec sp_BATL_JobLogic_Standard_InfinityHR_SyncPartner_VOB_Import        
       @intClientID    ,        
       @intJobID      ,        
       @intSystemID  ,        
       @intJobRunLogID  ,        
       @intTestMode    ,        
       @intAuditMode    ,        
       @intTrackChanges        
*/        
        
SET @varStoredProc = 'sp_BATL_JobLogic_Standard_InfinityHR_SyncPartner_VOB_Import'        
        
        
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
 SET @runDate = GetDate()        
END        
ELSE        
BEGIN        
 SET @runDate = CONVERT(datetime, @vcRegValue)        
END        
        
SET @vcRegValue = NULL        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
IF @@ERROR != 0        
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END        
        
        
        
/*************************************************************************        
    Extract Plan Year from run date        
*************************************************************************/        
        
SET @varPlanYear = cast(year(@runDate) as varchar)        
        
SET @varLogMsg = 'Plan Year: ' + @varPlanYear        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
        
        
/*************************************************************************        
  For full files, include terms by clearing the error code that is set in        
  sp_DataIO_Move_VolDM_to_DataIO_Policy_Change        
*************************************************************************/        
SET @varLogMsg = 'Include Terms for Full Files'        
        
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,         
       'VBChangesOnly',        
    @varChangesOnly OUTPUT        
        
IF (@varChangesOnly = '0')        
BEGIN        
 UPDATE D        
 SET mapErrorCode = NULL        
 FROM DataIOCaseCustomizationChange D        
 WHERE D.mapJobID = @intJobID        
  AND D.mapErrorCode = 98        
  AND D.ChangeCode_PolicyLevel = 'D'        
END        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
IF @@ERROR != 0        
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END        
        
        
/*************************************************************************        
Get Use Change View Flag        
*************************************************************************/        
SET @varLogMsg = 'Get Use Change View Flag'        
        
EXEC sp_mapGetDBRegValue @intClientID,             
       @intJobID,             
       'VBUseChangeView',            
       @VBUseChangeView OUTPUT            
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
IF @@ERROR != 0        
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END        
        
        
        
/*************************************************************************              
 Dynamic Mapping              
*************************************************************************/              
SET @varLogMsg = 'Dynamic Mapping'              
              
if @VBUseChangeView = '1'        
Begin        
 EXEC sp_br_DataIO_DynamicMapping @intClientID,              
    @intJobID,              
    @intSystemID,              
    @intJobRunLogID,              
    2              
 SET @varLogMsg = 'Dynamic Mapping - Change File'              
End        
Else        
Begin        
 EXEC sp_br_DataIO_DynamicMapping @intClientID,              
    @intJobID,              
    @intSystemID,              
    @intJobRunLogID,              
    3             
 SET @varLogMsg = 'Dynamic Mapping - Current File'              
End        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
IF @@ERROR != 0        
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END        
/*   Commented out at as per changes by QC 207487      
         
/*************************************************************************              
  Set Package Effective Date - Field 5        
*************************************************************************/            
         
SET @varLogMsg = 'Package Effective Date - Field 5 - original Policy Effective Month and Day + Policy Year'        
        
        
DECLARE @intMonthDayLength as int = 6         
        
        
UPDATE DI        
SET Field5 =         
-- Strip date from mm/dd/yyyy date string and replace with year() from @runDate          
Left        
(        
Convert(varchar,D.OriginalPolicyEffectiveDate,101),@intMonthDayLength) + cast(year(@runDate) as varchar        
)        
        
FROM DataIOGenericInfinityHR DI        
     INNER JOIN DataIOCaseCustomizationChange D        
       ON DI.mapJobID = D.mapJobID        
       AND DI.KeyField1 = D.TaxPayerID        
       AND DI.KeyField2 = D.SourceProductID        
       AND DI.KeyField3 = D.SourcePolicyID        
WHERE DI.mapJobID = @intJobID        
        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
        
        
         
/*************************************************************************              
  Set Expiration Date - Field 7        
*************************************************************************/            
         
--SET @varLogMsg = '12/31/<PolicyPlanYear> - Field 7 '      
SET @varLogMsg = '1 Year - 1 Day from PolicyEffective - Field 7'      
      
--DECLARE @intYearMinusOneDay as int = 364          
         
--UPDATE DI        
--SET Field7 = '12/31/' + @varPlanYear        
--FROM DataIOGenericInfinityHR DI        
        
--WHERE mapJobID = @intJobID       
      
UPDATE DI       
      
SET DI.Field7 = LEFT(Convert(varchar,(DateADD(Year,1,DATEADD(Day,-1, DI.Field5))),101),10)      
FROM DataIOGenericInfinityHR DI        
     INNER JOIN DataIOCaseCustomizationChange D        
       ON DI.mapJobID = D.mapJobID        
       AND DI.KeyField1 = D.TaxPayerID        
       AND DI.KeyField2 = D.SourceProductID        
       AND DI.KeyField3 = D.SourcePolicyID        
      
WHERE DI.mapJobID = @intJobID      
      
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
       
         
/*************************************************************************              
  Monthly and MonthlyEE Costs - Fields 8, 9 and 13        
*************************************************************************/          
        
SET @varLogMsg = 'Monthly and MonthlyEE Costs  - Fields 8, 9 and 13'        
        
        
UPDATE DI        
SET Field8 = CAST(MonthlyPremiumAmount as decimal(8,2)),        
    Field9 = CAST(MonthlyPremiumAmount as decimal(8,2)),        
    Field13 = CAST(MonthlyPremiumAmount as decimal(8,2))        
FROM DataIOGenericInfinityHR DI        
     INNER JOIN DataIOCaseCustomizationChange D        
       ON DI.mapJobID = D.mapJobID        
       AND DI.KeyField1 = D.TaxPayerID        
       AND DI.KeyField2 = D.SourceProductID        
       AND DI.KeyField3 = D.SourcePolicyID        
WHERE DI.mapJobID = @intJobID        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
        
SET @varLogMsg = 'Benefit Amount Field11'        
        
        
 UPDATE DI        
 SET Field11 = CAST(PolicyBenefitAmount_SSNProductLevel as decimal(8,2))        
 FROM DataIOGenericInfinityHR DI        
      INNER JOIN DataIOCaseCustomizationChange D        
        ON DI.mapJobID = D.mapJobID        
        AND DI.KeyField1 = D.TaxPayerID        
        AND DI.KeyField2 = D.SourceProductID        
        AND DI.KeyField3 = D.SourcePolicyID        
 WHERE DI.mapJobID = @intJobID        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
        
        
*/        
RETURN        
        
ERRORHANDLER:        
 --Get the SP Name        
SELECT @varSPName = OBJECT_NAME(@@PROCID)


        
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