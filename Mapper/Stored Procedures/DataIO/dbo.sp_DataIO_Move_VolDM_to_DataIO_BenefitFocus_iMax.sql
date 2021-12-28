CREATE PROCEDURE stage.sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax
(
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int
) 
AS
      
/*************************************************************************      
Purpose : Moves data from voldmxxxiMax tables to DataIOiMaxCustomVBView      
Inputs :       
Returns :       
Created : 10/06/2013      
History :       
      
 Jeremy Gannaway   QC# 191351   05/20/2014      
 -Added code to trim product id columns      
       
 Jeremy Gannaway   QC# 191351   06/12/2014      
 -Replaced hard-coded jobid with @intJobID      
 -Filtered out ISWL products      
 -Adding mapping for MemberID      
      
  Seamus Cunningham: QC# 199771 08/Jan/2015    
  - Filter duplicate records from edwCustomerPolicyiMax    
  
  Richard W Collins: QC# 201534  10/Apr/2015
  -Removed Filter on Filtered out ISWL products 

  Larry Huse QC #204080 - 8/20/15
  Added distinct statements to both select statements to guarantee unique results.
  
  Richard W Collins QC #205012
  Fix for Life70 spouse records from MemberID switched to varchar(200) from numeric (20,0)
  
  -- Fix Location #1
  -- Added index for performance improvement
  
  -- Fix Location #2 and #3 added (standard and NOTAK mapping)
  -- replaced implicit cast from 99999999 added to SourceCustomerID from EDW on WL policies from L70
  

      
**************************************************************************      
DECLARE @intClientID  int = 30000      
DECLARE @intJobID   int = 3128      
DECLARE @intSystemID  int = 0      
DECLARE @intDirectionFlag int = 0      
      
EXEC sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax       
 @intClientID, @intJobID, @intSystemID, @intDirectionFlag      
*************************************************************************/      
DECLARE @varMessage varchar(255)      
DECLARE @varLogMsg varchar(255)      
DECLARE @vcRegValue varchar(255)      
DECLARE @varSPName varchar(50) = 'sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax'      
      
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



-- QC #205012 - Added function mapRemoveNonNumericChars to remove non-numeric values from SourceCustomerID
-- Fix location #1

CREATE NONCLUSTERED INDEX [#TempCustomerIDs]
ON #TempCustomerIDs ([mapJobID],[SourcePolicyID],[AssigningSourceSystemCode])
INCLUDE ([mapClientID],[mapJobRunLogID],[SourceCustomerID],[CustomerSourceSystemID],[CustomerTypeCode],[CustomerRoleTypeCode],[RowBeginDate],[RowEndDate],[LastChangeTimestamp],[LastChangeUserID],[AuditID],[ETLSourceID],[rn])


SET @varLogMsg = 'Remove non-numeric characters in SourceCustomerID from #TempCustomerIDs where SourceCustomerID from L70 - QC 205012'      

update d
set SourceCustomerID = dbo.mapRemoveNonNumericChars(SourceCustomerID)
from #TempCustomerIDs d

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   


-- END QC #205012 
-- Fix location #1




  
  
/******************************************************************        
   Move Data From voldmxxxiMax to DataIOiMaxCustomVBView      
*******************************************************************/        
SET @varLogMsg = 'Move Data From voldmCaseCustomizationChangeiMax to DataIOiMaxCustomVBView'      
      
INSERT INTO DataIOiMaxCustomVBView (      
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
-- ,LTRIM(RTRIM(c.SourceProductID))      
,LTRIM(RTRIM(IsNull (oc.ProductGroup,c.SourceProductID)))      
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
 ,c.PolicyBenefitAmount + C.SpouseBenefitAmount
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
  -- 
  -- QC #205012 - replaced numeric with string 999999999
  -- Fix location #2
  --
  --ELSE cp.SourceCustomerID + 999999999
  ELSE cast(cast(CAST (cp.SourceCustomerID as bigint) + cast(999999999 as bigint) as bigint) as varchar)
  -- END QC #205012 
  -- Fix location #2 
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
 --QC# 201534
 --AND pc.AlternameSubProductCode <> 'EIWL' --exclude ISWL      
      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
SET @varLogMsg = 'Move NOTAKs From voldmPolicyCurrentiMax to DataIOiMaxCustomVBView'      
      
INSERT INTO DataIOiMaxCustomVBView (      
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
  ELSE LTRIM(RTRIM(IsNull (oc.ProductGroup,pc.SubProductCode))) END, ' ')))      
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
    -- 
  -- QC #205012 - replaced numeric with string 999999999
  -- Fix location #3
  --
  --ELSE cp.SourceCustomerID + 999999999
  ELSE cast(cast(CAST (cp.SourceCustomerID as bigint) + cast(999999999 as bigint) as bigint) as varchar)
  -- END QC #205012 
  -- Fix location #3
  END      
FROM voldmPolicyCurrentiMax pc      
 INNER JOIN mapiMaxOutboundConfig oc      
  ON pc.mapJobID = oc.mapJobID      
  AND pc.SourceGroupID = oc.GroupID      
  AND COALESCE(CASE      
     WHEN pc.PolicyTypeCode = 'L' AND pc.AlternameSubProductCode LIKE '%WL%' THEN 'WL'      
     WHEN pc.PolicyTypeCode = 'L' THEN pc.AlternameSubProductCode      
     ELSE pc.SubProductCode END, ' ') = oc.ProductID      
 LEFT JOIN DataIOiMaxCustomVBView v      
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
 --QC# 201534
 --AND pc.AlternameSubProductCode <> 'EIWL' --exclude ISWL      
      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
/******************************************************************        
   Remove Duplicate TaxpayerIDs
*******************************************************************/      
SET @varLogMsg = 'Remove Duplicate TaxpayerIDs'      

Select
	MemberID,
	Max (Taxpayerid) As TaxpayerId
Into #TmpTP
FROM DataIOiMaxCustomVBView pc        
WHERE pc.mapJobID = @intJobID
And PolicyRelationshipCode <> 'E'
Group By 	MemberID
Having
	Count (Distinct TaxPayerID) <> 1
Order By 	Count (Distinct MemberID) Desc

Update pc
	Set TaxPayerID = t.TaxpayerId
FROM DataIOiMaxCustomVBView pc        
Inner Join #TmpTP T
	On T.MemberID = pc.MemberID
Where pc.mapJobId = @intJobID    

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
Drop Table #TempCustomerIDs    
Drop Table #TmpTP 

/******************************************************************        
   Consolidate Taxpayer Details at Taxpayer Level
*******************************************************************/      
SET @varLogMsg = 'Consolidate Taxpayer Details at Taxpayer Level'      

Select
	TaxpayerId,
	Max (mapRecordId) As mapRecordId
Into #TmpTaxpayer
From DataIOiMaxCustomVBView
Where mapjobid = @intJobID
Group By 	TaxpayerId
Having count(*) > 1


Update D
	Set D.OwnerName = D2.OwnerName,
		D.OwnerFirstLineAddress = D2.OwnerFirstLineAddress,
		D.OwnerSecondLineAddress = D2.OwnerSecondLineAddress,
		D.OwnerThirdLineAddress = D2.OwnerThirdLineAddress,
		D.OwnerCityName = D2.OwnerCityName,
		D.OwnerJurisdictionCode = D2.OwnerJurisdictionCode,
		D.OwnerPostalCode = D2.OwnerPostalCode,
		D.OwnerFirstName = D2.OwnerFirstName,
		D.OwnerMiddleName = D2.OwnerMiddleName,
		D.OwnerLastName	 = D2.OwnerLastName	
From DataIOiMaxCustomVBView D
Inner Join #TmpTaxpayer T
	On T.TaxPayerID = D.TaxPayerID
Inner Join DataIOiMaxCustomVBView D2
	On D2.mapRecordID = T.mapRecordId
Where D.mapjobid = @intJobID

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      

/******************************************************************        
   Consolidate Insured Details at Insured Level
*******************************************************************/      
SET @varLogMsg = 'Consolidate Insured Details at Insured Level'      

Select
	TaxPayerID,
	InsuredFirstName,
	InsuredBirthDate,
	Max (mapRecordId) As mapRecordId
Into #TmpMemberID
From DataIOiMaxCustomVBView
Where mapjobid = @intJobID
Group By
	TaxPayerID,
	InsuredFirstName,
	InsuredBirthDate
Having count(*) > 1

Update D	
	Set D.InsuredName = D2.InsuredName,
		D.MemberId = D2.MemberId,
		D.InsuredFirstLineAddress = D2.InsuredFirstLineAddress,
		D.InsuredSecondLineAddress = D2.InsuredSecondLineAddress,
		D.InsuredThirdLineAddress = D2.InsuredThirdLineAddress,
		D.InsuredCityName = D2.InsuredCityName,
		D.InsuredJurisdictionCode = D2.InsuredJurisdictionCode,
		D.InsuredPostalCode = D2.InsuredPostalCode,
		D.InsuredGenderCode = D2.InsuredGenderCode,
		D.InsuredFirstName = D2.InsuredFirstName,
		D.InsuredMiddleName = D2.InsuredMiddleName,
		D.InsuredLastName = D2.InsuredLastName
From DataIOiMaxCustomVBView D
Inner Join #TmpMemberId T
	On T.TaxPayerID= D.TaxPayerID
	And T.InsuredFirstName = D.InsuredFirstName
	And T.InsuredBirthDate = D.InsuredBirthDate
Inner Join DataIOiMaxCustomVBView D2
	On D2.mapRecordID = T.mapRecordId
Where D.mapjobid = @intJobID

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      

		/******************************************************************
		Move Data to DataIOPolicyCurrentDependents
		*******************************************************************/
		Set @varLogMsg = 'Move Data to DataIOPolicyCurrentDependents'

		Insert Into DataIOPolicyCurrentDependents (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			SourcePolicyID,
			SourceGroupID,
			TaxPayerID,
			SourceProductID,
			SourceDivisionID,
			DependentPolicyID,
			DependentTypeCode,
			DependentFullName,
			DependentFirstName,
			DependentLastName,
			DependentMiddleName,
			DependentGenderCode,
			DependentBirthDate,
			DependentFirstLineAddress,
			DependentSecondLineAddress,
			DependentThirdLineAddress,
			DependentCityName,
			DependentJurisdictionCode,
			DependentPostalCode,
			OriginalPolicyIssueDate,
			OriginalPolicyEffectiveDate,
			PolicyStatusEffectiveDate,
			DependentBillPremiumAmountPolicy,
			BillPremiumAmount,
			BillFrequencyCode,
			CoverageAmount,
			PremiumModeCode,
			RiderIndicator,
			ReinsuranceIndicator,
			ReplacementPolicyIndicator,
			PolicyTypeCode,
			PortabilityIndicator,
			EmployerPaidIndicator,
			CoverageTerminationDate,
			MonthlyPremiumAmount)
		Select Distinct
			@intJobID,					-- [mapJobID]
			@intJobRunLogID,			-- [mapJobRunLogID]
			@intDirectionFlag,			-- [mapDirectionFlag]
			@intSystemID,				-- [mapSystemID]
			@intClientID,				-- [mapClientID]
			NULL,						-- [mapRecordType]
			NULL,						-- [mapActionCode]
			NULL,						-- [mapErrorCode]
			PCD.SourcePolicyID,
			PCD.SourceGroupID,
			PCD.TaxPayerID,
			PCD.SourceProductID,
			PCD.SourceDivisionID,
			PCD.DependentPolicyID,
			Case PCD.DependentTypeCode When 'D' Then 'C' Else PCD.DependentTypeCode End,
			PCD.DependentFullName,
			PCD.DependentFirstName,
			PCD.DependentLastName,
			PCD.DependentMiddleName,
			PCD.DependentGenderCode,
			PCD.DependentBirthDate,
			PCD.DependentFirstLineAddress,
			PCD.DependentSecondLineAddress,
			PCD.DependentThirdLineAddress,
			PCD.DependentCityName,
			PCD.DependentJurisdictionCode,
			PCD.DependentPostalCode,
			PCD.OriginalPolicyIssueDate,
			PCD.OriginalPolicyEffectiveDate,
			PCD.PolicyStatusEffectiveDate,
			PCD.DependentBillPremiumAmountPolicy,
			Cast (Round (Case PCD.BillFrequencyCode 
							When 1 Then Case IsNull (PC.BillFrequencyCode,PCC.BillFrequencyCode)
											When 'WEEK' Then PCD.BillPremiumAmount * 12 / 52
											When 'BIWKY' Then PCD.BillPremiumAmount * 12 / 26
											When 'SEMIMONTH' Then PCD.BillPremiumAmount * 12 / 24
											When 'MONTH' Then PCD.BillPremiumAmount * 12 / 12
											When 'QTR' Then PCD.BillPremiumAmount * 12 / 4
											When 'ANUAL' Then PCD.BillPremiumAmount * 12 
										End
							Else PCD.BillPremiumAmount
						End,2) As Money),
			PCD.BillFrequencyCode,
			CoverageAmount,
			PCD.PremiumModeCode,
			PCD.RiderIndicator,
			PCD.ReinsuranceIndicator,
			PCD.ReplacementPolicyIndicator,
			PCD.PolicyTypeCode,
			PCD.PortabilityIndicator,
			PCD.EmployerPaidIndicator,
			CoverageTerminationDate,
			PCD.BillPremiumAmount
		From voldmPolicyCurrentDependents PCD
		Left Join voldmPolicyCurrent PC
			On PC.mapJobID = PCD.mapJobID
			And PC.SourcePolicyID = PCD.SourcePolicyID
		Left Join voldmCaseCustomizationChangeiMax PCC
			On PCC.mapJobID = PCD.mapJobID
			And PCC.SourcePolicyID = PCD.SourcePolicyID
		Left Join mapJobVBGroup G
			On	PCD.mapJobID = G.mapJobID
			And	PCD.SourceGroupID = G.GroupID
		Left Join mapiMaxOutboundConfig GP
			On	PCD.mapJobID = GP.mapJobID
			And	PCD.SourceGroupID = GP.GroupID
		Where	PCD.mapJobID = @intJobID
			And	(G.Active = 1 or GP.Active = 1)
			And (   PCD.CoverageTerminationDate Is Null
				 or (    PCD.CoverageTerminationDate = (Select Max (PCD2.CoverageTerminationDate) From voldmPolicyCurrentDependents PCD2
												   Where	PCD2.mapJobId = PCD.mapJobId
														And	PCD2.SourcePolicyID = PCD.SourcePolicyID
														And	PCD2.SourceProductID = PCD.SourceProductID
														And	PCD2.DependentFullName = PCD.DependentFullName)
					 and Not Exists (Select *
									From voldmPolicyCurrentDependents PCD2
									Where	PCD2.mapJobId = PCD.mapJobId
										And	PCD2.SourcePolicyID = PCD.SourcePolicyID
										And	PCD2.SourceProductID = PCD.SourceProductID
										And	PCD2.DependentFullName = PCD.DependentFullName
										And PCD2.CoverageTerminationDate Is Null)))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map ProductID - Product Group
		*******************************************************************/
		Set @varLogMsg = 'Map ProductID - Product Group'

		Update D
			Set D.ProductId = IsNull (oc.ProductGroup,oc.ProductConversionValue)
		From DataIOPolicyCurrentDependents D    
		INNER JOIN mapiMaxOutboundConfig oc      
			ON D.mapJobID = oc.mapJobID      
			AND D.SourceGroupID = oc.GroupID      
			And	Case When D.SourceProductID In ('CHLDLF','ADLTLF') Then 'WL' Else D.SourceProductID End = oc.ProductID      
		Where D.mapJobID = @intJobID   

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mark Blank SSNs
		*******************************************************************/
		Set @varLogMsg = 'Mark Blank SSNs'

		Update PC
			Set mapErrorCode = 97
		From DataIOPolicyCurrentDependents PC
		Where	PC.mapJobID = @intJobID
			And mapErrorCode Is Null
			And (IsNull (PC.TaxPayerID,'000000000') = '000000000' or IsNull (PC.TaxPayerID,'') = '')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Break Up Dependent Names Into First and Last
		*******************************************************************/
		Set @varLogMsg = 'Break Up Names Into First and Last'

		Update PCD
			Set	DependentFirstName = RTrim (Case
											When CharIndex (' ', Case
																	When RTrim (PCD.DependentFullName) = '' Then ''
																	Else LTrim (Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex (',',PCD.DependentFullName)))
																 End) > 0 
																 Then Left(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName))), CharIndex(' ', LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))))
																Else LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))
										End),
				PCD.DependentMiddLename =	Case
												When CharIndex(' ', Case
																		When RTrim(PCD.DependentFullName) = '' Then ''
																		Else LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))
																	End) > 0
																	Then Right(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName))), Len(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))) - CharIndex(' ', LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',', PCD.DependentFullName)))))
																	Else ''
											End,
				DependentLastName =	Case
										When RTrim(PCD.DependentFullName) = '' Then ''
										Else RTrim(REPLACE(PCD.DependentFullName, RTrim(', ' + LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))), ''))
									End
		From DataIOPolicyCurrentDependents PCD
		Where	PCD.mapJobID = @intJobID
			And PCD.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY      
BEGIN CATCH      
      
 --Get the SP name      
 SELECT @varSPName = object_name(@@procid)      
       
 -- Store the Error Message in the var      
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
       
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 RAISERROR(@varMessage, 16, 1)      
      
END CATCH; 


go
dba.stagetodbo
go
