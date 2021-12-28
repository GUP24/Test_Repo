create procedure stage.sp_CustomTrackChange_NSID_PayrollRewrite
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
Purpose : ReWrite of old SP. This Proc will run job-specific Track Change Logic for BSwift NSID  Payroll Files

Returns :   None

Authors : P Killalea 04/23/2014

History:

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

 SET  @intClientID  = 7003
 SET  @intJobID    = 1524
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_NSID_PayrollRewrite'

IF (@intTrackChanges=1)
BEGIN




--Standard BATL Track Change Logic can only update 1 Field with the Coverage End Date - we need two fields updated.
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Coverage End Date for Terms'
--------------------------------------------------------------------------------------

UPDATE
 DataIOGeneric
SET
 Field6=CONVERT(VARCHAR(10),DATEADD(DAY,-DAY(Field8),Field8),101)
WHERE
 mapActionCode='T' AND mapJobID = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Action Flag (Terms to be displayed as "2")'
--------------------------------------------------------------------------------------

UPDATE
 DataIOGeneric
SET
 Field9=CASE WHEN mapActionCode='T' THEN '2' ELSE mapActionCode END
WHERE
mapJobID = @intJobID

SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Date Deduction Begins for Change/Term Records'
--------------------------------------------------------------------------------------

UPDATE
 DataIOGeneric
SET
 Field5=Field7
WHERE
 Field9='2' AND mapJobID = @intJobID

SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Date Deduction Begins for Change/Term Records'
--------------------------------------------------------------------------------------

UPDATE D
SET mapErrorCode = '90'
FROM DataIOGeneric D
      INNER JOIN DataIOMember M
            ON D.mapJobID = M.mapJobID
            AND D.KeyField1 = M.MemberID
WHERE D.mapActionCode='T'
      AND D.mapJobID = @intJobID
      AND ISNULL(M.PayCycleCode,'1') <> '1'
      AND D.mapRecordType IN ('P01DED','P01SUP')  --QC#191608

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Error records that have already termd so they dont keep getting reported as termd'
--------------------------------------------------------------------------------------

UPDATE D
SET mapErrorCode = '90'
FROM DataIOGeneric D
      INNER JOIN DataIOMember M
            ON D.mapJobID = M.mapJobID
            AND D.KeyField1 = M.MemberID
WHERE D.mapActionCode='T'
      AND D.mapJobID = @intJobID
      AND ISNULL(M.PayCycleCode,'635') NOT IN ('635', '541')
      AND D.mapRecordType IN ('P02DED','P02SUP')

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Error records that have already termd so they dont keep getting reported as termd' 
--------------------------------------------------------------------------------------

UPDATE D
SET mapErrorCode = '90'
FROM DataIOGeneric D
      INNER JOIN DataIOMember M
            ON D.mapJobID = M.mapJobID
            AND D.KeyField1 = M.MemberID
WHERE D.mapActionCode='T'
      AND D.mapJobID = @intJobID
      AND ISNULL(M.PayCycleCode,'635') <> '635'
      AND D.mapRecordType IN ('P03DED','P03SUP')

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--------------------------------------------------------------------------------------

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
