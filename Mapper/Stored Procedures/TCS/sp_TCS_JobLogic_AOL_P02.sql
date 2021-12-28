--exec dba.stagetodbo      
      
CREATE PROCEDURE stage.sp_TCS_JobLogic_AOL_P02        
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
Purpose : Perform custom job logic for the AOL P02 (Job id 1632)      
          
Inputs  :           
        
Returns :   None          
          
Authors : Jeremy Gannaway  07/26/2011          
          
History:            
         
Notes:          
         
*******************************************************************/          
        
/*        
 DECLARE @intClientID  int        
 DECLARE @intJobID   int        
 DECLARE @intSystemID  int        
 DECLARE @intJobRunLogID  int        
 DECLARE @intTestMode  int        
 DECLARE @intAuditMode  int        
 DECLARE @intTrackChanges int        
        
 SET  @intClientID  = 22021        
 SET  @intJobID    = 1632       
 SET  @intSystemID  = 3        
 SET  @intJobRunLogID  = -1        
 SET  @intTestMode   = 1        
 SET  @intAuditMode  = 0        
 SET  @intTrackChanges = 0        
         
 EXEC sp_TCS_JobLogic_AOL_P02 @intClientID,        
         @intJobID,        
         @intSystemID,        
         @intJobRunLogID,        
         @intTestMode,        
         @intAuditMode,        
         @intTrackChanges        
*/        
        
          
DECLARE @intError   int          
DECLARE @varMessage   varchar(2000)          
DECLARE @varSPName   varchar(100)          
DECLARE @varLogMsg   varchar(255)        
        
DECLARE @vcRegValue   varchar(255)        
      
DECLARE @dteCurrentRunDate   datetime          
DECLARE @dteReportingPeriodStart   datetime          
DECLARE @dteReportingPeriodEnd   datetime         
        
SET  @varSPName = 'sp_TCS_JobLogic_AOL_P02'         
        
      
        
/******************************************************************          
  Get JobRunLogID          
*******************************************************************/          
          
       
        
SET @varLogMsg = 'Get JobRunLogID'             
          
EXEC sp_mapGetDBRegValue @intClientID,           
       @intJobID,           
       'CurrentJobRunLogID',          
       @vcRegValue OUTPUT          
                 
SET  @intJobRunLogID = @vcRegValue          
SET  @vcRegValue = NULL          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg           
          
        
        
/******************************************************************            
 Get Run Date            
*******************************************************************/             
SET @varLogMsg = 'Get Run Date'             
            
EXEC sp_mapGetDBRegValue @intClientID,             
       @intJobID,             
       'JobRunDate',            
       @vcRegValue OUTPUT            
                   
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @dteCurrentRunDate = CONVERT(VARCHAR(10),GetDate() ,101)     
END            
ELSE            
BEGIN            
 SET @dteCurrentRunDate = CONVERT(datetime, @vcRegValue)            
END            
            
SET @vcRegValue = NULL            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg             
            
         
         
         
         
/******************************************************************            
 Determine the reporting Period         
*******************************************************************/             
SET @varLogMsg = 'Determine the Reporting Period '             
          
          
 SELECT   
 @dteReportingPeriodEnd = PayPeriodEndDate,@dteReportingPeriodStart = PayPeriodBeginDate  
 FROM   
 carAOLPayrollCalendar    
 WHERE ExportDate=@dteCurrentRunDate AND mapJobsFrequencyCodeID=4  
   
       
          
          
--End Date is next Saturday            
--SET @dteReportingPeriodEnd = (SELECT DATEADD(wk, DATEDIFF(wk,0,@dteCurrentRunDate), 5))        
        
--SET @dteReportingPeriodStart = DATEADD(DAY,-13, @dteReportingPeriodEnd)        
        
SET @varLogMsg =  @varLogMsg + ' :'  +  CAST(@dteReportingPeriodStart AS VARCHAR) + '-' +   CAST(@dteReportingPeriodEnd AS VARCHAR)        
         
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
         
       
      
/*************************************************************************        
  Create Detail Records - Claims With Payments        
*************************************************************************/         
        
SET @varLogMsg = 'Create Detail Records - Claims With Payments' ;       
        
        
        
 WITH ApprovedClaims
 (    
 ClaimId,    
 SSN,    
 CompanyCode,    
 LastName,    
 FirstName,    
 EEID,    
 ATPCode,    
 DisabilityStartDate  ,    
 BenefitStartDate,    
 DisabilityEndDate  ,    
 EarliestDisabilityEndDate,    
 StateCode,    
 ClaimApprovedDate,    
OCICurrentStatus ,     
OCIStatusReason ,    
Maternity,    
LocationCode  ,    
LocationName  ,    
EligibilityGroupLabelCode  ,    
DepartmentCode  ,    
OldDepartment  ,    
JobCode ,    
DailyRate,    
PercentDays100,    
PercentDays70,    
LastPaidThroughDate ,  
NewFlag  
  
 )    
 AS    
 (    
 SELECT DISTINCT        
 STD.ClaimID      -- ClaimID          
 ,r8.TaxpayerIdentifier   -- SSN      
 ,r8.CompanyCode    
  ,M.NameLast      
 ,M.NameFirst      
 ,r8.EmployeeIdentifier       -- EEID        
 ,225    
 ,CI.DisabilityBeginDate -- Disability Start Date      
 ,DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate))  --BenefitStartDate      
 ,CI.DisabilityCertifyEndDate -- Disability End Date     
 ,(SELECT MIN(DisabilityCertifyEndDate) FROM DataIOClaimantInfo WHERE ClaimID=STD.ClaimId AND mapJobID=@intJobID)    
  ,r8.StateCode      
     
,(SELECT MIN(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CP.ClaimID AND mapJobId = CP.mapJobID AND ClaimStatusEventCode='OP' AND ClaimStatusTypeCode='PAYINP' )      
     
 ,CSM.OCICurrentStatus      
 ,CSM.OCIStatusReason      
 ,CASE WHEN LEFT(CI.PrimaryDiagnosisCode,3) BETWEEN '630' AND '676' THEN 'Y' ELSE NULL END      
    
 ,r8.LocationCode      
 ,LocMap.LocationName      
 ,IP.EligibilityGroupLabelCode      
 ,r8.DepartmentCode      
 ,DivMap.OldDepartment      
 ,R8.JobCode    
 ,CASE      
 WHEN r8.PayFrequencyCode='H' then    
  r8.WageRate*(r8.WorkedHoursQuantity/5)    
 WHEN r8.PayFrequencyCode='B' then    
 r8.WageRate/10    
  END,    
  CASE --100%    
 WHEN r8.CompanyCode='ACI' THEN 0     
 ELSE     
  dbo.[mapGetBusinessDaysCount]  
  (  
 dbo.mapMaxDate(DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodStart),  
 dbo.mapMindate(CI.DisabilityCertifyEndDate,DBO.mapMinDate(DATEADD(DAY,35,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodEnd))  
  )   
    
  END,    
  CASE WHEN r8.CompanyCode='ACI' THEN  --70%    
  dbo.[mapGetBusinessDaysCount]  
  (  
 dbo.mapMaxDate(DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodStart),  
 dbo.mapMinDate(CI.DisabilityCertifyEndDate, @dteReportingPeriodEnd)  
  )  
   
    
  ELSE     
  dbo.[mapGetBusinessDaysCount]  
  (  
 dbo.mapMaxDate(DATEADD(DAY,36,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodStart),  
 dbo.mapMinDate(CI.DisabilityCertifyEndDate, @dteReportingPeriodEnd)  
   )  
END,    
 (SELECT MAX(CAST(Field31 AS DATETIME)) FROM ArchiveDataIOGenericBASHistory HST WHERE HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd ),  
 CASE WHEN EXISTS (SELECT TOP 1 * FROM ArchiveDataIOGenericBASHistory HST WHERE HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd) THEN NULL ELSE 'Y' END  
  
    
       
FROM DataIOSTDClaimCoverage STD        
 INNER JOIN DataIOMember M        
  ON M.SubscriberID = STD.ClaimantCustomerID        
  AND M.mapJobID = STD.mapJobID        
 INNER JOIN dwMapRecord8 r8        
  ON r8.TaxpayerIdentifier = M.SSN        
  AND r8.mapJobID = M.mapJobID       
   AND (r8.PayFrequencyCode in ('B','H') OR r8.CompanyCode='FON')     
  LEFT JOIN carAOLP02LocationMap LocMap        
  ON r8.LocationCode = LocMap.LocationCode      
  LEFT JOIN [carAOLP02DivisionMap] DivMap      
   ON r8.DepartmentCode = DivMap.AOLDepartment      
 INNER JOIN DataIOClaimPayment CP        
  ON STD.ClaimID = CP.ClaimID        
  AND STD.mapJobID = CP.mapJobID        
INNER JOIN DataIOClaimantInfo CI        
  ON  CP.ClaimID = CI.ClaimID          
  AND CP.mapJobID = CI.mapJobID          
  AND CI.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimantInfo WHERE ClaimId=CI.ClaimID AND mapJobId =   CI.mapJobID)                        
  AND DATEADD(DAY,7,CI.DisabilityBeginDate) <=@dteReportingPeriodEnd        
INNER JOIN DataIOClaimStatus CS          
  ON STD.ClaimID = CS.ClaimID          
  AND STD.mapJobID = CS.mapJobID         
  AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID)           
INNER JOIN carOCIBASClaimStatusMapping CSM          
  ON CSM.BASEventCode = CS.ClaimStatusEventCode          
  AND CSM.BASTypeCode = CS.ClaimStatusTypeCode          
  AND CSM.BASReasonCode = CS.ClaimStatusReasonCode        
  INNER JOIN DataIOIndividualPlan IP      
  ON STD.ClaimID = IP.ClaimID        
  AND STD.mapJobID = IP.mapJobID           
WHERE STD.mapJobID = @intJobID        

UNION

 SELECT DISTINCT        
  STD.ClaimID      -- ClaimID          
 ,r8.TaxpayerIdentifier   -- SSN      
 ,r8.CompanyCode    
 ,M.NameLast      
 ,M.NameFirst      
 ,r8.EmployeeIdentifier       -- EEID        
 ,220  
 ,CI.DisabilityBeginDate -- Disability Start Date      
 ,DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate))  --BenefitStartDate      
 ,CI.DisabilityCertifyEndDate -- Disability End Date     
 ,(SELECT MIN(DisabilityCertifyEndDate) FROM DataIOClaimantInfo WHERE ClaimID=STD.ClaimId AND mapJobID=@intJobID)    
  ,r8.StateCode      
     
,(SELECT MIN(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=STD.ClaimID AND mapJobId = STD.mapJobID AND ClaimStatusEventCode='OP' AND ClaimStatusTypeCode='PAYINP' )      
     
 ,CSM.OCICurrentStatus      
 ,CSM.OCIStatusReason      
 ,CASE WHEN LEFT(CI.PrimaryDiagnosisCode,3) BETWEEN '630' AND '676' THEN 'Y' ELSE NULL END      
    
 ,r8.LocationCode      
 ,LocMap.LocationName      
 ,IP.EligibilityGroupLabelCode      
 ,r8.DepartmentCode      
 ,DivMap.OldDepartment      
 ,R8.JobCode    
 ,CASE      
 WHEN r8.PayFrequencyCode='H' then    
  r8.WageRate*(r8.WorkedHoursQuantity/5)    
 WHEN r8.PayFrequencyCode='B' then    
 r8.WageRate/10    
  END,    

  dbo.[mapGetBusinessDaysCount]  
  (  
	 dbo.mapMaxDate(CI.DisabilityBeginDate, @dteReportingPeriodStart),  
	 dbo.mapMindate(ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate), @dteReportingPeriodEnd) 
 )   
    
  
 ,0
  
 ,(SELECT MAX(CAST(Field31 AS DATETIME)) FROM ArchiveDataIOGenericBASHistory HST WHERE HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd ),  
 CASE WHEN EXISTS (SELECT TOP 1 * FROM ArchiveDataIOGenericBASHistory HST WHERE HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd) THEN NULL ELSE 'Y' END  
  
    
       
FROM DataIOSTDClaimCoverage STD        
 INNER JOIN DataIOMember M        
  ON M.SubscriberID = STD.ClaimantCustomerID        
  AND M.mapJobID = STD.mapJobID        
 INNER JOIN dwMapRecord8 r8        
  ON r8.TaxpayerIdentifier = M.SSN        
  AND r8.mapJobID = M.mapJobID       
   AND (r8.PayFrequencyCode in ('B','H') OR r8.CompanyCode='FON')     
  LEFT JOIN carAOLP02LocationMap LocMap        
  ON r8.LocationCode = LocMap.LocationCode      
  LEFT JOIN [carAOLP02DivisionMap] DivMap      
   ON r8.DepartmentCode = DivMap.AOLDepartment      
INNER JOIN DataIOClaimantInfo CI        
  ON  STD.ClaimID = CI.ClaimID          
  AND STD.mapJobID = CI.mapJobID          
 INNER JOIN DataIOClaimStatus CS          
  ON STD.ClaimID = CS.ClaimID          
  AND STD.mapJobID = CS.mapJobID         
  AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID)           
INNER JOIN carOCIBASClaimStatusMapping CSM          
  ON CSM.BASEventCode = CS.ClaimStatusEventCode          
  AND CSM.BASTypeCode = CS.ClaimStatusTypeCode          
  AND CSM.BASReasonCode = CS.ClaimStatusReasonCode        
  INNER JOIN DataIOIndividualPlan IP      
  ON STD.ClaimID = IP.ClaimID        
  AND STD.mapJobID = IP.mapJobID           
WHERE 
STD.mapJobID = @intJobID     
AND 
DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) >= @dteReportingPeriodStart    




     
) ,ClaimOffSets   
 (    
 ClaimId,    
 OffSet  
 )      
AS  
(  
  SELECT   
   PYE.ClaimID,  
 SUM(  
  ABS(PYE.ComponentAmount)/dbo.[mapGetBusinessDaysCount](PYE.BeginDate,PYE.EndDate)  
  )*  
  dbo.[mapGetBusinessDaysCount]  
  (  
  dbo.mapMaxDate(DATEADD(DAY,1,CP.LastPaidThroughDate), @dteReportingPeriodStart),  
  dbo.mapMinDate(CP.DisabilityEndDate, @dteReportingPeriodEnd)  
 )  
    
 FROM DataIOComponentPayee PYE  
 INNER JOIN ApprovedClaims CP ON CP.ClaimId=PYE.ClaimID  AND CP.ATPCode='225'
 WHERE   
  PYE.MAPJOBID=1632 AND PYE.ComponentCode IN ('ESTSD','ESTWC','WCT','PER','SD')  
 GROUP BY PYE.CLAIMID,CP.LastPaidThroughDate,CP.DisabilityEndDate  
  
     )  
        
        
        
        
        
        
INSERT INTO       
 DataIOGenericBAS                    
 (      
  [mapJobID]                    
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
 ,[Field20]      
 ,[Field21]      
 ,[Field22]      
 ,[Field23]      
 ,[Field24]      
 ,[Field25]      
 ,[Field26]      
 ,[Field27]      
 ,[Field28]      
 ,[Field29]      
 ,[Field30]   
 ,[Field31]  
       
 )        
SELECT DISTINCT        
  @intJobID      -- [mapJobID]                    
 ,@intJobRunLogID    -- [mapJobRunLogID]                    
 ,0        -- [mapDirectionFlag]                    
 ,@intSystemID     -- [mapSystemID]                    
 ,@intClientID     -- [mapClientID]                    
 ,'D'       -- [mapRecordType]                    
 ,NULL       -- [mapActionCode]                    
 ,NULL       -- [mapErrorCode]        
 ,CP.ClaimID      -- ClaimID          
 ,CP.SSN   -- SSN      
 ,CP.ATPCode          -- ATP Code      
 ,CASE       -- Company        
  WHEN RTRIM(CP.CompanyCode) = 'NET' THEN 'AOL-NSCP'        
  WHEN RTRIM(CP.CompanyCode) = 'CSI' THEN 'AOL-CIS'        
  WHEN RTRIM(CP.CompanyCode) = 'WHE' THEN 'AOL-WHEN'        
  ELSE 'AOL-' + RTRIM(CP.CompanyCode)        
  END        
 ,CP.SSN      
 ,CP.LastName      
 ,CP.FirstName      
 ,CP.EEID       -- EEID        
 ,CP.ATPCode        
 ,'$'       
 ,CAST(CASE WHEN CP.PercentDays100>0 THEN CP.DailyRate*CP.PercentDays100 ELSE 0 END + CASE WHEN CP.PercentDays70>0 THEN CP.DailyRate*CP.PercentDays70 * .70 ELSE 0 END -Offset.OffSet  AS DECIMAL (12,2))   -- Amount        
 ,CAST(Offset.OffSet AS DECIMAL (12,2))       -- OffSets      
 ,'E'          -- Earnings code        
 ,CASE WHEN CP.PercentDays100>0 THEN CP.PercentDays100 ELSE 0 END  + CASE WHEN CP.PercentDays70>0 THEN CP.PercentDays70 ELSE 0 END      -- Lost Work Days        
 ,CONVERT(VARCHAR(10),CP.DisabilityStartDate ,101) -- Disability Start Date      
 ,CONVERT(VARCHAR(10),CP.BenefitStartDate ,101) --BenefitStartDate      
 ,CONVERT(VARCHAR(10),CP.DisabilityEndDate ,101)  -- Disability End Date      
 ,CP.StateCode      
 ,CONVERT(VARCHAR(10),CP.LastPaidThroughDate ,101)       
,(SELECT CONVERT(VARCHAR(10),MIN(BeginRowDate),101) FROM DataIOClaimStatus WHERE ClaimId=CP.ClaimID AND mapJobId = @intJobID AND ClaimStatusEventCode='OP' AND ClaimStatusTypeCode='PAYINP' )      
 ,CAST(CP.DailyRate  AS DECIMAL (12,2))    
 ,'UNM'      
 ,CP.OCICurrentStatus  
 ,CP.OCIStatusReason      
 ,CP.Maternity  
 ,CP.NewFlag      
 ,CP.LocationCode      
 ,CP.LocationName      
 ,CP.EligibilityGroupLabelCode      
 ,CP.DepartmentCode      
 ,CP.OldDepartment      
 ,CP.JobCode      
 ,''     
 ,@dteReportingPeriodEnd   
       
       
       
       
  FROM ApprovedClaims CP  
  LEFT JOIN ClaimOffSets OFFSET ON CP.CLAIMID=OFFSET.CLAIMID     
  WHERE   
 CP.PercentDays100>0 or CP.PercentDays70>0  
       
       
       
       
       
       
--FROM DataIOSTDClaimCoverage STD        
-- INNER JOIN DataIOMember M        
--  ON M.SubscriberID = STD.ClaimantCustomerID        
--  AND M.mapJobID = STD.mapJobID        
-- INNER JOIN dwMapRecord8 r8        
--  ON r8.TaxpayerIdentifier = M.SSN        
--  AND r8.mapJobID = M.mapJobID       
--   AND (r8.PayFrequencyCode in ('B','H') OR r8.CompanyCode='FON')     
--  LEFT JOIN carAOLP02LocationMap LocMap        
--  ON r8.LocationCode = LocMap.LocationCode      
--  LEFT JOIN [carAOLP02DivisionMap] DivMap      
--   ON r8.DepartmentCode = DivMap.AOLDepartment      
-- INNER JOIN DataIOClaimPayment CP        
--  ON STD.ClaimID = CP.ClaimID        
--  AND STD.mapJobID = CP.mapJobID        
--INNER JOIN DataIOClaimantInfo CI        
--  ON  CP.ClaimID = CI.ClaimID          
--  AND CP.mapJobID = CI.mapJobID          
--  AND CI.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimantInfo WHERE ClaimId=CI.ClaimID AND mapJobId =   CI.mapJobID)                        
--  AND DATEADD(DAY,7,CI.DisabilityBeginDate) <=@dteReportingPeriodEnd        
--INNER JOIN DataIOClaimStatus CS          
--  ON STD.ClaimID = CS.ClaimID          
--  AND STD.mapJobID = CS.mapJobID         
--  AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID)           
--INNER JOIN carOCIBASClaimStatusMapping CSM          
--  ON CSM.BASEventCode = CS.ClaimStatusEventCode          
--  AND CSM.BASTypeCode = CS.ClaimStatusTypeCode          
--  AND CSM.BASReasonCode = CS.ClaimStatusReasonCode        
--  INNER JOIN DataIOIndividualPlan IP      
--  ON STD.ClaimID = IP.ClaimID        
--  AND STD.mapJobID = IP.mapJobID           
--WHERE STD.mapJobID = @intJobID        
---- AND CSM.OCICurrentStatus='Open' AND CSM.OCIStatusReason='Payment In Process'    
           
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
      
--/*************************************************************************        
--  Create Detail Records- Claims Within EP      
--*************************************************************************/         
       
--SET @varLogMsg = 'Create Detail Records - 2'        
        
--INSERT INTO DataIOGeneric                    
-- ([mapJobID]                    
-- ,[mapJobRunLogID]                    
-- ,[mapDirectionFlag]                    
-- ,[mapSystemID]                    
-- ,[mapClientID]                    
-- ,[mapRecordType]                    
-- ,[mapActionCode]                    
-- ,[mapErrorCode]                    
                   
-- ,[KeyField1]        
-- ,[KeyField2]        
-- ,[KeyField3]        
-- ,[Field1]        
-- ,[Field2]        
-- ,[Field3]        
-- ,[Field4]        
-- ,[Field5]        
-- ,[Field6])        
--SELECT DISTINCT  @intJobID       -- [mapJobID]                    
-- ,@intJobRunLogID        -- [mapJobRunLogID]                    
-- ,0            -- [mapDirectionFlag]                    
-- ,@intSystemID         -- [mapSystemID]                    
-- ,@intClientID         -- [mapClientID]                    
-- ,'DTL'           -- [mapRecordType]                    
-- ,NULL           -- [mapActionCode]                    
-- ,NULL           -- [mapErrorCode]        
         
-- ,C.ClaimID          -- ClaimID          
-- ,t.ClaimPaymentID         -- ClaimPaymentID          
-- ,'220'            -- ATP Code          
-- ,CASE           -- Company        
--  WHEN RTRIM(r8.CompanyCode) = 'NET' THEN 'AOL-NSCP'        
--  WHEN RTRIM(r8.CompanyCode) = 'CSI' THEN 'AOL-CIS'        
--  WHEN RTRIM(r8.CompanyCode) = 'WHE' THEN 'AOL-WHEN'        
--  ELSE 'AOL-' + RTRIM(r8.CompanyCode)        
--  END        
-- ,r8.EmployeeIdentifier       -- EEID        
-- ,'220'           -- ATP Code          
-- ,NULL           -- Blank        
-- ,NULL           -- Claimant Check Amount        
-- ,'E'           -- Earnings code        
--FROM DataIOClaim C        
-- INNER JOIN DataIOMember M        
--  ON M.SubscriberID = C.ClaimantCustomerID        
--  AND M.mapJobID = C.mapJobID        
-- INNER JOIN dwMapRecord8 r8        
--  ON r8.TaxpayerIdentifier = M.SSN        
--  AND r8.mapJobID = M.mapJobID        
-- INNER JOIN #tmp t        
--  ON t.ClaimID = C.ClaimID        
--WHERE C.mapJobID = @intJobID        
           
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
--IF @@ERROR != 0           
-- BEGIN          
--  SET @intError = 1          
--  GOTO ERRORHANDLER          
-- END         
        
----/*************************************************************************        
----  Additional Mapping - ATP Code        
----*************************************************************************/         
----        
----SET @varLogMsg = 'Additional Mapping - ATP Code'        
----        
----UPDATE D        
----SET KeyField3 = '220',         
---- Field3 = '220'        
----FROM DataIOGeneric D        
---- INNER JOIN DataIOSTDClaimCoverage STD        
----  ON STD.mapJobID = D.mapJobID        
----  AND STD.ClaimID = D.KeyField1         
----WHERE D.mapJobID = @intJobID        
---- AND D.KeyField2 IS NULL        
---- AND(DATEADD(dd, 1, ISNULL(STD.PlanEliminationPeriodEndDate, '1900-01-01')) >= CONVERT(varchar, @runDate, 101)        
----   OR        
----  DATEADD(dd, 1, ISNULL(STD.UserEliminationPeriodEndDate, '1900-01-01')) >= CONVERT(varchar, @runDate, 101))        
----        
----UPDATE D        
----SET KeyField3 = '220',        
---- Field3 = '220'        
----FROM DataIOGeneric D        
---- INNER JOIN #tmp t        
----  ON CPD.mapJobID = D.mapJobID        
----  AND t.ClaimID = D.KeyField1         
----  AND t.ClaimPaymentID = D.KeyField2        
----WHERE D.mapJobID = @intJobID        
---- AND D.KeyField2 IS NOT NULL        
----           
----EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
----        
----IF @@ERROR != 0           
---- BEGIN          
----  SET @intError = 1          
----  GOTO ERRORHANDLER          
---- END         
         
--/*************************************************************************        
--  Compute Claimant Check Amount (Gross Benefit)        
--*************************************************************************/         
        
--SET @varLogMsg = 'Compute Claimant Check Amount (Gross Benefit)'        
        
----Non-EP        
--UPDATE D        
--SET Field5 = CONVERT(varchar, Tmp.Total)        
--FROM DataIOGeneric D        
-- INNER JOIN (SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total        
--     FROM DataIOGeneric D1                   
--     INNER JOIN DataIOClaimPaymentDetail CPD                     
--      ON D1.KeyField1 = CPD.ClaimID                    
--      AND D1.KeyField2 = CPD.ClaimPaymentID        
--      AND D1.mapJobID = CPD.mapJobID                                  
--     INNER JOIN basComponentRefTable CRef                    
--      ON CPD.ComponentCode = CRef.ComponentCode               
--      AND CRef.mapJobID = CPD.mapJobID          
--     WHERE CRef.ComponentCategoryCode IN ('BEN','ADD')        
--     AND D1.mapJobID = @intJobID        
--     AND D1.KeyField3 = '225'        
--     GROUP BY CPD.ClaimID, CPD.ClaimPaymentID) Tmp        
--  ON Tmp.ClaimID = D.KeyField1        
--  AND Tmp.ClaimPaymentID = D.KeyField2        
--WHERE D.mapJobID = @intjobID        
-- AND D.KeyField3 = '225'        
        
----EP        
--UPDATE D        
--SET Field5 = CONVERT(varchar, Tmp.Total)        
--FROM DataIOGeneric D        
-- INNER JOIN (SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total        
--     FROM DataIOGeneric D1                   
--     INNER JOIN DataIOClaimPaymentDetail CPD                     
--      ON D1.KeyField1 = CPD.ClaimID                    
--      AND D1.KeyField2 = CPD.ClaimPaymentID        
--      AND D1.mapJobID = CPD.mapJobID        
--     WHERE CPD.ComponentCode = 'EP'        
--     AND D1.mapJobID = @intJobID        
--     AND D1.KeyField3 = '225'        
--     GROUP BY CPD.ClaimID, CPD.ClaimPaymentID) Tmp        
--  ON Tmp.ClaimID = D.KeyField1        
--  AND Tmp.ClaimPaymentID = D.KeyField2        
--WHERE D.mapJobID = @intjobID        
-- AND D.KeyField3 = '220'        
        
        
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
--IF @@ERROR != 0           
-- BEGIN          
--  SET @intError = 1          
--  GOTO ERRORHANDLER          
-- END         
         
--/*************************************************************************        
--  Update NULL Claimant Check Amounts        
--*************************************************************************/         
        
--SET @varLogMsg = 'Update NULL Claimant Check Amounts'        
        
--UPDATE D        
--SET Field5 = '0.00'        
--FROM DataIOGeneric D        
--WHERE D.mapJobID = @intJobID        
-- AND D.Field5 IS NULL        
           
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
--IF @@ERROR != 0           
-- BEGIN          
--  SET @intError = 1          
--  GOTO ERRORHANDLER          
-- END         
         
--/*************************************************************************        
--  Update NULL KeyField2        
--*************************************************************************/         
        
--SET @varLogMsg = 'Update NULL KeyField2'        
        
--UPDATE D        
--SET KeyField2 = KeyField3        
--FROM DataIOGeneric D        
--WHERE D.mapJobID = @intJobID        
-- AND D.KeyField2 IS NULL        
           
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
--IF @@ERROR != 0           
-- BEGIN          
--  SET @intError = 1          
--  GOTO ERRORHANDLER          
-- END         
        
--DROP TABLE #tmp        
        
RETURN          
          
ERRORHANDLER:          
  --Get the SP Name from the SysObjects Table        
 SELECT @varSPName = Name        
 FROM SysObjects        
 WHERE ID = @@PROCID        
        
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
go
dba.stagetodbo
go
