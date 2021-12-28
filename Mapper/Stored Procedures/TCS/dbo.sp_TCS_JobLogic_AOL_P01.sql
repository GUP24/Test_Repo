CREATE PROCEDURE stage.sp_TCS_JobLogic_AOL_P01         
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
Purpose : Perform custom job logic for the AOL P01 (Job id 2003)            
                
Inputs  :                 
              
Returns :   None                
                
Authors : G Finn 03/21/2012           
                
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
 SET  @intJobID    =2003        
 SET  @intSystemID  = 3              
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 1              
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 0              
               
 EXEC sp_TCS_JobLogic_AOL_P01 @intClientID,              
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
              
SET  @varSPName = 'sp_TCS_JobLogic_AOL_P01'               
              
            
              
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
 WHERE       
 RunDate=@dteCurrentRunDate AND mapJobsFrequencyCodeID=6        
         
              
SET @varLogMsg =  @varLogMsg + ' :'  +  CAST(@dteReportingPeriodStart AS VARCHAR) + '-' +   CAST(@dteReportingPeriodEnd AS VARCHAR)              
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
               
             
            
/*************************************************************************              
  Create Detail Records - Claims With Payments              
*************************************************************************/               
              
SET @varLogMsg = 'Create Detail Records - Claims With Payments' ;             
      
      
With ClaimsList      
(      
ClaimId,      
ClaimPaymentID      
)      
      
AS      
(      
SELECT DISTINCT      
 CP.ClaimID, CP.ClaimPaymentID      
FROM       
 DataIOClaimPayment CP              
 INNER JOIN DataIOClaimantInfo CI              
 ON  CP.ClaimID = CI.ClaimID                
 AND CP.mapJobID = CI.mapJobID           
 AND DATEADD(DAY,7,CI.DisabilityBeginDate) <=@dteReportingPeriodEnd      
WHERE       
 CP.mapJobID = @intJobID              
      
UNION      
      
SELECT DISTINCT      
 STD.ClaimID,0      
FROM       
 DataIOSTDClaimCoverage STD      
WHERE       
 STD.mapJobID=@intJobID      
 AND      
 DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) IS NOT NULL AND STD.PlanEliminationQuantity>0        
      
),ClaimDetails      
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
 ,CASE WHEN CL.ClaimPaymentID =0 THEN 220 ELSE  225 END          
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
 ,r8.WageRate/ dbo.[mapGetBusinessDaysCount]  (@dteReportingPeriodStart,@dteReportingPeriodEnd)      
 ,CASE WHEN CL.ClaimPaymentID =0 THEN  --100%          
  dbo.[mapGetBusinessDaysCount]        
  (        
  dbo.mapMaxDate(CI.DisabilityBeginDate, @dteReportingPeriodStart),        
  dbo.mapMindate(ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate), @dteReportingPeriodEnd)       
  )         
 ELSE      
  CASE       
   WHEN r8.CompanyCode='ACI' THEN 0           
   ELSE           
   dbo.[mapGetBusinessDaysCount]        
   (        
   dbo.mapMaxDate(DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodStart),        
   dbo.mapMindate(CI.DisabilityCertifyEndDate,DBO.mapMinDate(DATEADD(DAY,35,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), @dteReportingPeriodEnd))        
   )         
      
  END      
 END,        
 CASE WHEN CL.ClaimPaymentID =0 THEN 0 --70%          
 ELSE        
  CASE WHEN r8.CompanyCode='ACI' THEN        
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
  END      
 END,          
  (SELECT MAX(CAST(Field31 AS DATETIME)) FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd ),            
   CASE WHEN EXISTS (SELECT TOP 1 * FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=STD.ClaimID AND CAST(Field31 AS DATETIME) <@dteReportingPeriodEnd) THEN NULL ELSE 'Y' END            
     
      
      
FROM DataIOSTDClaimCoverage STD           
INNER JOIN ClaimsList CL ON STD.ClaimID=CL.ClaimId         
 INNER JOIN DataIOMember M              
  ON M.SubscriberID = STD.ClaimantCustomerID              
  AND M.mapJobID = STD.mapJobID              
 INNER JOIN dwMapRecord8 r8              
  ON r8.TaxpayerIdentifier = M.SSN              
  AND r8.mapJobID = M.mapJobID             
   AND (r8.PayFrequencyCode ='S' OR r8.CompanyCode IN ('CAN''JV1','MAP','NET','PLK','QWK','SPN','TEG','WHE','EVO','AFR'))          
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
WHERE STD.mapJobID = @intJobID        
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
  ABS(PYE.ComponentAmount)/5            
  )*            
  dbo.[mapGetBusinessDaysCount]            
  (            
  dbo.mapMaxDate(CP.BenefitStartDate, @dteReportingPeriodStart),            
  dbo.mapMinDate(PYE.EndDate,dbo.mapMinDate(CP.DisabilityEndDate, @dteReportingPeriodEnd))            
 )            
              
 FROM DataIOComponentPayee PYE            
 INNER JOIN ClaimDetails CP ON CP.ClaimId=PYE.ClaimID  AND CP.ATPCode='225'          
 WHERE             
  PYE.MAPJOBID=@intJobID AND PYE.ComponentCode IN ('ESTSD','ESTWC','WCT','PER','SD')            
 GROUP BY PYE.CLAIMID,CP.LastPaidThroughDate,CP.DisabilityEndDate ,CP.BenefitStartDate ,PYE.EndDate          
            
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
 ,CAST(CASE WHEN CP.PercentDays100>0 THEN CP.DailyRate*CP.PercentDays100 ELSE 0 END + CASE WHEN CP.PercentDays70>0 THEN CP.DailyRate*CP.PercentDays70 * .70 ELSE 0 END -ISNULL(OS.OffSet,0)  AS DECIMAL (12,2))   -- Amount              
 ,ISNULL(CAST(OS.OffSet AS DECIMAL (12,2)),0)       -- OffSets            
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
             
             
             
             
FROM       
 ClaimDetails CP        
LEFT JOIN       
 ClaimOffSets OS ON CP.ClaimId=OS.ClaimID    AND CP.ATPCode='225'      
WHERE         
 CP.PercentDays100>0 or CP.PercentDays70>0        
             
             
             
/******************************************************************                  
 Update the File Name        
*******************************************************************/                   
SET @varLogMsg = 'Update the File Name based on the Payroll Pay Date'                   
             
UPDATE       
 mapFileCreator       
SET       
 [FILENAME] = (SELECT REPLACE(CONVERT(VARCHAR(10),PAYDATE ,1),'/','') FROM   carAOLPayrollCalendar    WHERE RunDate=@dteCurrentRunDate AND mapJobsFrequencyCodeID=6 )       
WHERE      
 mapJobsID=@intJobID      
      
              
SET @varLogMsg =  @varLogMsg       
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
             
             
             
             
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

go
dba.stagetodbo
go
