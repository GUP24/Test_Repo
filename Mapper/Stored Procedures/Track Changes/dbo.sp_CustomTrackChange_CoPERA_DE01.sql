create procedure stage.sp_CustomTrackChange_CoPERA_DE01
      (
       @intClientID  as int,
       @intJobID  as int,
       @intJobRunLogID  as int,
       @intTestMode  as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )

AS

/******************************************************************
Purpose : This proc will run job-specific Track Change Logic for Copera DE01

Returns :   None

Authors :   Larry Huse 6/28/17 - QC #207354

History :


Notes :

*******************************************************************/

DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
DECLARE @varSPName  varchar(200)
DECLARE @varMessage  varchar(200)
DECLARE @iRowCount INT
DECLARE @dteCurrentDate DATETIME
declare @dteCurrentDateString varchar(10)
DECLARE @dteEndDate DATETIME
declare @dteEndDateString varchar(10)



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


SET @varStoredProc = OBJECT_NAME(@@PROCID)


  /*************************************************************************
  Error out those records where New Option = No Coverage
  *************************************************************************/	

  Set  @varLogMsg = 'Error out those records where New Option = No Coverage'

  Update DI
	  Set mapErrorCode = '95'
  From DataIOGenericBSWIFT DI
  Where	DI.mapJobID = @intJobID 
	and mapErrorCode is null
	  and DI.Field11 = 'No Coverage'
	

  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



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
