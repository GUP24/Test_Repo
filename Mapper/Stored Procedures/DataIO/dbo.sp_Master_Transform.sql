Create Procedure stage.sp_Master_Transform (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int = 0,
	@debug Bit = 0)

As

/******************************************************
Procedure : Master_Logic

Purpose : This SP will Execute the steps required to populate the transform tables based on
the partular job/Interface type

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
	Declare @transform_sp_name VarChar(100)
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
		Get Transform SP Details
		*************************************************************************/
		Set @log_message = 'Get Transform SP Details'

		Select
			@Interface_type_id = J.mapInterfaceTypeID ,
			@transform_sp_name = IT.StandardTransformSP
		From mapJobs J
		Inner Join mapJobsPrefs JP ON JP.mapJobsID=J.mapJobsID
		Inner Join mapInterfaceTypes IT ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID
		Where J.mapJobsID=@map_job_id

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		Set @param_list = ' ' + Cast(@map_client_id as VarChar) + ', ' + Cast(@map_job_id as VarChar) + ', ' + Cast(@map_queue_id as VarChar) + ', ' + Cast(@debug as VarChar)

		/*************************************************************************
		DELETE DATA ALREADY IN TRANSFORMATION TABLES
		POPULATE TRANSFORMATION TABLES USING SP
		--REORGANIZE THE TRANSFORMATION TABLE INDEXES
		*************************************************************************/
		If (@transform_sp_name Is Not Null)
		Begin
			Exec sp_Master_ClearTables @map_client_id,@map_job_id, @map_queue_id,1,@debug
			Set @log_Message = 'Transform Tables SP:' + @transform_sp_name + ';Parameter list:' + @param_list
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
			Execute (@transform_sp_name + @param_list)
			-- Exec [sp_ReorganizeTranformIndexes] @IntClientID, @IntJobID, @IntJobsQueueID
		End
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
