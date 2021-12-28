create procedure stage.sp_CustomTrackChange_USM_P01_P02
      (
       @intClientID    as int,
       @intJobID      as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )


AS

--EXEC DBA.STAGETODBO

/******************************************************************
Purpose :
Update Field 6 for termed records for USM P01 and P02 Jobs 1641 and 1644
Update DataIOGeneric to delete duplicate term'd records from DataIOGeneric

Returns : None

Authors : Patrick Killalea 30/September/2011

History:
Patrick Killalea 06/October/2011 Added logic to delete duplicate term'd records from DataIOGeneric

Gaye Finn 12/07/2011: Modified to only include terms once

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

 SET  @intClientID  = 7006
 SET  @intJobID    = 1595
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_USM_P01_P02'

IF (@intTrackChanges=1)
BEGIN



 SET @varLogMsg = 'Update Field6 For Terms'



UPDATE
  DataIOGen
  SET

Field6 = '0000000'

FROM
   DataIOGeneric DataIOGen

WHERE
   DataIOGen.mapJobID = @intJobID
   AND
   DataIOGen.mapActionCode = 'T'




SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




 SET @varLogMsg = 'Error out terms which have already been reported'

UPDATE
  Gen
  SET

mapErrorCode = 99

FROM
   DataIOGeneric Gen
INNER JOIN
  ArchiveDataIOGeneric ArchiveGen
ON
  Gen.KeyField1 = ArchiveGen.KeyField1 AND Gen.KeyField2 = ArchiveGen.KeyField2 AND Gen.KeyField3 = ArchiveGen.KeyField3 AND ArchiveGen.mapActionCode='T'

WHERE
  Gen.mapJobID = @intJobID
   AND
  Gen.mapActionCode = 'T'



SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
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
