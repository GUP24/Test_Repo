CREATE PROCEDURE stage.sp_TCS_JobLogic_SevenEleven_P01_Payroll_232        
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
Begin        
        
/******************************************************************        
Purpose : This Proc will run job-specific logic for the 711 P01        
        
Inputs  :   ClientID        
   JobID        
   TestMode        
   AuditMode        
   TrackChanges        
          
Returns :   None        
        
Authors : Jeremy Gannaway   12/27/2010        
        
History:  P Killalea 02/17/2015      
    Added where clause to only include records with an effective date equal to or less than file run date per QC#201096    
    Added join to DataIOIndividualPlan to find PEG group      
    
    R Collins  QC#202895
    Fixed Field23 per spec should be NULL (IN391313)
        
Notes:          
        
*******************************************************************/        
        
DECLARE @intError    int        
DECLARE @varMessage    varchar(255)        
DECLARE @varSPName    varchar(50)        
        
DECLARE @varStoredProc   varchar(200)        
DECLARE @varLogMsg    varchar(500)        
        
/*        
 DECLARE @intClientID  int        
 DECLARE @intJobID   int        
 DECLARE @intJobRunLogID  int        
 DECLARE @intTestMode  int        
 DECLARE @intAuditMode  int        
 DECLARE @intTrackChanges int        
        
 SET  @intClientID  = 20012        
 SET  @intJobID    = 1461        
 SET  @intJobRunLogID  = -1        
 SET  @intTestMode   = 1        
 SET  @intAuditMode  = 0        
 SET  @intTrackChanges = 0        
*/        
        
        
    SET  @varStoredProc = object_name(@@procid)   
        
/******************************************************************        
  Detail Record Mapping        
*******************************************************************/        
         
SET @varLogMsg = 'Detail Record Mapping'         
        
INSERT INTO DataIOGeneric_232        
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
  ,[Field32])        
SELECT DISTINCT        
   @intJobID           -- [mapJobID]        
  ,@intJobRunLogID         -- [mapJobRunLogID]        
  ,0             -- [mapDirectionFlag]        
  ,@intSystemID          -- [mapSystemID]        
  ,@intClientID          -- [mapClientID]        
  ,'DT'            -- [mapRecordType]        
  ,NULL            -- [mapActionCode]        
  ,NULL            -- [mapErrorCode]        
        
  ,ME.SubscriberID         --KeyField1        
  ,CL.ClaimID           --KeyField2        
  ,CL.ClaimID           --KeyField3        
  ,REPLACE(ME.SSN, '-', '')       --SS Number        
  ,ME.NameLast          --Last Name         
  ,ME.NameFirst          --First Name        
  ,ME.NameMiddle          --MI        
  ,ME.Address1          --Address        
  ,ME.City           --City        
  ,ME.State           --State        
  ,Left (ME.Zip,5)         --Zip        
  ,NULL            --Aetna Act        
  ,CASE            --Claim Status        
   WHEN CSM.EventCode IN ('CL') THEN 'T'        
   ELSE 'A'        
  END        
  ,'MDIS ST'           --Claim type        
      
      
--PK removed per new specs 02/23/2015----    
  --,CASE            --Claim effective date        
  -- WHEN STD.UserEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 120)        
  -- WHEN STD.PlanEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DateAdd(dd, 1, STD.PlanEliminationPeriodEndDate), 120)        
  -- ELSE CONVERT(varchar(10), DATEADD(dd, 1, CI.LastWorkDate), 120)        
  --END       
-----------------------------------------      
      
--PK added per new specs 02/23/2015------    
  ,CASE     --Claim effective date    
    WHEN IP.EligibilityGroupLabelCode IN ('001','002') THEN         
   CASE            --Claim effective date        
    WHEN STD.UserEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 120)        
    WHEN STD.PlanEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DateAdd(dd, 1, STD.PlanEliminationPeriodEndDate), 120)        
    ELSE CONVERT(varchar(10), DATEADD(dd, 1, CI.LastWorkDate), 120)        
   END       
    WHEN IP.EligibilityGroupLabelCode = '003' THEN     
   CASE            --Claim effective date        
    WHEN STD.UserEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 120)        
    WHEN STD.PlanEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DateAdd(dd, 1, STD.PlanEliminationPeriodEndDate), 120)        
    ELSE NULL    
   END      
  END    
----------------------------------------    
      
       
  ,CASE            --Benefit end date        
   WHEN STD.UserMaximumDurationDate IS NOT NULL THEN CONVERT(varchar(10), STD.UserMaximumDurationDate, 120)        
   ELSE CONVERT(varchar(10), STD.PlanMaximumDurationDate, 120)        
  END        
  ,CI.OccupationRelatedCode       --Occ indicator        
  ,CONVERT(varchar(10), ME.BirthDate, 120)   --Birth date        
  ,CASE            --Claim Incr date        
   WHEN CI.DisabilityBeginDate IS NOT NULL THEN CONVERT(varchar(10), CI.DisabilityBeginDate, 120)        
   ELSE CONVERT(varchar(10), DATEADD(dd, 1, CI.LastWorkDate), 120)        
  END        
  ,NULL            --Claim change indicator        
  ,CONVERT(varchar(10), CI.LastWorkDate, 120)   --Last work date        
  ,CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 120) --Cert date        
  ,CASE            --Offset start date        
   WHEN CI.OccupationRelatedCode = 'Y' THEN         
    CASE        
     WHEN STD.UserEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 120)        
     WHEN STD.PlanEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), STD.PlanEliminationPeriodEndDate, 120)        
     ELSE CONVERT(varchar(10), DATEADD(dd, 1, CI.LastWorkDate), 120)        
    END           
  END           
  ,CASE            --Offset end date        
   WHEN CI.OccupationRelatedCode = 'Y' THEN CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 120)           
  END        
  ,CASE            --Offset code        
   WHEN CI.OccupationRelatedCode = 'Y' THEN '03'           
  END        
  ,NULL
  -- QC 202895
  --CASE            --Offset amount        
  -- WHEN CI.OccupationRelatedCode = 'Y' THEN ICI.EmployeeID        
  --END        
  ,CASE            --Wc offset code        
   WHEN CI.OccupationRelatedCode = 'Y' THEN 'FP'        
  END        
  ,CASE            --Termination date        
   WHEN CSM.EventCode IN ('CL') THEN CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 120)        
  END        
  ,CASE            --termination reason         
   WHEN CSM.EventCode IN ('CL') Then IsNull (car.TermReasonCode,'00')        
  END        
  ,NULL            --denied date        
  ,NULL            --denial reason        
  ,NULL            --reinstated date  **After TC**        
  ,NULL            --dis. Days    **After TC**        
  ,NULL            --filler        
  ,CONVERT(varchar, DateAdd (dd,1,CL.LastPaymentEndDate), 120)  --extra field used to map reinstate date after track changes        
FROM DataIOClaim_232 CL        
 INNER JOIN DataIOClaimStatus_232 CS        
  ON CL.SubscriberID = CS.SubscriberID        
  AND CL.ClaimID = CS.ClaimID        
  AND CL.mapJobID = CS.mapJobID        
 INNER JOIN DataIOClaimantInfo_232 CI        
  ON CL.SubscriberID = CI.SubscriberID        
  AND CL.ClaimID = CI.ClaimID        
  AND CL.mapJobID = CI.mapJobID        
 INNER JOIN DataIOSTDClaimCoverage_232 STD        
  ON CL.SubscriberID = STD.SubscriberID        
  AND CL.ClaimID = STD.ClaimID        
  AND CL.mapJobID = STD.mapJobID        
 INNER JOIN DataIOMember_232 ME        
  ON CL.SubscriberID = ME.SubscriberID        
  AND CL.mapJobID = ME.mapJobID        
 INNER JOIN DataIOInsuredClaimInfo_232 ICI        
  ON CL.SubscriberID = ICI.SubscriberID        
  AND CL.ClaimID = ICI.ClaimID        
  AND CL.mapJobID = ICI.mapJobID        
 INNER JOIN carOCIClaimStatusMapping CSM        
  ON  CSM.Typecode = CS.ClaimStatusTypeCode        
  AND CSM.ReasonCode = CS.ClaimStatusReasonCode        
--PK added to retrieve PEG code 02/23/2015------    
 INNER JOIN DataIOIndividualPlan_232 IP    
  ON IP.mapJobId = Cl.mapJobId    
  AND IP.ClaimId = Cl.ClaimId  
  And IP.BeginRowDate <= GETDATE()  
  And IP.EndRowDate >= GETDATE()  
------------------------------------------------        
 LEFT JOIN carSevenElevenP01TermReason car        
  ON CS.ClaimStatusReasonCode = car.BASReasonCode        
WHERE CL.mapJobID = @intJobID        
--AND CS.ClaimStatusEffectiveDate <= GETDATE() -- PK added on 02/17/2015 per QC#201096      
AND (CASE            --Claim effective date        
   WHEN STD.UserEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 120)        
   WHEN STD.PlanEliminationPeriodEndDate IS NOT NULL THEN CONVERT(varchar(10), DateAdd(dd, 1, STD.PlanEliminationPeriodEndDate), 120)        
   ELSE CONVERT(varchar(10), DATEADD(dd, 1, CI.LastWorkDate), 120)        
  END) < GETDATE()      
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END           
         
/******************************************************************        
  Zero Padding       
*******************************************************************/        
         
SET @varLogMsg = 'Zero Padding'         
        
UPDATE D        
SET
/* Field23 = CASE        
  WHEN Field23 IS NULL THEN '0000000'        
  ELSE REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field23,2),'.',''),7),' ','0'),'-','0')        
 END,       */ 
 Field30 = CASE        
  WHEN Field30 IS NULL THEN '000'        
  ELSE REPLACE(REPLACE(STR(REPLACE(CONVERT(INT,Field30,2),'.',''),3),' ','0'),'-','0')        
 END        
FROM DataIOGeneric_232 D        
WHERE mapJobID = @intJobID        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END           
         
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
        
End 

go
dba.stagetodbo
go
