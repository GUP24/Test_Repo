create procedure [dbo].[sp_CustomTrackChange_Northside_C06]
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
Purpose : This SP will update codes and error out dependants over 25

Returns : None

Authors : Patrick Killalea 17/September/2013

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
 SET  @intJobID    = 1495
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/


BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_Northside_C06'

IF (@intTrackChanges=1)
BEGIN


--Update Action Code For Employees
SET @varLogMsg = 'Update Action Code For Employees'

UPDATE
EMP
SET
EMP.mapActionCode='C'
FROM
DATAIOGeneric EMP
WHERE
EMP.[mapRecordType]='EMP' AND
EMP.[mapActionCode] IS NULL AND
EMP.[mapJobID] = @intJobID AND
EMP.[mapErrorCode] IS NULL
AND EXISTS(Select mapRecordID FROM DATAIOGeneric WHERE [mapRecordType]='DEP' AND [mapActionCode] IS NOT NULL AND [mapJobID] = @intJobID
AND [mapErrorCode] IS NULL AND Field1 = EMP.Field1)


SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Update actionCode where a dependant reaches 26
SET @varLogMsg = 'Update actionCode where a dependant reaches 26'

UPDATE EMP
SET mapActionCode = 'C'
FROM DATAIOGeneric EMP
INNER JOIN ArchiveDATAIOGeneric DEP
ON DEP.Field1 = EMP.Field1 AND DEP.mapJobID = EMP.mapJobID AND DEP.[mapRecordType]='DEP'
INNER JOIN DataIOMember ME
ON DEP.KeyField3= ME.MemberID AND DEP.mapJobId=ME.mapJobId AND ME.RelationCode=18
WHERE
EMP.[mapRecordType]='EMP' AND
EMP.[mapActionCode] IS NULL AND
EMP.[mapJobID] = @intJobID AND
EMP.[mapErrorCode] IS NULL AND
DEP.Field8 = 'C' AND
DATEADD(YEAR,26,ME.BirthDate) < GETDATE() AND
ISNULL(DEP.Field9,1) != 'Over 25'

SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--Error out dependant children over 25
SET @varLogMsg = 'Error out dependant children over 25'

UPDATE
DEP
SET
DEP.Field9 = 'Over 25'
FROM
DATAIOGeneric DEP
INNER JOIN DataIOMember ME
ON  DEP.KeyField3= ME.MemberID
AND  DEP.mapJobId=ME.mapJobId
AND  ME.RelationCode=18
WHERE
DEP.[mapRecordType]='DEP' AND
DATEADD(YEAR,26,ME.BirthDate) < GETDATE() AND
DEP.[mapJobID] = @intJobID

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
