CREATE PROCEDURE stage.sp_DataIO_Move_VolDM_to_DataIO_Policy_Current        
(          
 @intClientID  int,          
 @intJobID    int,          
 @intSystemID  int,          
 @intDirectionFlag int          
)          
        
AS          
        
/******************************************************************          
Purpose : This Proc will populate the DataIOPolicyCurrent table         
   using standard logic           
          
Table(s): DataIOPolicyCurrent          
               
Inputs  :   mapClientID          
   mapJobID          
   mapSystemID          
   mapDirectionFlag          
            
Returns :   None          
          
Authors : Jeremy Gannaway  01/21/2012  QC# 153138        
          
History:    Jeremy Gannaway  04/11/2012  QC# 157157        
   -Added logic to populate new columns related to GroupIdentifier        
   and DivisionSectionNumber.        
   -Added logic to modify EEID selection (ignore blank EEIDs)        
           
   Jeremy Gannaway  02/28/2013  QC# 173905        
   -Added logic to allow doing custom conversions on productids before        
   consildation occurs (job registry key VBCustomProductConversion = 1)        
   -Added logic to consolidate PolicyBenefitAmount at SSN & Product Levels        
           
   David Cammilleri 07/15/2014  QC# 191173        
   -Added "AND mapErrorCode IS NULL" for the owner name        
   Added Min to the Section numberfor LIFE 70.        
        
Notes:          
        
DECLARE @intClientID  int        
DECLARE @intJobID   int        
DECLARE @intSystemID  int        
DECLARE @intDirectionFlag int        
        
SET @intClientID  = 30002        
SET @intJobID   = 1614        
SET @intSystemID  = 3        
SET @intDirectionFlag = 1        
        
EXEC sp_DataIO_Move_VolDM_to_DataIO_Policy_Current @intClientID,         
             @intJobID,         
             @intSystemID,         
             @intDirectionFlag        
        
*******************************************************************/          
          
DECLARE @intError   int          
DECLARE @varMessage   varchar(2000)          
DECLARE @varSPName   varchar(100)          
DECLARE @varLogMsg   varchar(255)        
DECLARE @varChangeCodes  varchar(255)        
DECLARE @intJobRunLogID  int        
DECLARE @vcRegValue   varchar(255)        
DECLARE @vcCustomProduct varchar(255)        
        
DECLARE @dteMaxCCPDate  datetime         
DECLARE @dteMaxNonCCPDate datetime        
        
SET @dteMaxCCPDate = DATEADD(ss, -1, DATEADD(mm, DATEDIFF(m, 0, GETDATE()) + 2, 0))        
SET @dteMaxNonCCPDate = DATEADD(ss, -1, DATEADD(mm, DATEDIFF(m, 0, GETDATE()) + 3, 0))        
        
/******************************************************************        
  Get JobRunLogID        
*******************************************************************/        
        
SET  @varSPName = 'sp_DataIO_Move_VolDM_to_DataIO_Policy_Current'          
        
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,         
       'CurrentJobRunLogID',        
       @vcRegValue OUTPUT        
        
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,         
       'VBCustomProductConversion',        
       @vcCustomProduct OUTPUT        
        
SET  @intJobRunLogID = @vcRegValue        
SET  @vcRegValue = NULL        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END         
        
/******************************************************************          
   Move Data to DataIOPolicyCurrent        
*******************************************************************/          
           
SET @varLogMsg = 'Move Data to DataIOPolicyCurrent'        
        
INSERT INTO DataIOPolicyCurrent (         
  mapJobID        
 ,mapJobRunLogID        
 ,mapDirectionFlag        
 ,mapSystemID        
 ,mapClientID        
 ,mapRecordType        
 ,mapActionCode        
 ,mapErrorCode        
         
 ,SourcePolicyID        
 ,AssigningSourceSystemCode        
 ,SourceGroupID        
 ,SourceDivisionID        
 ,BusinessLineCode        
 ,EnrollmentTypeCode        
 ,SaleTypeCode        
 ,FirstPremiumPaidDate        
 ,PremiumPaidToDate        
 ,PolicyApplicationSignedDate        
 ,OriginalPolicyIssueDate        
 ,OriginalPolicyEffectiveDate        
 ,ReinstatementDate        
 ,TerminationEffectiveDate        
 ,TerminationReasonCode        
 ,PolicyStatusEffectiveDate        
 ,PolicyStatusGroupingCode        
 ,PolicyStatusCode        
 ,AnnualPremiumAmount        
 ,CumulativeGrossPaymentAmount        
 ,PolicyBenefitAmount        
 ,PolicyFeeAmount        
 ,PayrollDeductionSuspenseAmount        
 ,BillPremiumAmount        
 ,BillFrequencyCode        
 ,PremiumModeCode        
 ,TaxPayerID        
 ,InsuredName        
 ,InsuredFirstLineAddress        
 ,InsuredSecondLineAddress        
 ,InsuredThirdLineAddress        
 ,InsuredCityName        
 ,InsuredJurisdictionCode        
 ,InsuredPostalCode        
 ,InsuredGenderCode        
 ,InsuredBirthDate        
 ,OwnerName        
 ,OwnerFirstLineAddress        
 ,OwnerSecondLineAddress        
 ,OwnerThirdLineAddress        
 ,OwnerCityName        
 ,OwnerJurisdictionCode        
 ,OwnerPostalCode        
 ,RiderIndicator        
 ,ReinsuranceIndicator        
 ,ReplacementPolicyIndicator        
 ,PolicyTypeCode        
 ,PolicyRelationshipCode        
 ,GeneralLedgerCompanyCode        
 ,UnderwritingIssueCode        
 ,OriginalInsuredIssueAge        
 ,OriginalIssueJurisdictionCode        
 ,PremiumCollectionCode        
 ,UnderwritingRiskClassCode        
 ,TobaccoUseCode        
 ,SourceProductID        
 ,SourceProductShortName        
 ,SubProductCode        
 ,AlternameSubProductCode        
 ,IdemnityModeCode        
 ,ProductPhaseCode        
 ,GeneralLedgerProductCode        
 ,IncreasedChangeMonthCode        
 ,RemainingIncreaseOptionQuantity        
 ,AccidentEliminationPeriodDurationQuantity        
 ,AccidentEliminationPeriodModeCode        
 ,SicknessEliminationPeriodDurationQuantity        
 ,SicknessEliminationPeriodModeCode        
 ,AccidentBenefitPeriodDurationQuantity        
 ,AccidentBenefitPeriodModeCode        
 ,SicknessBenefitPeriodDurationQuantity        
 ,SicknessBenefitPeriodModeCode        
 ,BillDivisionSectionCode        
 ,EmployerAssignedEmployeeID        
 ,BusinessProcessSoldTypeCode        
 --,ReportDate        
 --,AuditID        
 ,OriginalSourcePolicyID        
 ,OriginalAssigningSourceSystemCode        
 ,OriginalSourceGroupID        
 ,OriginalSourceDivisionID        
 --,PrimaryKeyConversionDate        
 ,EligibleClassText        
 ,PortabilityIndicator        
 ,EmployerPaidIndicator        
)        
SELECT @intJobID         -- [mapJobID]                    
 ,@intJobRunLogID        -- [mapJobRunLogID]                    
 ,@intDirectionFlag        -- [mapDirectionFlag]                    
 ,@intSystemID         -- [mapSystemID]                    
 ,@intClientID         -- [mapClientID]                    
 ,NULL           -- [mapRecordType]                    
 ,NULL           -- [mapActionCode]                    
 ,NULL           -- [mapErrorCode]        
         
 ,SourcePolicyID        
 ,AssigningSourceSystemCode        
 ,SourceGroupID        
 ,SourceDivisionID        
 ,BusinessLineCode        
 ,EnrollmentTypeCode        
 ,SaleTypeCode        
 ,FirstPremiumPaidDate        
 ,PremiumPaidToDate        
 ,PolicyApplicationSignedDate        
 ,OriginalPolicyIssueDate        
 ,OriginalPolicyEffectiveDate        
 ,ReinstatementDate        
 ,TerminationEffectiveDate        
 ,TerminationReasonCode        
 ,PolicyStatusEffectiveDate        
 ,PolicyStatusGroupingCode        
 ,PolicyStatusCode        
 ,AnnualPremiumAmount        
 ,CumulativeGrossPaymentAmount        
 ,PolicyBenefitAmount        
 ,PolicyFeeAmount        
 ,PayrollDeductionSuspenseAmount        
 ,BillPremiumAmount        
 ,BillFrequencyCode        
 ,PremiumModeCode        
 ,TaxPayerID        
 ,InsuredName        
 ,InsuredFirstLineAddress        
 ,InsuredSecondLineAddress        
 ,InsuredThirdLineAddress        
 ,InsuredCityName        
 ,InsuredJurisdictionCode        
 ,InsuredPostalCode        
 ,InsuredGenderCode        
 ,InsuredBirthDate        
 ,OwnerName        
 ,OwnerFirstLineAddress        
 ,OwnerSecondLineAddress        
 ,OwnerThirdLineAddress        
 ,OwnerCityName        
 ,OwnerJurisdictionCode        
 ,OwnerPostalCode        
 ,RiderIndicator        
 ,ReinsuranceIndicator        
 ,ReplacementPolicyIndicator        
 ,PolicyTypeCode        
 ,PolicyRelationshipCode        
 ,GeneralLedgerCompanyCode        
 ,UnderwritingIssueCode        
 ,OriginalInsuredIssueAge        
 ,OriginalIssueJurisdictionCode        
 ,PremiumCollectionCode        
 ,UnderwritingRiskClassCode        
 ,TobaccoUseCode        
 ,SourceProductID        
 ,SourceProductShortName        
 ,SubProductCode        
 ,AlternameSubProductCode        
 ,IdemnityModeCode        
 ,ProductPhaseCode        
 ,GeneralLedgerProductCode        
 ,IncreasedChangeMonthCode        
 ,RemainingIncreaseOptionQuantity        
 ,AccidentEliminationPeriodDurationQuantity        
 ,AccidentEliminationPeriodModeCode        
 ,SicknessEliminationPeriodDurationQuantity        
 ,SicknessEliminationPeriodModeCode        
 ,AccidentBenefitPeriodDurationQuantity        
 ,AccidentBenefitPeriodModeCode        
 ,SicknessBenefitPeriodDurationQuantity        
 ,SicknessBenefitPeriodModeCode        
 ,BillDivisionSectionCode        
 ,EmployerAssignedEmployeeID        
 ,BusinessProcessSoldTypeCode        
 --,ReportDate        
 --,AuditID        
 ,OriginalSourcePolicyID        
 ,OriginalAssigningSourceSystemCode        
 ,OriginalSourceGroupID        
 ,OriginalSourceDivisionID        
 --,PrimaryKeyConversionDate        
 ,EligibleClassText        
 ,PortabilityIndicator        
 ,EmployerPaidIndicator        
FROM voldmPolicyCurrent PC        
 INNER JOIN mapJobVBGroup G        
  ON PC.mapJobID = G.mapJobID        
  AND PC.SourceGroupID = G.GroupID        
WHERE PC.mapJobID = @intJobID           
 AND G.Active = 1        
        
--Mark Records to Keep        
UPDATE PC        
SET mapErrorCode = 0        
FROM DataIOPolicyCurrent PC        
WHERE PC.mapJobID = @intJobID         
 AND PC.PolicyStatusCode in ('PEND', 'PRMPY')            
 AND PC.PremiumCollectionCode in ('LIST')            
 AND ((PC.OriginalPolicyIssueDate <= @dteMaxNonCCPDate AND PC.AssigningSourceSystemCode <> 'CLONE')            
   OR         
   (PC.OriginalPolicyIssueDate <= @dteMaxCCPDate AND PC.AssigningSourceSystemCode = 'CLONE'))         
        
--Mark Records to Error Out         
UPDATE PC        
SET mapErrorCode = CASE WHEN mapErrorCode = 0 THEN NULL ELSE 99 END        
FROM DataIOPolicyCurrent PC        
WHERE PC.mapJobID = @intJobID         
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END        
        
/******************************************************************          
   Map EmployeeID        
   If there are multiple EmployerAssignedEmployeeIDs for one person,         
   we choose one and map it to the EmployeeID field so that there        
   is only one EEID per person.        
*******************************************************************/          
           
SET @varLogMsg = 'Map EmployeeID'         
        
SELECT DISTINCT TaxPayerID, REPLICATE(' ',20) as EEID INTO #tmpEEID        
FROM DataIOPolicyCurrent        
WHERE mapJobID = @intJobID        
        
CREATE NONCLUSTERED INDEX IDX_t ON #tmpEEID (TaxPayerID)        
        
UPDATE t        
SET EEID = D.EmployerAssignedEmployeeID        
FROM DataIOPolicyCurrent D        
 INNER JOIN #tmpEEID t        
  ON D.TaxPayerID = t.TaxPayerID        
WHERE D.mapJobID = @intJobID        
 AND D.EmployerAssignedEmployeeID = (SELECT TOP 1 D2.EmployerAssignedEmployeeID        
           FROM DataIOPolicyCurrent D2        
           WHERE D2.mapJobID = @intJobID        
           AND D2.TaxPayerID = D.TaxPayerID        
           AND LTRIM(D2.EmployerAssignedEmployeeID) <> ''        
           ORDER BY        
           CASE WHEN D2.EmployerAssignedEmployeeID = D2.TaxPayerID THEN 1 ELSE 0 END,        
           D2.EmployerAssignedEmployeeID DESC)        
                   
UPDATE D        
SET EmployeeID = t.EEID        
FROM DataIOPolicyCurrent D        
 INNER JOIN #tmpEEID t        
  ON D.TaxPayerID = t.TaxPayerID        
WHERE D.mapJobID = @intJobID         
        
DROP TABLE #tmpEEID        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END         
        
/******************************************************************          
   Map ProductID        
   We do this so that ProductIDs match between DataIOPolicyCurrent,        
   DataIOCaseCustomizationChange, and mapJobVBProduct.  The         
   definition of the view VOL_DM_P.CSTMZ_CASE_CHNGE does the same         
   conversion below.        
*******************************************************************/          
           
SET @varLogMsg = 'Map ProductID'         
        
--View conversion        
UPDATE PC        
SET ProductID = CASE        
 WHEN PC.PolicyTypeCode = 'L' AND PC.AlternameSubProductCode LIKE '%WL%'        
  THEN 'WL'        
 WHEN PC.PolicyTypeCode = 'L'         
  THEN PC.AlternameSubProductCode        
 ELSE PC.SubProductCode END        
FROM DataIOPolicyCurrent PC        
WHERE mapJobID = @intJobID        
        
--Custom Product Conversion        
IF(@vcCustomProduct = '1')        
BEGIN        
 EXEC sp_Conversion @intClientID, @intJobID, 'DataIOPolicyCurrent'        
END        
        
--Remove products not needed        
DELETE PC        
FROM DataIOPolicyCurrent PC        
WHERE mapJobID = @intJobID        
 AND PC.ProductID NOT IN         
  (SELECT DISTINCT ProductID        
   FROM mapJobVBProduct P        
   WHERE P.mapJobID = @intJobID        
   AND P.Active = 1)        
        
--Replace with ConversionValue        
UPDATE PC        
SET ProductID = P.ConversionValue        
FROM DataIOPolicyCurrent PC        
 INNER JOIN mapJobVBProduct P        
  ON PC.mapJobID = P.mapJobID        
  AND PC.ProductID = P.ProductID        
WHERE PC.mapJobID = @intJobID        
 AND P.Active = 1        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
        
IF @@ERROR != 0           
 BEGIN          
  SET @intError = 1          
  GOTO ERRORHANDLER          
 END        
         
/******************************************************************          
   Break Up Names Into First and Last        
*******************************************************************/          
           
SET @varLogMsg = 'Break Up Names Into First and Last'         
        
UPDATE D        
SET OwnerFirstName = CASE        
  WHEN RTRIM(mx.OwnerName) = '' THEN ''        
  ELSE LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))        
 END,        
 OwnerLastName = CASE        
  WHEN RTRIM(mx.OwnerName) = '' THEN ''        
  ELSE RTRIM(REPLACE(mx.OwnerName, RTRIM(', ' + LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))), ''))        
 END,        
 InsuredFirstName = CASE        
  WHEN RTRIM(mx.InsuredName) = '' THEN ''        
  ELSE LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))        
 END,        
 InsuredLastName = CASE        
  WHEN RTRIM(mx.InsuredName) = '' THEN ''        
  ELSE RTRIM(REPLACE(mx.InsuredName, RTRIM(', ' + LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))), ''))        
 END         
FROM DataIOPolicyCurrent D        
    INNER JOIN (SELECT TaxPayerID, MAX(OwnerName) as OwnerName, MAX(InsuredName) as InsuredName        
    FROM DataIOPolicyCurrent        
    WHERE mapJobId = @intJobID    
    AND mapErrorCode is NULL        
    GROUP BY TaxPayerID) mx        
  ON D.TaxPayerID = mx.TaxPayerID          
WHERE D.mapJobID = @intJobID        
      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END        
        
/******************************************************************          
   Conslidate Premium at SSN Level        
*******************************************************************/          
           
SET @varLogMsg = 'Conslidate Premium at SSN Level'        
          
UPDATE D        
SET BillPremiumAmount_SSNLevel = PREM.BillPremiumAmount,        
 AnnualPremiumAmount_SSNLevel = PREM.AnnualPremiumAmount,        
 PolicyBenefitAmount_SSNLevel = PREM.PolicyBenefitAmount        
FROM DataIOPolicyCurrent D        
 INNER JOIN         
  ( SELECT TaxPayerID,        
       ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,        
       ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,        
       ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount        
   FROM DataIOPolicyCurrent DW        
   WHERE mapJobID = @intJobID        
    AND mapErrorCode IS NULL        
   GROUP BY TaxPayerID) PREM          
  ON D.TaxPayerID = PREM.TaxPayerID        
WHERE D.mapJobID = @intJobID        
 AND D.mapErrorCode IS NULL        
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END             
        
/******************************************************************          
   Map GroupIdentifier and DivisionSectionNumber at SSN Level           
*******************************************************************/          
              
SET @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSN Level'        
        
UPDATE D        
SET GroupIdentifier_SSNLevel = GroupIdentifier,        
 DivisionSectionNumber_SSNLevel = DivisionSectionNumber        
FROM DataIOPolicyCurrent D        
 INNER JOIN (SELECT TaxPayerID,               
      CASE         
       WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(SourceDivisionID)         
       ELSE MAX(SourceGroupID)         
      END as GroupIdentifier,        
      CASE         
       WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(BillDivisionSectionCode)         
       ELSE Min(SourceDivisionID)         
      END as DivisionSectionNumber,        
      R        
    FROM        
     (SELECT TaxPayerID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,        
      RANK() OVER (PARTITION BY TaxPayerID         
          ORDER BY CASE WHEN AssigningSourceSystemCode = 'CLONE' THEN 0         
             WHEN AssigningSourceSystemCode = 'LF70' THEN 1        
             WHEN AssigningSourceSystemCode = 'CIA' THEN 2 ELSE 1 END) as R        
     FROM DataIOPolicyCurrent        
     WHERE mapJobID = @intJobID        
      AND mapErrorCode IS NULL) M        
    GROUP BY TaxPayerID, AssigningSourceSystemCode, R        
    ) T        
  ON D.TaxPayerID = T.TaxPayerID         
WHERE D.mapJobID = @intJobID        
 AND T.R = 1        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END           
        
/******************************************************************          
   Conslidate Premium at SSN-Product Level        
*******************************************************************/          
           
SET @varLogMsg = 'Conslidate Premium at SSN-Product Level'        
          
UPDATE D        
SET BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount,        
 AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount,        
 PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount        
FROM DataIOPolicyCurrent D        
 INNER JOIN         
  ( SELECT TaxPayerID,        
       ProductID,        
       ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,               
       ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,        
       ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount        
   FROM DataIOPolicyCurrent DW        
   WHERE mapJobID = @intJobID        
    AND mapErrorCode IS NULL        
   GROUP BY TaxPayerID, ProductID) PREM          
  ON D.TaxPayerID = PREM.TaxPayerID        
  AND D.ProductID = PREM.ProductID        
WHERE D.mapJobID = @intJobID        
 AND D.mapErrorCode IS NULL        
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END              
        
/******************************************************************          
   Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level           
*******************************************************************/          
           
SET @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level'         
        
UPDATE D        
SET GroupIdentifier_SSNProductLevel = GroupIdentifier,        
 DivisionSectionNumber_SSNProductLevel = DivisionSectionNumber        
FROM DataIOPolicyCurrent D        
 INNER JOIN (SELECT TaxPayerID,         
      ProductID,         
      CASE         
       WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(SourceDivisionID)         
       ELSE MAX(SourceGroupID)         
      END as GroupIdentifier,        
      CASE         
       WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(BillDivisionSectionCode)         
       ELSE Min(SourceDivisionID)         
      END as DivisionSectionNumber,        
      R        
    FROM        
     (SELECT TaxPayerID, ProductID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,        
      RANK() OVER (PARTITION BY TaxPayerID,         
             ProductID         
          ORDER BY CASE WHEN AssigningSourceSystemCode = 'CLONE' THEN 0         
             WHEN AssigningSourceSystemCode = 'LF70' THEN 1        
             WHEN AssigningSourceSystemCode = 'CIA' THEN 2 ELSE 1 END) as R        
     FROM DataIOPolicyCurrent        
     WHERE mapJobID = @intJobID        
      AND mapErrorCode IS NULL) M        
    GROUP BY TaxPayerID, ProductID, AssigningSourceSystemCode, R        
    ) T        
  ON D.TaxPayerID = T.TaxPayerID        
  AND D.ProductID = T.ProductID         
WHERE D.mapJobID = @intJobID        
 AND T.R = 1        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
          
IF @@ERROR != 0             
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END              
        
        
RETURN          
          
ERRORHANDLER:          
  --Get the SP name        
 SELECT @varSPName = object_name(@@procid)        
        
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
