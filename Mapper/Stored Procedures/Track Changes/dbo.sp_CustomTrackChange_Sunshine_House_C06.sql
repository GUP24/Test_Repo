create procedure stage.sp_CustomTrackChange_Sunshine_House_C06
      (
       @intClientID    as int,
       @intJobID      as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )


AS

/******************************************************************
Purpose : This Proc will update Action Needed for BSwift Sunshine House C06 (Job 2031)
          Update Dependants Code
          Update Term Date
          Update Field24 with EMP date
          Update ActionCode so that all records for a subscriber are shown if anyone in the subscribers coverage is added, term'd or changed

Returns : None

Authors : Patrick Killalea 03/April/2012

History:  Patrick Killalea 27/September/2012
   Update ActionCode so that all records for a subscriber are shown if anyone in the subscribers coverage is added, term'd or changed

Notes:

*******************************************************************/


DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
DECLARE @varSPName  varchar(200)
DECLARE @varMessage  varchar(200)
DECLARE @iRowCount INT
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 7002
 SET  @intJobID    = 2031
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_Sunshine_House_C06'

IF (@intTrackChanges=1)
BEGIN

--Update Action Needed
SET @varLogMsg = 'Update Action Needed'

UPDATE
  DataIOGen
  SET
   Field3 = DataIOGen.mapActionCode
  FROM
   DataIOGenericBSWIFT DataIOGen
  WHERE
   DataIOGen.mapJobID = @intJobID
AND
   DataIOGen.mapActionCode IS NOT NULL


SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Update ActionCode so that all records for a subscriber are shown if anyone in the subscribers coverage is added, term'd or changed
SET @varLogMsg = 'Update ActionCode so that all records for a subscriber are shown if anyone in the subscribers coverage is added, termd or changed'

UPDATE DataIOGenericBSWIFT
SET mapActionCode = 'U' from DataIOGenericBSWIFT A
WHERE EXISTS
(SELECT * FROM DataIOGenericBSWIFT DI WHERE DI.mapActionCode IS NOT NULL AND DI.KeyField1 = A.KeyField1 AND DI.mapJobID = A.mapJobID)
AND A.mapJobID = @intJobID AND A.mapActionCode IS NULL

SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--Update Dependant codes

SET @varLogMsg = 'Update Existing Dependant codes'

UPDATE DI


SET    DI.Field4 = ADI.Field4
FROM   DataIOGenericBSWIFT DI

INNER JOIN ArchiveDataIOGenericBSWIFT ADI
ON ADI.Keyfield1 = DI.Keyfield1
AND ADI.Keyfield2 = DI.Keyfield2
AND ADI.mapJobID = DI.mapJobID
WHERE

DI.Field4='D'


SET @varLogMsg = 'Update Dependant codes for new Dependants'




UPDATE DI


SET    DI.Field4 = '0' + Deps.DepNum + (select ISNULL(MAX(field4),1) from DataIOGenericBSWIFT where mapjobid = di.mapjobid and Field4 NOT IN ('D','00','01','18') AND KeyField1=DI.KeyField1)
FROM   DataIOGenericBSWIFT DI
INNER JOIN (
SELECT   MAPRECORDID, ROW_NUMBER() OVER (PARTITION BY FC.KeyField1 ORDER BY FC.Field4 DESC) AS DepNum
                FROM   DataIOGenericBSWIFT FC
                     WHERE  FC.mapJobID  = 2031

                         AND    FC.Field4 ='D'
                         AND mapActionCode IN ('A','U')
                  ) as deps

    ON     DI.mapRecordID       = Deps.mapRecordID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Format Field4 to 2 places

UPDATE DI

SET   DI.Field4 = RIGHT('0'+Field4,2)

FROM  DataIOGenericBSWIFT DI
WHERE mapJobID = @intJobID


--Update Term Dates

SET @varLogMsg = 'Update Term Dates'
UPDATE DI


SET    DI.Field30 = CONVERT(VARCHAR(20),MC.CoverageEndDate,1)
FROM   DataIOGenericBSWIFT DI
INNER JOIN DataIOMemberCoverage MC
ON MC.MemberID = DI.KeyField2
AND MC.SubscriberID = DI.KeyField1
AND MC.mapJobID = DI.mapJobID

WHERE DI.mapJobID = @intJobID AND DI.mapActionCode = 'T'


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--New Last Name Logic

SET @varLogMsg = 'New Last Name Logic '

Update DI
SET
mapActionCode = 'NC',
DI.Field15 = ME.NameLast,
DI.Field12 = Archive.Field12
FROM DataIOGenericBSWIFT DI
INNER JOIN ArchiveDataIOGenericBSWIFT Archive
ON DI.KeyField1 = Archive.KeyField1
AND DI.MapJobID = Archive.MapJobID
INNER JOIN DataIOMember ME
ON DI.KeyField1 = ME.MemberID
AND DI.KeyField2 = ME.SubscriberID
AND DI.mapJobID = ME.mapJobID
AND ME.mapErrorCode IS NULL

WHERE DI.Field12 != Archive.Field12
AND DI.MapJobID = @intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--Update Field24 with EMP date

SET @varLogMsg = 'Update Field24 with EMP date'
UPDATE DEP
SET
DEP.Field24 = EMP.Field24
FROM   DataIOGenericBSWIFT DEP
INNER JOIN DataIOGenericBSWIFT EMP
ON DEP.KeyField1  = EMP.KeyField1
AND DEP.mapJobID = EMP.mapJobID
AND EMP.Field5 = 'SELF'

WHERE EMP.mapJobID = @intJobID AND DEP.Field5 != 'SELF'


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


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
