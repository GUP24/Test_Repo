create procedure stage.sp_CustomTrackChange_BenefitFocus_Outbound_iMax
(
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)

AS

/******************************************************************
Purpose :	Performs custom track change logic for the iMax OB feed

Returns : 

Authors :	Jeremy Gannaway							11/25/2013

History:	Jeremy Gannaway			QC#	191351		06/14/2014
			-Removed MemberID mapping (this is now done in 
			 sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_iMax)
			-Added consolidation logic for new SSNProduct columns
			-Modified multiple iMaxBenefit mappings in support of
			 products that have dependents (i.e. Whole Life)
			-Added Populate DataIOiMaxMember section to always include 
			 the Subscriber member on the file, even if they have 
			 Spouse only or children only type coverage
			 
		Richard W Collins`		QC#	201534		04/15/2015
			- Fix added for duplicated spouse records 		 - QC 201534.1
			- Fix added to NOTAK logic for duplicated spouse records - QC 201534.2
			
6/7/2015 -     Richard W Collins               QC #203713 (IN394821)   06/07/2015
                Change benefit container as follows:
                Send Coverage Amount field in the benefit container for Critical Illness products only (GCI) 
                Send Coverage Level and only the Coverage Level field for all other products. 
                -- Deployed on 6/11/2015
			
9/2/15 -	Larry Huse - QC #203669 - Updated the logic that identified the coverage level for whole life.
				It now uses the same logic for all products, not exclusively whole life.

10/27/15	Larry Huse - QC #204617 - Added logic to exclude records where coverage end date is < 90 days from RunDate.
				Revised coverage level significantly for all products.

				Moved error code setting logic earlier in the process, so that the consolidated premiums and effective dates
				at the SSN-Product level are calculated only for the change records.
				
01/22/2016  Richard W Collins  - QC #205012
                Modification of Grouping to use GroupConversionValue
                Fix Locations #1 and #2

Notes:

*******************************************************************/

DECLARE @varLogMsg			varchar(500)
DECLARE @vcRegValue			varchar(255)
DECLARE @varSPName			varchar(200)
DECLARE @varMessage			varchar(200)

DECLARE @variMaxFileVersion	varchar(10)
DECLARE @variMaxReceiverID	varchar(20)
DECLARE @variMaxSenderID	varchar(20)
DECLARE @variMaxUsageInd	varchar(20)

DECLARE @intDirectionFlag	int = 0
DECLARE @intSystemID		int = 0
DECLARE @intSenderID		int = 1

declare @dtRunDate			datetime

/*
 DECLARE @intClientID		int
 DECLARE @intJobID			int
 DECLARE @intJobRunLogID	int
 DECLARE @intTestMode		int
 DECLARE @intAuditMode		int
 DECLARE @intTrackChanges	int

 SET  @intClientID		= 30000
 SET  @intJobID			= 3128
 SET  @intJobRunLogID	= -1
 SET  @intTestMode		= 0
 SET  @intAuditMode		= 0
 SET  @intTrackChanges	= 1
*/

BEGIN TRY
SET @varSPName = object_name(@@procid)

/******************************************************************
   Get Registry Values
*******************************************************************/
SET @varLogMsg = 'Get Registry Values'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'iMax_FileVersion',
							@vcRegValue OUTPUT 

SET @variMaxFileVersion = @vcRegValue

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'iMax_ReceiverID',
							@vcRegValue OUTPUT 

SET @variMaxReceiverID = @vcRegValue

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'iMax_SenderID',
							@vcRegValue OUTPUT 

SET @variMaxSenderID = @vcRegValue

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'iMax_UsageInd',
							@vcRegValue OUTPUT 

SET @variMaxUsageInd = @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
	Get Run Date
*******************************************************************/
SET @varLogMsg = 'Get Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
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
	WHEN AD.mapErrorCode IS NULL	THEN 98	--Last record was sent on file
	END
FROM DataIOiMaxCustomVBView D
	INNER JOIN ArchiveDataIOiMaxCustomVBView AD
		ON D.mapJobID = AD.mapJobID
		AND D.SourceGroupID = AD.SourceGroupID
		AND D.SourcePolicyID = AD.SourcePolicyID
WHERE D.mapJobID = @intJobID
	AND D.PolicyChangeCode = 'NT'

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Switch Grouping to GroupConversionValue Save into #tmpCov
*******************************************************************/
SET @varLogMsg = 'Save into #tmpCov'

SELECT DISTINCT vb.maprecordid, SourceGroupID, MemberID, vb.ProductID, oc.GroupConversionValue into #tmpCov
				FROM DataIOiMaxCustomVBView vb
				  INNER JOIN mapiMaxOutboundConfig oc
				    on oc.mapJobID = vb.mapJobID
				    and oc.ProductConversionValue = vb.ProductID
				    and oc.GroupID = vb.SourceGroupID
				WHERE vb.mapJobID = @intJobID


SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Switch Grouping to GroupConversionValue - Set SourceGroupID = GroupConversionValue in DataIOiMaxCustomVBView to force grouping by GroupConversionValue
*******************************************************************/
SET @varLogMsg = 'Set SourceGroupID = GroupConversionValue in DataIOiMaxCustomVBView to force grouping by GroupConversionValue'

UPDATE vb
set SourceGroupID = t.groupConversionValue
FROM DataIOiMaxCustomVBView vb
  inner join #tmpCov t
    on t.mapRecordID = vb.mapRecordID
WHERE vb.mapJobID = @intJobID

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)

drop table #tmpCov

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate ChangeCode 
*******************************************************************/
SET @varLogMsg = 'Consolidate Change Code at Member-Product Level'

SELECT DISTINCT SourceGroupID, MemberID, ProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeM
FROM DataIOiMaxCustomVBView
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeM (SourceGroupID, MemberID, ProductID)

UPDATE t
SET Change = 1
FROM #tmpCodeM t
	INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID
				FROM DataIOiMaxCustomVBView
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
				FROM DataIOiMaxCustomVBView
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
				FROM DataIOiMaxCustomVBView
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('T','D','W','NT')) D
		ON D.SourceGroupID = t.SourceGroupID
		AND D.MemberID = t.MemberID
		AND D.ProductID = t.ProductID

UPDATE t
SET NoChange = 1 
FROM #tmpCodeM t
	INNER JOIN (SELECT DISTINCT SourceGroupID, MemberID, ProductID
				FROM DataIOiMaxCustomVBView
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
FROM DataIOiMaxCustomVBView D
	INNER JOIN #tmpCodeM t
		ON D.SourceGroupID = t.SourceGroupID
		AND D.MemberID = t.MemberID
		AND D.ProductID = t.ProductID
WHERE D.mapJobID = @intJobID
	AND mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)

DROP TABLE #tmpCodeM

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate ChangeCode at SSN-Product Level
*******************************************************************/
SET @varLogMsg = 'Consolidate Change Code at SSN-Product Level'

SELECT DISTINCT SourceGroupID, TaxPayerID, MemberID, ProductID, SourceProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeS
FROM DataIOiMaxCustomVBView
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeS (SourceGroupID, TaxPayerID, ProductID)
CREATE NONCLUSTERED INDEX IDX_SourceProductID ON #tmpCodeS (SourceProductID)

UPDATE t
SET Change = 1
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID
				FROM DataIOiMaxCustomVBView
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
				FROM DataIOiMaxCustomVBView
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
				FROM DataIOiMaxCustomVBView
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('T','D','W','NT')) D
		ON D.SourceGroupID = t.SourceGroupID
		AND D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID

UPDATE t
SET NoChange = 1 
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT SourceGroupID, TaxPayerID, ProductID
				FROM DataIOiMaxCustomVBView
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('0')) D
		ON D.SourceGroupID = t.SourceGroupID
		AND D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		
/* lsh 11/3/15 - Added logic to identify MemberID's that have changes for a product.
We will need to flag that all tax payer's associated with that member has having changes.
This is only applicable to ACC, CRITIL, WL, TERM and UL.
*/

create table #MembersWithChanges
(
	MemberID		numeric(20,0),
	ProductID		varchar(30)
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
FROM DataIOiMaxCustomVBView D
	INNER JOIN #tmpCodeS t
		ON D.SourceGroupID = t.SourceGroupID
		AND D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
WHERE D.mapJobID = @intJobID
	AND mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)

DROP TABLE #tmpCodeS

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
   Error Out Records for Changes Only / Full 
*******************************************************************/
SET @varLogMsg = 'Error Out Records for Changes Only / Full'

IF EXISTS(	SELECT GroupID FROM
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
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
	(
		SELECT DISTINCT GroupConversionValue, ChangesOnly
		FROM mapiMaxOutboundConfig
		WHERE mapJobID = @intJobID
			AND Active = 1
	) oc
		ON D.SourceGroupID = oc.GroupConversionValue 
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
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
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT
				SourceGroupID,
				MemberID,
				ProductID,	
				ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL
				AND PolicyChangeCode NOT IN ('D','W','T','NT')
			GROUP BY SourceGroupID, MemberID, ProductID) PREM		
		ON D.SourceGroupID = PREM.SourceGroupID
		AND D.MemberID = PREM.MemberID
		AND D.ProductID = PREM.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate CoverageEffectiveDate at Member-Product Level
*******************************************************************/
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at Member-Product Level'

UPDATE D
SET CoverageEffectiveDate_MemberProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 
				SourceGroupID,
				MemberID,
				ProductID,	
				MAX(CASE WHEN PolicyStatusCode = 'NOTAK' 
					THEN 
						CASE WHEN OriginalPolicyEffectiveDate > ISNULL(PolicyStatusEffectiveDate, TerminationEffectiveDate) THEN PolicyApplicationSignedDate
						ELSE OriginalPolicyEffectiveDate END
					ELSE OriginalPolicyEffectiveDate END) as dt
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL				
			GROUP BY SourceGroupID, MemberID, ProductID) mxEffDt		
		ON D.SourceGroupID = mxEffDt.SourceGroupID
		AND D.MemberID = mxEffDt.MemberID
		AND D.ProductID = mxEffDt.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate CoverageEndDate at Member-Product Level
*******************************************************************/
SET @varLogMsg = 'Consolidate CoverageEndDate at Member-Product Level'

UPDATE D
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 
				SourceGroupID,
				MemberID,
				ProductID,	
				MAX(PolicyStatusEffectiveDate) as dt
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL				
			GROUP BY SourceGroupID, MemberID, ProductID) mxEffDt		
		ON D.SourceGroupID = mxEffDt.SourceGroupID
		AND	D.MemberID = mxEffDt.MemberID
		AND D.ProductID = mxEffDt.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL
	AND D.ChangeCode_MemberProductLevel = 'D'

UPDATE D
SET CoverageEndDate_MemberProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 
				SourceGroupID,
				MemberID,
				ProductID,	
				MAX(TerminationEffectiveDate) as dt
			FROM DataIOiMaxCustomVBView DW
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

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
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
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT
				SourceGroupID,
				TaxPayerID,
				ProductID,	
				ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
				ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL
				AND PolicyChangeCode NOT IN ('D','W','T','NT')
			GROUP BY SourceGroupID, TaxPayerID, ProductID) PREM		
		ON D.SourceGroupID = PREM.SourceGroupID
		AND D.TaxPayerID = PREM.TaxPayerID
		AND D.ProductID = PREM.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate CoverageEffectiveDate at SSN-Product Level
*******************************************************************/
SET @varLogMsg = 'Consolidate CoverageEffectiveDate at SSN-Product Level'

UPDATE D
SET CoverageEffectiveDate_SSNProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 
				SourceGroupID,
				TaxPayerID,
				ProductID,	
				MAX(CASE WHEN PolicyStatusCode = 'NOTAK' 
					THEN 
						CASE WHEN OriginalPolicyEffectiveDate > ISNULL(PolicyStatusEffectiveDate, TerminationEffectiveDate) THEN PolicyApplicationSignedDate
						ELSE OriginalPolicyEffectiveDate END
					ELSE OriginalPolicyEffectiveDate END) as dt
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL				
			GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt		
		ON D.SourceGroupID = mxEffDt.SourceGroupID
		AND D.TaxPayerID = mxEffDt.TaxPayerID
		AND D.ProductID = mxEffDt.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Consolidate CoverageEndDate at SSN-Product Level
*******************************************************************/
SET @varLogMsg = 'Consolidate CoverageEndDate at SSN-Product Level'

UPDATE D
SET CoverageEndDate_SSNProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 
				SourceGroupID,
				TaxPayerID,
				ProductID,	
				MAX(PolicyStatusEffectiveDate) as dt
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL				
			GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt		
		ON D.SourceGroupID = mxEffDt.SourceGroupID
		AND	D.TaxPayerID = mxEffDt.TaxPayerID
		AND D.ProductID = mxEffDt.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL
	AND D.ChangeCode_SSNProductLevel = 'D'

UPDATE D
SET CoverageEndDate_SSNProductLevel = mxEffDt.dt
FROM DataIOiMaxCustomVBView D
	INNER JOIN 
		(	SELECT 							
				SourceGroupID,
				TaxPayerID,
				ProductID,	
				MAX(TerminationEffectiveDate) as dt
			FROM DataIOiMaxCustomVBView DW
			WHERE mapJobID = @intJobID
				AND mapErrorCode IS NULL				
			GROUP BY SourceGroupID, TaxPayerID, ProductID) mxEffDt		
		ON D.SourceGroupID = mxEffDt.SourceGroupID
		AND	D.TaxPayerID = mxEffDt.TaxPayerID
		AND D.ProductID = mxEffDt.ProductID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL
	AND D.ChangeCode_SSNProductLevel = 'D'
	AND D.CoverageEndDate_SSNProductLevel IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/* lsh 10/27/15 - QC #204617 - Remove coverage end dates older than 90 days */

/******************************************************************
   Error Out Records for Coverage End Dates older than 90 days
*******************************************************************/
SET @varLogMsg = 'Error Out Records for Coverage End Dates older than 90 days'

UPDATE D
SET mapErrorCode = 95
FROM DataIOiMaxCustomVBView D
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL
	and D.CoverageEndDate_SSNProductLevel < dateadd(dd,-90,@dtRunDate)

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*
/******************************************************************
   Error Out Records for Coverage End Dates older than 90 days
*******************************************************************/
SET @varLogMsg = 'Error Out Records for Member Coverage End Dates older than 90 days'

UPDATE D
SET mapErrorCode = 95
FROM DataIOiMaxCustomVBView D
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL
	and D.CoverageEndDate_MemberProductLevel < dateadd(dd,-90,@dtRunDate)

select @varLogMsg = @varLogMsg + convert(varchar(10),' - ') + convert(varchar(10),@@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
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
  MAX(OriginalPolicyEffectiveDate) as OriginalPolicyEffectiveDate
 into #t
FROM DataIOiMaxCustomVBView
WHERE mapJobID = @intJobID
AND PolicyRelationshipCode = 'S'
Group By TaxPayerID, SourceProductID
Having COUNT(*) > 1

-- Spouse Records from the above grouping, gather the lowest MemberID
-- into temp table #t2
-- These will be the oldest Demographic records

SELECT 
  MAX(MemberID)as MemberID,
  D.TaxPayerID, 
  D.OriginalPolicyEffectiveDate 
  into #t2
FROM DataIOiMaxCustomVBView D
	inner join #t t
	   on t.TaxpayerID = d.TaxPayerID
	   and d.mapJobID = @intJobID 
	   and d.PolicyRelationshipCode = 'S'
	   and d.OriginalPolicyEffectiveDate = t.OriginalPolicyEffectiveDate
GROUP BY d.TaxPayerID,  d.OriginalPolicyEffectiveDate


-- Error out old duplicated records
-- We have saved off the correct record into #t2
-- set mapErrorCode = '0' to hold these

UPDATE D
SET mapErrorCode = '0'
FROM DataIOiMaxCustomVBView D
  INNER JOIN #t2 t
    ON D.MemberID = t.MemberID
    AND D.mapJobID = @intJobID 
    and D.PolicyRelationshipCode = 'S'
    AND d.OriginalPolicyEffectiveDate = t.OriginalPolicyEffectiveDate
	and mapErrorCode IS NULL -- lsh 11/4/15 QC 204617 - Added so that we only update records that do not have a error code already set.


-- Mark non-errored records in original #t
-- as these are all older that the newest (to account for potentially having 3 or more policies
-- on the same spouse)
-- 

UPDATE D
SET mapErrorCode = '97'
from DataIOiMaxCustomVBView D
where mapjobid = @intJobID 
and TaxpayerID in (select distinct taxpayerID from #t)
and PolicyRelationshipCode = 'S'
and mapErrorCode IS NULL


-- Restore Error Code to NULL for earlier marked '0'

UPDATE D
SET mapErrorCode = NULL
FROM DataIOiMaxCustomVBView D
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
FROM DataIOiMaxCustomVBView D
WHERE D.mapJobID = @intJobID
AND Taxpayerid in (SELECT TaxPayerID FROM #t2)
AND SourceProductID = 'WL'
AND D.PolicyRelationshipCode = 'S'
GROUP BY D.Taxpayerid,SourceProductID


-- Update the billing fields from #t3 into DataIOiMaxCustomVBView

UPDATE D
SET   BillPremiumAmount_MemberProductLevel = t.BillPremiumAmount,
      MonthlyPremiumAmount_MemberProductLevel = t.MonthlyPremiumAmount,
      AnnualPremiumAmount_MemberProductLevel = t.AnnualPremiumAmount,
      PolicyBenefitAmount_MemberProductLevel = t.PolicyBenefitAmount
FROM #t3 t
  inner join DataIOiMaxCustomVBView D
    ON t.TaxPayerID = d.TaxPayerID
    and t.SourceProductID = d.SourceProductID
WHERE d.mapJobID = @intJobID
and D.PolicyRelationshipCode = 'S'
AND D.mapErrorCode IS NULL



drop table #t
drop table #t2
DROP TABLE #t3

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
   QC# 201534.2

   Error Out NOTAKs That Have Been Reported on Spouse record
   duplicates not marked in above query
*******************************************************************/

SET @varLogMsg = 'QC# 201534.2 - Error Out NOTAKs That Have Been Reported for duplicate spouse records'

UPDATE D
SET mapErrorCode = '98'
FROM DataIOiMaxCustomVBView D
WHERE mapJobID = @intJobID
AND mapErrorCode IS NULL
and PolicyRelationshipCode = 'S'
AND TerminationReasonCode = 'NOTAK'

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxSponsor
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxSponsor'

INSERT INTO	DataIOiMaxSponsor (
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
	,[GroupIdentifier])
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
	,@intSenderID
	,VB.GroupID
	,VB.GroupDescription
	,VB.GroupConversionValue
FROM DataIOiMaxCustomVBView c
Inner Join (Select  mapJobId, GroupConversionValue, max (GroupId) As GroupId, max (GroupDescription) As GroupDescription From mapiMaxOutboundConfig Where mapJobID = @intJobID And  Active = 1 Group By mapJobId, GroupConversionValue) VB
	On	VB.mapJobID = c.mapJobID
	And	VB.GroupConversionValue = c.SourceGroupID
WHERE c.mapJobID = @intJobID
	AND mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxContract
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxContract'

INSERT INTO	DataIOiMaxContract (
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
	,[SubscriberID])
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
	,VB.GroupId
	,D.TaxPayerID
	,D.TaxPayerID
FROM DataIOiMaxCustomVBView D
Inner Join (Select  mapJobId, GroupConversionValue, max (GroupId) As GroupId From mapiMaxOutboundConfig Where mapJobID = @intJobID And  Active = 1 Group By mapJobId, GroupConversionValue) VB
	On	VB.mapJobID = D.mapJobID
	And	VB.GroupConversionValue = D.SourceGroupID
WHERE D.mapJobID = @intJobID
	AND D.mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxMember
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxMember'

INSERT INTO	DataIOiMaxMember (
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
	,BirthDate)
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
	,TaxPayerID
	,MemberID
	,CASE WHEN InsuredFirstLineAddress	= '' THEN NULL ELSE InsuredFirstLineAddress END
	,CASE WHEN InsuredSecondLineAddress = '' THEN NULL ELSE InsuredSecondLineAddress END
	,CASE WHEN InsuredCityName			= '' THEN NULL ELSE InsuredCityName END
	,CASE WHEN InsuredJurisdictionCode	= '' THEN NULL ELSE InsuredJurisdictionCode END
	,CASE WHEN InsuredPostalCode		= '' THEN NULL ELSE RTRIM(InsuredPostalCode) END
	,InsuredFirstName
	,CASE WHEN InsuredMiddleName		= '' THEN NULL ELSE InsuredMiddleName END
	,InsuredLastName
	,CASE PolicyRelationshipCode
		WHEN 'E' THEN 'SUBSCRIBER'
		WHEN 'C' THEN 'CHILD'
		WHEN 'S' THEN 'SPOUSE'
	 END
	,CASE 
		WHEN PolicyRelationshipCode = 'E' THEN TaxPayerID 
	 END
	,CASE WHEN InsuredGenderCode		= '' THEN NULL ELSE InsuredGenderCode END
	,CONVERT(VARCHAR, InsuredBirthDate, 112)
FROM DataIOiMaxCustomVBView
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxMember - Include Subscribers for Spouse and/or 
  Child only coverages
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxMember - Include Subscribers for Spouse and/or Child only coverages'

INSERT INTO	DataIOiMaxMember (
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
	,BirthDate)
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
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
FROM DataIOiMaxCustomVBView D
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL
	AND NOT EXISTS (SELECT 1 
					FROM DataIOiMaxMember
					WHERE mapJobID = D.mapJobID
						AND ContractId = D.TaxPayerID
						AND Relationship = 'SUBSCRIBER')

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxBenefit
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxBenefit'

SELECT DISTINCT
	D.MemberID,
	D.SourceProductID,
	Max (vw.RiderIndicator) As RiderIndicator,
	Max (vw.EmployeeRiderIndicator) As EmployeeRiderIndicator,
	Max (vw.SpouseRiderIndicator) As SpouseRiderIndicator,
	Max (vw.ChildRiderIndicator) As ChildRiderIndicator
Into #TmpRider
FROM DataIOiMaxCustomVBView d
Inner Join  mapiMaxOutboundConfig VB
	On VB.mapJobID = d.mapJobID
	And VB.GroupConversionValue = d.SourceGroupID
INNER JOIN vw_vb_product_rider_current_imax vw
	ON	d.mapJobID = vw.mapJobID
	AND VB.GroupID = vw.SourceGroupID
	AND d.SourcePolicyID = vw.SourcePolicyID
WHERE d.mapJobID = @intJobID
	AND mapErrorCode IS NULL
Group By D.MemberID, D.SourceProductID

INSERT INTO	DataIOiMaxBenefit (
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
	,MemberCost)
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
	,D.MemberID
	,'CH'
	,CASE WHEN ChangeCode_MemberProductLevel = 'D' THEN 0 ELSE 1 END
	,D.SourceProductID
	,d.ProductID
	,Case
		WHEN D.PRODUCTID ='CRITI' THEN Null
		when D.SourceProductID in ('WL', 'TERM', 'UL') and AllCancelled = 0 then
		CASE 
			WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '0' THEN 'EEO'
			WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' THEN 'ESP'
			WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' THEN 'ECH'
			WHEN WL.ActiveEmployeePolicy = '1' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' THEN 'FAM'
			WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '0' THEN 'SPO'
			WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '0' AND WL.ActiveChildPolicy = '1' THEN 'CHO'
			WHEN WL.ActiveEmployeePolicy = '0' AND WL.ActiveSpousePolicy = '1' AND WL.ActiveChildPolicy = '1' THEN 'SCH'
		END	
		WHEN D.SourceProductID in ('WL', 'TERM', 'UL') and AllCancelled = 1 then
		CASE 
			WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '0' THEN 'EEO'
			WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' THEN 'ESP'
			WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' THEN 'ECH'
			WHEN WL.CancelledEmployeePolicy = '1' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' THEN 'FAM'
			WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '0' THEN 'SPO'
			WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '0' AND WL.CancelledChildPolicy = '1' THEN 'CHO'
			WHEN WL.CancelledEmployeePolicy = '0' AND WL.CancelledSpousePolicy = '1' AND WL.CancelledChildPolicy = '1' THEN 'SCH'
		END
		Else Coalesce (Tier.TierCode, TierDel.TierCode,'EEO')
	End
	,CASE WHEN d.PRODUCTID ='CRITI' THEN PolicyBenefitAmount_MemberProductLevel ELSE NULL END
	,CONVERT(VARCHAR, CoverageEffectiveDate_MemberProductLevel, 112)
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
FROM DataIOiMaxCustomVBView d
INNER JOIN #TmpRider vw
	ON	vw.MemberID = d.MemberID
	AND vw.SourceProductID = d.SourceProductID
LEFT JOIN 
	(
		SELECT 
			 SourceGroupID
			,TaxPayerID
			,ProductID
			,MAX(CASE WHEN PolicyRelationShipCode = 'E' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveEmployeePolicy
			,MAX(CASE WHEN PolicyRelationShipCode = 'S' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveSpousePolicy
			,MAX(CASE WHEN PolicyRelationShipCode = 'C' AND ChangeCode_MemberProductLevel <> 'D' THEN '1' ELSE '0' END) as ActiveChildPolicy
			,MAX(CASE WHEN PolicyRelationShipCode = 'E' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledEmployeePolicy
			,MAX(CASE WHEN PolicyRelationShipCode = 'S' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledSpousePolicy
			,MAX(CASE WHEN PolicyRelationShipCode = 'C' AND ChangeCode_MemberProductLevel = 'D' THEN '1' ELSE '0' END) as CancelledChildPolicy
			,MAX(CASE WHEN ChangeCode_SSNProductLevel = 'D' THEN 1 ELSE 0 END) as AllCancelled
		FROM DataIOiMaxCustomVBView 
		WHERE mapJobID = @intJobID
			AND mapErrorCode IS NULL
		GROUP BY SourceGroupID, TaxPayerID, ProductID
	) WL
		ON d.SourceGroupID = WL.SourceGroupID
		AND d.TaxPayerID = WL.TaxPayerID
		AND d.ProductID = WL.ProductID
Left Join (Select
				TaxPayerID,
				ProductID,
				Case
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '0' Then 'EEO'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '0' Then 'ESP'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '1' Then 'ECH'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '1' Then 'FAM'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '1' Then 'SCH'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '0' Then 'SPO'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '1' Then 'CHO'
				End As TierCode
			 From (Select
						TaxPayerID,
						ProductID, 
						Max (Case When DependentTypeCode = 'I' Then 1 Else 0 End) As EmployeeRiderIndicator,
						Max (Case When DependentTypeCode = 'S' Then 1 Else 0 End) As SpouseRiderIndicator,
						Max (Case When DependentTypeCode = 'C' Then 1 Else 0 End) As ChildRiderIndicator
					From DataIOPolicyCurrentDependents
					Where mapJobID = @intJobID
					And IsNull (CoverageTerminationDate,GetDate()) >= GetDate() 
					AND ProductID not in ('WHOLE LIFE','VWB-STD')
					Group By TaxPayerID, ProductID) R2) Tier
	On	Tier.TaxPayerID = D.TaxPayerID
	And Tier.ProductID = D.ProductID
	And IsNull (D.ChangeCode_MemberProductLevel,'') <> 'D'
Left Join (Select
				TaxPayerID,
				ProductID,
				Case
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '0' Then 'EEO'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '0' Then 'ESP'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '1' Then 'ECH'
					When R2.EmployeeRiderIndicator = '1' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '1' Then 'FAM'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '1' Then 'SCH'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '1' AND R2.ChildRiderIndicator = '0' Then 'SPO'
					When R2.EmployeeRiderIndicator = '0' AND R2.SpouseRiderIndicator = '0' AND R2.ChildRiderIndicator = '1' Then 'CHO'
				End As TierCode
			 From (Select
						TaxPayerID,
						ProductID, 
						Max (Case When DependentTypeCode = 'I' Then 1 Else 0 End) As EmployeeRiderIndicator,
						Max (Case When DependentTypeCode = 'S' Then 1 Else 0 End) As SpouseRiderIndicator,
						Max (Case When DependentTypeCode = 'C' Then 1 Else 0 End) As ChildRiderIndicator
					From DataIOPolicyCurrentDependents
					Where mapJobID = @intJobID
					AND ProductID not in ('WHOLE LIFE','VWB-STD')
					Group By TaxPayerID, ProductID) R2) TierDel
	On	TierDel.TaxPayerID = D.TaxPayerID
	And TierDel.ProductID = D.ProductID
--	And D.ChangeCode_MemberProductLevel = 'D'
WHERE d.mapJobID = @intJobID
	AND mapErrorCode IS NULL

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxFileMetaData
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxFileMetaData'

INSERT INTO	DataIOiMaxFileMetaData (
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
	,UsageInd)
SELECT DISTINCT
	 @intJobID						-- [mapJobID]
	,@intJobRunLogID				-- [mapJobRunLogID]
	,@intDirectionFlag				-- [mapDirectionFlag]
	,@intSystemID					-- [mapSystemID]
	,@intClientID					-- [mapClientID]
	,NULL							-- [mapRecordType]
	,NULL							-- [mapActionCode]
	,NULL							-- [mapErrorCode]
	,@variMaxFileVersion
	,(SELECT COUNT(*) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL)
	,(SELECT COUNT(*) FROM DataIOiMaxContract WHERE mapJobID = @intJobID AND mapErrorCode IS NULL)
	,@variMaxSenderID
	,CONVERT(VARCHAR, GETDATE(), 112)
	,CONVERT(VARCHAR, GETDATE(), 108)
	,@variMaxReceiverID
	,'UNUMPROVIDENT_EXT'
	,@variMaxUsageInd

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxSender
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxSender'

IF ((SELECT COUNT(*) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) > 0)
BEGIN
	INSERT INTO	DataIOiMaxSender (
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
		 @intJobID						-- [mapJobID]
		,@intJobRunLogID				-- [mapJobRunLogID]
		,@intDirectionFlag				-- [mapDirectionFlag]
		,@intSystemID					-- [mapSystemID]
		,@intClientID					-- [mapClientID]
		,NULL							-- [mapRecordType]
		,NULL							-- [mapActionCode]
		,NULL							-- [mapErrorCode]

		,@intSenderID
		,'UNUM'
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@rowcount)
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
