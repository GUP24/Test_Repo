CREATE PROCEDURE stage.sp_JobLogic_Custom_Workday_ETS_EOI    
(    
 @intClientID  as int,    
 @intJobID   as int,    
 @intSystemID  as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)    
    
AS    
   
/******************************************************************    
Purpose : This Proc will run custom logic for Workday ETS EOI Feed
    
Returns :   None    
    
Authors : Gaye Finn   07/07/2011    
  
History : J Gannaway  07/28/2014 QC#193958  
    Split up insert into 2 Statements with a Union  
    Using a while loop to iterate through Policies  
    
		  P Killalea  09/15/2014 QC#
	Modified the reporting period to be FinalActionDate rather than CreateDate per QC# 196472
	
	J Buckley 2016/09/28 QC#
	Creating custom SP for Workday to capture EEID from ESO database DEXPSVCP table TEXPSVC22_Employee_Status
	THis is a copy of sp_JobLogic_Standard_ETS_EOI as of 8/26/2016 any changes made in the original SP may be
	needed in this custom SP as well.
	
	Jay Buckley	10/17/2018 TASK0246651 add ProdGroup of 11 for product of ASO STD to show as STD T). This make both the custom and standard
	SPs match for this logic.
    
Notes:    
    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
    
DECLARE @intCurrentId int = 1    
DECLARE @varCurrentPol varchar(10)    
DECLARE @dtCurrentStart datetime    
DECLARE @dtCurrentEnd datetime    
    
/*    
DECLARE @intClientID  int    
DECLARE @intJobID   int    
DECLARE @intJobRunLogID  int    
DECLARE @intTestMode  int    
DECLARE @intAuditMode  int    
DECLARE @intTrackChanges int    
DECLARE @intSystemID  int    
    
SET  @intClientID  = 50000    
SET  @intJobID    = 1612    
SET  @intJobRunLogID  = -1    
SET  @intTestMode   = 1    
SET  @intAuditMode  = 0    
SET  @intTrackChanges = 0    
SEt  @intSystemID  = 3    
    
exec sp_JobLogic_Standard_ETS_EOI    
       @intClientID    ,    
       @intJobID      ,    
       @intSystemID  ,    
       @intJobRunLogID  ,    
       @intTestMode    ,    
       @intAuditMode    ,    
       @intTrackChanges    
*/    
    
BEGIN TRY    
    
DECLARE @PolicyList Table    
(    
  Id INT IDENTITY(1,1)    
 ,PolicyId VARCHAR(10)    
 ,StartDate DATETIME    
 ,EndDate DATETIME    
 ,ReportingPeriodFrequency INT    
 ,ReportingPeriodLength INT    
)    
    
SET @varStoredProc = 'sp_JobLogic_Custom_Workday_ETS_EOI'    
    
/*************************************************************************    
 Get the Start/End Dates    
*************************************************************************/    
    
SET  @varLogMsg = 'Get the Start/End Dates '    
    
INSERT INTO @PolicyList    
SELECT    
  PolicyNumber    
 ,StartDate = CASE     
      WHEN ISDATE(ReportingPeriodStart)=1 THEN [ReportingPeriodStart]    
      ELSE NULL     
     END    
 ,EndDate = CONVERT(VARCHAR(10),(CASE    
          WHEN ISDATE(ReportingPeriodEnd)=1 THEN [ReportingPeriodEnd]    
          ELSE DATEADD(DAY,ISNULL(ReportingPeriodEndOffSetFromRunDate,0),GETDATE())    
         END),101) + ' 23:59:59.990'    
 ,ReportingPeriodFrequency    
 ,ReportingPeriodLength    
FROM mapJobETSPolicy    
WHERE Active=1     
 AND mapJobID = @intJobID    
    
UPDATE @PolicyList    
SET StartDate = (CONVERT(VARCHAR(10),(CASE ReportingPeriodFrequency    
 WHEN 1 THEN DATEADD(DAY,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate))   -- DAILY    
 WHEN 2 THEN DATEADD(WEEK,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate))  -- WEEKLY    
 WHEN 3 THEN DATEADD(MONTH,-ISNULL(ReportingPeriodLength,0),DATEADD(DAY,1,EndDate)) -- MONTHLY    
 ELSE GETDATE()    
END),101))    
WHERE StartDate IS NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
/*************************************************************************    
 Insert the Data    
*************************************************************************/    
    
WHILE(@intCurrentId <= (SELECT COUNT(*) FROM @PolicyList))    
BEGIN    
    
 SELECT @varCurrentPol = PolicyID, @dtCurrentStart = StartDate, @dtCurrentEnd = EndDate    
 FROM @PolicyList    
 WHERE Id = @intCurrentId    
     
 SET  @varLogMsg = 'Insert Data For Policy ' + @varCurrentPol    
    
 INSERT INTO DataIOGeneric_1    
 (    
  [mapDataChangeDate],    
  [mapJobID],    
  [mapJobRunLogID],    
  [mapDirectionFlag],    
  [mapSystemID],    
  [mapClientID],    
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
  ---[Field14]		--- Jay 2016/09/28
  [Field14],		--- Jay 2016/09/28
  [Field15]		--- Jay 2016/09/28
 )    
 SELECT DISTINCT    
  getdate(),    
  @intJobID,    
  @intJobRunLogID,    
  '0',    
  @intSystemID,    
  @intClientID,    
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
   WHEN (PRODGRP.ProductGroup=11)	THEN 'T'	--- Jay Buckley 8/3/2018 TASK0246651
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
  END,    
  ---ISNULL(SUBSTRING(EOIPROD.EffectiveDateOfCoverage,6,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,9,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,1,4),'00000000'),    
  ISNULL(SUBSTRING(EOIPROD.EffectiveDateOfCoverage,6,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,9,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,1,4),''),    
  [EOI].[DivisionNumber],    
  REPLACE(CONVERT(varchar(10),EOIPRODSTATUS.FinalActionDate,110),'-',''),    
  [EOIPROD].[ProductCode],    
  ---[REL].[RelationshipType]   	--- JAY 2016/09/28
  [REL].[RelationshipType],		--- Jay 2016/09/28
  [ESO].[C_MSC2]			--- Jay 2016/09/28
 FROM ETS_EOI EOI    
  INNER JOIN ETS_EOIPRODUCT EOIPROD     
   ON EOI.RequestID=EOIPROD.RequestID     
   AND EOI.mapJobID = EOIPROD.mapJobID    
  INNER JOIN ETS_EOIPRODUCTSTATUS EOIPRODSTATUS     
   ON EOIPROD.RequestID=EOIPRODSTATUS.RequestID     
   AND EOIPROD.StakeHolderID=EOIPRODSTATUS.StakeHolderID     
   AND EOIPROD.ProductCode=EOIPRODSTATUS.ProductCode     
   AND EOIPROD.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_PRODUCTGROUP PRODGRP     
   ON EOIPRODSTATUS.ProductCode=PRODGRP.ProductCode     
   AND PRODGRP.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_IndividualRelationship REL     
   ON EOIPRODSTATUS.StakeholderID=REL.DependantStakeholderID     
   AND REL.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_Individual IND     
   ON REL.mapJobID = IND.mapJobID      
   AND REL.DependantStakeholderID=IND.StakeholderID     
   AND REL.RelationshipType='EE'    
  INNER JOIN ETS_TaxPayer TX     
   ON REL.mapJobID = TX.mapJobID     
   AND REL.DependantStakeholderID=TX.StakeholderID     
   AND REL.RelationshipType='EE'  
  ---Jay added 2016/09/28
    LEFT JOIN (Select I_POL, RIGHT('0000' + ISNULL(I_DIV,'0000'),4) as I_DIV, C_SRV, I_SSN, MAX(D_CDE_STA_EE) AS MaxDateTime
    		From DEXPSVCP..TEXPSVC22_Employee_Status	---Use for RT and PROD
      		---From TEXPSVC22_Employee_Status		--- Use for ACPT and DEV after loading data to Mapper version TEXPSVC22
       		Group by I_POL, RIGHT('0000' + ISNULL(I_DIV,'0000'),4), C_SRV, I_SSN) ESO1
      		ON ESO1.I_POL = EOI.PolicyNumber
    		   	AND RIGHT('0000' + ISNULL(ESO1.I_DIV,'0000'),4) = EOI.DivisionNumber
    		   	AND ESO1.C_SRV = 'EOI'
       			AND ESO1.I_SSN = Replace(TX.TaxPayerId,'-','')
  LEFT JOIN DEXPSVCP..TEXPSVC22_Employee_Status ESO 	---Use for RT and PROD
  ---LEFT JOIN TEXPSVC22_Employee_Status ESO           --- Use for ACPT and DEV after loading data to Mapper version TEXPSVC22
   ON ESO.I_POL = EOI.PolicyNumber
   	AND RIGHT('0000' + ISNULL(ESO.I_DIV,'0000'),4) = EOI.DivisionNumber
   	AND ESO.C_SRV = 'EOI'
   	AND ESO.I_SSN = Replace(TX.TaxPayerId,'-','')
   	AND ESO.D_CDE_STA_EE = ESO1.MaxDateTime
   --- End Jay 2016/09/28
 WHERE EOI.mapJobID = @intJobID    
  AND EOI.PolicyNumber = @varCurrentPol
  --AND EOIPRODSTATUS.CreateDate BETWEEN @dtCurrentStart AND @dtCurrentEnd --Pre-QC# 196472      
  AND EOIPRODSTATUS.FinalActionDate BETWEEN @dtCurrentStart AND @dtCurrentEnd --QC# 196472  
  AND EOIPRODSTATUS.StatusCode IN ( 'R' , 'Z' , 'W', 'A' , 'C' , 'D' )    
    
 UNION    
     
  SELECT DISTINCT    
  getdate(),    
  @intJobID,    
  @intJobRunLogID,    
  '0',    
  @intSystemID,    
  @intClientID,    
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
   WHEN (PRODGRP.ProductGroup=11)	THEN 'T'	--- Jay Buckley 8/3/2018 TASK0246651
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
  END,    
  ---ISNULL(SUBSTRING(EOIPROD.EffectiveDateOfCoverage,6,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,9,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,1,4),'00000000'),    
  ISNULL(SUBSTRING(EOIPROD.EffectiveDateOfCoverage,6,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,9,2) + SUBSTRING(EOIPROD.EffectiveDateOfCoverage,1,4),''),    
  [EOI].[DivisionNumber],    
  REPLACE(CONVERT(varchar(10),EOIPRODSTATUS.FinalActionDate,110),'-',''),    
  [EOIPROD].[ProductCode],    
  ---[REL].[RelationshipType]    	--- Jay 2016/09/28
  [REL].[RelationshipType],		--- Jay 2016/09/28
  [ESO].[C_MSC2]			--- Jay 2016/09/28

 FROM ETS_EOI EOI    
  INNER JOIN ETS_EOIPRODUCT EOIPROD     
   ON EOI.RequestID=EOIPROD.RequestID     
   AND EOI.mapJobID = EOIPROD.mapJobID    
  INNER JOIN ETS_EOIPRODUCTSTATUS EOIPRODSTATUS     
   ON EOIPROD.RequestID=EOIPRODSTATUS.RequestID     
   AND EOIPROD.StakeHolderID=EOIPRODSTATUS.StakeHolderID     
   AND EOIPROD.ProductCode=EOIPRODSTATUS.ProductCode     
   AND EOIPROD.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_PRODUCTGROUP PRODGRP     
   ON EOIPRODSTATUS.ProductCode=PRODGRP.ProductCode     
   AND PRODGRP.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_IndividualRelationship REL     
   ON EOIPRODSTATUS.StakeholderID=REL.DependantStakeholderID     
   AND REL.mapJobID = EOIPRODSTATUS.mapJobID    
  INNER JOIN ETS_Individual IND     
   ON REL.mapJobID = IND.mapJobID      
   AND REL.EmployeeStakeholderID=IND.StakeholderID     
   AND REL.RelationshipType<>'EE'    
  INNER JOIN ETS_TaxPayer TX     
   ON REL.mapJobID = TX.mapJobID     
   AND REL.EmployeeStakeholderID=TX.StakeholderID     
   AND REL.RelationshipType<>'EE'    
  ---Jay added 2016/09/28
    LEFT JOIN (Select I_POL, RIGHT('0000' + ISNULL(I_DIV,'0000'),4) as I_DIV, C_SRV, I_SSN, MAX(D_CDE_STA_EE) AS MaxDateTime
    		From DEXPSVCP..TEXPSVC22_Employee_Status	---Use for RT and PROD
      		---From TEXPSVC22_Employee_Status		--- Use for ACPT and DEV after loading data to Mapper version TEXPSVC22
      		Group by I_POL, RIGHT('0000' + ISNULL(I_DIV,'0000'),4), C_SRV, I_SSN) ESO1
      		ON ESO1.I_POL = EOI.PolicyNumber
    		   	AND RIGHT('0000' + ISNULL(ESO1.I_DIV,'0000'),4) = EOI.DivisionNumber
    		   	AND ESO1.C_SRV = 'EOI'
       			AND ESO1.I_SSN = Replace(TX.TaxPayerId,'-','')
  LEFT JOIN DEXPSVCP..TEXPSVC22_Employee_Status ESO ---Use for RT and PROD
  ---LEFT JOIN TEXPSVC22_Employee_Status ESO           --- Use for ACPT and DEV after loading data to Mapper version TEXPSVC22
   ON ESO.I_POL = EOI.PolicyNumber
   	AND RIGHT('0000' + ISNULL(ESO.I_DIV,'0000'),4) = EOI.DivisionNumber
   	AND ESO.C_SRV = 'EOI'
   	AND ESO.I_SSN = Replace(TX.TaxPayerId,'-','')
   	AND ESO.D_CDE_STA_EE = ESO1.MaxDateTime
   --- End Jay 2016/09/28
 WHERE EOI.mapJobID = @intJobID    
  AND EOI.PolicyNumber = @varCurrentPol   
  --AND EOIPRODSTATUS.CreateDate BETWEEN @dtCurrentStart AND @dtCurrentEnd --Pre-QC# 196472     
  AND EOIPRODSTATUS.FinalActionDate BETWEEN @dtCurrentStart AND @dtCurrentEnd --QC# 196472     
  AND EOIPRODSTATUS.StatusCode IN ( 'R' , 'Z' , 'W', 'A' , 'C' , 'D' )    
    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
     
 SET @intCurrentId = @intCurrentId + 1    
END    
    
END TRY    
BEGIN CATCH    
 --Get the SP Name from the SysObjects Table    
 SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID    
    
 -- Store the Error Message in the var    
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
    
 RAISERROR(@varMessage, 16, 1)    
END CATCH    

go
dba.stagetodbo
go
