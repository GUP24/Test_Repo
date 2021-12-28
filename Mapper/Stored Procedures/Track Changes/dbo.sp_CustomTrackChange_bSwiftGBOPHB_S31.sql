create procedure stage.sp_CustomTrackChange_bSwiftGBOPHB_S31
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
Purpose :	This proc will perform custom track change logic for the
			GBOPHB S31

Returns :	None

Authors :	Daniel Eyre 11/02/2013

History :	Bobby Viall		27-Mar-2013
			-Added Term and SendTermsOnce logic
			
			P Killalea		27-Apr-2013		QC# 177930
			-Added Logic to update Field42 to show TermReason
			
			Jeremy Gannaway	24-Oct-2013
			-Synced version in TFS with production version (TFS version was old)
			
			Jeremy Gannaway	24-Oct-2013
			-Added mapJobID = @intJobID to subquery
			-Minor formatting changes
Notes:

*******************************************************************/

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)
DECLARE @vcRegValue		varchar(255)
DECLARE @varSPName		varchar(200)
DECLARE @varMessage		varchar(200)
DECLARE @iRowCount		INT
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 7021
 SET  @intJobID    = 1763
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY

 SET @varStoredProc = 'sp_CustomTrackChange_bSwiftGBOPHB_S31'

 IF (@intTrackChanges=1)

 /**************************************************
 Update Address
 ******************************************************/

 SET @varLogMsg = 'Update Employee Address'

 UPDATE DataIO
 SET DataIO.Field4 = (
   CASE WHEN DataIO.Field34 != DataIOArchive.Field34 THEN 'Y'  --Address Change
  WHEN DataIO.Field35 != DataIOArchive.Field35 THEN 'Y'
  WHEN DataIO.Field36 != DataIOArchive.Field36 THEN 'Y'
  WHEN DataIO.Field37 != DataIOArchive.Field37 THEN 'Y'
  WHEN DataIO.Field38 != DataIOArchive.Field38 THEN 'Y'
  ELSE ''
    END
  )

 /**************************************************
 Update Coverage Change
 ******************************************************/
 ,DataIO.Field5 = (
 CASE
  WHEN DataIO.Field27 != DataIOArchive.Field27 THEN 'Y'
  WHEN DataIO.Field28 != DataIOArchive.Field28 THEN 'Y'
  WHEN DataIO.Field29 != DataIOArchive.Field29 THEN 'Y'
  WHEN DataIO.Field30 != DataIOArchive.Field30 THEN 'Y'
  WHEN DataIO.Field31 != DataIOArchive.Field31 THEN 'Y'
  WHEN DataIO.Field32 != DataIOArchive.Field32 THEN 'Y'
  ELSE ''
   END
   )
 /**************************************************
 Spouse Status
 When New Spouse Record or reporting for the first time send A, else blank.
 ******************************************************/
 ,DataIO.Field23 = (
   case when (DataIO.mapActionCode = 'N' OR DataIOArchive.Field19 IS NULL) THEN 'A' END
    )

 FROM DataIOGenericBSwift DataIO
 LEFT JOIN ArchiveDataIOGenericBSWIFT DataIOArchive
 ON DataIO.KeyField1 = DataIOArchive.KeyField1
 AND DataIO.mapJobID = DataIOArchive.mapJobID
 WHERE DataIO.mapJobID = @intJobID
 AND DataIO.Field19 IS NOT NULL

 /******************************************************
 Status Logic: When first time on file send A, else Blank
 ******************************************************/
 UPDATE DataIO
 SET DataIO.Field17 = (case when DataIO.mapActionCode = 'N' THEN 'A' END)
 FROM DataIOGenericBSwift DataIO
 WHERE DataIO.mapJobID = @intJobID

 /******************************************************
 Term Logic: Mark as T when Term Date exists
 ******************************************************/
 UPDATE DataIOGenericBSwift
 SET  mapActionCode = 'T'
 WHERE mapJobID  = @intJobID
  AND mapActionCode IS NULL
  AND Field41   IS NOT NULL

 /******************************************************
 SendTermsOnce logic
 ******************************************************/
 EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'SendTermsOnce',
       @vcRegValue OUTPUT

 IF(@vcRegValue = '1')
  BEGIN
   UPDATE DO
   SET  mapErrorCode = '99'
   FROM DataIOGenericBSwift DO
   INNER JOIN ArchiveDataIOGenericBSwift ADO
    ON  DO.mapJobID    = ADO.mapJobID
    AND DO.KeyField1    = ADO.KeyField1
    AND DO.KeyField2    = ADO.KeyField2
    AND DO.KeyField3    = ADO.KeyField3
    AND DO.mapDirectionFlag  = ADO.mapDirectionFlag
    AND DO.mapActionCode  = ADO.mapActionCode
    AND DO.mapActionCode  = 'T'
   WHERE DO.mapJobID    = @intJobID
    AND DO.mapErrorCode   IS NULL

   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************
 Error people with a ChoiceAmt1 = 0 and a TerminationDate of 9999/12/31
 ******************************************************/

   UPDATE DO
   SET  mapErrorCode = '92'
   FROM DataIOGenericBSwift DO
   INNER JOIN DataIOMemberCoverage MC
    ON  DO.mapJobID    = MC.mapJobID
    AND DO.KeyField1    = MC.MemberID
   WHERE DO.mapJobID    = @intJobID
    AND DO.mapErrorCode   IS NULL
    AND MC.ChoiceAmt1 = '0'
    AND (MC.TerminationDate = '12/31/9999' OR MC.TerminationDate IS NULL)

   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************
 Update Field42 to add TermReason QC# 177930
 ******************************************************/

UPDATE DI
SET Field42 =
CASE ME.EmploymentStatusCode --TermReason
  WHEN '0'
   THEN CASE
  WHEN MA.TerminationReason = 1 THEN 'TE'
  WHEN MA.TerminationReason = 2 THEN 'RT'
  WHEN MA.TerminationReason = 4 THEN 'DT'
  ELSE ''
    END
  WHEN '1'
   THEN CASE
  WHEN ME.ClassCode = '85032' THEN 'IN'
  WHEN EXISTS (SELECT CoverageEndDate FROM DataIOMemberCoverage WHERE mapJobID = @intJobID AND (CoverageEndDate IS NOT NULL OR CoverageEndDate < '12/31/9999') AND PlanID=70621 AND ME.ClassCode != 85032 AND MEMBERID = ME.MEMBERID) THEN 'DC'
  END
  WHEN '3' THEN 'RT'
  ELSE ''
 END

FROM DataIOGenericbSwift DI
INNER JOIN DataIOMember ME
 ON DI.KeyField1 = ME.MemberID
 AND DI.mapJobID = ME.mapJobID
INNER JOIN DataIOMemberAdditionalInfo MA
 ON DI.KeyField1 = MA.MemberID
 AND DI.mapJobID = MA.mapJobID
WHERE DI.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

END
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
