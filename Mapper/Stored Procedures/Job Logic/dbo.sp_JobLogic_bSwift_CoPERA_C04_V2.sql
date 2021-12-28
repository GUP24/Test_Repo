CREATE PROCEDURE stage.sp_JobLogic_bSwift_CoPERA_C04_V2
(
	@intJobID int,
	@intClientID int
)

AS

/******************************************************************
Purpose :	This proc will perform logic for the CoPERA C04
Inputs  :   mapJobsID, mapEmployersID
Returns :   
Authors	:	Jeremy Gannaway		01/24/2013
History	:	Jeremy Gannaway		09/18/2013		QC# 182014
			-Added code to populate new columns in CarCamperaC04ScratchLookup
			-Added code (3) to mark a new error condition
			-Removed commented out code
			
			Jeremy Gannaway		11/14/2013
			-Added index rebuilds
			-Added logic to error out active coverages with a 0 ChoiceAmt1
			
			Jeremy Gannaway		01/31/2014		QC# 188887
			-Added logic to not error out some coverages with a 0 ChoiceAmt1
			
			Jeremy Gannaway		03/13/2014		SR# SR647700 
			-Modified logic under "Error Out Duplicate Pending Records 
			 - code 97" section
			
			Jeremy Gannaway		04/10/2014		QC# 191601
			-Added logic under "Set CoverageEndDate in APCS for Terminated EEs"
			
			-Richard Collins    03/21/2016      QC #204842
			Added logic to include all records in CarCamperaC04ScratchLookup regardless of current
			coverage or not (inner joins) and replaced carCoPERAC04PlanMap with carCoPERAC04PlanMapAll
			
			Added joins for mapJobID from CarCamperaC04ScratchLookupAll and carCoPERAC04PlanMapAll
			
			
			
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@intJobRunLogID		int
DECLARE @varLogMsg			varchar(255)
DECLARE	@vcRegValue			varchar(255)
DECLARE @intTestMode   int = 0

SET @varSPName = 'sp_JobLogic_bSwift_CoPERA_C04'

BEGIN TRY

/******************************************************************
 QC #204842
  Save Test Mode into @intTestMode
*******************************************************************/

SET @varLogMsg = 'QC #204842 - Save Test Mode into @intTestMode'   

SELECT @intTestMode = TestMode
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 QC #204842
  End Save Test Mode into @intTestMode
*******************************************************************/


/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Error Out People Not in Campera - code 99
*******************************************************************/
SET @varLogMsg = 'Error Out People Not in Campera - code 99'   

UPDATE ME
SET mapErrorCode = 99
FROM DataIOMember ME
	LEFT JOIN PersonsCampus PC
		ON ME.mapJobID = PC.mapJobsID
		AND ME.SSN = PC.SSN
WHERE ME.mapJobID = @intJobID
	AND PC.PersonsID IS NULL

UPDATE MC
SET mapErrorCode = 99
FROM DataIOMember ME
	INNER JOIN DataIOMemberCoverage MC
		ON ME.mapJobID = MC.mapJobID
		AND ME.MemberID = MC.MemberID
WHERE ME.mapJobID = @intJobID
	AND ME.mapErrorCode = 99

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Error Out bSwift Data Exceptions - code 98
*******************************************************************/
SET @varLogMsg = 'Error Out bSwift Data Exceptions - code 98'   

UPDATE MC
SET mapErrorCode = 98
FROM DataIOMemberCoverage MC
	INNER JOIN DataIOMember ME
		ON MC.mapJobID = ME.mapJobID
		AND MC.MemberID = ME.MemberID
WHERE MC.mapJobID = @intJobID
	AND MC.CoverageEndDate IS NULL
	AND ME.EmploymentStatusCode = '0'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Error Out Duplicate Pending Records - code 97
*******************************************************************/
SET @varLogMsg = 'Error Out Duplicate Pending Records - code 97'   

;WITH DUPS AS
(
	SELECT EnrollID, mapErrorCode, RANK() Over (Partition By MemberID, PlanID, PendingCoverageFlag Order By CoverageChangeDate Desc) r
	FROM DataIOMemberCoverage
	WHERE mapJobID = @intJobID
		AND mapErrorCode IS NULL
)
UPDATE DUPS
SET mapErrorCode = 97
WHERE r > 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Error Out Active Coverages With A 0 ChoiceAmt1 - code 96
*******************************************************************/
SET @varLogMsg = 'Error Out Active Coverages With A 0 ChoiceAmt1 - code 96'

UPDATE MC
SET mapErrorCode = 96
FROM DataIOMemberCoverage MC
WHERE mapJobID = @intJobID
	AND CONVERT(DATE, ISNULL(CoverageEndDate,'12/31/9999')) > CONVERT(DATE, GETDATE())
	AND ISNULL(CAST(ChoiceAmt1 AS DECIMAL(10,2)),0) = 0
	
--Clear error code for Pending1 records that have Pending0 and/or Pending2 records
UPDATE MC
SET mapErrorCode = NULL
FROM DataIOMemberCoverage MC
WHERE mapJobID = @intJobID
	AND mapErrorCode = 96
	AND PendingCoverageFlag = 1
	AND EXISTS 
	(
		SELECT 1 
		FROM DataIOMemberCoverage 
		WHERE mapJobId = @intJobID
			AND MemberID = MC.MemberID
			AND PlanID = MC.PlanID
			AND PendingCoverageFlag <> 1
			AND ISNULL(mapErrorCode, 0) <> 96
	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  bSwift to Campera Plan Mapping
  
  QC #204842.1 - replaced carCoPERAC04PlanMap with carCoPERAC04PlanMapAll
               - removed truncation 
               - changed join to MC to Left join vs inner join
*******************************************************************/
SET @varLogMsg = 'bSwift to Campera Plan Mapping'

--TRUNCATE TABLE carCoPERAC04PlanMap
DELETE FROM carCoPERAC04PlanMapAll
WHERE mapJobID = @intJobID

INSERT INTO carCoPERAC04PlanMapAll (mapJobID, EnrollID, ProductsID, OptionsID)
SELECT DISTINCT
    @intJobID,
	EnrollID,
	CASE
		WHEN PlanID IN (77661, 92553) THEN 1245
		WHEN PlanID = 77666 THEN 1250
		WHEN PlanID = 77667 THEN 1251
		WHEN PlanID = 77668 THEN 2635
		WHEN PlanID = 77669 THEN 2636
	END,
	CASE
		WHEN PlanID IN (77661, 92553) AND ISNULL(CAST(ChoiceAmt1 AS DECIMAL(10,2)),0) = 1 THEN 5058
		WHEN PlanID IN (77661, 92553) AND ISNULL(CAST(ChoiceAmt1 AS DECIMAL(10,2)),0) = 2 THEN 5059
		WHEN PlanID IN (77661, 92553) AND ISNULL(CAST(ChoiceAmt1 AS DECIMAL(10,2)),0) = 3 THEN 5060
		WHEN PlanID IN (77661, 92553) AND ISNULL(CAST(ChoiceAmt1 AS DECIMAL(10,2)),0) = 4 THEN 5061		
		WHEN PlanID = 77666 THEN 5071
		WHEN PlanID = 77667 THEN 5073
		WHEN PlanID = 77668 THEN 9924
		WHEN PlanID = 77669 THEN 9925
	END
FROM DataIOMemberCoverage MC
	LEFT JOIN DataIOMember ME
--	INNER JOIN DataIOMember ME	
		ON MC.mapJobID = ME.mapJobID
		AND MC.MemberID = ME.MemberID
WHERE MC.mapJobID = @intJobID



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   QC #204842.1 END
*******************************************************************/



/******************************************************************
  Populate Lookup Table
  
   QC #204842.2  - replaced CarCamperaC04ScratchLookup with CarCamperaC04ScratchLookupAll
                 - removed truncation 
                 - changed join to MC to Left join vs inner join
*******************************************************************/
SET @varLogMsg = 'Populate Lookup Table - Basic Info'

DELETE FROM CarCamperaC04ScratchLookupAll
WHERE mapJobID = @intJobID

INSERT INTO CarCamperaC04ScratchLookupAll 
(
    mapJobID,
	SSN,
	MemberID,
	PersonsID,
	PlanID,
	ProductsID,
	EmploymentStatusCode,
	TerminationDate)
SELECT DISTINCT
    @intJobID,
	ME.SSN,
	ME.MemberID,
	PC.PersonsID,
	MC.PlanID,
	P.ProductsID,
	EmploymentStatusCode,
	ME.TerminationDate
FROM DataIOMember ME
	--INNER JOIN DataIOMemberCoverage MC
	LEFT JOIN DataIOMemberCoverage MC
		ON MC.mapJobID = ME.mapJobID
		AND MC.MemberID = ME.MemberID
	LEFT JOIN carCoPERAC04PlanMap P
		ON MC.EnrollID = P.EnrollID
	INNER JOIN PersonsCampus PC
		ON ME.mapJobID = PC.mapJobsID
		AND ME.SSN = PC.SSN
WHERE ME.mapJobID = @intJobID
	--AND P.ProductsID IS NOT NULL
/******************************************************************
   QC #204842.2 END
*******************************************************************/

UPDATE C
SET TerminationReason = AI.TerminationReason
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN DataIOMemberAdditionalInfo AI
		ON C.MemberID = AI.MemberID
		AND C.mapJobID = AI.mapJobID
WHERE AI.mapJobID = @intJobID
	AND C.EmploymentStatusCode = '0'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET @varLogMsg = 'Populate Lookup Table - bSwift Coverages'

UPDATE C
SET Pending0EnrollID = MC.EnrollID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN DataIOMemberCoverage MC
		ON C.MemberID = MC.MemberID
		AND C.PlanID = MC.PlanID
		AND C.mapJobID = MC.mapJobID
WHERE MC.mapJobID = @intJobID
	AND MC.PendingCoverageFlag = 0
	AND MC.mapErrorCode IS NULL

UPDATE C
SET Pending1EnrollID = MC.EnrollID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN DataIOMemberCoverage MC
		ON C.MemberID = MC.MemberID
		AND C.PlanID = MC.PlanID
		AND C.mapJobID = MC.mapJobID
WHERE MC.mapJobID = @intJobID
	AND MC.PendingCoverageFlag = 1
	AND MC.mapErrorCode IS NULL
	
UPDATE C
SET Pending2EnrollID = MC.EnrollID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN DataIOMemberCoverage MC
		ON C.MemberID = MC.MemberID
		AND C.PlanID = MC.PlanID
		AND C.mapJobID = MC.mapJobID
WHERE MC.mapJobID = @intJobID
	AND MC.PendingCoverageFlag = 2
	AND MC.mapErrorCode IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET @varLogMsg = 'Populate Lookup Table - Campera Coverages'

UPDATE C
SET PersonsCoverageID = PC.PersonsCoverageID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN PersonCoverageCampus PC
		ON PC.PersonsID = C.PersonsID
		AND PC.ProductsID = C.ProductsID
		AND PC.mapJobsID = C.mapJobID
WHERE PC.mapJobsID = @intJobID	

UPDATE C
SET AppPersonRecordID = PC.AppPersonRecordID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN AppPersonCoverageCampus PC
		ON PC.PersonsID = C.PersonsID
		AND PC.ProductsID = C.ProductsID
		AND PC.mapJobsID = C.mapJobID
WHERE PC.mapJobsID = @intJobID	

UPDATE C
SET PendingPersRecordID = PC.PendingPersRecordID
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN PendingPersCoverageCampus PC
		ON PC.PersonsID = C.PersonsID
		AND PC.ProductsID = C.ProductsID
		AND PC.mapJobsID = C.mapJobID
WHERE PC.mapJobsID = @intJobID	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Prepare Indexes For Dynamic Mapping
*******************************************************************/
SET @varLogMsg = 'Prepare Indexes For Dynamic Mapping'

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'IX_PersonCoverageCampus' AND object_id = OBJECT_ID('PersonCoverageCampus'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_PersonCoverageCampus ON PersonCoverageCampus 
    (mapJobsID, PersonsCoverageID) INCLUDE (Volume) WITH (ONLINE = ON)
END
ELSE
BEGIN
	ALTER INDEX IX_PersonCoverageCampus ON PersonCoverageCampus REBUILD WITH (ONLINE = ON)
END

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'IX_CarCamperaC04ScratchLookupAll' AND object_id = OBJECT_ID('CarCamperaC04ScratchLookupAll'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_CarCamperaC04ScratchLookupAll ON CarCamperaC04ScratchLookupAll (Pending0EnrollID,PersonsCoverageID)
	INCLUDE (PersonsID,AppPersonRecordID,EmploymentStatusCode,Pending1EnrollID,Pending2EnrollID) WITH (ONLINE = ON)
END
ELSE
BEGIN
	ALTER INDEX IX_CarCamperaC04ScratchLookupAll ON CarCamperaC04ScratchLookupAll REBUILD WITH (ONLINE = ON)
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Dynamic Mapping
*******************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

DELETE FROM PersonCoverageSync WHERE mapJobsID = @intJobID
DELETE FROM AppPersonCoverageSync WHERE mapJobsID = @intJobID
DELETE FROM PendingPersCoverageSync WHERE mapJobsID = @intJobID

EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, 1, @intJobRunLogID, 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


--QC #204842


SET @varLogMsg = 'sp_JobLogic_bSwift_CoPERA_C04_StaticMapping_US1-2'

-- TODO: REMOVE THIS CODING AND REPLACE WITH DYNAMIC MAPPING 
-- (REPLACE MAPPING FOR [1][4] AppPersonCoverageSync - Rejects - NNN AND
--  [1][4] PendingPersCoverageSync - Rejects - NNN)

EXEC [sp_JobLogic_bSwift_CoPERA_C04_StaticMapping_US1-2]


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

--END QC #204842

/******************************************************************
  Add Missing PersonsCoverageIDs 
*******************************************************************/
SET @varLogMsg = 'Add Missing PersonsCoverageIDs'

UPDATE PPCS
SET PersonsCoverageID = PPCC.PersonsCoverageID
FROM PendingPersCoverageSync PPCS
	INNER JOIN PendingPersCoverageCampus PPCC
		ON PPCS.mapJobsID = PPCC.mapJobsID
		AND PPCS.PendingPersRecordID = PPCC.PendingPersRecordID
WHERE PPCS.mapJobsID = @intJobID
	AND PPCS.PersonsCoverageID = 0

UPDATE APCS
SET PersonsCoverageID = APCC.PersonsCoverageID
FROM AppPersonCoverageSync APCS
	INNER JOIN AppPersonCoverageCampus APCC
		ON APCS.mapJobsID = APCC.mapJobsID
		AND APCS.AppPersonRecordID = APCC.AppPersonRecordID
WHERE APCS.mapJobsID = @intJobID
	AND APCS.PersonsCoverageID = 0

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Mark Records To Insert
*******************************************************************/
SET @varLogMsg = 'Mark Records To Insert'

UPDATE PPCS
SET ChangeFlag = 'I'
FROM PendingPersCoverageSync PPCS
WHERE PPCS.mapJobsID = @intJobID
	AND PPCS.PendingPersRecordID = 0
	AND PPCS.ChangeFlag IS NULL
	
UPDATE APCS
SET ChangeFlag = 'I'
FROM AppPersonCoverageSync APCS
WHERE APCS.mapJobsID = @intJobID
	AND APCS.AppPersonRecordID = 0
	AND APCS.ChangeFlag IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
  Mark Records To Be Updated - PendingPersCoverage
*******************************************************************/
SET @varLogMsg = 'Mark Records To Be Updated - PendingPersCoverage'

UPDATE PPCS
SET ChangeFlag = 'U'
FROM PendingPersCoverageSync PPCS
	INNER JOIN (SELECT
					 PendingPersRecordID 
					,CoverageBeginDate
					,CoverageChangeDate
					,CoverageCostChangeDate
					,EventDate
					,PayPeriodCostPost
					,MonthlyPremium
					,Volume
					,eeApprovalFlagID
					,RejectionReason
				FROM PendingPersCoverageSync 
				WHERE mapJobsID = @intJobID
					AND PendingPersRecordID <> 0
					
				EXCEPT

				SELECT 
					 PendingPersRecordID 
					,CoverageBeginDate
					,CoverageChangeDate
					,CoverageCostChangeDate
					,EventDate
					,PayPeriodCostPost
					,MonthlyPremium
					,Volume
					,eeApprovalFlagID
					,RejectionReason
				FROM PendingPersCoverageCampus
				WHERE mapJobsID = @intJobID) CHGS	
		ON PPCS.PendingPersRecordID = CHGS.PendingPersRecordID
WHERE PPCS.mapJobsID = @intJobID
	AND PPCS.ChangeFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Mark Records To Be Updated - AppPersonCoverage
*******************************************************************/
SET @varLogMsg = 'Mark Records To Be Updated - AppPersonCoverage'

UPDATE APCS
SET ChangeFlag = 'U'
FROM AppPersonCoverageSync APCS
	INNER JOIN (SELECT
					 AppPersonRecordID 
					,PersonsCoverageID
					,CoverageBeginDate
					,CoverageChangeDate
					,CoverageEndDate
					,CoverageCostChangeDate
					,EventDate
					,PayPeriodCostPost
					,MonthlyCostPost
					,MonthlyPremium
					,Volume
					,eeApprovalFlagID
				FROM AppPersonCoverageSync 
				WHERE mapJobsID = @intJobID
					AND AppPersonRecordID <> 0
					
				EXCEPT

				SELECT 
					 AppPersonRecordID 
					,PersonsCoverageID
					,CoverageBeginDate
					,CoverageChangeDate
					,CoverageEndDate
					,CoverageCostChangeDate
					,EventDate
					,PayPeriodCostPost
					,MonthlyCostPost
					,MonthlyPremium
					,Volume
					,eeApprovalFlagID
				FROM AppPersonCoverageCampus
				WHERE mapJobsID = @intJobID) CHGS	
		ON APCS.AppPersonRecordID = CHGS.AppPersonRecordID
WHERE APCS.mapJobsID = @intJobID
	AND APCS.ChangeFlag IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 Create Opt-Out Records
*******************************************************************/
SET @varLogMsg = 'Create Opt-Out Records'

INSERT INTO AppPersonCoverageSync
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,AppPersonRecordID
	,PersonsCoverageID
	,PersonsID
	,ProductsID
	,OptionsID
	,EmployersID
	,eeCoverageLevelsID
	,CoverageBeginDate
	,CoverageChangeDate
	,CoverageCostChangeDate
	,eeElectionTypeID
	,eeEventID
	,EventDate
	,EstPCP1Patient
	,EstPCP2Patient
	,AssignmentDate
	,PayPeriodCostPre
	,PayPeriodCostPost
	,GoalAmount
	,MonthlyCostPre
	,MonthlyCostPost
	,MonthlyPremium
	,Volume
	,eeApprovalFlagID
	,Rate
	,RatePer
	,PendingFlag
	,SaveOrder
	,TaxFlag
	,DataChangeDate
	,AuditLogonID
	,Credits
	,OriginalVolume
	,VolumeAge
	,ChangeFlag
)
SELECT
	 @intClientID
	,@intJobID
	,@intJobRunLogID
	,0
	,0
	,PersonsID
	,ProductsID
	,CASE 
		WHEN ProductsID = 1245 THEN 5062
		WHEN ProductsID = 1250 THEN 5072
		WHEN ProductsID = 1251 THEN 5074
	 END
	,68
	,0
	,DATEADD(dd, 7, CONVERT(DATE, GETDATE()))
	,DATEADD(dd, 7, CONVERT(DATE, GETDATE()))
	,DATEADD(dd, 7, CONVERT(DATE, GETDATE()))
	,18
	,83
	,CoverageEndDate
	,0
	,0
	,GETDATE()
	,0
	,0
	,0
	,0
	,0
	,0
	,0
	,1
	,0
	,0
	,0
	,1
	,0
	,GETDATE()
	,-99
	,0
	,0
	,0
	,'IO'
FROM	
(SELECT *, RANK() OVER (Partition By ProductsID, PersonsID Order By TableName Desc) as rnk FROM
	(
		SELECT APC.ProductsID, APC.PersonsID, CoverageEndDate, 'APC' as TableName
		FROM AppPersonCoverageSync APC
			INNER JOIN CarCamperaC04ScratchLookupAll C
				ON APC.AppPersonRecordID = C.AppPersonRecordID
				AND C.mapJobID = @intJobID
		WHERE mapJobsID = @intJobID
			AND ChangeFlag = 'UT'
			AND C.EmploymentStatusCode IN ('1','3')
			AND APC.ProductsID IN (1245, 1250, 1251)
			AND APC.OptionsID NOT IN (5062, 5072, 5074)
		UNION
		SELECT PC.ProductsID, PC.PersonsID, CoverageEndDate, 'PC' as TableName
		FROM PersonCoverageSync PC
			INNER JOIN CarCamperaC04ScratchLookupAll C
				ON PC.PersonsCoverageID = C.PersonsCoverageID
				AND C.mapJobID = @intJobID
		WHERE mapJobsID = @intJobID
			AND ChangeFlag = 'UT'
			AND C.EmploymentStatusCode != '0'
			AND PC.ProductsID IN (1245, 1250, 1251)
			AND PC.OptionsID NOT IN (5062, 5072, 5074)
	) t1
) t2
WHERE t2.rnk = 1

--If APC records exist that correlate (same person/product) to the Opt
--outs created above, mark them as updates instead of inserts (this
--will update the existing APC record in Campus instead of inserting
--a new one
UPDATE APCS
SET AppPersonRecordID = APCC.AppPersonRecordID,
	PersonsCoverageID = APCC.PersonsCoverageID,
	ChangeFlag = 'UT'
FROM AppPersonCoverageSync APCS
	INNER JOIN AppPersonCoverageCampus APCC
		ON APCS.mapJobsID = APCC.mapJobsID
		AND APCS.PersonsID = APCC.PersonsID
		AND APCS.ProductsID = APCC.ProductsID
WHERE APCS.mapJobsID = @intJobID
	AND APCS.OptionsID <> APCC.OptionsID
	AND APCS.ChangeFlag = 'IO'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

/******************************************************************
  Set CoverageEndDate in APCS for Terminated EEs
  -These records may not have the end date set at this point because
  no Pending 1 DataIOMemberCoverage record exists or the record has 
  an empty CoverageEndDate
*******************************************************************/
SET @varLogMsg = 'Set CoverageEndDate in APCS for Terminated EEs'

UPDATE APCS
SET CoverageEndDate = CONVERT(DATE, MC.CoverageEndDate),
	ChangeFlag = 'UT'	
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN AppPersonCoverageSync APCS
		ON C.PersonsID = APCS.PersonsID
		AND C.ProductsID = APCS.ProductsID
		AND C.mapJobID = APCS.mapJobsID
	INNER JOIN DataIOMemberCoverage MC
		ON MC.mapJobID = @intJobID
		AND MC.MemberID = C.MemberId
		AND MC.EnrollID = C.Pending0EnrollID
WHERE APCS.mapJobsID = @intJobID
	AND C.EmploymentStatusCode = '0'
	AND C.TerminationReason <> '4'
	AND APCS.CoverageEndDate IS NULL
	AND MC.CoverageEndDate IS NOT NULL
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Mark Errors - YYY Exception - Code 1
*******************************************************************/
SET @varLogMsg = 'Mark Errors - YYY Exception - Code 1'

UPDATE C
SET ErrorCode = 1
FROM CarCamperaC04ScratchLookupAll C
	INNER JOIN PersonCoverageCampus PCC
		ON C.PersonsCoverageID = PCC.PersonsCoverageID
		AND C.mapJobID = PCC.mapJobsID
	INNER JOIN DataIOMemberCoverage MC
		ON C.Pending0EnrollID = MC.EnrollID
WHERE PCC.mapJobsID = @intJobID
	AND MC.mapJobID = @intJobID
	AND MC.mapErrorCode IS NULL
	AND Pending0EnrollID IS NOT NULL
	AND Pending1EnrollID IS NOT NULL
	AND Pending2EnrollID IS NOT NULL
	AND CONVERT(DATE, ISNULL(MC.CoverageEndDate,'12/31/9999')) > CONVERT(DATE, GETDATE())
	AND ISNULL(CAST(MC.ChoiceAmt1 AS DECIMAL(10,2)), 0)	<> ISNULL(PCC.Volume, 0)	

--Error Out Pending record so it's not written to Campera
UPDATE PPCS
SET ChangeFlag = 'E1'
FROM PendingPersCoverageSync PPCS
	INNER JOIN CarCamperaC04ScratchLookupAll C
		ON PPCS.PersonsID = C.PersonsID
		AND PPCS.ProductsID = C.ProductsID
		AND C.mapJobID = PPCS.mapJobsID
WHERE PPCS.mapJobsID = @intJobID
	AND C.Pending0EnrollID IS NOT NULL
	AND C.Pending1EnrollID IS NOT NULL
	AND C.Pending2EnrollID IS NOT NULL
	AND C.ErrorCode = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Mark Errors - YNY Exception - Code 2
*******************************************************************/
SET @varLogMsg = 'Mark Errors - YNY Exception - Code 2'

UPDATE CarCamperaC04ScratchLookupAll
SET ErrorCode = 2
WHERE Pending0EnrollID IS NOT NULL
	AND Pending1EnrollID IS NULL
	AND Pending2EnrollID IS NOT NULL
	AND mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Mark Errors - NNY Exception - Code 3
*******************************************************************/
SET @varLogMsg = 'Mark Errors - NNY Exception - Code 3'

UPDATE CarCamperaC04ScratchLookupAll
SET ErrorCode = 3
WHERE Pending0EnrollID IS NULL 
	AND Pending1EnrollID IS NULL 
	AND Pending2EnrollID IS NOT NULL
	AND mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



-- TODO: Remove this coding as it is for testing only to isolate since cases
-- QC #204842


-- claer all sync change flags
/*
IF(@intTestMode = 1)
BEGIN

	SET @varLogMsg = 'QC #204842 - Test Code - Clear ChangeFlag in PersonCoverageSync ** REMOVE BEFORE RUNNING IN PROD **!!!'

	update pc
	set changeflag = NULL
	from PersonCoverageSync pc
	where mapjobsid = @intJobID
	and changeflag is not null

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

    SET @varLogMsg = 'QC #204842 - Test Code - Clear ChangeFlag in AppPersonCoverageSync ** REMOVE BEFORE RUNNING IN PROD **!!!'
	
	update apc
	set changeflag = NULL
	from AppPersonCoverageSync apc
	where mapjobsid = @intJobID
	and changeflag is not null
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	
    SET @varLogMsg = 'QC #204842 - Test Code - Clear ChangeFlag in PendingPersCoverageSync ** REMOVE BEFORE RUNNING IN PROD **!!!'
    
	update ppc
	set changeflag = NULL
	from PendingPersCoverageSync ppc
	where mapjobsid = @intJobID
	and changeflag is not null

    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



END
*/

/*

CampusA Query to find case like US 3

-- No record in PersonCoverage OR PendingPersCoverage
-- and a record in AppPersonCoverage with eeApprovalFlagID = 3
-- without Opt-Out option
-- product 1245

SELECT distinct PersonsCoverageID
FROM AppPersonCoverage APC
WHERE EmployersID = 68
and eeApprovalFlagID = 3
and ProductsID = 1245
and OptionsID != 5061
and PersonsCoverageID NOT IN
(
SELECT distinct PersonsCoverageID
FROM PersonCoverage PC
WHERE EmployersID = 68
and ProductsID = 1245
and OptionsID != 5061
)
and PersonsCoverageID NOT IN
(

select Distinct PersonsCoverageID
from PendingPersCoverage
WHERE EmployersID = 68
and ProductsID = 1245
and OptionsID != 5061

)
*/


--END QC #204842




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
