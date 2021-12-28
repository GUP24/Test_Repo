Create Procedure stage.sp_Master_AssignJobRunLog (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int =0)

As
Begin

	/******************************************************
	Procedure : sp_Master_AssignJobRunLog

	Purpose : This SP will assign the CurrentJobRunLogID Reg Key with the current QueueID value

	Input parameters : @client_id,@map_job_id ,@map_queue_id

	Output parameters : None

	Return code : None

	DepEndencies : None

	Revision history :

	Date Author Reference Change Description
	03/01/13 G FINN QC# Initial version

	*******************************************************/

	Declare @error_message VarChar(4000)
	Declare @sp_name VarChar(100)
	Declare @log_message VarChar(255)
	Declare @reg_value VarChar(200)
	Declare @vcRegValue VarChar(255)
	Declare @ArchiveQueueId Int

	Begin Try

		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		-- Store the new JobRunLogID value in the CurrentJobRunLogID registry key
		Exec sp_mapGetDBRegValue
			@map_client_id,
			@map_job_id,
			'CurrentJobRunLogID',
			@reg_value Output


			Exec sp_mapGetDBRegValue
				@map_client_id,
				@map_job_id,
				'ArchiveQueueID',
				@reg_value Output
			
			Set @ArchiveQueueId = @reg_value

			If		@map_queue_id < @ArchiveQueueId
				And	Exists (Select * From mapJobsPrefs Where mapJobsID = @map_job_id And TestMode = 0)
			Begin
				Set @log_message = 'CurrentJobRunLogID (' + Cast(@map_queue_id As VarChar)+ ') Is less than ArchiveQueueID(' + Cast(@ArchiveQueueId As VarChar)+ ')'
				RAISERROR(@log_message, 16, 1)
			End
			
		If (@reg_value is Not Null)
		Begin
			Set @log_message = 'Update the CurrentJobRunLogID registry key with the Jobs Queue value'

			Update mapJobsRegistry
				Set Value = @map_queue_id,
					DataChangeDate = GetDate(),
					AuditLogonID = 'MCC'
			Where	mapJobsID = @map_job_id
				And KeyValue = 'CurrentJobRunLogID'

		End
		Else
		Begin
			Set @log_message = 'Insert the CurrentJobRunLogID registry key with the Jobs Queue value'

			Insert Into mapJobsRegistry (
				mapEmployersID,
				mapJobsID,
				KeyValue,
				Value,
				DataChangeDate,
				AuditLogonID)
			Select
				@map_client_id,
				@map_job_id,
				'CurrentJobRunLogID',
				@map_queue_id,
				GetDate(),
				'MCC'

		End
		Set @log_message = @log_message + ' - ' + Cast(@map_queue_id As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message, 1, -1, @@ERROR

	End Try

	Begin Catch
		-- Store the Error Message in the var
		Select @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as VarChar)

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0

		RAISERROR(@error_message, 16, 1)
	End Catch

End

go
dba.stagetodbo
go
