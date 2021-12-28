CREATE PROCEDURE [stage].[sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax_V2]
(
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int
) 
AS
      
/*************************************************************************      
Purpose : Moves data from voldmxxxiMax tables to DataIOiMaxCustomVBViewV2 Table      
Inputs :       
Returns :       
Created : 1/27/2016      
History :       
      
 Richard W Collins  QC #20012
 - Rewritten to account for Life 70 and WL products from both CCP and L70
 
      
**************************************************************************      
DECLARE @intClientID  int = 30004      
DECLARE @intJobID   int = 4425   
DECLARE @intSystemID  int = 0      
DECLARE @intDirectionFlag int = 0      
      
EXEC sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax_V2       
 @intClientID, @intJobID, @intSystemID, @intDirectionFlag      
*************************************************************************/      
DECLARE @varMessage varchar(255)      
DECLARE @varLogMsg varchar(255)      
DECLARE @vcRegValue varchar(255)      
DECLARE @varSPName varchar(50) = 'sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax_V2'      
      
DECLARE @intJobRunLogID int      
      
BEGIN TRY      
      
/******************************************************************        
   Get JobRunLogID      
*******************************************************************/      
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,         
       'CurrentJobRunLogID',        
       @vcRegValue OUTPUT       
      
SET @intJobRunLogID = @vcRegValue      
    
/******************************************************************     
Filter duplicate records from edwCustomerPolicyiMax    
*******************************************************************/     
SET @varLogMsg = 'Filter duplicate records from edwCustomerPolicyiMax'      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
    
;WITH CustomerIDs as     
(    
       SELECT *, ROW_NUMBER() OVER(PARTITION BY SourcePolicyID, CustomerSourceSystemID ORDER BY RowBeginDate DESC) rn    
       FROM edwCustomerPolicyiMax    
       WHERE mapJobID = @intJobID    
)    
SELECT * Into #TempCustomerIDs FROM CustomerIDs WHERE rn = 1    


CREATE NONCLUSTERED INDEX [#TempCustomerIDs]
ON #TempCustomerIDs ([mapJobID],[SourcePolicyID],[AssigningSourceSystemCode])
INCLUDE ([mapClientID],[mapJobRunLogID],[SourceCustomerID],[CustomerSourceSystemID],[CustomerTypeCode],[CustomerRoleTypeCode],[RowBeginDate],[RowEndDate],[LastChangeTimestamp],[LastChangeUserID],[AuditID],[ETLSourceID],[rn])


SET @varLogMsg = 'Remove non-numeric characters in SourceCustomerID from #TempCustomerIDs'      

update d
set SourceCustomerID = dbo.fnRemoveNonNumericCharacters(SourceCustomerID)
from #TempCustomerIDs d

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   


  
/******************************************************************        
   Move Data From voldmxxxiMax to DataIOiMaxCustomVBViewV2     
*******************************************************************/        
SET @varLogMsg = 'Move Data From voldmCaseCustomizationChangeiMax to DataIOiMaxCustomVBViewV2'      
      
INSERT INTO DataIOiMaxCustomVBViewV2 (      
  mapJobID      
 ,mapJobRunLogID      
 ,mapDirectionFlag      
 ,mapSystemID      
 ,mapClientID      
 ,mapRecordType      
 ,mapActionCode      
 ,mapErrorCode      
 ,SourceGroupID      
 ,SourcePolicyID      
 ,PolicyRelationshipCode      
 ,ChangeTypeCode      
 ,TaxPayerID      
 ,SourceProductID      
 ,OwnerName      
 ,OwnerFirstLineAddress      
 ,OwnerSecondLineAddress      
 ,OwnerThirdLineAddress      
 ,OwnerCityName      
 ,OwnerJurisdictionCode      
 ,OwnerPostalCode      
 ,InsuredName      
 ,InsuredFirstLineAddress      
 ,InsuredSecondLineAddress      
 ,InsuredThirdLineAddress      
 ,InsuredCityName      
 ,InsuredJurisdictionCode      
 ,InsuredPostalCode      
 ,InsuredBirthDate      
 ,InsuredGenderCode      
 ,PremiumCollectionCode      
 ,BillPremiumAmount      
 ,MonthlyPremiumAmount      
 ,AnnualPremiumAmount      
 ,PolicyBenefitAmount      
 ,PolicyChangeCode      
 ,PolicyApplicationSignedDate      
 ,OriginalPolicyIssueDate      
 ,OriginalPolicyEffectiveDate      
 ,TerminationEffectiveDate      
 ,TerminationReasonCode      
 ,PolicyStatusEffectiveDate   
 ,PolicyStatusGroupingCode      
 ,PolicyStatusCode      
 ,EmployerPaidIndicator      
 ,OwnerFirstName      
 ,OwnerMiddleName      
 ,OwnerLastName      
 ,InsuredFirstName      
 ,InsuredMiddleName      
 ,InsuredLastName      
 ,ProductID      
 ,MemberID
 ,SourceSystemID
 ,ProductConversionValue
 ,GroupConversionValue
 ,MemberSortOrder
)      
SELECT  DISTINCT    
  @intJobID      -- mapJobID      
 ,@intJobRunLogID    -- mapJobRunLogID      
 ,@intDirectionFlag    -- mapDirectionFlag      
 ,@intSystemID     -- mapSystemID      
 ,@intClientID     -- mapClientID      
 ,'D'       -- mapRecordType      
 ,NULL       -- mapActionCode      
 ,NULL       -- mapErrorCode      
 ,c.SourceGroupID      
 ,c.SourcePolicyID      
 ,c.PolicyRelationshipCode      
 ,c.ChangeTypeCode      
 ,c.TaxPayerID      
 ,LTRIM(RTRIM(c.SourceProductID))      
 ,c.OwnerName      
 ,c.OwnerFirstLineAddress      
 ,c.OwnerSecondLineAddress      
 ,c.OwnerThirdLineAddress      
 ,c.OwnerCityName      
 ,c.OwnerJurisdictionCode      
 ,c.OwnerPostalCode      
 ,c.InsuredName      
 ,pc.InsuredFirstLineAddress      
 ,pc.InsuredSecondLineAddress      
 ,pc.InsuredThirdLineAddress      
 ,pc.InsuredCityName      
 ,pc.InsuredJurisdictionCode      
 ,pc.InsuredPostalCode      
 ,c.InsuredBirthDate      
 ,c.InsuredGenderCode      
 ,pc.PremiumCollectionCode      
 ,c.BillPremiumAmount      
 ,c.MonthlyPremiumAmount      
 ,c.AnnualPremiumAmount      
 ,c.PolicyBenefitAmount      
 ,PolicyChangeCode      
 ,pc.PolicyApplicationSignedDate      
 ,pc.OriginalPolicyIssueDate      
 ,c.OriginalPolicyEffectiveDate      
 ,pc.TerminationEffectiveDate      
 ,pc.TerminationReasonCode      
 ,pc.PolicyStatusEffectiveDate      
 ,pc.PolicyStatusGroupingCode      
 ,pc.PolicyStatusCode      
 ,pc.EmployerPaidIndicator      
 ,OwnerFirstName =       
  RTRIM( CASE      
    WHEN CHARINDEX(' ', CASE      
          WHEN RTRIM(c.OwnerName) = '' THEN ''      
          ELSE LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))      
          END) > 0 THEN LEFT(LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName))), CHARINDEX(' ', LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))))      
    ELSE LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))        
   END)      
 ,OwnerMiddleName =       
  CASE      
  WHEN CHARINDEX(' ', CASE      
        WHEN RTRIM(c.OwnerName) = '' THEN ''      
        ELSE LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))      
       END) > 0 THEN RIGHT(LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName))), LEN(LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))) - CHARINDEX(' ', LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',', c.OwnerName)))))      
  ELSE ''      
  END      
 ,OwnerLastName =       
  CASE      
  WHEN RTRIM(c.OwnerName) = '' THEN ''      
  ELSE RTRIM(REPLACE(c.OwnerName, RTRIM(', ' + LTRIM(RIGHT(c.OwnerName, LEN(c.OwnerName) - CHARINDEX(',',c.OwnerName)))), ''))      
  END      
 ,InsuredFirstName =       
  RTRIM( CASE      
    WHEN CHARINDEX(' ', CASE      
          WHEN RTRIM(c.InsuredName) = '' THEN ''      
          ELSE LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))      
          END) > 0 THEN LEFT(LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName))), CHARINDEX(' ', LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))))      
    ELSE LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))        
   END)      
 ,InsuredMiddleName =       
  CASE      
  WHEN CHARINDEX(' ', CASE      
        WHEN RTRIM(c.InsuredName) = '' THEN ''      
        ELSE LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))      
       END) > 0 THEN RIGHT(LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName))), LEN(LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))) - CHARINDEX(' ', LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) -
  
    
 CHARINDEX(',',c.InsuredName)))))      
  ELSE ''      
  END      
 ,InsuredLastName =       
  CASE      
  WHEN RTRIM(c.InsuredName) = '' THEN ''      
  ELSE RTRIM(REPLACE(c.InsuredName, RTRIM(', ' + LTRIM(RIGHT(c.InsuredName, LEN(c.InsuredName) - CHARINDEX(',',c.InsuredName)))), ''))      
  END      
 ,oc.ProductConversionValue      
 ,CASE      
  WHEN c.PolicyRelationshipCode = 'E' THEN RTRIM(c.TaxPayerID)      
  ELSE 
    CASE 
    WHEN c.AssigningSourceSystemCode = 'L70' THEN '70' + cast(CAST (cp.SourceCustomerID as bigint) as varchar)
      ELSE 
        CAST (cp.SourceCustomerID as bigint) + 999999999
      END
  END
 ,c.AssigningSourceSystemCode 
 ,oc.ProductConversionValue
 ,oc.GroupConversionValue
 ,CASE c.PolicyRelationshipCode
   WHEN 'E' THEN -3
   WHEN 'C' THEN -1
   WHEN 'S' THEN -2
  END
FROM voldmCaseCustomizationChangeiMax c      
 INNER JOIN voldmPolicyCurrentiMax pc      
  ON c.mapJobID = pc.mapJobID      
  AND c.SourceGroupID = pc.SourceGroupID      
  AND c.SourcePolicyID = pc.SourcePolicyID      
 INNER JOIN mapiMaxOutboundConfig oc      
  ON c.mapJobID = oc.mapJobID      
  AND c.SourceGroupID = oc.GroupID      
  AND c.SourceProductID = oc.ProductID      
 LEFT JOIN #TempCustomerIDs cp      
  ON cp.mapJobID = pc.mapJobID      
  AND cp.SourcePolicyID = pc.SourcePolicyID      
  AND cp.AssigningSourceSystemCode = pc.AssigningSourceSystemCode      
WHERE c.mapJobID = @intJobID      
 AND oc.Active = 1      
   
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
SET @varLogMsg = 'Move NOTAKs From voldmPolicyCurrentiMax to DataIOiMaxCustomVBView'      
      
INSERT INTO DataIOiMaxCustomVBViewV2 (      
  mapJobID      
 ,mapJobRunLogID      
 ,mapDirectionFlag      
 ,mapSystemID      
 ,mapClientID      
 ,mapRecordType      
 ,mapActionCode      
 ,mapErrorCode      
 ,SourceGroupID      
 ,SourcePolicyID      
 ,PolicyRelationshipCode      
 ,ChangeTypeCode      
 ,TaxPayerID      
 ,SourceProductID      
 ,OwnerName      
 ,OwnerFirstLineAddress      
 ,OwnerSecondLineAddress      
 ,OwnerThirdLineAddress      
 ,OwnerCityName      
 ,OwnerJurisdictionCode      
 ,OwnerPostalCode      
 ,InsuredName      
 ,InsuredFirstLineAddress      
 ,InsuredSecondLineAddress      
 ,InsuredThirdLineAddress      
 ,InsuredCityName      
 ,InsuredJurisdictionCode      
 ,InsuredPostalCode      
 ,InsuredBirthDate      
 ,InsuredGenderCode      
 ,PremiumCollectionCode      
 ,BillPremiumAmount      
 ,MonthlyPremiumAmount      
 ,AnnualPremiumAmount      
 ,PolicyBenefitAmount      
 ,PolicyChangeCode      
 ,PolicyApplicationSignedDate      
 ,OriginalPolicyIssueDate      
 ,OriginalPolicyEffectiveDate      
 ,TerminationEffectiveDate      
 ,TerminationReasonCode      
 ,PolicyStatusEffectiveDate      
 ,PolicyStatusGroupingCode      
 ,PolicyStatusCode      
 ,EmployerPaidIndicator      
 ,OwnerFirstName      
 ,OwnerMiddleName      
 ,OwnerLastName      
 ,InsuredFirstName      
 ,InsuredMiddleName      
 ,InsuredLastName      
 ,ProductID      
 ,MemberID
 ,SourceSystemID
 ,ProductConversionValue
 ,GroupConversionValue 
 ,MemberSortOrder
)      
SELECT  DISTINCT    
  @intJobID      -- mapJobID      
 ,@intJobRunLogID    -- mapJobRunLogID      
 ,@intDirectionFlag    -- mapDirectionFlag      
 ,@intSystemID     -- mapSystemID      
 ,@intClientID     -- mapClientID      
 ,'D'       -- mapRecordType      
 ,NULL       -- mapActionCode      
 ,NULL       -- mapErrorCode      
       
 ,pc.SourceGroupID      
 ,pc.SourcePolicyID      
 ,pc.PolicyRelationshipCode      
 ,NULL      
 ,pc.TaxPayerID      
 ,LTRIM(RTRIM(COALESCE(CASE      
     WHEN pc.PolicyTypeCode = 'L' AND pc.AlternameSubProductCode LIKE '%WL%' THEN 'WL'      
     WHEN pc.PolicyTypeCode = 'L' THEN pc.AlternameSubProductCode      
  ELSE pc.SubProductCode END, ' ')))      
 ,pc.OwnerName      
 ,pc.OwnerFirstLineAddress      
 ,pc.OwnerSecondLineAddress      
 ,pc.OwnerThirdLineAddress      
 ,pc.OwnerCityName      
 ,pc.OwnerJurisdictionCode      
 ,pc.OwnerPostalCode      
 ,pc.InsuredName      
 ,pc.InsuredFirstLineAddress      
 ,pc.InsuredSecondLineAddress      
 ,pc.InsuredThirdLineAddress      
 ,pc.InsuredCityName      
 ,pc.InsuredJurisdictionCode      
 ,pc.InsuredPostalCode      
 ,pc.InsuredBirthDate      
 ,pc.InsuredGenderCode      
 ,pc.PremiumCollectionCode      
 ,pc.BillPremiumAmount      
 ,NULL      
 ,pc.AnnualPremiumAmount      
 ,pc.PolicyBenefitAmount      
 ,'NT'      
 ,pc.PolicyApplicationSignedDate      
 ,pc.OriginalPolicyIssueDate      
 ,pc.OriginalPolicyEffectiveDate      
 ,pc.TerminationEffectiveDate      
 ,pc.TerminationReasonCode      
 ,pc.PolicyStatusEffectiveDate      
 ,pc.PolicyStatusGroupingCode      
 ,pc.PolicyStatusCode      
 ,pc.EmployerPaidIndicator      
 ,OwnerFirstName =       
  RTRIM( CASE      
    WHEN CHARINDEX(' ', CASE      
          WHEN RTRIM(pc.OwnerName) = '' THEN ''      
          ELSE LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))      
          END) > 0 THEN LEFT(LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName))), CHARINDEX(' ', LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))))      
    ELSE LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))        
   END)      
 ,OwnerMiddleName =       
  CASE      
  WHEN CHARINDEX(' ', CASE      
        WHEN RTRIM(pc.OwnerName) = '' THEN ''      
        ELSE LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))      
       END) > 0 THEN RIGHT(LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName))), LEN(LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))) - CHARINDEX(' ', LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))))      
  ELSE ''      
  END      
 ,OwnerLastName =       
  CASE      
  WHEN RTRIM(pc.OwnerName) = '' THEN ''      
  ELSE RTRIM(REPLACE(pc.OwnerName, RTRIM(', ' + LTRIM(RIGHT(pc.OwnerName, LEN(pc.OwnerName) - CHARINDEX(',',pc.OwnerName)))), ''))      
  END      
 ,InsuredFirstName =       
  RTRIM( CASE      
    WHEN CHARINDEX(' ', CASE      
          WHEN RTRIM(pc.InsuredName) = '' THEN ''      
          ELSE LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))      
          END) > 0 THEN LEFT(LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName))), CHARINDEX(' ', LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))))      
    ELSE LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))        
   END)      
 ,InsuredMiddleName =       
  CASE      
  WHEN CHARINDEX(' ', CASE      
        WHEN RTRIM(pc.InsuredName) = '' THEN ''      
        ELSE LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))      
       END) > 0 THEN RIGHT(LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName))), LEN(LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))) - CHARINDEX(' ', LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))))      
  ELSE ''      
  END      
 ,InsuredLastName =       
  CASE      
  WHEN RTRIM(pc.InsuredName) = '' THEN ''      
  ELSE RTRIM(REPLACE(pc.InsuredName, RTRIM(', ' + LTRIM(RIGHT(pc.InsuredName, LEN(pc.InsuredName) - CHARINDEX(',',pc.InsuredName)))), ''))      
  END      
 ,oc.ProductConversionValue      
 ,CASE      
  WHEN pc.PolicyRelationshipCode = 'E' THEN RTRIM(pc.TaxPayerID)          
  ELSE 
    CASE 
    WHEN pc.AssigningSourceSystemCode = 'L70' THEN '70' + cast(CAST (cp.SourceCustomerID as bigint) as varchar)
      ELSE 
        CAST (cp.SourceCustomerID as bigint) + 999999999
      END
  END   
 ,pc.AssigningSourceSystemCode 
 ,oc.ProductConversionValue
 ,oc.GroupConversionValue
 ,CASE pc.PolicyRelationshipCode
   WHEN 'E' THEN -3
   WHEN 'C' THEN -1
   WHEN 'S' THEN -2
  END
FROM voldmPolicyCurrentiMax pc      
 INNER JOIN mapiMaxOutboundConfig oc      
  ON pc.mapJobID = oc.mapJobID      
  AND pc.SourceGroupID = oc.GroupID      
  AND COALESCE(CASE      
     WHEN pc.PolicyTypeCode = 'L' AND pc.AlternameSubProductCode LIKE '%WL%' THEN 'WL'      
     WHEN pc.PolicyTypeCode = 'L' THEN pc.AlternameSubProductCode      
     ELSE pc.SubProductCode END, ' ') = oc.ProductID      
 LEFT JOIN DataIOiMaxCustomVBViewV2 v      
  ON pc.mapJobID = v.mapJobID      
  AND pc.SourceGroupID = v.SourceGroupID      
  AND pc.SourcePolicyID = v.SourcePolicyID      
 LEFT JOIN #TempCustomerIDs cp      
  ON cp.mapJobID = pc.mapJobID      
  AND cp.SourcePolicyID = pc.SourcePolicyID      
  AND cp.AssigningSourceSystemCode = pc.AssigningSourceSystemCode      
WHERE pc.mapJobID = @intJobID      
 AND pc.PolicyStatusCode = 'NOTAK'      
 AND ISNULL(PC.TaxPayerID, 'n') NOT IN (' ','000000000','999999999')      
 AND oc.Active = 1      
 AND v.SourcePolicyID IS NULL 
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
Drop Table #TempCustomerIDs    
      
END TRY      
BEGIN CATCH      
      
 --Get the SP Name from the SysObjects Table      
 SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID      
       
 -- Store the Error Message in the var      
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
       
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 RAISERROR(@varMessage, 16, 1)      
      
END CATCH; 

go
dba.stagetodbo
go
