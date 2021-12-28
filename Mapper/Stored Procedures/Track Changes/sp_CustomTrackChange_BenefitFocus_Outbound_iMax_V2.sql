create PROCEDURE [STAGE].[sp_CustomTrackChange_BenefitFocus_Outbound_iMax_V2] 
( 
 @intClientID  as int, 
 @intJobID  as int, 
 @intJobRunLogID  as int, 
 @intTestMode  as int, 
 @intAuditMode  as int, 
 @intTrackChanges as int 
) 
 
AS Begin 
 
/****************************************************************** 
Purpose : Performs custom track change logic for the iMax OB feed 
 
Returns : 
 
Authors : Richard W Collins  QC #205012 01/27/2016 
 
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
DECLARE @intSystemID  int = 0 
DECLARE @intSenderID  int = 1 
 
declare @dtRunDate   datetime 
Declare @RC Int
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID  int 
 DECLARE @intJobRunLogID int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 30004 
 SET  @intJobID   = 4425 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode  = 0 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 1 
*/ 
 
BEGIN TRY 
SET @varSPName = object_name(@@procid) 
 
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
 Get Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Get Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dtRunDate = GETDATE() 
END 
ELSE 
BEGIN 
 SET @dtRunDate = CONVERT(datetime, @vcRegValue) 
END 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Error Out NOTAKs That Have Been Reported 
*******************************************************************/ 
SET @varLogMsg = 'Error Out NOTAKs That Have Been Reported' 
 
UPDATE D 
SET mapErrorCode = CASE 
 WHEN AD.PolicyChangeCode = 'NT' THEN 98 --Last change code was NT 
 WHEN AD.mapErrorCode IS NULL THEN 98 --Last record was sent on file 
 END 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN ArchiveDataIOiMaxCustomVBViewV2 AD 
  ON D.mapJobID = AD.mapJobID 
  AND D.GroupConversionValue = AD.GroupConversionValue 
  AND D.SourcePolicyID = AD.SourcePolicyID 
  AND D.SourceSystemID = AD.SourceSystemID 
WHERE D.mapJobID = @intJobID 
 AND D.PolicyChangeCode = 'NT' 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
   Consolidate ChangeCode 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Change Code at Member-Product Level' 
 
SELECT DISTINCT GroupConversionValue, MemberID, ProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeM 
FROM DataIOiMaxCustomVBViewV2 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeM (GroupConversionValue, MemberID, ProductID) 
 
UPDATE t 
SET Change = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, MemberID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET [Add] = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, MemberID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('A','A1','A2')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET Term = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, MemberID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('T','D','W','NT')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET NoChange = 1 
FROM #tmpCodeM t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, MemberID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('0')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
 
UPDATE D 
SET ChangeCode_MemberProductLevel = CASE 
  WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0' 
  WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A' 
  WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D' 
  ELSE 'C' 
 END 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN #tmpCodeM t 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.MemberID = t.MemberID 
  AND D.ProductID = t.ProductID 
WHERE D.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
DROP TABLE #tmpCodeM 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate Premium at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Premium at Member-Product Level' 
 
UPDATE D 
SET BillPremiumAmount_MemberProductLevel = PREM.BillPremiumAmount, 
 MonthlyPremiumAmount_MemberProductLevel = PREM.MonthlyPremiumAmount, 
 AnnualPremiumAmount_MemberProductLevel = PREM.AnnualPremiumAmount, 
 PolicyBenefitAmount_MemberProductLevel = PREM.PolicyBenefitAmount 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    MemberID, 
    ProductID, 
    ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount, 
  ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
    AND PolicyChangeCode NOT IN ('D','W','T','NT') 
   GROUP BY GroupConversionValue, MemberID, ProductID) PREM 
  ON D.GroupConversionValue = PREM.GroupConversionValue 
  AND D.MemberID = PREM.MemberID 
  AND D.ProductID = PREM.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEffectiveDate at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at Member-Product Level' 
 
UPDATE D 
SET CoverageEffectiveDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    MemberID, 
    ProductID, 
    MAX(CASE WHEN PolicyStatusCode = 'NOTAK' 
     THEN 
      CASE WHEN OriginalPolicyEffectiveDate > ISNULL(PolicyStatusEffectiveDate, TerminationEffectiveDate) THEN PolicyApplicationSignedDate 
      ELSE OriginalPolicyEffectiveDate END 
     ELSE OriginalPolicyEffectiveDate END) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, MemberID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEndDate at Member-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEndDate at Member-Product Level' 
 
UPDATE D 
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    MemberID, 
    ProductID, 
    MAX(PolicyStatusEffectiveDate) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, MemberID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_MemberProductLevel = 'D' 
Set @RC = @@RowCount
 
UPDATE D 
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    MemberID, 
    ProductID, 
    MAX(TerminationEffectiveDate) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, MemberID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.MemberID = mxEffDt.MemberID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_MemberProductLevel = 'D' 
 AND D.CoverageEndDate_MemberProductLevel IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount + @RC) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate ChangeCode at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Change Code at SSN-Product Level' 
 
SELECT DISTINCT GroupConversionValue, TaxPayerID, MemberID, ProductID, SourceProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeS 
FROM DataIOiMaxCustomVBViewV2 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeS (GroupConversionValue, TaxPayerID, ProductID) 
CREATE NONCLUSTERED INDEX IDX_SourceProductID ON #tmpCodeS (SourceProductID) 
 
UPDATE t 
SET Change = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, TaxPayerID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET [Add] = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, TaxPayerID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('A','A1','A2')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET Term = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, TaxPayerID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('T','D','W','NT')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
UPDATE t 
SET NoChange = 1 
FROM #tmpCodeS t 
 INNER JOIN (SELECT DISTINCT GroupConversionValue, TaxPayerID, ProductID 
    FROM DataIOiMaxCustomVBViewV2 
    WHERE mapJobID = @intJobID 
     AND mapErrorCode IS NULL 
     AND PolicyChangeCode IN ('0')) D 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
 
/* lsh 11/3/15 - Added logic to identify MemberID's that have changes for a product. 
We will need to flag that all tax payer's associated with that member has having changes. 
This is only applicable to ACC, CRITIL, WL, TERM and UL. 
*/ 
 
create table #MembersWithChanges 
( 
 MemberID  numeric(20,0), 
 ProductID  varchar(30) 
) 
 
/* Process changes */ 
 
insert into #MembersWithChanges 
select distinct MemberID, ProductID 
from #tmpCodeS 
where Change = 1 
and SourceProductID in ('ACC','CRITIL','WL', 'TERM', 'UL') 
 
UPDATE t 
SET NoChange = 0 
 ,Change = 1 
FROM #tmpCodeS t 
 inner join #MembersWithChanges 
  on t.MemberID = #MembersWithChanges.MemberID 
   and t.ProductID = #MembersWithChanges.ProductID 
where Change = 0 
 
delete 
from #MembersWithChanges 
 
/* Process adds */ 
 
insert into #MembersWithChanges 
select distinct MemberID, ProductID 
from #tmpCodeS 
where [Add] = 1 
and SourceProductID in ('ACC','CRITIL','WL', 'TERM', 'UL') 
 
UPDATE t 
SET NoChange = 0 
 ,Change = 1 
FROM #tmpCodeS t 
 inner join #MembersWithChanges 
  on t.MemberID = #MembersWithChanges.MemberID 
   and t.ProductID = #MembersWithChanges.ProductID 
where [Add] = 0 
 
delete 
from #MembersWithChanges 
 
/* Process terms */ 
 
insert into #MembersWithChanges 
select distinct MemberID, ProductID 
from #tmpCodeS 
where Term = 1 
and SourceProductID in ('ACC','CRITIL','WL', 'TERM', 'UL') 
 
UPDATE t 
SET NoChange = 0 
 ,Change = 1 
FROM #tmpCodeS t 
 inner join #MembersWithChanges 
  on t.MemberID = #MembersWithChanges.MemberID 
   and t.ProductID = #MembersWithChanges.ProductID 
where Term = 0 
 
 
UPDATE D 
SET ChangeCode_SSNProductLevel = CASE 
  WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0' 
  WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A' 
  WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D' 
  ELSE 'C' 
 END 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN #tmpCodeS t 
  ON D.GroupConversionValue = t.GroupConversionValue 
  AND D.TaxPayerID = t.TaxPayerID 
  AND D.ProductID = t.ProductID 
WHERE D.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
 
DROP TABLE #tmpCodeS 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
-------------------------------------------------------------------------- 
 
/* lsh 11/3/15 - Moved the error out logic prior to the consolidate premium and consolidate effective dates */ 
 
 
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
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
 ( 
  SELECT DISTINCT GroupConversionValue, ChangesOnly 
  FROM mapiMaxOutboundConfig 
  WHERE mapJobID = @intJobID 
   AND Active = 1 
 ) oc 
  ON D.GroupConversionValue = oc.GroupConversionValue 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
   Consolidate Premium at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate Premium at SSN-Product Level' 
 
UPDATE D 
SET BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount, 
 MonthlyPremiumAmount_SSNProductLevel = PREM.MonthlyPremiumAmount, 
 AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount, 
 PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    TaxPayerID, 
    ProductID, 
    ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount, 
    ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    --AND mapErrorCode IS NULL 
    AND ISNULL(mapErrorCode,'99') = '99' 
    AND PolicyChangeCode NOT IN ('D','W','T','NT') 
   GROUP BY GroupConversionValue, TaxPayerID, ProductID) PREM 
  ON D.GroupConversionValue = PREM.GroupConversionValue 
  AND D.TaxPayerID = PREM.TaxPayerID 
  AND D.ProductID = PREM.ProductID 
WHERE D.mapJobID = @intJobID 
 AND ISNULL(D.mapErrorCode,'99') = '99' 
 --AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEffectiveDate at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at SSN-Product Level' 
 
UPDATE D 
SET CoverageEffectiveDate_SSNProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    TaxPayerID, 
    ProductID, 
    MAX(CASE WHEN PolicyStatusCode = 'NOTAK' 
     THEN 
      CASE WHEN OriginalPolicyEffectiveDate > ISNULL(PolicyStatusEffectiveDate, TerminationEffectiveDate) THEN PolicyApplicationSignedDate 
      ELSE OriginalPolicyEffectiveDate END 
     ELSE OriginalPolicyEffectiveDate END) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, TaxPayerID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.TaxPayerID = mxEffDt.TaxPayerID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Consolidate CoverageEndDate at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEndDate at SSN-Product Level' 
 
UPDATE D 
SET CoverageEndDate_SSNProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    TaxPayerID, 
    ProductID, 
    MAX(PolicyStatusEffectiveDate) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, TaxPayerID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.TaxPayerID = mxEffDt.TaxPayerID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_SSNProductLevel = 'D' 

Set @RC = @@RowCount

UPDATE D 
SET CoverageEndDate_SSNProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    TaxPayerID, 
    ProductID, 
    MAX(TerminationEffectiveDate) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, TaxPayerID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.TaxPayerID = mxEffDt.TaxPayerID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 AND D.ChangeCode_SSNProductLevel = 'D' 
 AND D.CoverageEndDate_SSNProductLevel IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount + @RC) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/* lsh 10/27/15 - QC #204617 - Remove coverage end dates older than 90 days */ 
 
/****************************************************************** 
   Error Out Records for Coverage End Dates older than 90 days 
*******************************************************************/ 
SET @varLogMsg = 'Error Out Records for Coverage End Dates older than 90 days' 
 
UPDATE D 
SET mapErrorCode = 95 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 and D.CoverageEndDate_SSNProductLevel < dateadd(dd,-90,@dtRunDate) 
 
select @varLogMsg = @varLogMsg + convert(varchar(10),' - ') + convert(varchar(10),@@rowcount) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
/****************************************************************** 
   QC #201534.1 
 
   Consolidate duplicated Spouse Records when 2 or more are present 
   for a given Product (probably WL) - use the latest record 
 
   Comment on 3/17/2015 from Tony B. 
 
    "...I would contactenate the premiums and coverage amounts for the product type 
    and use the insured name of the most current policy by policy effective date." 
 
    By the use of the word contactenate Tony is referring to aggregation of Premium Amounts 
 
 
 
*******************************************************************/ 
SET @varLogMsg = 'QC #201534.1 - Consolidate Duplicated Spouse Records' 
 
-- Identify Spouse Records which are duplicates and are the oldest 
-- These records will be the group targeted for Error Code 97 
-- into temp table #t 
 
SELECT 
  Taxpayerid, 
  SourceProductID, 
  MAX(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate, 
  SourceSystemID 
 into #t 
FROM DataIOiMaxCustomVBViewV2 
WHERE mapJobID = @intJobID 
AND PolicyRelationshipCode = 'S' 
Group By TaxPayerID, SourceProductID, SourceSystemID 
Having COUNT(*) > 1 
 
-- Spouse Records from the above grouping, gather the lowest MemberID 
-- into temp table #t2 
-- These will be the oldest Demographic records 
 
SELECT 
  MAX(MemberID)as MemberID, 
  D.TaxPayerID, 
  D.OriginalPolicyEffectiveDate, 
  D.SourceSystemID 
  into #t2 
FROM DataIOiMaxCustomVBViewV2 D 
 inner join #t t 
    on t.TaxpayerID = d.TaxPayerID 
    and d.mapJobID = @intJobID 
    and d.PolicyRelationshipCode = 'S' 
    and d.OriginalPolicyEffectiveDate = t.OriginalPolicyEffectiveDate 
    and d.SourceSystemID = t.SourceSystemID 
GROUP BY d.TaxPayerID,  d.OriginalPolicyEffectiveDate, d.SourceSystemID 
 
 
-- Error out old duplicated records 
-- We have saved off the correct record into #t2 
-- set mapErrorCode = '0' to hold these 
 
UPDATE D 
SET mapErrorCode = '0' 
FROM DataIOiMaxCustomVBViewV2 D 
  INNER JOIN #t2 t 
    ON D.MemberID = t.MemberID 
    AND D.mapJobID = @intJobID 
    and D.PolicyRelationshipCode = 'S' 
    AND d.OriginalPolicyEffectiveDate = t.OriginalPolicyEffectiveDate 
    and d.SourceSystemID = t.SourceSystemID 
 and mapErrorCode IS NULL -- lsh 11/4/15 QC 204617 - Added so that we only update records that do not have a error code already set. 
 
 
-- Mark non-errored records in original #t 
-- as these are all older that the newest (to account for potentially having 3 or more policies 
-- on the same spouse) 
-- 
 
UPDATE D 
SET mapErrorCode = '97' 
from DataIOiMaxCustomVBViewV2 D 
  inner join #t t 
    on t.TaxpayerID = d.TaxpayerID 
    AND t.SourceSystemID = d.SourceSystemID 
where mapjobid = @intJobID 
and d.PolicyRelationshipCode = 'S' 
and d.mapErrorCode IS NULL 
 
 
 
-- Restore Error Code to NULL for earlier marked '0' 
 
UPDATE D 
SET mapErrorCode = NULL 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE mapjobid = @intJobID 
AND mapErrorCode = '0' 
 
-- Aggregate Sum of all Spouse Record billing fields into #t3 
 
SELECT 
 D.Taxpayerid, 
 SourceProductID, 
 ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount, 
 ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount, 
 ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount, 
 ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount 
 into #t3 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE D.mapJobID = @intJobID 
AND Taxpayerid in (SELECT TaxPayerID FROM #t2) 
AND SourceProductID = 'WL' 
AND D.PolicyRelationshipCode = 'S' 
GROUP BY D.Taxpayerid,SourceProductID 
 
 
-- Update the billing fields from #t3 into DataIOiMaxCustomVBViewV2 
 
UPDATE D 
SET   BillPremiumAmount_MemberProductLevel = ISNULL(t.BillPremiumAmount,d.BillPremiumAmount_MemberProductLevel), 
      MonthlyPremiumAmount_MemberProductLevel = ISNULL(t.MonthlyPremiumAmount,d.MonthlyPremiumAmount_MemberProductLevel), 
      AnnualPremiumAmount_MemberProductLevel = ISNULL(t.AnnualPremiumAmount,d.AnnualPremiumAmount_MemberProductLevel) , 
      PolicyBenefitAmount_MemberProductLevel = ISNULL(t.PolicyBenefitAmount,d.  PolicyBenefitAmount_MemberProductLevel) 
FROM #t3 t 
  inner join DataIOiMaxCustomVBViewV2 D 
    ON t.TaxPayerID = d.TaxPayerID 
    and t.SourceProductID = d.SourceProductID 
WHERE d.mapJobID = @intJobID 
and D.PolicyRelationshipCode = 'S' 
AND D.mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
 
drop table #t 
drop table #t2 
DROP TABLE #t3 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
   Error Out NOTAKs That Have Been Reported on Spouse record 
   duplicates not marked in above query 
*******************************************************************/ 
 
SET @varLogMsg = 'Error Out NOTAKs That Have Been Reported for duplicate spouse records and all children' 
 
UPDATE D 
SET mapErrorCode = '98' 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE mapJobID = @intJobID 
AND mapErrorCode IS NULL 
AND TerminationReasonCode = 'NOTAK' 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
select GroupConversionValue, PolicyRelationShipCode,TaxpayerID, Max(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate 
into #t4 
from DataIOiMaxCustomVBViewV2 
where mapjobid = @intJobID 
group by GroupConversionValue, PolicyRelationShipCode,TaxpayerID 
having COUNT(1) > 1 
 
update v 
set mapErrorCode = -10 
from DataIOiMaxCustomVBViewV2 v 
  inner join #t4 t 
    on  t.GroupConversionValue = v.GroupConversionValue 
    and t.PolicyRelationShipCode = v.PolicyRelationShipCode 
    and t.TaxpayerID = v.TaxpayerID 
where mapjobid = @intJobID 
 
update v 
set mapErrorCode = mapErrorCode + 10 
from  DataIOiMaxCustomVBViewV2 v 
 inner join #t4 t 
 on  t.OriginalPolicyEffectiveDate = v.OriginalPolicyEffectiveDate 
 and t.GroupConversionValue = v.GroupConversionValue 
 and t.PolicyRelationShipCode = v.PolicyRelationShipCode 
 and t.TaxpayerID = v.TaxpayerID 
where mapjobid = @intJobID 
 
update v 
set mapErrorCode = NULL 
from DataIOiMaxCustomVBViewV2 v 
where mapjobid = @intJobID 
and mapErrorCode = 0 
 
/* 
 
select SourceGroupID, PolicyRelationShipCode,TaxpayerID, Max(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate 
into #t4 
from DataIOiMaxCustomVBViewV2 
where mapjobid = @intJobID 
group by SourceGroupID, PolicyRelationShipCode,TaxpayerID 
having COUNT(1) > 1 
 
update v 
set mapErrorCode = -10 
from DataIOiMaxCustomVBViewV2 v 
  inner join #t4 t 
    on  t.SourceGroupID = v.sourceGroupID 
    and t.PolicyRelationShipCode = v.PolicyRelationShipCode 
    and t.TaxpayerID = v.TaxpayerID 
where mapjobid = @intJobID 
 
update v 
set mapErrorCode = mapErrorCode + 10 
from  DataIOiMaxCustomVBViewV2 v 
 inner join #t4 t 
 on  t.OriginalPolicyEffectiveDate = v.OriginalPolicyEffectiveDate 
 and t.SourceGroupID = v.sourceGroupID 
 and t.PolicyRelationShipCode = v.PolicyRelationShipCode 
 and t.TaxpayerID = v.TaxpayerID 
where mapjobid = @intJobID 
 
update v 
set mapErrorCode = NULL 
from DataIOiMaxCustomVBViewV2 v 
where mapjobid = @intJobID 
and mapErrorCode = 0 
 
*/ 
 
/****************************************************************** 
   Consolidate CoverageEffectiveDate at SSN-Product Level 
*******************************************************************/ 
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at SSN-Product Level Pass 2' 
 
UPDATE D 
SET CoverageEffectiveDate_SSNProductLevel = mxEffDt.dt 
FROM DataIOiMaxCustomVBViewV2 D 
 INNER JOIN 
  ( SELECT 
    GroupConversionValue, 
    TaxPayerID, 
    ProductID, 
    MAX(CASE WHEN PolicyStatusCode = 'NOTAK' 
     THEN 
      CASE WHEN OriginalPolicyEffectiveDate > ISNULL(PolicyStatusEffectiveDate, TerminationEffectiveDate) THEN PolicyApplicationSignedDate 
      ELSE OriginalPolicyEffectiveDate END 
     ELSE OriginalPolicyEffectiveDate END) as dt 
   FROM DataIOiMaxCustomVBViewV2 DW 
   WHERE mapJobID = @intJobID 
    AND mapErrorCode IS NULL 
   GROUP BY GroupConversionValue, TaxPayerID, ProductID) mxEffDt 
  ON D.GroupConversionValue = mxEffDt.GroupConversionValue 
  AND D.TaxPayerID = mxEffDt.TaxPayerID 
  AND D.ProductID = mxEffDt.ProductID 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 And CoverageEffectiveDate_SSNProductLevel Is Null
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
   Error Out Records for Coverage End Dates older than 90 days 
*******************************************************************/ 
SET @varLogMsg = 'Error Out Records for SSN Coverage End Dates older than 90 days Pass 2' 
 
UPDATE D 
SET mapErrorCode = 95 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 and D.CoverageEndDate_SSNProductLevel < dateadd(dd,-90,@dtRunDate) 
 
select @varLogMsg = @varLogMsg + convert(varchar(10),' - ') + convert(varchar(10),@@rowcount) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
   Error Out Records for Coverage End Dates older than 90 days 
*******************************************************************/ 
SET @varLogMsg = 'Error Out Records for Member Coverage End Dates older than 90 days Pass 2' 
 
UPDATE D 
SET mapErrorCode = 95 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE D.mapJobID = @intJobID 
 AND D.mapErrorCode IS NULL 
 and D.CoverageEndDate_MemberProductLevel < dateadd(dd,-90,@dtRunDate) 
 
select @varLogMsg = @varLogMsg + convert(varchar(10),' - ') + convert(varchar(10),@@rowcount) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 



/****************************************************************** 
  Populate DataIOiMaxSponsor 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxSponsorV2' 
 
INSERT INTO DataIOiMaxSponsorV2 ( 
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
 ,c.GroupConversionValue 
 ,GroupDescription 
 ,c.GroupConversionValue 
FROM DataIOiMaxCustomVBViewV2 c 
 INNER JOIN mapiMaxOutboundConfig oc 
  ON c.mapJobID = oc.mapJobID 
  AND c.GroupConversionValue = oc.GroupConversionValue 
WHERE c.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxContract 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxContractV2' 
 
INSERT INTO DataIOiMaxContractV2 ( 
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
 
 ,GroupConversionValue 
 ,TaxPayerID 
 ,TaxPayerID 
FROM DataIOiMaxCustomVBViewV2 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxMember 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxMemberV2' 
 
INSERT INTO DataIOiMaxMemberV2 ( 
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
 ,MemberSortOrder 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,'MEM'       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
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
 ,CASE PolicyRelationshipCode 
  WHEN 'E' THEN -3 
  WHEN 'C' THEN -1 
  WHEN 'S' THEN -2 
  END as MemberSortOrder 
FROM DataIOiMaxCustomVBViewV2 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
Order by MemberSortOrder ASC 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxMember - Include Subscribers for Spouse and/or 
  Child only coverages 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxMember - Include Subscribers for Spouse and/or Child only coverages' 
 
INSERT INTO DataIOiMaxMemberV2 ( 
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
 ,MemberSortOrder 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,'SP'       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,TaxPayerID 
 ,TaxPayerID 
 ,CASE WHEN OwnerFirstLineAddress = '' THEN NULL ELSE OwnerFirstLineAddress END 
 ,CASE WHEN OwnerSecondLineAddress = '' THEN NULL ELSE OwnerSecondLineAddress END 
 ,CASE WHEN OwnerCityName   = '' THEN NULL ELSE OwnerCityName END 
 ,CASE WHEN OwnerJurisdictionCode = '' THEN NULL ELSE OwnerJurisdictionCode END 
 ,CASE WHEN OwnerPostalCode  = '' THEN NULL ELSE RTRIM(OwnerPostalCode) END 
 ,OwnerFirstName 
 ,CASE WHEN OwnerMiddleName  = '' THEN NULL ELSE OwnerMiddleName END 
 ,OwnerLastName 
 ,'SUBSCRIBER' 
 ,TaxPayerID 
 ,NULL 
 ,NULL 
 ,-3  as MemberSortOrder-- Subscriber Sort Order Value 
FROM DataIOiMaxCustomVBViewV2 D 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 AND NOT EXISTS (SELECT 1 
   FROM DataIOiMaxMemberV2 
   WHERE mapJobID = D.mapJobID 
    AND ContractId = D.TaxPayerID 
    AND Relationship = 'SUBSCRIBER') 
 and OriginalPolicyEffectiveDate = ( 
                        select max(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate 
                        from #t4 t 
                        where t.TaxpayerID = d.TaxpayerID 
                        and t.GroupConversionValue = d.GroupConversionValue 
                        and d.PolicyRelationShipCode != 'E' 
                                          ) 
 
 
Order by MemberSortOrder ASC 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
/****************************************************************** 
  Populate DataIOiMaxBenefitV2 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxBenefitV2' 
 
INSERT INTO DataIOiMaxBenefitV2 ( 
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
 ,CoverageAmount 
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
 ,SourceProductID 
 ,d.ProductID 
 ,CASE 
 WHEN SourceProductID !='GCI' THEN 
     CASE 
  when SourceProductID in ('DISAB') then 'EEO' 
  when SourceProductID in ('ACC','CRITIL') and AllCancelled = 0 then 
   case 
    WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '0' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator='Y' AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='N') 
        THEN 'EEO' 
    WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='N') 
        THEN 'ESP' 
    WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='Y') 
        THEN 'ECH' 
    WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='Y') 
        THEN 'FAM' 
    WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' THEN 'SPO' 
    WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' THEN 'CHO' 
    WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' THEN 'SCH' 
   end 
  when SourceProductID in ('ACC','CRITIL') and AllCancelled = 1 then 
   case 
    WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '0' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator='Y' AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='N') 
        THEN 'EEO' 
    WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='N') 
        THEN 'ESP' 
    WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='Y') 
        THEN 'ECH' 
    WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' 
     or (vw.RiderIndicator='Y' 
      and 
       vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='Y') 
        THEN 'FAM' 
    WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' THEN 'SPO' 
    WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' THEN 'CHO' 
    WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' THEN 'SCH' 
   end 
  when SourceProductID in ('WL', 'TERM', 'UL') and AllCancelled = 0 then 
  CASE 
   WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '0' THEN 'EEO' 
   WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' THEN 'ESP' 
   WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' THEN 'ECH' 
   WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' THEN 'FAM' 
   WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' THEN 'SPO' 
   WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' THEN 'CHO' 
   WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' THEN 'SCH' 
  END 
  WHEN SourceProductID in ('WL', 'TERM', 'UL') and AllCancelled = 1 then 
  CASE 
   WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '0' THEN 'EEO' 
   WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' THEN 'ESP' 
   WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' THEN 'ECH' 
   WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' THEN 'FAM' 
   WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' THEN 'SPO' 
   WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' THEN 'CHO' 
   WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' THEN 'SCH' 
  END 
  ELSE 
  CASE 
   WHEN vw.RiderIndicator='Y' THEN 
   CASE 
    WHEN vw.EmployeeRiderIndicator='Y' AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='N' THEN 'EEO' 
    WHEN vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='N' THEN 'ESP' 
    WHEN vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='N' AND vw.ChildRiderIndicator='Y' THEN 'ECH' 
    WHEN vw.EmployeeRiderIndicator in ('N','Y') AND vw.SpouseRiderIndicator='Y' AND vw.ChildRiderIndicator='Y' THEN 'FAM' 
    END 
   ELSE 'EEO' 
   END 
 
     END 
 
            ELSE NULL 
  END 
 ,CASE WHEN d.PRODUCTID ='CRITI' THEN PolicyBenefitAmount_SSNProductLevel ELSE NULL END 
 
 ,CONVERT(VARCHAR, CoverageEffectiveDate_SSNProductLevel, 112) 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel = 'D' 
  THEN CONVERT(VARCHAR, CoverageEndDate_MemberProductLevel, 112) 
  END 
 ,0 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel <> 'D' 
  THEN AnnualPremiumAmount_SSNProductLevel 
  END 
 ,CASE 
  WHEN ChangeCode_MemberProductLevel <> 'D' 
  THEN AnnualPremiumAmount_SSNProductLevel 
  END 
FROM DataIOiMaxCustomVBViewV2 d 
 INNER JOIN vw_vb_product_rider_current_imax vw 
  ON d.mapJobID = vw.mapJobID 
  AND d.SourceGroupID = vw.SourceGroupID 
  AND d.SourcePolicyID = vw.SourcePolicyID 
 LEFT JOIN 
 ( 
  SELECT 
    GroupConversionValue 
   ,TaxPayerID 
   ,ProductID 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'E' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveEmployeePolicy 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'S' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveSpousePolicy 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'C' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveChildPolicy 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'E' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledEmployeePolicy 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'S' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledSpousePolicy 
   ,MAX(CASE WHEN PolicyRelationShipCode = 'C' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledChildPolicy 
   ,MAX(CASE WHEN ChangeCode_SSNProductLevel = 'D' THEN 1 ELSE 0 END) as AllCancelled 
  FROM DataIOiMaxCustomVBViewV2 
  WHERE mapJobID = @intJobID 
   AND mapErrorCode IS NULL 
  GROUP BY GroupConversionValue, TaxPayerID, ProductID 
 ) WL 
  ON d.GroupConversionValue = WL.GroupConversionValue 
  AND d.TaxPayerID = WL.TaxPayerID 
  AND d.ProductID = WL.ProductID 
WHERE d.mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
/****************************************************************** 
  Populate DataIOiMaxMember - Subscribers for Spouse and/or Child only coverages 
  where no member records added from SP rfecord type having no record in #t4 for Original Policy Effective Dates (multiples) 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxMember - Include Subscribers for Spouse and/or Child only coverages w/o multiple policy dates' 
 
INSERT INTO DataIOiMaxMemberV2 ( 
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
 ,MemberSortOrder 
) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,@intDirectionFlag    -- [mapDirectionFlag] 
 ,@intSystemID     -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,'Sub'       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 
 ,mem.ContractID 
 ,mem.ContractID 
 ,CASE WHEN D.OwnerFirstLineAddress = '' THEN NULL ELSE D.OwnerFirstLineAddress END 
 ,CASE WHEN D.OwnerSecondLineAddress = '' THEN NULL ELSE D.OwnerSecondLineAddress END 
 ,CASE WHEN D.OwnerCityName   = '' THEN NULL ELSE D.OwnerCityName END 
 ,CASE WHEN D.OwnerJurisdictionCode = '' THEN NULL ELSE D.OwnerJurisdictionCode END 
 ,CASE WHEN D.OwnerPostalCode  = '' THEN NULL ELSE RTRIM(D.OwnerPostalCode) END 
 ,D.OwnerFirstName 
 ,CASE WHEN D.OwnerMiddleName  = '' THEN NULL ELSE D.OwnerMiddleName END 
 ,D.OwnerLastName 
 ,'SUBSCRIBER' 
 ,D.TaxPayerID 
 ,NULL 
 ,NULL 
 ,-3  as MemberSortOrder-- Subscriber Sort Order Value 
FROM DataIOiMaxMemberV2 mem 
  INNER JOIN DataIOiMaxBenefitV2 ben 
    ON  mem.mapJobID = ben.mapJobID 
    AND mem.MemberId = ben.MemberId 
  INNER JOIN DataIOiMaxCustomVBViewV2 D 
    ON  D.mapJobID = mem.mapJobID 
    AND D.TaxPayerID = mem.ContractId 
WHERE mem.mapJobID = @intJobID 
AND mem.ContractId != ben.MemberID 
AND NOT EXISTS 
  ( 
    SELECT 1 
    FROM DataIOiMaxMemberV2 
    WHERE mapJobID = D.mapJobID 
    AND ContractId = D.TaxPayerID 
    AND Relationship = 'SUBSCRIBER' 
  ) 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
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
 ,(SELECT COUNT(*) FROM DataIOiMaxSponsorV2 WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) 
 ,(SELECT COUNT(*) FROM DataIOiMaxContractV2 WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) 
 ,@variMaxSenderID 
 ,CONVERT(VARCHAR, GETDATE(), 112) 
 ,CONVERT(VARCHAR, GETDATE(), 108) 
 ,@variMaxReceiverID 
 ,'UNUMPROVIDENT_EXT' 
 ,@variMaxUsageInd 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Populate DataIOiMaxSender 
*******************************************************************/ 
SET @varLogMsg = 'Populate DataIOiMaxSender' 
 
IF ((SELECT COUNT(*) FROM DataIOiMaxSponsorV2 WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) > 0) 
BEGIN 
 INSERT INTO DataIOiMaxSenderV2 ( 
   [mapJobID] 
  ,[mapJobRunLogID] 
  ,[mapDirectionFlag] 
  ,[mapSystemID] 
  ,[mapClientID] 
  ,[mapRecordType] 
  ,[mapActionCode] 
  ,[mapErrorCode] 
 
  ,[SenderId] 
  ,[InsurerName] 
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
 
  ,@intSenderID 
  ,'UNUM' 
END 
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
drop table #T4 
 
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
 
End

go
dba.stagetodbo
go
