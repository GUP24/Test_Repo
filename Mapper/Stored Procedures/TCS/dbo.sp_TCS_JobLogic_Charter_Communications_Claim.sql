CREATE PROCEDURE stage.sp_TCS_JobLogic_Charter_Communications_Claim 
(        
       @intClientID  as int,        
       @intJobID  as int,        
       @intSystemID  as int,        
       @intJobRunLogID as int,        
       @intTestMode  as int,        
       @intAuditMode as int,        
       @intTrackChanges as int        
)        
        
AS        
        
/*****************************************************************************************************************************        
Purpose :   This Proc will run logic for Charter Communications Claim File  (Job Id: 3801)        
        
Returns :   None        
        
Authors :   S. Cunningham   14/Jan/2015        
        
History :       
      
Notes:        
    
QC: 197731      
Data Selection Criteria:    
 • This report will be a full refresh report provided for any claim for policy 00602142     
 • Once a claim has a date of disability it will be shown on the report.    
 • Closed claims will stay on the report for 2 weeks after closure date and then will drop off.    
 • Record 8 data will be included on the report    
 • The closed date will show on the report when the effective date of closure is equal to or less than the run date of the report    
        
-- EXEC DBA.StageToDBO          
*****************************************************************************************************************************/        
        
DECLARE @intError    INT        
DECLARE @varMessage    VARCHAR(255)        
DECLARE @varSPName    VARCHAR(100)          
DECLARE @varLogMsg    VARCHAR(500)        
    
DECLARE @vcRegValue    VARCHAR(255)        
        
DECLARE @dteRunDate DATETIME        
DECLARE @intPayFrequency int        
DECLARE @dtPayStart   datetime          
DECLARE @dtPayEnd   datetime          
        
/*        
DECLARE @intClientID  int        
DECLARE @intJobID   int        
DECLARE @intJobRunLogID  int        
DECLARE @intTestMode  int        
DECLARE @intAuditMode  int        
DECLARE @intTrackChanges int        
DECLARE @intSystemID  int        
        
SET  @intClientID  = 22067        
SET  @intJobID    = 3801      
SET  @intJobRunLogID  = 999        
SET  @intTestMode   = 1        
SET  @intAuditMode  = 0        
SET  @intTrackChanges = 1        
SEt  @intSystemID  = 3        
        
exec sp_TCS_JobLogic_Charter_Communications_Claim        
@intClientID    ,        
       @intJobID      ,        
       @intSystemID  ,        
       @intJobRunLogID  ,        
       @intTestMode    ,        
       @intAuditMode    ,        
       @intTrackChanges        
*/        
        
BEGIN TRY        
  SET @varSPName = 'sp_TCS_JobLogic_Charter_Communications_Claim'        
/*****************************************************************************************************************************        
  Set Run Date        
*****************************************************************************************************************************/        
      
EXEC sp_mapGetDBRegValue    @intClientID,        
                            @intJobID,        
                            'JobRunDate',        
                            @vcRegValue OUTPUT        
        
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)        
BEGIN        
      SET @dteRunDate = GetDate()        
END        
ELSE        
BEGIN        
      SET @dteRunDate = CONVERT(datetime, @vcRegValue)        
END        
      
SET @varLogMsg = 'Set Run Date: ' + CONVERT(VARCHAR(10),@dteRunDate,110)           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
/*****************************************************************************************************************************        
  Set Email Subject Line        
*****************************************************************************************************************************/        
      
SET @varLogMsg = 'Set Email Subject Line'        
        
UPDATE mapJobsEmailSubject        
SET Content = 'Charter Communications Custom STD File  ' + CONVERT(VARCHAR(10),@dteRunDate,101) + ' - encryptme'       
WHERE emailSubjectId=42         
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
      
/******************************************************************          
  Get CPPaymentsFrequency Registry Value          
*******************************************************************/          
/* --- CPPaymentsFrequency not in use ---    
            
EXEC sp_mapGetDBRegValue @intClientID,           
       @intJobID,           
       'CPPaymentsFrequency',          
       @vcRegValue OUTPUT          
                 
IF (ISNUMERIC(@vcRegValue) = 1)          
BEGIN          
 SET @intPayFrequency = CONVERT(int, @vcRegValue)          
        
 IF (@intPayFrequency = 5)  --Monthly          
 BEGIN          
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0)          
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)          
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)          
 END          
 ELSE IF (@intPayFrequency = 7) --Quarterly          
 BEGIN          
  SET @dtPayStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate) - 1,0)          
  SET @dtPayEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate),0)          
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)          
 END          
 ELSE IF (@intPayFrequency = 10) --Semi Annual        
 BEGIN          
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 6,0)          
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)          
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)          
 END          
 ELSE          
 BEGIN          
  SET @varLogMsg = 'Error - Expecting 5,7, or 10 as the value for the CPPaymentsFrequency Job Registry Key'          
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg           
  RAISERROR(@varLogMsg, 16, 1)          
  RETURN          
 END          
END          
ELSE          
BEGIN          
 SET @varLogMsg = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key'          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg           
 RAISERROR(@varLogMsg, 16, 1)          
 RETURN          
END          
          
SET @vcRegValue = NULL          
      
SET @varLogMsg = 'Determime Current Reporting Period, ' +        
  'BeginDate: ' + CONVERT(VARCHAR(10),@dtPayStart,110) + ', ' +        
  'EndDate: ' + CONVERT(VARCHAR(10),@dtPayEnd,110)        
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END               
*/    
      
/*****************************************************************************************************************************        
    Add the Header Records        
*****************************************************************************************************************************/        
SET @varLogMsg = 'Add Header Records';        
INSERT INTO DataIOGenericBAS        
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[KeyField1]        
 ,[KeyField2]        
 ,[KeyField3]        
 ,[Field1]        
)        
    
SELECT        
  @intJobID        
 ,@intJobRunLogID        
 ,0        
 ,@intSystemID        
 ,@intClientID        
 ,'H'        
 ,'H1'        
 ,'H'        
 ,'H'        
 ,'Charter Communications'        
        
UNION SELECT        
  @intJobID        
 ,@intJobRunLogID        
 ,0        
 ,@intSystemID        
 ,@intClientID        
 ,'H'        
 ,'H2'        
 ,'H'        
 ,'H'        
 ,'Report date: ' + CONVERT(VARCHAR(20), @dteRunDate,101)        
     
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
/*****************************************************************************************************************************        
    Add Detail Records        
*****************************************************************************************************************************/        
SET @varLogMsg = 'Add Detail Records';        
INSERT INTO DataIOGenericBAS        
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]       
        
 ,[mapRecordType]        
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
)        
 Select       
 @intJobID,      -- mapJobID      
 @intJobRunLogID,    -- mapJobRunLogID      
 0,        -- mapDirectionFlag      
 @intSystemID,     -- mapSystemID      
 @intClientID,     -- mapClientID      
       
 'Claim',       -- mapRecordType      
 CL.ClaimID,      -- KeyField1      
 R8.EmployeeIdentifier,   -- KeyField2      
 R8.EmployeeIdentifier,   -- KeyField3      
      
 R8.CompanyCode,             -- (01) CompanyCode      
 R8.DivisionIdentifier as KMA_Code,        -- (02) KMA_Code      
 RTRIM(ME.NameLast)  as Last_Name,        -- (03) Last_Name       
 RTRIM(ME.NameFirst) as First_Name,        -- (04) First_Name      
 R8.EmployeeIdentifier as EmployeeID,       -- (05) EmployeeID      
       
 Case       
  When IP.EligibilityGroupLabelCode = '001'       
   Then 'EX'      
  When IP.EligibilityGroupLabelCode = '002'       
   Then 'NON-EX'      
  Else       
   IP.EligibilityGroupLabelCode      
 END AS Exempt_NonExempt               -- (06) Exempt/Non Exempt       
   
 ,CONVERT(VARCHAR(20), CI.LastWorkDate ,101)       as Last_Date_Worked   -- (07) Last Date Worked    
        
 ,CONVERT(VARCHAR(20), CI.DisabilityBeginDate ,101)       as Disability_Date  -- (08) Disability Date        
 ,CONVERT(VARCHAR(20),DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,        
  STD.PlanEliminationPeriodEndDate)),101)          as Benefit_Begin_Date  -- (09) Benefit Begin Date        
        
 ,CONVERT(VARCHAR(20),CI.DisabilityCertifyEndDate,101) as Approved_Through_Date -- (10) Approved Through Date        
       
 ,M.OCICurrentStatus                -- (11) Current Status        
 ,M.OCIStatusReason                -- (12) Current Reason        
 ,CL.ClaimID                  -- (13) ClaimID       
 ,      
     
 -- effective date of closure is equal to or less than the run date     
 Case when CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusEffectiveDate <= @dteRunDate Then        
  CONVERT(VARCHAR(20), CS.ClaimStatusEffectiveDate ,101)       
 Else       
  null       
 END as ClosureDate                -- (14) ClosureDate      
       
 FROM       
 DataIOClaim CL        
       
 JOIN DataIOMember ME        
  ON ME.MemberID = CL.MemberID       
  AND ME.mapJobID = @intJobID       
       
 JOIN DataIOSTDClaimCoverage STD        
  ON  STD.ClaimID = CL.ClaimID        
  AND STD.mapJobID  = @intJobID        
       
 JOIN DataIOClaimantInfo CI        
  ON CL.ClaimID = CI.ClaimID AND CI.mapJobID = @intJobID        
      
 JOIN DataIOTCSDemo TD       
  ON TD.EmployeeTaxpayerID = replace(ME.SSN,'-','')         
  AND TD.mapJobID = @intJobID        
      
 JOIN DataIOClaimStatus CS        
  ON CL.ClaimID=CS.ClaimID       
  AND CS.mapJobID=@intJobID       
  AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus     
      WHERE ClaimId=CS.ClaimID AND mapJobId =@intJobID)       
      
 JOIN carOCIBASClaimStatusMapping M        
  ON M.BASEventCode = CS.ClaimStatusEventCode       
  AND M.BASTypeCode = CS.ClaimStatusTypeCode       
  AND M.BASReasonCode = CS.ClaimStatusReasonCode      
        
 LEFT JOIN DataIOIndividualPlan IP           
  ON IP.mapJobID = ME.mapJobID            
  AND IP.ClaimID = CL.ClaimID       
          
 JOIN dwMapRecord8 R8       
  ON R8.EmployeeIdentifier = TD.EmployeeID       
  AND R8.mapJobId = @intJobID        
  AND R8.CustomerIdentifier = (SELECT SourceExternalID        
                        FROM mapEmployers me        
                        INNER JOIN mapJobs mj        
                        ON me.mapEmployersID = mj.mapEmployersID        
                        WHERE mj.mapJobsID = @intJobID)      
                              
    WHERE CL.mapJobID = @intJobID       
                           
    And CI.DisabilityBeginDate is not Null    
    --Once a claim has a date of disability it will be shown on the report    
        
    And (CS.ClaimStatusEventCode <> 'CL'     
  or (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusEffectiveDate >= DATEADD(week,-2,@dteRunDate))    
  )-- Closed claims will stay on the report for 2 weeks after closure date    
      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
END TRY        
        
BEGIN CATCH        
   --Get the SP Name        
   SELECT @varSPName = OBJECT_NAME(@@PROCID)        
           
   -- Store the Error Message in the var        
   SELECT @varMessage = 'Error Number is: ' +     
      Cast(ERROR_NUMBER() as varchar) +     
      '; Error Message is: ' + ERROR_MESSAGE() +     
      '; Error At Line: ' + Cast(ERROR_LINE() as varchar)        
        
   --This will Raise the Error with the SP Name :: Error Message Set Above        
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')        
        
   /*****************************************************************************************************************************        
    Log Error and Conclude Job Logging to mapDataProcessorMonitor        
   *************************************************************************/        
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0        
        
   RAISERROR(@varMessage, 16, 1)        
        
END CATCH;        
        
RETURN 

go
dba.stagetodbo
go
