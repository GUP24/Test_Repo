create PROCEDURE stage.sp_JobLogic_bSwift_AthensClarkeCounty_C02_Conexis_FSA_2018 
      ( 
       @intClientID     as int, 
       @intJobID        as int, 
       @intSystemID     as int, 
       @intJobRunLogID  as int, 
       @intTestMode     as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
AS 

/****************************************************************** 

Purpose : This proc will run job-specific logic for Conexis FSA feed
          on behalf of Athens Clark County

 

Returns : None 

 

Authors : Bobby Viall   05/27/2013 

 

History : P Killalea	06/11/2014

          Updated PlanID 93369 to 122805 for QC#192989 

	  P Killalea	06/12/2015

	  Updated PlanID 122805 to 162986 for QC#203251 
	  Updated PlanID 93637 to 161505 for QC#203251 
	 
	  Richard W Collins     6/16/2016    QC #205687
	  Replaced  (sp_JobLogic_Athens-Clarke_County_C02_Conexis_FSA)
	  with this stored procedure for AE modifications 16/17 and 
	  inclusion of carTable & mapJobDataConfig
	 
	  Larry Huse 8/4/16- QC 205687 - Added fields 3-97 to the insert statement into 
	  DataIOGenericBSWIFT for the action code 69 records that are generated.

	  Fixed the where criteria for plan start and end dates against run dates.  They
	  were using the opposite > and < signs.

	Replaced car tables with job data config tables.

	Replaced hard-coding of Field33 values for action code 66 with job data config table.

Notes : 

 

*******************************************************************/ 

 

DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 
DECLARE @dteJobRunDate datetime
declare @AnnualEnrollment int
declare @JobConfigIDLifeEventMapping int
declare @JobConfigIDPlanDetails int
 
DECLARE @vcRegValue varchar(255) 
 
SET NOCOUNT ON 


SET @varStoredProc = OBJECT_NAME(@@PROCID) 


/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteJobRunDate = CONVERT (VARCHAR(10),getdate(),101) 
END 
ELSE 
BEGIN 
 SET @dteJobRunDate = CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/****************************************************************** 
  Set Annual Enrollment 
*******************************************************************/ 
SET @varLogMsg = 'Set Annual Enrollment' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'AE', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR IsNumeric(@vcRegValue) = 0) 
BEGIN 
 SET @AnnualEnrollment = 0 
END 
ELSE 
BEGIN 
 SET @AnnualEnrollment = CONVERT(int, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



/****************************************************************** 
  Set Job Config ID - Life Event Mapping 
*******************************************************************/ 
SET @varLogMsg = 'Job Config ID - Life Event Mapping' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobConfigIDLifeEventMapping', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR IsNumeric(@vcRegValue) = 0) 
BEGIN 
 SET @JobConfigIDLifeEventMapping = 0 
END 
ELSE 
BEGIN 
 SET @JobConfigIDLifeEventMapping = CONVERT(int, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/****************************************************************** 
  Set Job Config ID - Plan Details
*******************************************************************/ 
SET @varLogMsg = 'Job Config ID - Plan Details' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobConfigIDPlanDetails', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR IsNumeric(@vcRegValue) = 0) 
BEGIN 
 SET @JobConfigIDPlanDetails = 0 
END 
ELSE 
BEGIN 
 SET @JobConfigIDPlanDetails = CONVERT(int, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 








/************************************************************************* 

  Additional Mapping (if any) 

*************************************************************************/ 

SET @varLogMsg = 'ActionCode = 69' 

INSERT INTO DataIOGenericBSWIFT 
  (mapDataChangeDate, 
  mapJobID, 
  mapJobRunLogID, 
  mapDirectionFlag, 
  mapSystemID, 
  mapClientID, 
  mapRecordType, 
  KeyField1, 
  KeyField2, 
  KeyField3, 
  Field1, 
  Field2, 
  Field6,
  Field31,
  Field33,
  Field45,
  Field46,
  Field47,
  Field52,
  Field54,
  Field55,
  Field60,
  Field62,
  Field63,
  Field68,
  Field70,
  Field71,
  Field76,
  Field78,
  Field79
)

/* lsh QC 205687 - Added Fields 3 - 97 to the insert statement */


SELECT distinct @dteJobRunDate, @intJobID, @intJobRunLogID, '0', @intSystemID, @intClientID, 'D', ME.MemberID, '69', '69', '58-1911146', '69', ME.SSN  ,
  Field31,
  Field33,
  Field45,
  Field46,
  Field47,
  Field52,
  Field54,
  Field55,
  Field60,
  Field62,
  Field63,
  Field68,
  Field70,
  Field71,
  Field76,
  Field78,
  Field79

FROM DataIOGenericbSwift DO
inner join DataIOMember ME 
  ON me.mapJobID = DO.mapJobID
  AND me.memberid = DO.KeyField1
WHERE ME.mapJobID   = @intJobID



UPDATE do 
SET  Field52	= jrDFSA.Value 
	,Field54	= mcDFSA.CoverageBeginDate
	,Field55	= mcDFSA.CoverageEndDate
	,Field56	= mcDFSA.ChoiceAmt2
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON  mc.mapJobID   = do.mapJobID 
   AND  mc.MemberID   = do.KeyField1 
   AND  mc.PlanID   = do.KeyField2 

 	inner join dbo.mapJobDataConfig jdcPlanTypesDFSA
		on mc.mapJobID = jdcPlanTypesDFSA.mapJobID
			and jdcPlanTypesDFSA.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypesDFSA.Field4 = 'DFSA'			-- Field4 = Product Name
			and jdcPlanTypesDFSA.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypesDFSA.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypesDFSA.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 
 	inner join dbo.mapJobDataConfig jdcPlanTypesFSA
		on mc.mapJobID = jdcPlanTypesFSA.mapJobID
			and jdcPlanTypesFSA.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypesFSA.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypesFSA.Field4 = 'FSA'			-- Field4 = Product Name
			and jdcPlanTypesFSA.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypesFSA.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypesFSA.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 
	inner join DataIOMemberCoverage mcDFSA 
		ON  mcDFSA.mapJobID   = do.mapJobID 
			AND  mcDFSA.MemberID   = do.KeyField1 
			AND  mcDFSA.PlanID   = jdcPlanTypesDFSA.Field1
	inner join dbo.mapJobsRegistry jrDFSA
		on jrDFSA.mapJobsID = do.mapJobID
			and jrDFSA.KeyValue = 'DMR_AthensClark_DFSA_Plan1_Name'
		

WHERE do.mapJobID   = @intJobID 
   AND  do.mapErrorCode  IS NULL 
   AND  do.Field2   = '60' 
   AND  mcDFSA.CoverageEndDate < dateadd(dd,1,CAST(jdcPlanTypesFSA.Field6 as datetime))
   and  mcDFSA.CoverageEndDate > mcDFSA.CoverageBeginDate




DECLARE  @MemberID int, @recordCount int, @recordPosition int 
DECLARE  @PlanID int, @iRank int 
 
 /* lsh 8/15/16 - QC #205687 - Added PlanName, PlanYearStartDate and CoverageEndDate to #tmpPlan */

CREATE TABLE #tmpMember(recordPosition int identity(1,1), MemberID int) 
CREATE TABLE #tmpPlanPass1(FileOrder varchar(5), MemberID int, PlanID int, PlanName varchar(50), PlanYearStartDate datetime, CoverageEndDate datetime, iRank int) 
CREATE TABLE #tmpPlan(FileOrder varchar(5), MemberID int, PlanID int, PlanName varchar(50), PlanYearStartDate datetime, CoverageEndDate datetime, iRank int) 
CREATE TABLE #RecordsToDelete(FileOrder varchar(5), MemberID int, PlanID int, PlanName varchar(50), PlanYearStartDate datetime, CoverageEndDate datetime, iRank int) 





INSERT INTO #tmpMember(MemberID) 
 SELECT  DISTINCT KeyField1 
 FROM  DataIOGenericBSWIFT 
 WHERE  mapJobID = @intJobID 
 AND KeyField2 = '69' 
 ORDER BY KeyField1 

INSERT INTO #tmpPlanPass1(FileOrder, MemberID, PlanID, PlanName, PlanYearStartDate, CoverageEndDate, iRank) 
 SELECT jdcPlanTypes.Field7, MemberID, MC.PlanID, jdcPlanTypes.Field2, CAST(jdcPlanTypes.Field5 as datetime), mc.coverageenddate, RANK() OVER (PARTITION BY MemberID ORDER BY jdcPlanTypes.Field7) AS Rank 
 FROM  DataIOMemberCoverage  MC
 
 /*        QC #205687.3           */
 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 not in ('FSA','DFSA')			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 

			and CAST(jdcPlanTypes.Field5 as datetime) <= convert(datetime,isnull(mc.coverageenddate,'12/31/9999'))



 
 /*   END    QC #205687.3           */
 
 
 WHERE  MC.mapJobID = @intJobID 
 ORDER BY jdcPlanTypes.Field7, MemberID, PlanID  -- Field7 = File Order

 /* lsh 8/15/16 - QC #205687 - Identify member id's with plan names that have a count > 1. 
 Then identify records that should delete where the rank > minimum rank. 
 Then update the rank for those records with a rank > the record deleted's rank
 and reduce the rank of those records by 1.  Finally, delete the records that were identified
 previously.

 */

 select MemberID ,
	PlanName ,
	min(iRank) as MinimumRank
into #MembersWithMultiplePlanNames
 from #tmpPlanPass1
 group by MemberID ,
	PlanName 
having count(*) > 1
 
select tmpPlanWithCoverageDates.MemberID ,
	tmpPlanWithCoverageDates.PlanName ,
	tmpPlanWithCoverageDates.CoverageEndDate ,
	tmpPlanWithCoverageDates.iRank
into #RecordsWithBlankAndNonBlankCoverageDates
from #tmpPlanPass1 tmpPlanWithCoverageDates
	inner join #MembersWithMultiplePlanNames
		on tmpPlanWithCoverageDates.MemberID = #MembersWithMultiplePlanNames.MemberID
			and tmpPlanWithCoverageDates.PlanName = #MembersWithMultiplePlanNames.PlanName
	inner join #tmpPlanPass1 tmpPlanWithNoCoverageDates
		on tmpPlanWithNoCoverageDates.MemberID = #MembersWithMultiplePlanNames.MemberID
			and tmpPlanWithNoCoverageDates.PlanName = #MembersWithMultiplePlanNames.PlanName
where tmpPlanWithCoverageDates.CoverageEndDate is not null
	and tmpPlanWithNoCoverageDates.CoverageEndDate is null

/* Identify records to delete where there is a "duplicate" record in the RecordsWithBlankAndNonBlankCoverageDates.
The iRank specified is the record that has a coverage end date */

insert into #RecordsToDelete
select *
from #tmpPlanPass1
where exists (select *
				from #RecordsWithBlankAndNonBlankCoverageDates
				where #tmpPlanPass1.MemberID = #RecordsWithBlankAndNonBlankCoverageDates.MemberID
				and #tmpPlanPass1.PlanName = #RecordsWithBlankAndNonBlankCoverageDates.PlanName
				and #tmpPlanPass1.iRank = #RecordsWithBlankAndNonBlankCoverageDates.iRank)


/* Identify records to delete where they don't already exist in the #RecordsToDelete table and
the rank is higher than the minimum rank */


insert into #RecordsToDelete
select *
from #tmpPlanPass1
where exists (select *
				from #MembersWithMultiplePlanNames
				where #tmpPlanPass1.MemberID = #MembersWithMultiplePlanNames.MemberID
				and #tmpPlanPass1.PlanName = #MembersWithMultiplePlanNames.PlanName
				and #tmpPlanPass1.iRank > #MembersWithMultiplePlanNames.MinimumRank)
and not exists (select *
				from #RecordsToDelete
				where #tmpPlanPass1.MemberID = #RecordsToDelete.MemberID
					and #tmpPlanPass1.PlanName = #RecordsToDelete.PlanName)


delete
from #tmpPlanPass1
where exists (select *
				from #RecordsToDelete
				where #tmpPlanPass1.MemberID = #RecordsToDelete.MemberID
				and #tmpPlanPass1.PlanName = #RecordsToDelete.PlanName
				and #tmpPlanPass1.iRank = #RecordsToDelete.iRank)


INSERT INTO #tmpPlan(FileOrder, MemberID, PlanID, PlanName, PlanYearStartDate, CoverageEndDate, iRank) 
 SELECT  FileOrder, MemberID, PlanID, PlanName, PlanYearStartDate , CoverageEndDate, RANK() OVER (PARTITION BY MemberID ORDER BY iRank) AS Rank 
 from #tmpPlanPass1
 order by FileOrder, MemberID , PlanID


SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpMember 



WHILE (@recordPosition <= @recordCount) 
 BEGIN 
 
 
  SELECT @MemberID = MemberID 
  FROM #tmpMember 
  WHERE recordPosition = @recordPosition 




  UPDATE do 
  SET 
    Field44   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field46   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field47   = mc.CoverageEndDate
  FROM DataIOGenericBSWIFT do 
    INNER JOIN #tmpPlan tmp 
      ON  tmp.MemberID = do.KeyField1 
    INNER JOIN DataIOMemberCoverage mc 
      ON  mc.mapJobID  = do.mapJobID 
      AND mc.MemberID  = tmp.MemberID 
      AND mc.PlanID  = tmp.PlanID 
      AND tmp.iRank  = 1 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'DFSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 



  WHERE do.mapJobID  = @intJobID 
  AND do.mapErrorCode IS NULL 
  AND do.KeyField1 = @MemberID 
  and do.Field44 is null




 
 /**********************************/
 /*         QC #205687.4           */ 
 /**********************************/
 
  UPDATE do 
  SET 
    Field44   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field45   = NULL, 
    Field46   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field47   = mc.CoverageEndDate, 
    Field84   = NULL, 
    Field87   = NULL, 
    Field89   = NULL
  FROM DataIOGenericBSWIFT do 
    INNER JOIN #tmpPlan tmp 
      ON  tmp.MemberID = do.KeyField1 
    INNER JOIN DataIOMemberCoverage mc 
      ON  mc.mapJobID  = do.mapJobID 
      AND mc.MemberID  = tmp.MemberID 
      AND mc.PlanID  = tmp.PlanID 
      AND tmp.iRank  = 1 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 



  WHERE do.mapJobID  = @intJobID 
  AND do.mapErrorCode IS NULL 
  AND do.Field2  = '69' 
  AND do.KeyField2 = '69' 
  AND do.KeyField1 = @MemberID 


  /**********************************/
 /*         QC #205687.5           */ 
 /**********************************/ 
  UPDATE do 

  SET 
    Field52   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field54   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field55   = mc.CoverageEndDate
  FROM DataIOGenericBSWIFT do 
  INNER JOIN #tmpPlan tmp 
    ON tmp.MemberID = do.KeyField1 
  INNER JOIN DataIOMemberCoverage mc 
    ON   mc.mapJobID  = do.mapJobID 
    AND  mc.MemberID  = tmp.MemberID 
    AND  mc.PlanID  = tmp.PlanID 
    AND tmp.iRank  = 2 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 



  WHERE do.mapJobID  = @intJobID 
   AND do.mapErrorCode IS NULL 
   AND do.Field2  = '69' 
   AND do.KeyField2 = '69' 
   AND do.KeyField1 = @MemberID 

 /**********************************/
 /*       QC #205687.6             */ 
 /**********************************/

  UPDATE do 
  SET 
    Field60   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field62   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field63   = mc.CoverageEndDate 
  FROM DataIOGenericBSWIFT do 
  INNER JOIN #tmpPlan tmp 
   ON tmp.MemberID = do.KeyField1 
  INNER JOIN DataIOMemberCoverage mc 
   ON mc.mapJobID  = do.mapJobID 
   AND mc.MemberID  = tmp.MemberID 
   AND mc.PlanID  = tmp.PlanID 
   AND tmp.iRank  = 3 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 


  WHERE do.mapJobID  = @intJobID 
   AND do.mapErrorCode IS NULL 
   AND do.Field2  = '69' 
   AND do.KeyField2 = '69' 
   AND do.KeyField1 = @MemberID 

 /**********************************/
 /*       QC #205687.7             */ 
 /**********************************/
 
  UPDATE do 

  SET 
    Field68   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field70   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field71   = mc.CoverageEndDate 
  FROM DataIOGenericBSWIFT do 
  INNER JOIN #tmpPlan tmp 
   ON tmp.MemberID = do.KeyField1 
  INNER JOIN DataIOMemberCoverage mc 
   ON mc.mapJobID  = do.mapJobID 
   AND mc.MemberID  = tmp.MemberID 
   AND mc.PlanID  = tmp.PlanID 
   AND tmp.iRank  = 4 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 


  WHERE do.mapJobID  = @intJobID 
   AND do.mapErrorCode IS NULL 
   AND do.Field2  = '69' 
   AND do.KeyField2 = '69' 
   AND do.KeyField1 = @MemberID 
 
 
 /**********************************/
 /*       QC #205687.8             */ 
 /**********************************/
 
  UPDATE do 
  SET 
    Field76   = jdcPlanTypes.Field2 , -- Field2 = Plan Name
    Field78   = jdcPlanTypes.Field5 ,  -- Field5 = Plan Year Start Date
    Field79   = mc.CoverageEndDate 
  FROM DataIOGenericBSWIFT do 
  INNER JOIN #tmpPlan tmp 
   ON tmp.MemberID = do.KeyField1 
  INNER JOIN DataIOMemberCoverage mc 
   ON mc.mapJobID  = do.mapJobID 
   AND mc.MemberID  = tmp.MemberID 
   AND mc.PlanID  = tmp.PlanID 
   AND tmp.iRank  = 5

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 


  WHERE do.mapJobID  = @intJobID 
   AND do.mapErrorCode IS NULL 
   AND do.Field2  = '69' 
   AND do.KeyField2 = '69' 
   AND do.KeyField1 = @MemberID 


  SET @recordPosition = @recordPosition + 1 

 END 

 


DROP TABLE #tmpMember 
DROP TABLE #tmpPlan 
drop table #MembersWithMultiplePlanNames
drop table #RecordsToDelete
 

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 

 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 

SET @varLogMsg = 'ActionCode = 67' 

 
UPDATE do 
SET  Field2   = '67', 
  Field3   = NULL, 
  Field4   = NULL, 
  Field5   = NULL, 
  Field8   = NULL, 
  Field11   = NULL, 
  Field12   = NULL, 
  Field13   = NULL, 
  Field14   = NULL, 
  Field15   = NULL, 
  Field16   = NULL, 
  Field17   = NULL, 
  Field18   = NULL, 
  Field19   = NULL, 
  Field20   = NULL, 
  Field21   = NULL, 
  Field22   = NULL, 
  Field23   = NULL, 
  Field24   = NULL, 
  Field25   = NULL, 
  Field31   = mc.CoverageEndDate, 
  Field33   = '77', 
  Field47   = mc.CoverageEndDate, 
  Field48   = NULL, 
  Field56	= NULL,
  Field84   = NULL, 
  Field87   = NULL, 
  Field89   = NULL 
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON  mc.mapJobID   = do.mapJobID 
   AND  mc.MemberID   = do.KeyField1 
   AND  mc.PlanID   = do.KeyField2 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'FSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 

	and not exists (select *
					from DataIOMemberCoverage mcDFSA
						inner join dbo.mapJobDataConfig jdcPlanTypesDFSA
							on mcDFSA.mapJobID = jdcPlanTypesDFSA.mapJobID
								and jdcPlanTypesDFSA.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
								and jdcPlanTypesDFSA.Field1 = mcDFSA.PlanID     -- Field1 = PlanID
								and jdcPlanTypesDFSA.Field4 = 'DFSA'			-- Field4 = Product Name
								and jdcPlanTypesDFSA.Field8 = 1				-- Field8 = Active
								AND CAST(jdcPlanTypesDFSA.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
								AND CAST(jdcPlanTypesDFSA.Field6 as datetime) >= @dteJobRunDate    -- Field6 = Plan Year End Date 
					where mc.mapJobID = mcDFSA.mapJobID
					and mc.MemberID = mcDFSA.MemberID
					AND  mcDFSA.CoverageEndDate < dateadd(dd,1,CAST(jdcPlanTypesDFSA.Field6 as datetime))
					and  mcDFSA.CoverageEndDate > mcDFSA.CoverageBeginDate
					and  mcDFSA.CoverageEndDate >= CAST(jdcPlanTypesDFSA.Field6 as datetime)

					)

WHERE do.mapJobID   = @intJobID 
   AND  do.mapErrorCode  IS NULL 
   AND  do.Field2   = '60' 
   AND  mc.CoverageEndDate < CAST(jdcPlanTypes.Field6 as datetime) 




UPDATE do 
SET  Field52	= jrDFSA.Value 
	,Field54	= mc.CoverageBeginDate
	,Field55	= mc.CoverageEndDate
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON  mc.mapJobID   = do.mapJobID 
   AND  mc.MemberID   = do.KeyField1 
   AND  mc.PlanID   = do.KeyField2 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'DFSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 
	inner join dbo.mapJobsRegistry jrDFSA
	on jrDFSA.mapJobsID = do.mapJobID
		and jrDFSA.KeyValue = 'DMR_AthensClark_DFSA_Plan1_Name'
		

WHERE do.mapJobID   = @intJobID 
   AND  do.mapErrorCode  IS NULL 
   AND  do.Field2   = '67' 
   AND  mc.CoverageEndDate < CAST(jdcPlanTypes.Field6 as datetime) 



UPDATE do 
SET  Field2   = '67', 
  Field3   = NULL, 
  Field4   = NULL, 
  Field5   = NULL, 
  Field8   = NULL, 
  Field11   = NULL, 
  Field12   = NULL, 
  Field13   = NULL, 
  Field14   = NULL, 
  Field15   = NULL, 
  Field16   = NULL, 
  Field17   = NULL, 
  Field18   = NULL, 
  Field19   = NULL, 
  Field20   = NULL, 
  Field21   = NULL, 
  Field22   = NULL, 
  Field23   = NULL, 
  Field24   = NULL, 
  Field25   = NULL, 
  Field31   = mc.CoverageEndDate, 
  Field33   = '77', 
  Field47   = mc.CoverageEndDate, 
  Field48   = NULL,
  Field56	= NULL, 
  Field84   = NULL, 
  Field87   = NULL, 
  Field89   = NULL 
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON  mc.mapJobID   = do.mapJobID 
   AND  mc.MemberID   = do.KeyField1 
   AND  mc.PlanID   = do.KeyField2 

 	inner join dbo.mapJobDataConfig jdcPlanTypes
		on mc.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'DFSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 


WHERE do.mapJobID   = @intJobID 
   AND  do.mapErrorCode  IS NULL 
   AND  do.Field2   = '60' 
   AND  mc.CoverageEndDate < CAST(jdcPlanTypes.Field6 as datetime) 



IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 
SET @varLogMsg = 'ActionCode = 66' 

 
UPDATE do 
SET  Field2    = '66', 
  Field31    = mc.CoverageBeginDate, 
	Field33 = jdcElectionTypeCodes.Field2,
  Field46    = mc.CoverageBeginDate, 
  Field47    = jdcPlanTypes.Field6, 
  Field84    = NULL 
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON mc.mapJobID   = do.mapJobID 
   AND mc.MemberID   = do.KeyField1 
   AND mc.PlanID   = do.KeyField2 
	inner join dbo.mapJobDataConfig jdcPlanTypes
		on do.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'FSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 
	
	inner join dbo.mapJobDataConfig jdcElectionTypeCodes
		on do.mapJobID = jdcElectionTypeCodes.mapJobID
			and jdcElectionTypeCodes.mapJobDataConfigDetailID = @JobConfigIDLifeEventMapping
			and jdcElectionTypeCodes.Field1 = mc.ElectionTypeCode 
WHERE  do.mapJobID   = @intJobID 
   AND do.mapErrorCode  IS NULL 
   AND do.Field2   = '60' 
   and @AnnualEnrollment = 0
 
UPDATE do 
SET  Field2    = '66', 
  Field31    = mc.CoverageBeginDate, 
  Field33    = '78', 
  Field46    = mc.CoverageBeginDate, 
  Field47    = jdcPlanTypes.Field6, 
  Field84    = NULL 
FROM DataIOGenericBSWIFT do 
  INNER JOIN DataIOMemberCoverage mc 
    ON mc.mapJobID   = do.mapJobID 
   AND mc.MemberID   = do.KeyField1 
   AND mc.PlanID   = do.KeyField2 
INNER JOIN ArchiveDataIOGenericBSWIFT ado 
    ON ado.mapJobID  = do.mapJobID 
   AND ado.KeyField1  = do.KeyField1 
   AND ado.KeyField2  = do.KeyField2 
 
	inner join dbo.mapJobDataConfig jdcPlanTypes
		on do.mapJobID = jdcPlanTypes.mapJobID
			and jdcPlanTypes.mapJobDataConfigDetailID = @JobConfigIDPlanDetails
			and jdcPlanTypes.Field1 = mc.PlanID     -- Field1 = PlanID
			and jdcPlanTypes.Field4 = 'FSA'			-- Field4 = Product Name
			and jdcPlanTypes.Field8 = 1				-- Field8 = Active
		    AND CAST(jdcPlanTypes.Field5 as datetime) <= @dteJobRunDate		-- Field5 = Plan Year Start Date
		    AND CAST(jdcPlanTypes.Field6 as datetime) >= @dteJobRunDate     -- Field6 = Plan Year End Date 

 
WHERE do.mapJobID   = @intJobID 
   AND do.mapErrorCode  IS NULL 
   AND do.Field2   = '60' 
   AND (isnull(do.Field87,'')   != isnull(ado.Field87,'') or isnull(do.Field48,'') != isnull(ado.Field48,''))
   and @AnnualEnrollment = 0


IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 

 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


 
/************************************************************************* 

BUSINESS RULE 

*************************************************************************/ 

SET @varLogMsg = 'Business Rules' 

 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field13',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field14',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field28',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field29',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field31',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field32',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field34',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field35',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field39',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field40',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field41',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field42',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field46',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field47',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field54',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field55',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field62',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field63',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field70',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field71',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field78',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field79',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field84',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field85',  101,  0 
EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field86',  101,  0 

 

 

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


RETURN 


ERRORHANDLER: 

 --Get the SP Name 

SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var 

 SELECT @varMessage = 
  CASE @intError 
   WHEN 10 THEN 'Error at ' + @varLogMsg 
   ELSE 'General Error at #' + Cast(@intError as varchar) 
  END 

 --This will Raise the Error with the SP Name :: Error Message Set Above 

 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 

 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 

 RAISERROR(@varMessage, 16, 1) 

 RETURN 

go
dba.stagetodbo
go
