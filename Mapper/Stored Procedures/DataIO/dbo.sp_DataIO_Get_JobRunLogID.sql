CREATE PROCEDURE stage.sp_DataIO_Get_JobRunLogID
(
	@intClientID	int,
	@intJobID		int
)

AS

/******************************************************************
Purpose :	This Proc will get the mapJobRunLogID.

Inputs  :   ClientID
			JobID

Returns :   None

Authors	:	Bobby Viall			08/19/2010

History:	Jeremy Gannaway		08/12/2012 (QC# 164803)
			-Added a call to sp_insert_mapFileLoadLog 		
Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @currDate			datetime = GetDate()

SET		@varSPName = 'sp_DataIO_Get_JobRunLogID'
SET		@varLogMsg = 'sp_insert_mapFileLoadLog'

EXEC sp_insert_mapFileLoadLog @intJobID, NULL, NULL, NULL, @currDate, @intJobRunLogID output

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
END
	
-- Store the new JobRunLogID value in the CurrentJobRunLogID registry key
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
IF(@vcRegValue IS NOT NULL)
BEGIN
	SET @varLogMsg = 'Update the CurrentJobRunLogID registry key with the new JobRunLogID value'

	UPDATE	mapJobsRegistry 
	SET		Value				= @intJobRunLogID,
			DataChangeDate		= GetDate(),
			AuditLogonID		= 'MCC'
	WHERE	mapJobsID			= @intJobID
		AND	KeyValue			= 'CurrentJobRunLogID'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
END
ELSE
BEGIN
	SET @varLogMsg = 'Insert the CurrentJobRunLogID registry key and the new JobRunLogID value'

	INSERT INTO	mapJobsRegistry 
			(mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)  
	SELECT	@intClientID, @intJobID, 'CurrentJobRunLogID', @intJobRunLogID, GetDate(), 'MCC'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
END

IF @@ERROR != 0 
BEGIN
	SET @intError = 2
	GOTO ERRORHANDLER
END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)
	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem setting the new JobRunLogID. '
			WHEN 2 THEN 'Error - There was a problem storing the new JobRunLogID. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
