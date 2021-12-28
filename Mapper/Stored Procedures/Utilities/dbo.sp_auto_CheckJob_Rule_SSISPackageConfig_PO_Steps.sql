create procedure stage.sp_auto_CheckJob_Rule_SSISPackageConfig_PO_Steps
      (
       		@intJobID		as	int,
       		@Exists			as	bit OUTPUT
      )

AS


/******************************************************************
Purpose : This Procedure will return a value of @Exists = 1 if the job mapJobSSISPackageConfig value for the
	  Process Order steps do not match with the Process Order steps for mapFunctionID = 69 (SSIS Executor)


Inputs  : intJobID 	- 	JobID
	  Exists	-	Returns a 1 for successful validation of RestoreArchiveFromLoadLogID, 0 otherwise

Returns : None

Authors : Richard W Collins	Mar-6-2014
	  QC #190117
	
History	:
*******************************************************************/




/*
DECLARE   @intJobID       int

SET   @intJobID  	 = 3336
*/

SET NOCOUNT ON

DECLARE @varSPName as varchar(255)
DECLARE @varMessage as varchar(255)

BEGIN TRY

CREATE TABLE #t3
(
	RecordID  int identity(1,1),
	mapProcessOrder  int
)

DECLARE @intRecordCount as int
DECLARE @intMaxRecordCount as int
DECLARE @intProcessOrder as int

SET	@Exists = 0

insert into #t3 (mapProcessOrder)
select ProcessOrder from mapProcessOrder where mapFunctionsID =69
and mapJobsID = @intJobID

SET @intRecordCount = 1
SELECT @intMaxRecordCount = COUNT(*) FROM #t3

WHILE(@intRecordCount <= @intMaxRecordCount)
BEGIN

	IF(NOT EXISTS(SELECT * FROM mapJobSSISPackageConfig c inner join #t3 t on t.mapProcessOrder = c.ProcessOrder WHERE c.mapJobID = @intJobID and t.RecordID = @intRecordCount))
	BEGIN
		SET @Exists = 1
	END
	

	SET @intRecordCount = @intRecordCount+ 1

END

DROP TABLE #t3


END TRY

BEGIN CATCH
 --Get the SP Name
 SELECT @varSPName = OBJECT_NAME(@@PROCID)

 -- Store the Error Message in the var
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

 IF @@TRANCOUNT > 0
  ROLLBACK TRANSACTION

 RAISERROR(@varMessage, 16, 1)

END CATCH

IF @@TRANCOUNT > 0
 COMMIT TRANSACTION;

go
dba.stagetodbo
go
