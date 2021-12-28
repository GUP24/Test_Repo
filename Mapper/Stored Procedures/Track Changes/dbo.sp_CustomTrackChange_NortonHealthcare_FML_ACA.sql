create procedure stage.sp_CustomTrackChange_NortonHealthcare_FML_ACA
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
Purpose : Custom Track Changing Logic

Returns : None

Authors : Larry Huse 3/4/16 - Initial creation - QC #205126
					
Notes:

*******************************************************************/


DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
Declare @vcRegValue   varchar(255)

DECLARE @runDate DATETIME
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

 SET  @intClientID  = 22056
 SET  @intJobID    = 4486
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/


BEGIN TRY

SET @varStoredProc = object_name(@@procid)



SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue      @intClientID,
                              @intJobID,
                             'JobRunDate',
                              @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
 SET @runDate = GETDATE()
END
ELSE
BEGIN
 SET @runDate = CONVERT(datetime, @vcRegValue)
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



IF (@intTrackChanges=1)
BEGIN

	--SET @varLogMsg = 'Add back records from previous run that had an error code of 99.'


	--INSERT INTO [dbo].[DataIOGenericFMLA]
	--		   ([mapJobID]
	--		   ,[mapJobRunLogID]
	--		   ,[mapDirectionFlag]
	--		   ,[mapSystemID]
	--		   ,[mapClientID]
	--		   ,[mapRecordType]
	--		   ,[mapActionCode]
	--		   ,[KeyField1]
	--		   ,[KeyField2]
	--		   ,[KeyField3]
	--		   ,[Field1]
	--		   ,[Field2]
	--		   ,[Field3]
	--		   ,[Field4]
	--		   ,[Field5]
	--		   ,[Field6]
	--		   ,[Field7]
	--		   ,[Field8]
	--		   ,[Field9]
	--		   ,[Field10]
	--		   ,[Field11]
	--		   ,[Field12]
	--		   ,[Field13]
	--		   ,[Field14]
	--		   ,[Field15]
	--		   ,[Field16]
	--		   )

	--select @intJobID ,
	--	@intJobRunLogID ,
	--	mapDirectionFlag ,
	--	mapSystemID ,
	--	mapClientID ,
	--	mapRecordType ,
	--	'A' , -- mapActionCode 
	--	KeyField1 ,
	--	KeyField2 ,
	--	KeyField3 ,
	--	Field1 ,
	--	Field2 ,
	--	Field3 , 
	--	Field4 ,
	--	Field5 ,
	--	Field6 ,
	--	Field7 ,
	--	Field8 ,
	--	Field9 ,
	--	Field10 ,
	--	Field11 ,
	--	Field12 ,
	--	Field13 ,
	--	Field14 ,
	--	Field15 ,
	--	Field16

	--from ArchiveDataIOGenericFMLA
	--where mapJobID = @intJobID
	--and mapErrorCode = '99'

	--SET @iRowCount = @@ROWCOUNT
	--SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
	--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Set mapErrorCode = 99 for future leave period start dates'

	update DataIOGenericFMLA
	set mapErrorCode = '99'
	where mapJobID = @intJobID
	and convert(datetime,Field13) > @runDate
	and mapErrorCode is null
		
	SET @iRowCount = @@ROWCOUNT
	SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

 		
END


IF(@intTestMode = 0)
BEGIN

 update jr
 set [Value] = NULL
 from mapJobsRegistry jr
 where mapJobsID = @intJobID
 and KeyValue = 'JobRunDate'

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
