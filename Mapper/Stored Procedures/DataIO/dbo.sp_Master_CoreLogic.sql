Create Procedure stage.sp_Master_CoreLogic (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int = 0,
	@debug Bit = 0)

As

/******************************************************
Procedure : Master_Logic

Purpose : This SP will Execute all the core logic steps associated with the partular job/Interface type

Input parameters : @client_id,@map_job_id ,@map_queue_id, @debug

Output parameters : None

Return code : None

DepEndencies : None

Revision history :

Date Author Reference Change Description
03/01/13 G FINN QC# Initial version

*******************************************************/
Begin

	Declare @error_message VarChar(4000)
	Declare @sp_name VarChar(100)
	Declare @standard_logic_sp VarChar(100)
	Declare @custom_logic_sp VarChar(100)
	Declare @custom_logic_sql VarChar(MAX)
	Declare @standard_track_change_sp VarChar(100)
	Declare @custom_track_change_sp VarChar(100)
	Declare @custom_transform_sp VarChar(100)
	Declare @custom_track_change_sql VarChar(max)
	Declare @log_message VarChar(255)
	Declare @param_list VarChar(200)
	Declare @reg_value VarChar(200)
	Declare @test_mode Int
	Declare @outbound_changes Int
	Declare @Interface_type_id Int

	/*
	Declare @map_client_id Int
	Declare @map_job_id Int
	Declare @map_queue_id Int
	Declare @debug Bit

	Set @map_job_id = 1450
	Set @map_client_id = 7001
	Set @map_queue_id =0
	Set @debug=0
	*/


	Set NoCount On

	Begin Try

		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		/*************************************************************************
		GET JOB PARAMETERS
		*************************************************************************/
		Set @log_message = 'Get Job Parameters'

		Select
			@Interface_Type_id = J.mapInterfaceTypeID ,
			@test_mode = JP.TestMode,
			@outbound_changes = JP.OutboundChangesOnly,
			@standard_logic_sp=IT.StandardJobLogicSP,
			@standard_track_change_sp = IT.StandardCustomTrackChangeSP,
			@custom_logic_sp = JR1.Value,
			@custom_logic_sql = JR2.Value,
			@custom_track_change_sp = JR3.Value,
			@custom_track_change_sql = JR4.Value,
			@custom_transform_sp = JR5.Value
		From mapJobs J
		Inner Join mapJobsPrefs JP
			On	JP.mapJobsID=J.mapJobsID
		Inner Join mapInterfaceTypes IT
			On	J.mapInterfaceTypeID=IT.mapInterfaceTypeID
		Left Join  mapjobsRegisTry JR1
			On	JR1.mapJobsID = J.mapjobsid
			And JR1.KeyValue='CustomLogicSP'
		Left Join  mapjobsRegisTry JR2
			On	JR2.mapJobsID = J.mapjobsid
			And JR2.KeyValue='CustomLogicSQL'
		Left Join  mapjobsRegisTry JR3
			On	JR3.mapJobsID = J.mapjobsid
			And JR3.KeyValue='CustomTrackChangeSP'
		Left Join  mapjobsRegisTry JR4
			On	JR4.mapJobsID = J.mapjobsid
			And JR4.KeyValue='CustomTrackChangeSQL'
		Left Join  mapjobsRegisTry JR5
			On	JR5.mapJobsID = J.mapjobsid
			And JR5.KeyValue='CustomTransformSP'
		Where	J.mapJobsID = @map_job_id

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		Set @param_list = ' ' + Cast(@map_client_id as VarChar) + ', ' + Cast(@map_job_id as VarChar) + ', ' + Cast(@map_queue_id as VarChar) + ', ' + Cast(@debug as VarChar)

		/*************************************************************************
		DELETE DATA ALREADY IN OUTPUT TABLES
		POPULATE OUTPUT TABLES USING SP
		*************************************************************************/

		Exec sp_Master_ClearTables @map_client_id,@map_job_id, @map_queue_id,2,@debug

		/*************************************************************************
		Custom Transform SP
		*************************************************************************/
		If (@custom_transform_sp Is Not Null)
		Begin
			Set @log_message = 'Custom Transform SP:' + @custom_transform_sp + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@custom_transform_sp + @param_list)
		End

		/*************************************************************************
		Standard Job Logic SP
		*************************************************************************/
		If (@standard_logic_sp Is Not Null)
		Begin
			Set @log_message = 'Standard Logic SP:' + @standard_logic_sp + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@standard_logic_sp + @param_list)
		End

		/*************************************************************************
		Custom Job Logic SP
		*************************************************************************/
		If (@custom_logic_sp Is Not Null)
		Begin
			Set @log_message = 'Custom Logic SP:' + @custom_logic_sp + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@custom_logic_sp + @param_list)
		End

		/*************************************************************************
		Custom Job Logic SQL
		*************************************************************************/
		If (@custom_logic_sql Is Not Null)
		Begin
			Set @log_message = 'Custom Logic SQL:'
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Exec sp_ExecSQL @map_client_id, @map_job_id, @map_queue_id,@custom_logic_sql
		End

		/*************************************************************************
		Standard Track Change Logic
		*************************************************************************/
		Set @log_message = 'Standard Track Change Logic '
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
		Exec sp_Master_ChangeTracking @map_client_id,@map_job_id, @map_queue_id,@debug

		/*************************************************************************
		Standard Track Change SP
		*************************************************************************/
		If (@standard_track_change_sp Is Not Null)
		Begin
			Set @log_message = 'Standard Track Change SP:' + @standard_track_change_sp + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@reg_value + @param_list)
		End

		/*************************************************************************
		Custom Track Change SP
		*************************************************************************/
		Set @log_message = 'Custom Track Change SP'

		If (@custom_track_change_sp Is Not Null)
		Begin
			Set @log_Message = 'Custom Track Change SP:' + @custom_track_change_sp + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@custom_track_change_sp + @param_list)
		End

		/*************************************************************************
		Custom Track Change SQL
		*************************************************************************/
		Set @log_message = 'Custom Track Change SQL'

		If (@custom_track_change_sql Is Not Null)
		Begin
			Set @log_Message = 'Custom Track Change SQL:'
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Exec sp_ExecSQL @map_client_id, @map_job_id, @map_queue_id,@custom_track_change_sql
		End

		/*************************************************************************
		Archive Data
		*************************************************************************/
		If (@test_mode=0)
		Begin
			Set @log_message = 'Archive Data'
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Exec sp_Master_Archive @map_client_id,@map_job_id, @map_queue_id,@debug
		End

		/*************************************************************************
		UPDATE JOB FILENAME
		*************************************************************************/
		Set @log_message = 'Update the Job File Name'
		Exec sp_br_UpdateJobFileName @map_client_id,@map_job_id
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		UPDATE RestoreArchiveFromJobsQueueID RegisTry Key If Test Mode is off
		*************************************************************************/
		If (@test_mode=0)
		Begin
			Set @log_message = 'Update the ArchiveQueueID Registry Key'
			Delete
			From mapJobsRegistry
			Where	mapJobsID = @map_job_id
				And KeyValue = 'ArchiveQueueID'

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
				'ArchiveQueueID',
				@map_queue_id,
				GetDate(),
				'MCC'
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
		End
	End Try

	Begin Catch

	-- Store the Error Message in the var
	Select @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as VarChar)

	/*************************************************************************
	Log Error And Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0


	RAISERROR(@error_message, 16, 1)

	End Catch
End

go
dba.stagetodbo
go
