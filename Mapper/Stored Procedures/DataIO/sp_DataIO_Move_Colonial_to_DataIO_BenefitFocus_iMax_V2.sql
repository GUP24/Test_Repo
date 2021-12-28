CREATE PROCEDURE [dbo].[sp_DataIO_Move_Colonial_to_DataIO_BenefitFocus_iMax_V2]  
(  
 @intClientID  int,  
 @intJobID   int,  
 @intSystemID  int,  
 @intDirectionFlag int  
)   
AS  
  
/*************************************************************************  
Purpose : Moves data from colonialPolicyChange to DataIOiMaxColonialPolicyChange  
Inputs :   
Returns :   
Created : 09/25/2014  
History :   
**************************************************************************  
DECLARE @intClientID  int = 40000  
DECLARE @intJobID   int = 3612  
DECLARE @intSystemID  int = 0  
DECLARE @intDirectionFlag int = 0  
  
EXEC sp_DataIO_Move_Colonial_to_DataIO_BenefitFocus_iMax   
 @intClientID, @intJobID, @intSystemID, @intDirectionFlag  
*************************************************************************/  
DECLARE @varMessage varchar(255)  
DECLARE @varLogMsg varchar(255)  
DECLARE @vcRegValue varchar(255)  
DECLARE @varSPName varchar(50) = 'sp_DataIO_Move_Colonial_to_DataIO_BenefitFocus_iMax_V2'  
  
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
   Split Employee/Dependent records
*******************************************************************/  
SET @varLogMsg = 'Split Employee/Dependent records'  
    
Select Distinct
	TaxPayerID,
	InsuredIpn
Into #TmpTax
FROM colonialPolicyChange c
Where mapJobID = @intJobID

Update c
	Set InsuredIpn = c.TaxPayerID
FROM colonialPolicyChange c
Inner Join (Select InsuredIpn
			From #TmpTax
			Group By InsuredIpn
			Having count (*) > 1) T
	On T.InsuredIpn = C.InsuredIpn
Where mapJobID = @intJobID

Drop Table #TmpTax

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************    
   Rollup Relationship to InsuredIpn
*******************************************************************/  
SET @varLogMsg = 'Rollup Relationship to InsuredIpn'  
    
Select InsuredIpn,PolicyRelationshipCode
Into #TmpRelationship
From colonialPolicyChange
Where mapjobid = @intJobID
And PolicyRelationshipCode = 'E'
Group By InsuredIpn,PolicyRelationshipCode
Order By InsuredIpn

Update D
	Set PolicyRelationshipCode = t.PolicyRelationshipCode
From colonialPolicyChange D
Inner Join #TmpRelationship T
	On T.InsuredIpn = D.InsuredIpn
Where	mapjobid = @intJobID
	And D.PolicyRelationshipCode <> 'E'

Drop Table #TmpRelationship

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************    
   Rollup TaxpayerId To InsuredIPn
*******************************************************************/    
SET @varLogMsg = 'Rollup TaxpayerId To InsuredIPn'
  
Select InsuredIpn,TaxPayerID
Into #TmpSSN
From colonialPolicyChange
Where mapJobID = @intJobID
Group By InsuredIpn,TaxPayerID

Select
	InsuredIPn,
	max (TaxPayerID) As TaxPayerID
Into #TmpSSNRollup
From #TmpSSN
Group By InsuredIpn
Having count (*) > 1

Update C
	Set TaxPayerID = R.TaxPayerID
From #TmpSSNRollup R
Inner Join colonialPolicyChange C
	On C.InsuredIpn = R.InsuredIpn

Drop Table #TmpSSNRollup
Drop Table #TmpSSN
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************    
 Get Rider Coverage Level
*******************************************************************/ 
SET @varLogMsg = 'Get Rider Coverage Level'  

Select Distinct
	SourceGroupId,
	SourceProductID,
	TaxPayerID, 
	Max(
	Case When FamilyCode = '1' and InsuredTypeCode = '1' Then 1 
		 When FamilyCode = '2' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '5' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '4' and InsuredTypeCode = '1' Then 1 
	Else 0 End) As EERiderIndicator,

	Max(
	Case When FamilyCode = '1' and InsuredTypeCode = '4' Then 1 
		 When FamilyCode = '1' and InsuredTypeCode = '6' Then 1
	  	 When FamilyCode = '2' and InsuredTypeCode = '6' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '4' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '4' and InsuredTypeCode = '6' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '6' Then 1
	Else 0 End) As SPRiderIndicator,

	Max(
	Case When FamilyCode = '1' and InsuredTypeCode = '2' Then 1 
		 When FamilyCode = '1' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '1' and InsuredTypeCode = '5' Then 1
		 When FamilyCode = '1' and InsuredTypeCode = '6' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '5' Then 1
		 When FamilyCode = '2' and InsuredTypeCode = '6' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '3' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '4' and InsuredTypeCode = '6' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '1' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '2' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '3' Then 1
		 When FamilyCode = '5' and InsuredTypeCode = '6' Then 1
	Else 0 End) As CHRiderIndicator

into #Tmp_RiderIndicator
from ColonialCoverageLevel
where mapjobid = @intJobID
Group by SourceGroupId, SourceProductID, TaxPayerID

Select SourceGroupId, SourceProductID, TaxPayerID,
Case 
When EERiderIndicator=0 AND SPRiderIndicator=0 AND CHRiderIndicator=1 THEN 'CHO'
When EERiderIndicator=0 AND SPRiderIndicator=1 AND CHRiderIndicator=0 THEN 'SPO'
When EERiderIndicator=0 AND SPRiderIndicator=1 AND CHRiderIndicator=1 THEN 'SCH'
When EERiderIndicator=1 AND SPRiderIndicator=0 AND CHRiderIndicator=0 THEN 'EEO'
When EERiderIndicator=1 AND SPRiderIndicator=0 AND CHRiderIndicator=1 THEN 'ECH'
When EERiderIndicator=1 AND SPRiderIndicator=1 AND CHRiderIndicator=0 THEN 'ESP'
When EERiderIndicator=1 AND SPRiderIndicator=1 AND CHRiderIndicator=1 THEN 'FAM'
Else '' End as RiderCoverageLevel 
into #Tmp_RiderCoverageLevel
From #Tmp_RiderIndicator

Drop Table #Tmp_RiderIndicator

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

/******************************************************************    
   Move Data From colonialPolicyChange to DataIOiMaxColonialPolicyChange  
*******************************************************************/    
SET @varLogMsg = 'Move Data From colonialPolicyChange to DataIOiMaxColonialPolicyChange'  
  
INSERT INTO DataIOiMaxColonialPolicyChange (  
  mapJobID  
 ,mapJobRunLogID  
 ,mapDirectionFlag  
 ,mapSystemID  
 ,mapClientID  
 ,mapRecordType  
 ,mapActionCode  
 ,mapErrorCode  
 ,SourcePolicyId  
 ,ChangeTypeCode  
 ,PolicyChangeCode  
 ,AssigningSourceSystemCode  
 ,SourceGroupId  
 ,SourceDivisionId  
 ,PolicyApplicationSignedDate  
 ,OriginalPolicyIssueDate  
 ,OriginalPolicyEffectiveDate  
 ,TerminationEffectiveDate  
 ,PolicyStatusEffectiveDate  
 ,PolicyStatusCode  
 ,AnnualizedModePremiumAmount  
 ,PolicyBenefitAmount  
 ,TaxPayerID  
 ,InsuredIpn  
 ,InsuredFirstName  
 ,InsuredMiddleName  
 ,InsuredLastName  
 ,InsuredFirstLineAddress  
 ,InsuredSecondLineAddress  
 ,InsuredThirdLineAddress  
 ,InsuredCityName  
 ,InsuredJurisdictionCode  
 ,InsuredPostalCode  
 ,InsuredGenderCode  
 ,InsuredBirthDate  
 ,PolicyRelationshipCode  
 ,PremiumCollectionCode  
 ,SourceProductID  
 ,SourceProductShortName  
 ,SubProductCode  
 ,AlternameSubProductCode  
 ,InsuredTypeCode  
 ,FamilyCode  
 ,ProductID  
 ,MemberID 
 ,RiderCoverageLevel 
)  
SELECT  
  @intJobID      -- mapJobID  
 ,@intJobRunLogID    -- mapJobRunLogID  
 ,@intDirectionFlag    -- mapDirectionFlag  
 ,@intSystemID     -- mapSystemID  
 ,@intClientID     -- mapClientID  
 ,'D'       -- mapRecordType  
 ,NULL       -- mapActionCode  
 ,NULL       -- mapErrorCode  
 ,Min (c.SourcePolicyId) As SourcePolicyId
 ,c.ChangeTypeCode  
 ,Max (c.PolicyChangeCode) As PolicyChangeCode
 ,c.AssigningSourceSystemCode  
 ,c.SourceGroupId  
 ,c.SourceDivisionId  
 ,Min (CASE   
  WHEN c.PolicyApplicationSignedDate = '0001-01-01' THEN NULL   
  ELSE c.PolicyApplicationSignedDate   
  END) As PolicyApplicationSignedDate   
 ,Min (CASE   
  WHEN c.OriginalPolicyIssueDate = '0001-01-01' THEN NULL   
  ELSE c.OriginalPolicyIssueDate   
  END) As OriginalPolicyIssueDate   
 ,Min (CASE   
  WHEN c.OriginalPolicyEffectiveDate = '0001-01-01' THEN NULL   
  ELSE c.OriginalPolicyEffectiveDate   
  END) As OriginalPolicyEffectiveDate
 ,Min (CASE   
  WHEN c.TerminationEffectiveDate = '0001-01-01' THEN NULL   
  ELSE c.TerminationEffectiveDate   
  END) As TerminationEffectiveDate
 ,Min (CASE   
  WHEN c.PolicyStatusEffectiveDate = '0001-01-01' THEN NULL   
  ELSE c.PolicyStatusEffectiveDate   
  END) As PolicyStatusEffectiveDate
 ,c.PolicyStatusCode  
 ,Sum (c.AnnualizedModePremiumAmount) As AnnualizedModePremiumAmount
 ,Sum (c.PolicyBenefitAmount) As PolicyBenefitAmount
 ,c.TaxPayerID  
 ,c.InsuredIpn  
 ,c.InsuredFirstName  
 ,c.InsuredMiddleName  
 ,c.InsuredLastName  
 ,c.InsuredFirstLineAddress  
 ,c.InsuredSecondLineAddress  
 ,c.InsuredThirdLineAddress  
 ,c.InsuredCityName  
 ,c.InsuredJurisdictionCode  
 ,c.InsuredPostalCode   
 ,c.InsuredGenderCode  
 ,c.InsuredBirthDate  
 ,Right (Min (Case c.PolicyRelationshipCode
	When 'E' Then '1' + c.PolicyRelationshipCode
	When 'S' Then '2' + c.PolicyRelationshipCode
	When 'C' Then '3' + c.PolicyRelationshipCode
  End),1) As PolicyRelationshipCode
 ,c.PremiumCollectionCode  
 ,c.SourceProductID
 ,c.SourceProductShortName
 ,Max (c.SubProductCode) As SubProductCode
 ,Max (c.AlternameSubProductCode) As AlternameSubProductCode
-------------------------------------------------------------
 ,Max (c.InsuredTypeCode) As InsuredTypeCode
--,Null As InsuredTypeCode
 ,Max (c.FamilyCode) As FamilyCode
--,Null As FamilyCode
-------------------------------------------------------------
 ,oc.ProductConversionValue  
 ,CONVERT(BIGINT, InsuredIpn) As InsuredIpnInt

  -------------------------------------------------------------
  ,RCL.RiderCoverageLevel
  -------------------------------------------------------------
FROM colonialPolicyChange c  
 INNER JOIN mapiMaxOutboundConfig oc  
  ON c.mapJobID = oc.mapJobID  
  AND c.SourceGroupID = oc.GroupID  
  AND c.SourceProductID = oc.ProductID  

  -------------------------------------------------------------
  Left Join #Tmp_RiderCoverageLevel RCL On  
	RCL.SourceGroupId = c.SourceGroupID
	and RCL.SourceProductID = c.SourceProductID
	and RCL.TaxPayerID = c.TaxPayerID  
  -------------------------------------------------------------

WHERE c.mapJobID = @intJobID
 AND oc.Active = 1
Group By
 c.ChangeTypeCode  
 ,c.AssigningSourceSystemCode  
 ,c.SourceGroupId  
 ,c.SourceDivisionId  
 ,c.PolicyStatusCode  
 ,c.TaxPayerID  
 ,c.InsuredIpn  
 ,c.InsuredFirstName  
 ,c.InsuredMiddleName  
 ,c.InsuredLastName  
 ,c.InsuredFirstLineAddress  
 ,c.InsuredSecondLineAddress  
 ,c.InsuredThirdLineAddress  
 ,c.InsuredCityName  
 ,c.InsuredJurisdictionCode  
 ,c.InsuredPostalCode   
 ,c.InsuredGenderCode  
 ,c.InsuredBirthDate  
 ,c.PremiumCollectionCode  
 ,c.SourceProductID  
 ,c.SourceProductShortName  
 ,oc.ProductConversionValue  
 ,CONVERT(BIGINT, InsuredIpn)
 ,RCL.RiderCoverageLevel

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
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
