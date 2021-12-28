create procedure stage.sp_CustomTrackChange_CityOfMansfield_C03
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
Purpose : This Proc will update Field5 - (Action Code) for BSwift City of Mansfield C03

Returns : None

Authors : Patrick Killalea 05/02/2013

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

 SET  @intClientID  = 7047
 SET  @intJobID    = 2960
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_CityOfMansfield_C03'

IF (@intTrackChanges=1)
BEGIN


--Update Field5 with Action Type
SET @varLogMsg = 'Update Field5 with Action Type'

UPDATE DI

SET DI.Field5 =
CASE
 WHEN DI.mapActionCode = 'N' THEN 'A'
 WHEN DI.mapActionCode = 'T' THEN 'T'
 WHEN DI.mapActionCode = 'C' THEN 'C'
END

FROM DataIOGenericbSwift DI
WHERE DI.mapJobID = @intJobID
 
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
