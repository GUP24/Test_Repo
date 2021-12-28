Create Procedure stage.sp_Master_ClearTables (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int =0,
	@table_direction SmallInt,
	@debug Bit =0)

As

/******************************************************
Procedure : sp_Master_ClearTables

Purpose : This SP will clear all data associated with the partular job/Interface type

Input parameters : @map_client_id,@map_job_id ,@map_queue_id, @table_direction (1=Transform, 2=Output) @debug

Output parameters : None

Return code : None

Dependencies : None

Revision history :

Date Author Reference Change Description
03/01/13 G FINN QC# Initial version

*******************************************************/
Begin

	Declare @sql_code VarChar(8000)
	Declare @sp_name VarChar(100)
	Declare @log_Message VarChar(255)
	Declare @Transform_Table_Prefix VarChar(200)
	Declare @Output_Table_Prefix VarChar(200)
	Declare @table_name VarChar(100)
	Declare @record_count Int
	Declare @record_pos Int
	Declare @error_message VarChar(4000)
	Declare @error_severity Int
	Declare @error_state Int
	Declare @reTry Bit =1
	Declare @tries TINYInt

	Begin Try

		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		/*************************************************************************
		GET JOB PARAMETERS
		*************************************************************************/
		Set @log_Message = 'Get Table Information'

		Select
			@Transform_Table_Prefix = IT.TransformTablePrefix,
			@Output_Table_Prefix = IT.OutputTablePrefix
		From mapJobs J
		Inner Join mapInterfaceTypes IT
			On J.mapInterfaceTypeID = IT.mapInterfaceTypeID
		Where J.mapJobsID = @map_job_id

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		GET THE TABLES TO PURGE
		*************************************************************************/
		Create Table #tmpTables (
			recordPosition Int identity(1,1),
			TableName VarChar(100))

		Insert Into #tmpTables (TableName)
		Select Distinct Name From sys.tables
		Where	TYPE = 'U'
			And Name LIKE @Transform_Table_Prefix + '%'
			And SCHEMA_NAME(schema_id) = 'dbo'
			And @table_direction=1
		Union
		Select Distinct Name From sys.tables
		Where	TYPE = 'U'
			And Name LIKE @Output_Table_Prefix + '%'
			And SCHEMA_NAME(schema_id) = 'dbo'
			And @table_direction=2

		Select	@record_count = count(*),
				@record_pos = 1
		From #tmpTables

		-- Loop through all the tables
		While (@record_pos <= @record_count)

		Begin

			Select @table_name = TableName
			From #tmpTables
			Where recordPosition = @record_pos

			Set @log_Message = 'Starting Purging for table:' + @table_name
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

			Set @sql_code = 'Delete From ' + @table_name + ' Where mapJobID = ' + CAST(@map_job_id as VarChar)

			Set @tries = 1
			While (@retry = 1)
				Begin
					Begin Try
						If (@debug=1)
							Print (@sql_code)
						Else
							Exec (@sql_code)
						Break
					End Try
					Begin Catch
						Set @error_message = ERROR_MESSAGE()

						--If this is a deadlock then Try again - max retries 5 times
						If ( ERROR_NUMBER() = 1205 )
						Begin
							Set @tries = @tries + 1
							If (@tries > 5) -- Check whether ReTry Counter reached 5
							Begin
								Set @reTry=0
								Raiserror(@error_message, 18, 1)
							End
							Else
							Begin
								Set @reTry=1
								WaitFor Delay '00:00:05'
								Continue
							End
						End
						Else
						Begin
							Set @reTry=0
							Raiserror(@error_message, 18, 1)
						End

					End Catch;
				End

			Set @record_pos = @record_pos + 1

		End

		Drop Table #tmpTables

	End Try

	Begin Catch
		Set @error_message = @sp_name + ' :: ' + ERROR_MESSAGE()
		Raiserror(@error_message, 16, 1)
	End Catch
End

go
dba.stagetodbo
go
