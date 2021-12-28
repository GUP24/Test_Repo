create procedure stage.sp_auto_CheckJob_Rule_RestoreArchiveValue
      (
       		@intJobID		as	int,
       		@Exists			as	bit OUTPUT
      )

AS


/******************************************************************
Purpose : This Procedure will return a value of @Exists = 1 if the job registry value for the
	  key RestoreArchiveFromLoadLogID is either -1 OR a valid mapFileLoadLogID for the job


Inputs  : intJobID 	- 	JobID
	  Exists	-	Returns a 1 for successful validation of RestoreArchiveFromLoadLogID, 0 otherwise

Returns : None

Authors : Richard W Collins	Mar-4-2014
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

SET @Exists = 0

IF(
    EXISTS
    (
        SELECT *
    	FROM mapJobsRegistry
    	WHERE mapJobsID = @intJobID
	AND KeyValue = 'RestoreArchiveFromLoadLogID'
    )
)
BEGIN
IF(
    EXISTS
    (
	SELECT *
	FROM mapJobsRegistry
	WHERE mapJobsID = @intJobID
	AND KeyValue = 'RestoreArchiveFromLoadLogID' and Value = '-1'
    )
  )
  BEGIN
    SET @Exists = 1
  END
  ELSE
  BEGIN

    IF(
        EXISTS
        (
  	  SELECT TOP 1 1
  	  FROM mapFileLoadLog
  	  WHERE mapJobsID = @intJobID
  	  AND mapFileLoadLogID in
	  (
	    SELECT CAST(Value as int) as RAFileLoadLogID
	    FROM mapJobsRegistry
	    WHERE mapJobsID = @intJobID
	    AND KeyValue = 'RestoreArchiveFromLoadLogID'
	  )
        )
      )
    BEGIN
      SET @Exists = 1
    END

  END
END
ELSE
BEGIN
  SET @Exists = 1
END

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
