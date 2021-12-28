CREATE PROCEDURE stage.sp_JobLogic_Colonial_Outbound_iMax
(
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intSystemID		as int, 
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)

AS

/****************************************************************** 
Purpose : Performs custom track change logic for the Colonial iMax 
   outbound feed 
Returns : 
 
Authors : Jeremy Gannaway       09/25/2014 
 
History: 
 
Notes: 
 
*******************************************************************/ 
 
DECLARE @varLogMsg   varchar(500) 
DECLARE @vcRegValue   varchar(255) 
DECLARE @varSPName   varchar(200) 
DECLARE @varMessage   varchar(200) 
 
DECLARE @variMaxFileVersion varchar(10) 
DECLARE @variMaxReceiverID varchar(20) 
DECLARE @variMaxSenderID varchar(20) 
DECLARE @variMaxUsageInd varchar(20) 
 
DECLARE @intDirectionFlag int = 0 
DECLARE @intSenderID  int = 1 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID int 
 DECLARE @intSystemID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 40000 
 SET  @intJobID   = 3612 
 SET  @intJobRunLogID = -1 
 SET  @intSystemID  = 0 
 SET  @intTestMode  = 0 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 1 
*/ 
 
BEGIN TRY 
SET @varSPName = 'sp_JobLogic_Colonial_Outbound_iMax' 
 
/****************************************************************** 
   Get Registry Values 
*******************************************************************/ 
SET @varLogMsg = 'Get Registry Values' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'iMax_FileVersion', 
       @vcRegValue OUTPUT 
 
SET @variMaxFileVersion = @vcRegValue 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'iMax_ReceiverID', 
       @vcRegValue OUTPUT 
 
SET @variMaxReceiverID = @vcRegValue 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'iMax_SenderID', 
       @vcRegValue OUTPUT 
 
SET @variMaxSenderID = @vcRegValue 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'iMax_UsageInd', 
       @vcRegValue OUTPUT 
 
SET @variMaxUsageInd = @vcRegValue 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate Change Code at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Change Code at Member-Product Level' 
 
SELECT DISTINCT SourceGroupID, MemberID, ProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeM 
FROM DataIOiMaxColonialPolicyChange 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeM (SourceGroupID, MemberID, ProductID) 
 
UPDATE t 
SET Change = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET [Add] = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('A','A1','A2')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET Term = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('T','D','W')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET NoChange = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('0')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE D 
SET ChangeCode_MemberProductLevel = CASE 
  WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0' 
  WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A' 
  WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D' 
  ELSE 'C' 
 END 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN #tmpCodeM t 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
WHERE D.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
DROP TABLE #tmpCodeM 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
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
From DataIOiMaxColonialPolicyChange 
Where mapjobid = @intJobID 
And PolicyRelationshipCode = 'E' 
Group By InsuredIpn,PolicyRelationshipCode 
Order By InsuredIpn 
 
Update D 
 Set PolicyRelationshipCode = t.PolicyRelationshipCode 
From DataIOiMaxColonialPolicyChange D 
Inner Join #TmpRelationship T 
 On T.InsuredIpn = D.InsuredIpn 
Where mapjobid = @intJobID 
 And D.PolicyRelationshipCode <> 'E' 
 
Drop Table #TmpRelationship 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate Premium at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Premium at Member-Product Level' 
 
UPDATE D 
SET AnnualPremiumAmount_MemberProductLevel = PREM.AnnualPremiumAmount, 
 PolicyBenefitAmount_MemberProductLevel = PREM.PolicyBenefitAmount 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
  ( SELECT 
    SourceGroupID, 
    MemberID, 
    ProductID, 
	OriginalPolicyEffectiveDate, 
    ISNULL(SUM(Convert(Decimal(12,2), AnnualizedModePremiumAmount)), 0.00) as AnnualPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount 
   FROM DataIOiMaxColonialPolicyChange DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
    AND PolicyChangeCode NOT IN ('D','W','T') 
   GROUP BY SourceGroupID, MemberID, ProductID, OriginalPolicyEffectiveDate) PREM 
  ON D.SourceGroupID = PREM.SourceGroupID 
  AND D.MemberID = PREM.MemberID 
  AND D.ProductID = PREM.ProductID 
  and D.OriginalPolicyEffectiveDate = PREM.OriginalPolicyEffectiveDate
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEffectiveDate at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at Member-Product Level' 
 
UPDATE D 
SET CoverageEffectiveDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
  ( SELECT 
    SourceGroupID, 
    MemberID, 
    ProductID, 
    MAX(OriginalPolicyEffectiveDate) as dt 
   FROM DataIOiMaxColonialPolicyChange DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY SourceGroupID, MemberID, ProductID) mxEffDt 
  ON D.SourceGroupID = mxEffDt.SourceGroupID 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEndDate at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEndDate at Member-Product Level' 
 
UPDATE D 
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
  ( SELECT 
    SourceGroupID, 
    MemberID, 
    ProductID, 
    MAX(PolicyStatusEffectiveDate) as dt 
   FROM DataIOiMaxColonialPolicyChange DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY SourceGroupID, MemberID, ProductID) mxEffDt 
  ON D.SourceGroupID = mxEffDt.SourceGroupID 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_MemberProductLevel = 'D' 
 
UPDATE D 
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
  ( SELECT 
    SourceGroupID, 
    MemberID, 
    ProductID, 
    MAX(TerminationEffectiveDate) as dt 
   FROM DataIOiMaxColonialPolicyChange DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY SourceGroupID, MemberID, ProductID) mxEffDt 
  ON D.SourceGroupID = mxEffDt.SourceGroupID 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_MemberProductLevel = 'D' 
 AND D.CoverageEndDate_MemberProductLevel IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate ChangeCode at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Change Code at SSN-Product Level' 
 
SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeS 
FROM DataIOiMaxColonialPolicyChange 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeS (SourceGroupID, TaxPayerID, ProductID) 
 
UPDATE t 
SET Change = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET [Add] = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('A','A1','A2')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET Term = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('T','D','W')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET NoChange = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID 
    FROM DataIOiMaxColonialPolicyChange 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('0')) D 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE D 
SET ChangeCode_SSNProductLevel = CASE 
  WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0' 
  WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A' 
  WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D' 
  ELSE 'C' 
 END 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN #tmpCodeS t 
  ON D.SourceGroupID = t.SourceGroupID 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
WHERE D.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
DROP TABLE #tmpCodeS 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate Dollar Amounts at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Dollar Amounts at SSN-Product Level' 
 
UPDATE D 
SET AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount, 
 PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
  ( SELECT 
    SourceGroupID, 
    TaxPayerID, 
    ProductID, 
	OriginalPolicyEffectiveDate, 
    ISNULL(SUM(Convert(Decimal(12,2), AnnualizedModePremiumAmount)), 0.00) as AnnualPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount 
   FROM DataIOiMaxColonialPolicyChange DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
    AND PolicyChangeCode NOT IN ('D','W','T') 
   GROUP BY SourceGroupID, TaxPayerID, ProductID, OriginalPolicyEffectiveDate) PREM 
  ON D.SourceGroupID = PREM.SourceGroupID 
  AND D.TaxPayerID = PREM.TaxPayerID 
  AND D.ProductID = PREM.ProductID 
  and D.OriginalPolicyEffectiveDate = PREM.OriginalPolicyEffectiveDate 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEffectiveDate at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at SSN-Product Level' 
 
 
UPDATE DataIOiMaxColonialPolicyChange 
SET CoverageEffectiveDate_SSNProductLevel = OriginalPolicyEffectiveDate 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
      	 
--UPDATE D 
--SET CoverageEffectiveDate_SSNProductLevel = mxEffDt.dt 
--FROM DataIOiMaxColonialPolicyChange D 
-- INNER JOIN 
--  ( SELECT 
--    SourceGroupID, 
--    TaxPayerID, 
--    ProductID, 
--    MAX(OriginalPolicyEffectiveDate) as dt 
--   FROM DataIOiMaxColonialPolicyChange DW 
--   WHERE mapJobID = @intJobID 
--    AND mapErrorCode IS NULL 
--   GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt 
--  ON D.SourceGroupID = mxEffDt.SourceGroupID 
--  AND D.TaxPayerID = mxEffDt.TaxPayerID 
--  AND D.ProductID = mxEffDt.ProductID 
--WHERE D.mapJobID = @intJobID 
-- AND D.mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEndDate at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEndDate at SSN-Product Level' 


UPDATE DataIOiMaxColonialPolicyChange
SET CoverageEndDate_SSNProductLevel = PolicyStatusEffectiveDate 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
--UPDATE D 
--SET CoverageEndDate_SSNProductLevel = mxEffDt.dt 
--FROM DataIOiMaxColonialPolicyChange D 
-- INNER JOIN 
--  ( SELECT 
--    SourceGroupID, 
--    TaxPayerID, 
--    ProductID, 
--    MAX(PolicyStatusEffectiveDate) as dt 
--   FROM DataIOiMaxColonialPolicyChange DW 
--   WHERE mapJobID = @intJobID 
--    AND mapErrorCode IS NULL 
--   GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt 
--  ON D.SourceGroupID = mxEffDt.SourceGroupID 
--  AND D.TaxPayerID = mxEffDt.TaxPayerID 
--  AND D.ProductID = mxEffDt.ProductID 
--WHERE D.mapJobID = @intJobID 
-- AND D.mapErrorCode IS NULL 
-- AND D.ChangeCode_SSNProductLevel = 'D' 
 
--UPDATE D 
--SET CoverageEndDate_SSNProductLevel = mxEffDt.dt 
--FROM DataIOiMaxColonialPolicyChange D 
-- INNER JOIN 
--  ( SELECT 
--    SourceGroupID, 
--    TaxPayerID, 
--    ProductID, 
--    MAX(TerminationEffectiveDate) as dt 
--   FROM DataIOiMaxColonialPolicyChange DW 
--   WHERE mapJobID = @intJobID 
--    AND mapErrorCode IS NULL 
--   GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt 
--  ON D.SourceGroupID = mxEffDt.SourceGroupID 
--  AND D.TaxPayerID = mxEffDt.TaxPayerID 
--  AND D.ProductID = mxEffDt.ProductID 
--WHERE D.mapJobID = @intJobID 
-- AND D.mapErrorCode IS NULL 
-- AND D.ChangeCode_SSNProductLevel = 'D' 
-- AND D.CoverageEndDate_SSNProductLevel IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/* Life policies:  SourceProductID:  0000014, 0000018, 0000015, 0000016 */

create table #TaxpayerProductsWithCountGreaterThan1
(
	TaxPayerID			varchar(20),
	ProductID			varchar(30),
	PolicyRelationshipCode varchar(1),
	InsuredBirthDate datetime
)

create table #TaxpayerProductsWithCountGreaterThan1WithMaxOriginalPolicyEffectiveDate
(
	TaxPayerID			varchar(20),
	ProductID			varchar(30),
	PolicyRelationshipCode varchar(1),
	InsuredBirthDate datetime,
	OriginalPolicyEffectiveDate	date
)

insert into #TaxpayerProductsWithCountGreaterThan1
select TaxPayerID,
	ProductID,
	PolicyRelationshipCode,
	InsuredBirthDate
from DataIOiMaxColonialPolicyChange D
WHERE D.mapJobID = @intJobID 
AND D.mapErrorCode IS NULL 
and D.SourceProductID not in ('0000014', '0000018', '0000015', '0000016')
group by TaxPayerID,
	ProductID,
	PolicyRelationshipCode,
	InsuredBirthDate
having count(*) > 1

insert into #TaxpayerProductsWithCountGreaterThan1WithMaxOriginalPolicyEffectiveDate
select D.TaxPayerID,
	D.ProductID,
	D.PolicyRelationshipCode,
	D.InsuredBirthDate,
	max(D.OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate
from DataIOiMaxColonialPolicyChange D
	inner join #TaxpayerProductsWithCountGreaterThan1 max1
		on D.TaxPayerID = max1.TaxPayerID
			and d.ProductID = max1.ProductID
			and d.PolicyRelationshipCode = max1.PolicyRelationshipCode
			and d.InsuredBirthDate = max1.InsuredBirthDate
where D.SourceProductID not in ('0000014', '0000018', '0000015', '0000016')
group by D.TaxPayerID,
	D.ProductID,
	D.PolicyRelationshipCode,
	D.InsuredBirthDate


update D
set mapErrorCode = 85
from DataIOiMaxColonialPolicyChange D
	inner join #TaxpayerProductsWithCountGreaterThan1WithMaxOriginalPolicyEffectiveDate max2
		on D.TaxPayerID = max2.TaxPayerID
			and D.ProductID = max2.ProductID
			and D.PolicyRelationshipCode = max2.PolicyRelationshipCode
			and D.InsuredBirthDate = max2.InsuredBirthDate
			and D.OriginalPolicyEffectiveDate != max2.OriginalPolicyEffectiveDate
where D.mapJobID = @intJobID 
AND D.mapErrorCode IS NULL 
and D.SourceProductID not in ('0000014', '0000018', '0000015', '0000016')



/****************************************************************** 
   Error Out Records for Changes Only / Full 
*******************************************************************/ 
SET @varLogMsg = 'Error Out Records for Changes Only / Full' 
 
IF EXISTS( SELECT GroupID FROM 
   ( 
    SELECT GroupID, ChangesOnly 
    FROM mapiMaxOutboundConfig 
    WHERE mapJobID = @intJobID 
     AND Active = 1 
    GROUP BY GroupID, ChangesOnly 
   ) x 
   GROUP BY GroupID 
   HAVING COUNT(*) > 1 ) 
BEGIN 
 RAISERROR('There can only be one ChangesOnly value specified for a GroupID in the mapiMaxOutboundConfig table!', 16, 1) 
END 
 
UPDATE D 
SET mapErrorCode = CASE WHEN ChangesOnly = 1 AND ChangeCode_SSNProductLevel = '0' THEN 99 END 
FROM DataIOiMaxColonialPolicyChange D 
 INNER JOIN 
 ( 
  SELECT DISTINCT GroupID, ChangesOnly 
  FROM mapiMaxOutboundConfig 
  WHERE mapJobID = @intJobID 
   AND Active = 1 
 ) oc 
  ON D.SourceGroupID = oc.GroupID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxSponsor 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxSponsor' 
 
INSERT INTO DataIOiMaxSponsor ( 
  [mapJobID] 
 ,[mapJobRunLogID] 
 ,[mapDirectionFlag] 
 ,[mapSystemID] 
 ,[mapClientID] 
 ,[mapRecordType] 
 ,[mapActionCode] 
 ,[mapErrorCode] 
 
 ,[SenderId] 
 ,[SponsorId] 
 ,[Name] 
 ,[GroupIdentifier] 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,NULL       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,@intSenderID 
 ,GroupIDInteger 
 ,GroupDescription 
 ,GroupConversionValue 
FROM DataIOiMaxColonialPolicyChange c 
 INNER JOIN 
 ( 
  SELECT GroupID, GroupDescription, GroupConversionValue, MIN(mapiMaxOutboundConfigID) as GroupIDInteger 
  FROM mapiMaxOutboundConfig o 
  WHERE mapJobID = @intJobID 
  GROUP BY GroupID, GroupDescription, GroupConversionValue 
 ) 
  oc 
  ON c.SourceGroupID = oc.GroupID 
WHERE c.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxContract 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxContract' 
 
INSERT INTO DataIOiMaxContract ( 
  [mapJobID] 
 ,[mapJobRunLogID] 
 ,[mapDirectionFlag] 
 ,[mapSystemID] 
 ,[mapClientID] 
 ,[mapRecordType] 
 ,[mapActionCode] 
 ,[mapErrorCode] 
 
 ,[SponsorId] 
 ,[ContractId] 
 ,[SubscriberID] 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,NULL       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,GroupIDInteger 
 ,TaxPayerID 
 ,TaxPayerID 
FROM DataIOiMaxColonialPolicyChange c 
 INNER JOIN 
 ( 
  SELECT GroupID, GroupDescription, GroupConversionValue, MIN(mapiMaxOutboundConfigID) as GroupIDInteger 
  FROM mapiMaxOutboundConfig o 
  WHERE mapJobID = @intJobID 
  GROUP BY GroupID, GroupDescription, GroupConversionValue 
 ) 
  oc 
  ON c.SourceGroupID = oc.GroupID 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxMember 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxMember' 
 
INSERT INTO DataIOiMaxMember ( 
  [mapJobID] 
 ,[mapJobRunLogID] 
 ,[mapDirectionFlag] 
 ,[mapSystemID] 
 ,[mapClientID] 
 ,[mapRecordType] 
 ,[mapActionCode] 
 ,[mapErrorCode] 
 
 ,ContractId 
 ,MemberId 
 ,PrimaryStreet 
 ,SecondaryStreet 
 ,City 
 ,State 
 ,PostalCode 
 ,FirstName 
 ,MiddleName 
 ,LastName 
 ,Relationship 
 ,SSN 
 ,Gender 
 ,BirthDate 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,NULL       -- [mapRecordType] 
 ,NULL  -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,TaxPayerID 
 ,MemberID 
 ,CASE WHEN InsuredFirstLineAddress = '' THEN NULL ELSE InsuredFirstLineAddress END 
 ,CASE WHEN InsuredSecondLineAddress = '' THEN NULL ELSE InsuredSecondLineAddress END 
 ,CASE WHEN InsuredCityName   = '' THEN NULL ELSE InsuredCityName END 
 ,CASE WHEN InsuredJurisdictionCode = '' THEN NULL ELSE InsuredJurisdictionCode END 
 ,CASE WHEN InsuredPostalCode  = '' THEN NULL ELSE RTRIM(InsuredPostalCode) END 
 ,InsuredFirstName 
 ,CASE WHEN InsuredMiddleName  = '' THEN NULL ELSE InsuredMiddleName END 
 ,InsuredLastName 
 ,CASE PolicyRelationshipCode 
  WHEN 'E' THEN 'SUBSCRIBER' 
  WHEN 'C' THEN 'CHILD' 
  WHEN 'S' THEN 'SPOUSE' 
  END 
 ,CASE 
  WHEN PolicyRelationshipCode = 'E' THEN TaxPayerID 
  END 
 ,CASE WHEN InsuredGenderCode  = '' THEN NULL ELSE InsuredGenderCode END 
 ,CONVERT(VARCHAR, InsuredBirthDate, 112) 
FROM DataIOiMaxColonialPolicyChange 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxBenefit 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxBenefit' 
 
INSERT INTO DataIOiMaxBenefit ( 
  [mapJobID] 
 ,[mapJobRunLogID] 
 ,[mapDirectionFlag] 
 ,[mapSystemID] 
 ,[mapClientID] 
 ,[mapRecordType] 
 ,[mapActionCode] 
 ,[mapErrorCode] 
 
 ,MemberId 
 ,TransactionType 
 ,CoverageIndicator 
 ,ProductID 
 ,BenefitType 
 ,CoverageLevel 
 --,CoverageAmount 
 ,CoverageEffectiveDate 
 ,CoverageEndDate 
 ,PreTaxIndicator 
 ,TotalCost 
 ,MemberCost 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,NULL       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,MemberID 
 ,'CH' 
 ,CASE WHEN ChangeCode_MemberProductLevel = 'D' THEN 0 ELSE 1 END 
 ,p.iMaxProductId 
 ,d.ProductID 
 
,Case When ProductID In ('10YRTRM','HOSCNFIND','HOSPCASH','INDHOSIND') And CoverageLevel = 'SPO' Then 'ESP' 
 Else c.CoverageLevel 
 End 
-- ,c.CoverageLevel 
 --,PolicyBenefitAmount_SSNProductLevel 
 ,CONVERT(VARCHAR, CoverageEffectiveDate_SSNProductLevel, 112) 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel = 'D' 
  THEN CONVERT(VARCHAR, CoverageEndDate_MemberProductLevel, 112) 
  END 
 ,0 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel <> 'D' 
  THEN AnnualPremiumAmount_MemberProductLevel 
  END 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel <> 'D' 
  THEN AnnualPremiumAmount_MemberProductLevel 
  END 
FROM DataIOiMaxColonialPolicyChange d 
 LEFT JOIN (select * from carColonialiMaxCoverageLevel) c 
  ON d.FamilyCode = c.FamilyCode 
  AND d.InsuredTypeCode = c.InsuredTypeCode 
 LEFT JOIN carColonialiMaxProductId p 
  ON d.SourceProductID = p.SourceProductID 
WHERE d.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxFileMetaData 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxFileMetaData' 
 
INSERT INTO DataIOiMaxFileMetaData ( 
  [mapJobID] 
 ,[mapJobRunLogID] 
 ,[mapDirectionFlag] 
 ,[mapSystemID] 
 ,[mapClientID] 
 ,[mapRecordType] 
 ,[mapActionCode] 
 ,[mapErrorCode] 
 
 ,FileVersion 
 ,SponsorCount 
 ,ContractCount 
 ,SenderID 
 ,SentDate 
 ,SentTime 
 ,ReceiverID 
 ,SponsorCarrierID 
 ,UsageInd 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,NULL       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,@variMaxFileVersion 
 ,(SELECT COUNT(*) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) 
 ,(SELECT COUNT(*) FROM DataIOiMaxContract WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) 
 ,@variMaxSenderID 
 ,CONVERT(VARCHAR, GETDATE(), 112) 
 ,CONVERT(VARCHAR, GETDATE(), 108)   ,@variMaxReceiverID 
 ,'COLONIALV3_EXT' 
 ,@variMaxUsageInd 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxSender 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxSender' 
 
IF ((SELECT COUNT(*) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) > 0) 
BEGIN 
 INSERT INTO DataIOiMaxSender ( 
   [mapJobID] 
  ,[mapJobRunLogID] 
  ,[mapDirectionFlag] 
  ,[mapSystemID] 
  ,[mapClientID] 
  ,[mapRecordType] 
  ,[mapActionCode] 
  ,[mapErrorCode] 
 
  ,[Name] 
  ,[TaxId] 
  ,[SenderId] 
  ,[InsurerName] 
  ,[InsurerID] 
 ) 
 SELECT 
   @intJobID      -- [mapJobID] 
  ,@intJobRunLogID    -- [mapJobRunLogID] 
  ,@intDirectionFlag    -- [mapDirectionFlag] 
  ,@intSystemID     -- [mapSystemID] 
  ,@intClientID     -- [mapClientID] 
  ,NULL       -- [mapRecordType] 
  ,NULL       -- [mapActionCode] 
  ,NULL       -- [mapErrorCode] 
 
  ,'Colonial Life' 
  ,@variMaxSenderID 
  ,@intSenderID 
  ,'Colonial Life' 
  ,@variMaxSenderID 
END 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 
 
   RAISERROR(@varMessage, 16, 1) 
END CATCH; 

go
dba.stagetodbo
go
