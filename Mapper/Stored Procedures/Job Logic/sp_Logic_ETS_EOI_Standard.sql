CREATE PROCEDURE [STAGE].[sp_Logic_ETS_EOI_Standard] 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intJobQueueID  as int 
 
      ) 
 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will run logic for standard ETS EOI Feeds 
 
 
Returns :   None 
 
Authors : Gaye Finn   02/15/2013 - New Version for Change to Output Table Name 
 
 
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
DECLARE @intJobQueueID  int 
 
 
SET  @intClientID  = 50000 
SET  @intJobID    = 1612 
SET  @intJobQueueID  = -1 
 
 
exec sp_Logic_ETS_EOI_Standard 
       @intClientID    , 
       @intJobID      , 
       @intSystemID  , 
       @intJobQueueID  , 
       @intTestMode    , 
       @intAuditMode    , 
       @intTrackChanges 
*/ 
 
 
BEGIN TRY 
 
DECLARE @PolicyList Table 
( 
 PolicyId VARCHAR(10) 
,StartDate DATETIME 
,EndDate DATETIME 
,ReportingPeriodFrequency INT 
,ReportingPeriodLength INT 
) 
 
 
SET @varStoredProc = 'sp_Logic_ETS_EOI_Standard' 
 
 
 
 
/************************************************************************* 
 Get the Start/End Dates 
*************************************************************************/ 
 
SET  @varLogMsg = 'Get the Start/End Dates ' 
 
   INSERT INTO @PolicyList 
   SELECT 
    [PolicyNumber] 
    ,StartDate = (CASE 
    WHEN ISDATE(ReportingPeriodStart)=1 THEN [ReportingPeriodStart] 
    ELSE 
    NULL 
    END) 
    ,EndDate = CONVERT(VARCHAR(10),(CASE 
    WHEN ISDATE(ReportingPeriodEnd)=1 THEN [ReportingPeriodEnd] 
    ELSE DATEADD(DAY,ISNULL(ReportingPeriodEndOffSetFromRunDate,0),GETDATE()) 
       END),101) + ' 23:59:59.990' 
 
 
     ,[ReportingPeriodFrequency] 
     ,[ReportingPeriodLength] 
 
 
  FROM 
 [mapJobETSPolicy] 
  WHERE 
 Active=1  AND mapJobID = @intJobID 
 
 
  UPDATE @PolicyList 
  SET StartDate = (CONVERT(VARCHAR(10),(CASE ReportingPeriodFrequency 
     WHEN 1 THEN DATEADD(DAY,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate))   -- DAILY 
     WHEN 2 THEN DATEADD(WEEK,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate))  -- WEEKLY 
     WHEN 3 THEN DATEADD(MONTH,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate)) -- MONTHLY 
     ELSE GETDATE() 
    END),101)) 
  WHERE StartDate IS NULL 
 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
/************************************************************************* 
 Insert the Data 
*************************************************************************/ 
 
SET  @varLogMsg = 'Insert the Final Dataset ' 
 
 
 
INSERT INTO OUTPUT_ETS_EOI_Generic 
  (
 [mapDataChangeDate], 
 [mapJobID], 
 [mapJobQueueID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field10], 
 [Field11], 
 [Field12], 
 [Field13], 
 [Field14] 
)(SELECT DISTINCT 
 getdate(), 
 @intJobID, 
 @intJobQueueID, 
 'D', 
 [EOI].[RequestId], 
 [EOIPROD].[StakeHolderID], 
 [EOIPROD].[ProductCode], 
 [EOI].[PolicyNumber], 
 [IND].[FirstName], 
 [IND].[LastName], 
 [IND].[MiddleName], 
 REPLACE(TX.TaxPayerId,'-',''), 
 REPLACE(CONVERT(varchar(10),EOI.CreateDate,110),'-',''), 
 CASE 
 WHEN ([REL].[RelationshipType]='CH') THEN 'C' 
WHEN (PRODGRP.ProductGroup=4)  THEN 'D' 
WHEN (PRODGRP.ProductGroup=6) THEN 'S' 
WHEN (PRODGRP.ProductGroup=1)  THEN 'L' 
WHEN (PRODGRP.ProductGroup=2)   THEN 'T' 
 
ELSE CAST(PRODGRP.ProductGroup AS VARCHAR) 
END, 
 RIGHT('00000000' + ISNULL(EOIPROD.TotalVolumeAmount,'00000000'),8), 
 CASE EOIPRODSTATUS.StatusCode 
WHEN 'R' THEN 'DE' 
WHEN 'Z' THEN 'DE' 
WHEN 'W' THEN 'DE' 
WHEN 'A' THEN 'AP' 
WHEN 'C' THEN 'CL' 
WHEN 'D' THEN 'DE' 
ELSE EOIPRODSTATUS.StatusCode 
END 
 
 
, 
ISNULL(SUBSTRING(EOIPROD.EffectiveDateOfCoverage,6,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,9,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,1,4),'00000000'), 
[EOI].[DivisionNumber], 
REPLACE(CONVERT(varchar(10),EOIPRODSTATUS.FinalActionDate,110),'-',''), 
[EOIPROD].[ProductCode], 
[REL].[RelationshipType] 
FROM ETS_EOI EOI 
INNER JOIN ETS_EOIPRODUCT EOIPROD ON EOI.RequestID=EOIPROD.RequestID AND EOI.mapJobID = EOIPROD.mapJobID 
INNER JOIN ETS_EOIPRODUCTSTATUS EOIPRODSTATUS ON EOIPROD.RequestID=EOIPRODSTATUS.RequestID AND EOIPROD.StakeHolderID=EOIPRODSTATUS.StakeHolderID AND EOIPROD.ProductCode=EOIPRODSTATUS.ProductCode AND EOIPROD.mapJobID = EOIPRODSTATUS.mapJobID 
INNER JOIN ETS_PRODUCTGROUP PRODGRP ON EOIPRODSTATUS.ProductCode=PRODGRP.ProductCode AND PRODGRP.mapJobID = EOIPRODSTATUS.mapJobID 
INNER JOIN ETS_IndividualRelationship REL ON EOIPRODSTATUS.StakeholderID=REL.DependantStakeholderID AND REL.mapJobID = EOIPRODSTATUS.mapJobID 
INNER JOIN ETS_Individual IND ON REL.mapJobID = IND.mapJobID  AND ((REL.DependantStakeholderID=IND.StakeholderID AND REL.RelationshipType='EE') OR (REL.EmployeeStakeholderID=IND.StakeholderID AND REL.RelationshipType<>'EE')) 
INNER JOIN ETS_TaxPayer TX ON REL.mapJobID = TX.mapJobID AND ((REL.DependantStakeholderID=TX.StakeholderID AND REL.RelationshipType='EE') OR (REL.EmployeeStakeholderID=TX.StakeholderID AND REL.RelationshipType<>'EE')) 
INNER JOIN @PolicyList POL ON [EOI].[PolicyNumber] = POL.PolicyId AND EOIPRODSTATUS.CreateDate Between POL.StartDate AND POL.EndDate 
WHERE 
EOI.mapJobID = @intJobID 
AND 
EOIPRODSTATUS.StatusCode IN ( 'R' , 'Z' , 'W', 'A' , 'C' , 'D' )) 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
   END CATCH; 

go
dba.stagetodbo
go
