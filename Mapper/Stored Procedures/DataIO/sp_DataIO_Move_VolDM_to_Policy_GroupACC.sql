CREATE PROCEDURE [dbo].[sp_DataIO_Move_VolDM_to_Policy_GroupACC]
(    
 @intClientID  int,    
 @intJobID    int,    
 @intSystemID  int,    
 @intDirectionFlag int    
)    
  
AS    
  
/**********************************************************************  
Purpose :   This Proc will populate the DataIOCaseCustomizationChangeV2   
     table using standard logic     
    
Table(s):   DataIOCaseCustomizationChangeV2    
         
Inputs  :   mapClientID    
   mapJobID    
   mapSystemID    
   mapDirectionFlag    
      
Returns :   None    
    
Authors :   Richard W Collins   08/14/2016    QC #203589  
    
History:    Seamus Cunningham	23/March/2018 
			TASK0230693 - ACC and GACC products should be combined as one on outbound file     

Notes:		   
  
DECLARE @intClientID  int  
DECLARE @intJobID   int  
DECLARE @intSystemID  int  
DECLARE @intDirectionFlag int  
  
SET @intClientID  = 99999  
SET @intJobID   = 3975  
SET @intSystemID  = 1  
SET @intDirectionFlag = 1  
  
EXEC sp_DataIO_Move_VolDM_to_Policy_GroupACC @intClientID,   
      @intJobID,   
      @intSystemID,   
      @intDirectionFlag  
  
***********************************************************************/    
    
DECLARE @intError   int  
DECLARE @intJobRunLogID  int  
DECLARE @varMessage   varchar(2000)  
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
DECLARE @varChangeCodes  varchar(255)  
DECLARE @varChangesOnly  varchar(255)  
DECLARE @varGrouping  varchar(255)  
DECLARE @vcRegValue   varchar(255)  
DECLARE @vcCustomProduct varchar(255)  
DECLARE @vcIncludeTerms  varchar(255)  
DECLARE @vcExtractDependentData  varchar(255)  
  
SET  @varSPName = 'sp_DataIO_Move_VolDM_to_Policy_GroupACC'    
  
BEGIN TRY  
/******************************************************************  
  Get Registry Key Values  
*******************************************************************/  
  
SET @varLogMsg = 'Get Registry Key Values'  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
  
SET @intJobRunLogID = @vcRegValue  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
  
  
         
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBChangeCodeNotIn',  
       @varChangeCodes OUTPUT  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBChangesOnly',  
       @varChangesOnly OUTPUT  
         
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBGrouping',  
       @varGrouping OUTPUT  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBCustomProductConversion',  
       @vcCustomProduct OUTPUT  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBIncludeTermsOnFullFileFromChangeView',  
       @vcIncludeTerms OUTPUT  
  
EXEC sp_mapGetDBRegValue @intClientID,   
    @intJobID,   
    'VBExtractDependentData',  
    @vcExtractDependentData OUTPUT  
  
SET  @intJobRunLogID = @vcRegValue  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
/******************************************************************    
   Custom Product Conversion  
*******************************************************************/    
IF(@vcCustomProduct = '1')  
BEGIN  
  
 SET @varLogMsg = 'Custom Product Conversion'  
  
 EXEC sp_Conversion @intClientID, @intJobID, 'voldmCaseCustomizationChange'  
   
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
   
END  
/******************************************************************    
   Move Data to DataIOCaseCustomizationChangeV2  
*******************************************************************/    
     
SET @varLogMsg = 'Move Data to DataIOCaseCustomizationChangeV2'  
  
INSERT INTO DataIOCaseCustomizationChangeV2 (   
  mapJobID  
 ,mapJobRunLogID  
 ,mapDirectionFlag  
 ,mapSystemID  
 ,mapClientID  
 ,mapRecordType  
 ,mapActionCode  
 ,mapErrorCode  
   
 ,SourcePolicyID  
 ,ChangeTypeCode  
 ,TaxPayerID  
 ,EmployerAssignedEmployeeID  
 ,OwnerName  
 ,InsuredName  
 ,BillPremiumAmount  
 ,MonthlyPremiumAmount  
 ,AnnualPremiumAmount  
 ,BillFrequencyCode  
 ,BusinessLineCode  
 ,SourceProductID  
 ,PolicyChangeCode  
 ,AssigningSourceSystemCode  
 ,PolicyStatusCode  
 ,OriginalPolicyIssueDate  
 ,OriginalPolicyEffectiveDate  
 ,SourceGroupID  
 ,SourceDivisionID  
 ,BillDivisionSectionCode  
 ,PolicyRelationshipCode  
 ,PolicyBenefitAmount  
 ,ChilderTermRiderIndicator  
 ,ChilderTermBenefitAmount  
 ,SpouseIndicator  
 ,SpouseBenefitAmount  
 ,OwnerFirstLineAddress  
 ,OwnerSecondLineAddress  
 ,OwnerThirdLineAddress  
 ,OwnerCityName  
 ,OwnerJurisdictionCode  
 ,OwnerPostalCode  
 ,PremiumCollectionCode  
 ,InsuredBirthDate  
 ,InsuredGenderCode  
 ,OriginalSourcePolicyID  
 ,OriginalAssigningSourceSystemCode  
 ,OriginalSourceGroupID  
 ,OriginalSourceDivisionID  
 ,ConversionIndicator  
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
 ,ChangeTypeCode   
 ,TaxPayerID   
 ,EmployerAssignedEmployeeID   
 ,OwnerName   
 ,
    /* TASK0230693 - InsuredName used in Consolidation Key*/
	Case 
	when SourceProductID in ('GACC','ACC') then OwnerName
	else InsuredName End   

 ,BillPremiumAmount   
 ,MonthlyPremiumAmount   
 ,AnnualPremiumAmount   
 ,BillFrequencyCode   
 ,BusinessLineCode   
 ,SourceProductID   
 ,PolicyChangeCode   
 ,AssigningSourceSystemCode   
 ,PolicyStatusCode   
 ,OriginalPolicyIssueDate   
 ,OriginalPolicyEffectiveDate   
 ,SourceGroupID   
 ,SourceDivisionID   
 ,BillDivisionSectionCode   
 ,PolicyRelationshipCode   
 ,PolicyBenefitAmount   
 ,ChilderTermRiderIndicator   
 ,ChilderTermBenefitAmount   
 ,SpouseIndicator   
 ,SpouseBenefitAmount   
 ,OwnerFirstLineAddress   
 ,OwnerSecondLineAddress   
 ,OwnerThirdLineAddress   
 ,OwnerCityName   
 ,OwnerJurisdictionCode   
 ,OwnerPostalCode   
 ,PremiumCollectionCode   
 ,
    /* TASK0230693 - InsuredBirthDate used in Consolidation Key*/
	Case 
	When SourceProductID in ('GACC','ACC') then ''
	else InsuredBirthDate End 
    
 ,InsuredGenderCode
 ,OriginalSourcePolicyID   
 ,OriginalAssigningSourceSystemCode   
 ,OriginalSourceGroupID   
 ,OriginalSourceDivisionID   
 ,ConversionIndicator   
FROM voldmCaseCustomizationChange V  
 INNER JOIN mapJobVBGroup G  
  ON V.mapJobID = G.mapJobID  
  AND V.SourceGroupID = G.GroupID  
 INNER JOIN mapJobVBProduct P  
  ON V.mapJobID = P.mapJobID  
  AND V.SourceProductID = P.ProductID  
WHERE V.mapJobID = @intJobID  
 AND G.Active = 1  
 AND P.Active = 1   
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
/******************************************************************    
   Map ProductID  
*******************************************************************/    
     
SET @varLogMsg = 'Map ProductID'   
  
UPDATE D  
SET ProductID_Derived = P.ConversionValue  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN mapJobVBProduct P  
  ON D.mapJobID = P.mapJobID  
  AND D.SourceProductID = P.ProductID  
WHERE D.mapJobID = @intJobID  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
   Break Up Names Into First, Middle, and Last  
*******************************************************************/    
     
SET @varLogMsg = 'Break Up Names Into First, Middle, and Last'   
  
UPDATE D  
SET OwnerFirstName_Derived =         
  RTRIM( CASE        
  WHEN CHARINDEX(' ', CASE        
    WHEN RTRIM(D.OwnerName) = '' THEN ''        
    ELSE LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))        
    END) > 0 THEN LEFT(LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName))), CHARINDEX(' ', LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))))        
  ELSE LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))          
  END)        
 ,OwnerMiddleName_Derived =         
  CASE        
  WHEN CHARINDEX(' ', CASE        
   WHEN RTRIM(D.OwnerName) = '' THEN ''        
   ELSE LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))        
   END) > 0 THEN RIGHT(LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName))), 
   LEN(LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))) - CHARINDEX(' ', LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',', D.OwnerName)))))        
  ELSE ''        
  END        
 ,OwnerLastName_Derived =         
  CASE        
  WHEN RTRIM(D.OwnerName) = '' THEN ''        
  ELSE RTRIM(REPLACE(D.OwnerName, RTRIM(', ' + LTRIM(RIGHT(D.OwnerName, LEN(D.OwnerName) - CHARINDEX(',',D.OwnerName)))), ''))        
  END        
 ,InsuredFirstName_Derived =         
  RTRIM( CASE        
  WHEN CHARINDEX(' ', CASE        
    WHEN RTRIM(D.InsuredName) = '' THEN ''        
    ELSE LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))        
    END) > 0 THEN LEFT(LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName))), CHARINDEX(' ', LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))))        
  ELSE LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))          
  END)        
 ,InsuredMiddleName_Derived =         
  CASE        
  WHEN CHARINDEX(' ', CASE        
   WHEN RTRIM(D.InsuredName) = '' THEN ''        
   ELSE LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))        
   END) > 0 THEN RIGHT(LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName))), 
   LEN(LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))) - CHARINDEX(' ', LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))))        
  ELSE ''        
  END        
 ,InsuredLastName_Derived =         
  CASE        
  WHEN RTRIM(D.InsuredName) = '' THEN ''        
  ELSE RTRIM(REPLACE(D.InsuredName, RTRIM(', ' + LTRIM(RIGHT(D.InsuredName, LEN(D.InsuredName) - CHARINDEX(',',D.InsuredName)))), ''))        
  END  
 ,InsuredBirthDate_Derived = InsuredBirthDate  
FROM DataIOCaseCustomizationChangeV2 D  
WHERE D.mapJobID = @intJobID  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
   Ensure Unique OwnerNames  
*******************************************************************/    
     
SET @varLogMsg = 'Ensure Unique OwnerNames'  
  
;WITH LatestOwnerNames as       
(      
 SELECT *, ROW_NUMBER() OVER(PARTITION BY TaxPayerID, OwnerName ORDER BY OriginalPolicyIssueDate DESC, OriginalPolicyEffectiveDate DESC) rn      
 FROM DataIOCaseCustomizationChangeV2    
 WHERE mapJobID = @intJobID  
)      
UPDATE D  
SET OwnerFirstName_Derived = LON.OwnerFirstName_Derived,  
 OwnerMiddleName_Derived = LON.OwnerMiddleName_Derived,  
 OwnerLastName_Derived = LON.OwnerLastName_Derived  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN LatestOwnerNames LON  
  ON D.mapJobID = LON.mapJobID  
  AND D.TaxPayerID = LON.TaxPayerID  
WHERE rn = 1  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
   Mark Change Codes to Exclude  
*******************************************************************/    
IF (@varChangeCodes IS NOT NULL)  
BEGIN  
 SET @varLogMsg = 'Mark Change Codes to Exclude'  
  
 UPDATE D  
 SET mapErrorCode = 99  
 FROM DataIOCaseCustomizationChangeV2 D  
  INNER JOIN (SELECT RTRIM(LTRIM(items)) as Codes   
     FROM split(@varChangeCodes,',')) C  
   ON D.PolicyChangeCode = C.Codes  
   AND D.mapJobID = @intJobID  
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
END  
  
IF (@varGrouping = 'SSNProductInsuredNameInsuredDOB')  
BEGIN  
 /******************************************************************    
    Ensure Unique InsuredNames for Spouses  
 *******************************************************************/    
     
 SET @varLogMsg = 'Ensure Unique InsuredNames for Spouses'  
  
 ;WITH LatestInsuredNames as       
 (      
  SELECT *, ROW_NUMBER() OVER(PARTITION BY TaxPayerID, ProductID_Derived, PolicyRelationshipCode ORDER BY OriginalPolicyIssueDate DESC, OriginalPolicyEffectiveDate DESC) rn      
  FROM DataIOCaseCustomizationChangeV2    
  WHERE mapJobID = @intJobID  
   AND PolicyRelationshipCode = 'S'   
   AND mapErrorCode IS NULL  
 )      
 UPDATE D  
 SET InsuredFirstName_Derived = LIN.InsuredFirstName_Derived,  
  InsuredMiddleName_Derived = LIN.InsuredMiddleName_Derived,  
  InsuredLastName_Derived = LIN.InsuredLastName_Derived    
 FROM DataIOCaseCustomizationChangeV2 D  
  INNER JOIN LatestInsuredNames LIN  
   ON D.mapJobID = LIN.mapJobID  
   AND D.TaxPayerID = LIN.TaxPayerID  
   AND D.ProductID_Derived = LIN.ProductID_Derived  
 WHERE D.PolicyRelationshipCode = 'S'  
  AND rn = 1  
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 /******************************************************************    
    Ensure Latest Insured DOB  
 *******************************************************************/    
 SET @varLogMsg = 'Ensure Latest Insured DOB'  
  
 ;WITH LatestInsuredDOB as       
 (      
  SELECT *, ROW_NUMBER() OVER(PARTITION BY TaxPayerID, ProductID_Derived, InsuredFirstName_Derived, InsuredLastName_Derived ORDER BY OriginalPolicyIssueDate DESC, OriginalPolicyEffectiveDate DESC) rn      
  FROM DataIOCaseCustomizationChangeV2    
  WHERE mapJobID = @intJobID   
   AND mapErrorCode IS NULL  
 )  
 UPDATE D  
 SET InsuredBirthDate_Derived = DOB.InsuredBirthDate   
 FROM DataIOCaseCustomizationChangeV2 D  
  INNER JOIN LatestInsuredDOB DOB  
   ON D.mapJobID = DOB.mapJobID  
   AND D.TaxPayerID = DOB.TaxPayerID  
   AND D.ProductID_Derived = DOB.ProductID_Derived  
   AND D.InsuredFirstName_Derived = DOB.InsuredFirstName_Derived  
   AND D.InsuredLastName_Derived = DOB.InsuredLastName_Derived  
 WHERE rn = 1  
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
 /******************************************************************    
    Create ConsolidationKey - SSNProductInsuredNameInsuredDOB  
 *******************************************************************/    
 SET @varLogMsg = 'Create ConsolidationKey - SSNProductInsuredNameInsuredDOB'  
  
 UPDATE DataIOCaseCustomizationChangeV2  
 SET ConsolidationKey = ISNULL(RTRIM(TaxPayerID),'') + ISNULL(RTRIM(ProductID_Derived), '') + ISNULL(RTRIM(InsuredFirstName_Derived), '') + ISNULL(RTRIM(InsuredLastName_Derived), '') + CONVERT(VARCHAR, InsuredBirthDate, 112)  
 WHERE mapJobID = @intJobID  
  
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
   
END  
ELSE  
BEGIN  
 SET @varMessage = @varSPName + ' :: ' + 'The VBGrouping ' + ISNULL(@varGrouping, 'NULL') + ' is not implemented!'  
 RAISERROR(@varMessage, 16, 1)  
END  
  
/******************************************************************    
 Consolidate ChangeCode  
*******************************************************************/    
     
SET @varLogMsg = 'Consolidate ChangeCode'  
  
SELECT DISTINCT ConsolidationKey, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCode  
FROM DataIOCaseCustomizationChangeV2  
WHERE mapJobID = @intJobID  
 AND mapErrorCode IS NULL  
  
CREATE NONCLUSTERED INDEX IDX_t ON #tmpCode (ConsolidationKey)  
  
UPDATE t  
SET Change = 1  
FROM #tmpCode t  
 INNER JOIN (SELECT DISTINCT ConsolidationKey  
    FROM DataIOCaseCustomizationChangeV2  
    WHERE mapJobID = @intJobID  
     AND mapErrorCode IS NULL  
     AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D  
  ON D.ConsolidationKey = t.ConsolidationKey  
  
UPDATE t  
SET [Add] = 1  
FROM #tmpCode t  
 INNER JOIN (SELECT DISTINCT ConsolidationKey  
    FROM DataIOCaseCustomizationChangeV2  
    WHERE mapJobID = @intJobID  
     AND mapErrorCode IS NULL  
     AND PolicyChangeCode IN ('A','A1','A2')) D  
  ON D.ConsolidationKey = t.ConsolidationKey  
  
UPDATE t  
SET Term = 1   
FROM #tmpCode t  
 INNER JOIN (SELECT DISTINCT ConsolidationKey  
    FROM DataIOCaseCustomizationChangeV2  
    WHERE mapJobID = @intJobID  
     AND mapErrorCode IS NULL  
     AND PolicyChangeCode IN ('T','D','W')) D  
  ON D.ConsolidationKey = t.ConsolidationKey  
  
UPDATE t  
SET NoChange = 1   
FROM #tmpCode t  
 INNER JOIN (SELECT DISTINCT ConsolidationKey  
    FROM DataIOCaseCustomizationChangeV2  
    WHERE mapJobID = @intJobID  
     AND mapErrorCode IS NULL  
     AND PolicyChangeCode IN ('0')) D  
  ON D.ConsolidationKey = t.ConsolidationKey  
  
UPDATE D  
SET ChangeCode_Consolidated = CASE   
  WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0'  
  WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A'  
  WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D'  
  ELSE 'C'  
 END  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN #tmpCode t  
  ON D.ConsolidationKey = t.ConsolidationKey  
WHERE D.mapJobID = @intJobID  
 AND mapErrorCode IS NULL  
  
DROP Table #tmpCode  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
 Consolidate OriginalPolicyEffectiveDate  
*******************************************************************/    
      
SET @varLogMsg = 'Consolidate OriginalPolicyEffectiveDate'  
  
UPDATE D  
SET OriginalPolicyEffectiveDate_Consolidated = mx.OriginalPolicyEffectiveDate_Consolidated  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN   
  ( SELECT   
    ConsolidationKey,  
    MAX(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate_Consolidated  
   FROM DataIOCaseCustomizationChangeV2 DW  
   WHERE mapJobID = @intJobID  
    AND mapErrorCode IS NULL  
   GROUP BY ConsolidationKey) mx    
  ON D.ConsolidationKey = mx.ConsolidationKey  
WHERE D.mapJobID = @intJobID  
 AND D.mapErrorCode IS NULL  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
 Consolidate CoverageTier  
*******************************************************************/    
      
SET @varLogMsg = 'Consolidate CoverageTier'  
  
UPDATE D  
SET CoverageTier_Consolidated =   
 CASE WHEN R2.RiderIndicator=1 THEN  
  CASE  
   WHEN R2.EmployeeRiderIndicator=1 AND R2.SpouseRiderIndicator=0 AND R2.ChildRiderIndicator=0 THEN 'EEO'   
   WHEN R2.EmployeeRiderIndicator=0 AND R2.SpouseRiderIndicator=1 AND R2.ChildRiderIndicator=0 THEN 'ESP'  
   WHEN R2.EmployeeRiderIndicator=0 AND R2.SpouseRiderIndicator=0 AND R2.ChildRiderIndicator=1 THEN 'ECH'  
   WHEN R2.EmployeeRiderIndicator=1 AND R2.SpouseRiderIndicator=1 AND R2.ChildRiderIndicator=0 THEN 'ESP'  
   WHEN R2.EmployeeRiderIndicator=1 AND R2.SpouseRiderIndicator=0 AND R2.ChildRiderIndicator=1 THEN 'ECH'  
   WHEN R2.EmployeeRiderIndicator=0 AND R2.SpouseRiderIndicator=1 AND R2.ChildRiderIndicator=1 THEN 'FAM'  
   WHEN R2.EmployeeRiderIndicator=1 AND R2.SpouseRiderIndicator=1 AND R2.ChildRiderIndicator=1 THEN 'FAM'  
  END  
  ELSE 'EEO'  
 END  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN   
  ( SELECT   
     ConsolidationKey  
    ,MAX(CASE WHEN R.EmployeeRiderIndicator = 'Y' THEN 1 ELSE 0 END) as EmployeeRiderIndicator  
    ,MAX(CASE WHEN R.SpouseRiderIndicator = 'Y' THEN 1 ELSE 0 END) as SpouseRiderIndicator  
    ,MAX(CASE WHEN R.ChildRiderIndicator = 'Y' THEN 1 ELSE 0 END) as ChildRiderIndicator  
    ,MAX(CASE WHEN R.RiderIndicator = 'Y' THEN 1 ELSE 0 END) as RiderIndicator  
   FROM DataIOCaseCustomizationChangeV2 D2  
   LEFT JOIN vw_vb_product_rider_current R  
    ON D2.mapJobId = R.mapJobID  
    AND D2.SourcePolicyID = R.SourcePolicyID  
   WHERE D2.mapJobID = @intJobID  
    AND D2.mapErrorCode IS NULL  
   GROUP BY ConsolidationKey) R2    
  ON D.ConsolidationKey = R2.ConsolidationKey  
WHERE D.mapJobID = @intJobID  
 AND D.mapErrorCode IS NULL  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
 Consolidate Premium and Benefit Amounts  
*******************************************************************/    
      
SET @varLogMsg = 'Consolidate Premium and Benefit Amounts'  
     
UPDATE D  
SET BillPremiumAmount_Consolidated = PREM.BillPremiumAmount,  
 MonthlyPremiumAmount_Consolidated = PREM.MonthlyPremiumAmount,  
 AnnualPremiumAmount_Consolidated = PREM.AnnualPremiumAmount,  
 PolicyBenefitAmount_Consolidated = PREM.PolicyBenefitAmount  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN   
  ( SELECT   
    ConsolidationKey,  
    ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,  
    ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,  
    ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,  
    ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount  
   FROM DataIOCaseCustomizationChangeV2 DW  
   WHERE mapJobID = @intJobID  
    AND mapErrorCode IS NULL  
    AND PolicyChangeCode NOT IN ('D','W','T')  
   GROUP BY ConsolidationKey) PREM    
  ON D.ConsolidationKey = PREM.ConsolidationKey  
WHERE D.mapJobID = @intJobID  
 AND D.mapErrorCode IS NULL  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
 Consolidate GroupIdentifier and DivisionSectionNumber  
*******************************************************************/    
      
SET @varLogMsg = 'Consolidate GroupIdentifier and DivisionSectionNumber'  
  
;WITH MapHelper as       
(      
 SELECT *, ROW_NUMBER() OVER(PARTITION BY ConsolidationKey   
        ORDER BY OriginalPolicyIssueDate DESC,   
           OriginalPolicyEffectiveDate DESC,   
           CASE  
           WHEN AssigningSourceSystemCode = 'CLONE' THEN 0   
           WHEN AssigningSourceSystemCode = 'LF70' THEN 1  
           WHEN AssigningSourceSystemCode = 'CIA' THEN 2   
           ELSE 1   
           END) rn      
 FROM DataIOCaseCustomizationChangeV2    
 WHERE mapJobID = @intJobID  
  AND mapErrorCode IS NULL  
)   
UPDATE D  
SET GroupIdentifier_Consolidated =  
 CASE  
  WHEN MapHelper.AssigningSourceSystemCode = 'CLONE' THEN MapHelper.SourceDivisionID  
  ELSE MapHelper.SourceGroupID    
 END,  
 DivisionSectionNumber_Consolidated =   
 CASE  
  WHEN MapHelper.AssigningSourceSystemCode = 'CLONE' THEN MapHelper.BillDivisionSectionCode  
  ELSE MapHelper.SourceDivisionID    
 END  
FROM DataIOCaseCustomizationChangeV2 D  
 INNER JOIN MapHelper     
  ON D.ConsolidationKey = MapHelper.ConsolidationKey  
  AND D.mapJobID = MapHelper.mapJobID  
WHERE D.mapJobID = @intJobID  
 AND D.mapErrorCode IS NULL  
 AND MapHelper.rn = 1  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/******************************************************************    
 Update Premium For Terms  
*******************************************************************/    
      
SET @varLogMsg = 'Update Premium For Terms'  
     
UPDATE D  
SET BillPremiumAmount_Consolidated = 0.00,  
 MonthlyPremiumAmount_Consolidated = 0.00,  
 AnnualPremiumAmount_Consolidated = 0.00  
FROM DataIOCaseCustomizationChangeV2 D  
WHERE mapJobID = @intJobID  
 AND mapErrorCode IS NULL  
 AND ChangeCode_Consolidated = 'D'  
   
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/******************************************************************    
   Mark Records to Exclude for Full or Change File  
     
   For full files, we exclude terms.  For change files, we exclude  
   records that have not changed.  
*******************************************************************/    
     
SET @varLogMsg = 'Mark Records to Exclude for Full or Change File'  
  
SET @vcIncludeTerms = ISNULL(@vcIncludeTerms, '0')  
  
IF (@varChangesOnly = '0')  
BEGIN  
 UPDATE D  
 SET mapErrorCode = 98  
 FROM DataIOCaseCustomizationChangeV2 D  
 WHERE D.mapJobID = @intJobID  
  AND D.mapErrorCode IS NULL  
  AND D.ChangeCode_Consolidated = 'D'  
  AND @vcIncludeTerms = '0'  
END  
IF (@varChangesOnly = '1')  
BEGIN  
 UPDATE D  
 SET mapErrorCode = 98  
 FROM DataIOCaseCustomizationChangeV2 D  
 WHERE D.mapJobID = @intJobID  
  AND D.mapErrorCode IS NULL  
  AND D.ChangeCode_Consolidated = '0'  
END  
  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/******************************************************************    
   Extract Dependent Data from VB Table and move to DataIOPolicyCurrentDependents  
*******************************************************************/    
  
IF(@vcExtractDependentData = 1)  
BEGIN  
  
  SET @varLogMsg = ' EXEC sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB'  
    
  EXEC sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB   
    @intClientID,    
    @intJobID,    
    @intSystemID,    
    @intDirectionFlag   
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
END  
  
  
  
END TRY        
BEGIN CATCH        
        
 --Get the SP Name        
 SELECT @varSPName = OBJECT_NAME(@@PROCID)        
         
 -- Store the Error Message in the var        
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)     
         
 --This will Raise the Error with the SP Name :: Error Message Set Above        
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')        
        
 RAISERROR(@varMessage, 16, 1)        
        
END CATCH; 

go
dba.stagetodbo
go
