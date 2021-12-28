Create PROCEDURE stage.sp_Master_ChangeTracking (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int = 0,
	@debug Bit = 0)

As

/******************************************************
Procedure : Master_Logic

Purpose : This SP will Execute the steps required to perform change tracking on the Output Tables

Input parameters : @client_id,@map_job_id ,@map_queue_id, @debug

Output parameters : None

Return code : None

DepEndencies : None

Revision history :

Example : Exec [sp_Master_ChangeTracking] 22034,2966,9999,1
Date Author Reference Change Description
03/01/13 G FINN QC# Initial version

*******************************************************/

Begin

	Declare @error_number Int
	Declare @log_message VarChar(2000)
	Declare @error_message VarChar(2000)
	Declare @sp_name VarChar(100)
	Declare @param_list VarChar(200)
	Declare @reg_value VarChar(200)
	Declare @test_mode Int
	Declare @outbound_changes Int
	Declare @Interface_type_id Int
	Declare @archive_queue_id Int
	Declare @table_count Int
	Declare @table_increment Int
	Declare @table_id Int
	Declare @table_name VarChar(100)
	Declare @archive_table_name VarChar(100)
	Declare @history_table_name VarChar(100)
	Declare @file_format_id Int
	Declare @Join_clause VarChar(300)
	Declare @map_record_type VarChar(10)
	Declare @new_flag char(5)
	Declare @changed_flag char(5)
	Declare @termed_flag char(5)
	Declare @termed_changed_flag char(5)
	Declare @add_back_term Bit
	Declare @add_back_term_change Bit
	Declare @exclude_future_terms Bit
	Declare @exclude_new_records Bit
	Declare @exclude_new_termed_records Bit
	Declare @Update_term_date Bit
	Declare @term_date_field_name VarChar(100)
	Declare @term_date_source_name VarChar(100)
	Declare @term_date_source_field_name VarChar(100)
	Declare @term_date_source_Join_clause VarChar(300)
	Declare @term_date_add_days Int
	Declare @include_n_days_termed Int
	Declare @term_date_for_Nulls smallInt
	Declare @term_date_format Int
	Declare @Update_statement VarChar(MAX)
	Declare @Update_statement_1 VarChar(MAX)
	Declare @Update_statement_2 VarChar(MAX)
	Declare @del_statement VarChar(MAX)
	Declare @ins_statement VarChar(MAX)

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

	Declare @TablesToTrack Table (
		Id Int Identity (1,1),
		mapTableId Int,
		TableName VarChar(100),
		mapFileFormatID Int,
		mapRecordType VarChar(10),
		ArchiveTableName VarChar(100),
		HistoryTableName VarChar(100),
		NewFlag Char(5),
		ChangedFlag Char(5),
		TermedFlag Char(5),
		TermedChangedFlag Char(5),
		AddBackTerm Bit,
		AddBackTermChange Bit,
		ExcludeFutureTerms Bit,
		ExcludeNewRecords Bit,
		ExcludeNewTermedRecords Bit,
		IncludEndaysTermed Int,
		JoinClause VarChar(300),
		UpdateTermDate Bit,
		TermDateFieldName VarChar(100),
		TermDateSourceName VarChar(100),
		TermDateSourceFieldName VarChar(100),
		TermDateSourceJoinClause VarChar(100),
		TermDateAddDays Int,
		TermDateForNulls SmallInt,
		TermDateFormat Int)

	Select @sp_name = object_name(@@procid)

	Begin Try
		/*************************************************************************
		GET JOB PARAMETERS
		*************************************************************************/

		Set @log_message = 'Get Archive Queue ID:'

		Exec sp_mapGetDBRegValue
			@map_client_id,
			@map_job_id,
			'ArchiveQueueID',
			@reg_value Output

		Set @archive_queue_id = IsNull(@reg_value,-1)

		Set @log_message = @log_message + Cast(@archive_queue_id As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Fill Table Variable with all tables to perform track changes on
		*************************************************************************/
		Set @log_message = 'Determine Tables to Track'

		Insert Into @TablesToTrack
		Select
			MT.[mapTablesID],
			MT.[TableName],
			MJTC.[mapFileFormatID],
			MJTC.[mapRecordType],
			MT.[ArchiveTableName],
			MT.[HistoryTableName],
			MJTC.[NewFlag],
			MJTC.[ChangedFlag],
			MJTC.[TermedFlag],
			MJTC.[TermedChangedFlag],
			MJTC.[AddBackTerm],
			MJTC.[AddBackTermChange],
			MJTC.[ExcludeFutureTerms],
			MJTC.[ExcludeNewRecords],
			MJTC.[ExcludeNewTermedRecords],
			MJTC.[IncludEndaysTermed],
			MJTC.[ArchiveJoinClause],
			MJTC.[UpdateTermDate],
			MJTC.[TermDateFieldName],
			MJTC.[TermDateSourceName],
			MJTC.[TermDateSourceFieldName],
			MJTC.[TermDateSourceJoinClause],
			MJTC.[TermDateAddDays],
			MJTC.[TermDateForNulls],
			MJTC.[TermDateFormat]
		From mapJobsTrackChanges MJTC
		Inner Join [mapTables] As MT
			On MJTC.[mapTablesID] = MT.MapTablesId
		Where MJTC.mapJobsID=@map_job_id

		Set @table_count =@@RowCount
		Set @table_increment=0

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		--Loop Through all the Tables And perform the Track Changes Logic.
		While (@table_increment < @table_count)
		Begin
			Set @table_increment = @table_increment + 1

			--Get the Table Details
			Select
				@table_id = T.[mapTableId],
				@table_name = T.[TableName],
				@archive_table_name = T.[ArchiveTableName],
				@history_table_name = T.[HistoryTableName],
				@file_format_id = T.[mapFileFormatID],
				@map_record_type = T.[mapRecordType],
				@new_flag = T.NewFlag,
				@changed_flag = T.ChangedFlag,
				@termed_flag = T.TermedFlag,
				@termed_changed_flag = T.TermedChangedFlag,
				@add_back_term = T.AddBackTerm,
				@add_back_term_change = T.AddBackTermChange,
				@exclude_future_terms = T.ExcludeFutureTerms,
				@exclude_new_records = T.ExcludeNewRecords,
				@exclude_new_termed_records = T.ExcludeNewTermedRecords,
				@include_n_days_termed = T.[IncludEndaysTermed],
				@Join_clause = T.JoinClause,
				@Update_term_date = T.UpdateTermDate,
				@term_date_field_name = T.TermDateFieldName,
				@term_date_source_name = T.TermDateSourceName,
				@term_date_source_field_name = T.TermDateSourceFieldName,
				@term_date_source_Join_clause = T.TermDateSourceJoinClause,
				@term_date_add_days = T.TermDateAddDays,
				@term_date_for_Nulls = T.TermDateForNulls,
				@term_date_format = T.TermDateFormat
			From @TablesToTrack As T
			Where T.ID = @table_increment

			/*********************************************************
			Load the data From the Hisory table to the Archive Table
			**********************************************************/
			Set @log_message = 'Change Tracking Beginning for Table' + @table_name
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

			If (    @archive_queue_id <> -1
				And Not Exists(Select Top 1 * From mapJobsQueue Where mapJobsQueueID= @archive_queue_id And mapJobsId =@map_job_id ))
				RAISERROR('The ArchiveQueueId is invalid!',16,1)

			Set @del_statement = 'Delete From ' + @archive_table_name + ' Where mapJobId=' + Cast(@map_job_id As VarChar)

			IF (@archive_queue_id=-1)
				Set @ins_statement = ''
			Else
				Set @ins_statement = 'Insert Into ' + @archive_table_name + ' Select * From ' + @history_table_name + ' Where mapArchiveBeginQueueID<=' + Cast(@archive_queue_id As VarChar) + ' And mapArchiveEndQueueID>=' + Cast(@archive_queue_id As VarChar) + ' And mapJobId=' + Cast(@map_job_id As VarChar)

			IF (@debug = 1)
			Begin
				Exec sp_PrIntVarCharMax @del_statement
				Exec sp_PrIntVarCharMax @ins_statement
			End
			Else
			Begin
				Set @log_message = 'Loading Archive Data for Table' + @table_name
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
				Exec (@del_statement)
				Exec (@ins_statement)
			End

			/*********************************************************
			Flag the New/Termed/Changed/ChangedTermed Records
			**********************************************************/
			Exec sp_Master_MarkActionCodes
				@map_job_id,
				@map_queue_id,
				@archive_queue_id,
				@table_id,
				@file_format_id,
				@map_record_type,
				@table_name,
				@archive_table_name,
				@new_flag,
				@changed_flag,
				@termed_flag,
				@termed_changed_flag,
				@add_back_term,
				@add_back_term_change,
				@Join_clause,
				@debug

			/**********************************************************************************************
			Set Coverage End Date for termed records
			**********************************************************************************************/
			IF (@Update_term_date=1)
			Begin
				--If a lookup table has been specified then Join to the table
				If IsNull(@term_date_source_name,'') <> ''
				Begin
					Set @Update_statement = 'Update out Set ' + @term_date_field_name + '='
					Set @Update_statement = @Update_statement + 'Convert(VarChar (10),DateAdd(day,' + IsNull(Cast(@term_date_add_days As VarChar(10)),'0')
					Set @Update_statement = @Update_statement + ',B.' + @term_date_source_field_name + '),' + IsNull(Cast(@term_date_format As VarChar),'101') + ')' + ' From ' + @table_name + ' As out'
					Set @Update_statement = @Update_statement + ' Inner Join ' + @term_date_source_name + ' As B'
					Set @Update_statement = @Update_statement + ' On ' + @term_date_source_Join_clause
					Set @Update_statement = @Update_statement + ' Where out.mapJobID=' + Cast(@map_job_id As VarChar)
					Set @Update_statement = @Update_statement + ' And out.mapIsTermed=1'
					If (IsNull(@map_record_type,'') <> '')
						Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''
					If (@debug = 0)
					Begin
						Set @log_message = 'Update Term Dates:' + @table_name
						Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
						Exec (@Update_statement)
					End
					Else
					Begin
						Exec sp_PrIntVarCharMax @Update_statement
					End
				End

				If IsNull(@term_date_for_Nulls,'0')> 0
				Begin

					Set @Update_statement = 'Update out Set ' + @term_date_field_name + '='
					Set @Update_statement = @Update_statement + ' dbo.mapGetBusinessDate(' + Cast(@term_date_for_Nulls As VarChar) + ',' + IsNull(Cast(@term_date_format As VarChar),'101') + ')'
					Set @Update_statement = @Update_statement + ' From ' + @table_name + ' As out'
					Set @Update_statement = @Update_statement + ' Where out.mapIsTermed=1'
					Set @Update_statement = @Update_statement + ' And out.' + @term_date_field_name + ' Is Null'
					Set @Update_statement = @Update_statement + ' And out.mapJobID=' + Cast(@map_job_id As VarChar)

					If (IsNull(@map_record_type,'') <> '')
						Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''

					If (@debug = 0)
					Begin
						Set @log_message = 'Update Term Dates for Nulls:' + @table_name
						Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
						Exec (@Update_statement)
					End
					Else
					Begin
						Exec sp_PrIntVarCharMax @Update_statement
					End
				End
			End

			/**********************************************************************************************
			Exclude New Records
			**********************************************************************************************/
			IF (@exclude_new_records=1)
			Begin
				Set @Update_statement = 'Update out Set mapErrorCode = 95 '
				Set @Update_statement = @Update_statement + ' From ' + @table_name + ' As out'
				Set @Update_statement = @Update_statement + ' Where out.mapActionCode=''' + IsNull(RTRIM(@new_flag),'N') + ''''
				Set @Update_statement = @Update_statement + ' And out.mapErrorCode IS Null'
				Set @Update_statement = @Update_statement + ' And out.mapJobID=' + Cast(@map_job_id As VarChar)

				If (IsNull(@map_record_type,'') <> '')
					Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''

				IF (@debug = 0)
				Begin
					Set @log_message = 'Excluding Nre records:' + @table_name
					Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
					Exec (@Update_statement)
				End
				Else
				Begin
					Exec sp_PrIntVarCharMax @Update_statement
				End
			End

			/**********************************************************************************************
			Exclude New Termed Records - Termed records are any records which have a Term Date <=Today's Date
			/ **********************************************************************************************/

			If (@exclude_new_termed_records=1)
			Begin
				Set @Update_statement = 'Update out Set mapErrorCode=96'
				Set @Update_statement = @Update_statement + ' From ' + @table_name + ' As out'
				Set @Update_statement = @Update_statement + ' Where out.mapActionCode=''' + IsNull(RTRIM(@new_flag),'N') + ''''
				Set @Update_statement = @Update_statement + ' And out.mapIsTermed=1'
				Set @Update_statement = @Update_statement + ' And out.mapErrorCode IS Null'
				Set @Update_statement = @Update_statement + ' And out.mapJobID=' + Cast(@map_job_id As VarChar)

				If (IsNull(@map_record_type,'') <> '')
					Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''

				If (@debug = 0)
				Begin
					Set @log_message = 'Excluding New Termed Records:' + @table_name
					Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
					Exec (@Update_statement)
				End
				Else
				Begin
					Exec sp_PrIntVarCharMax @Update_statement
				End
			End

			/**********************************************************************************************
			Exclude Future Terms -Termed records are any records which have a Term Date > Today's Date
			/ **********************************************************************************************/
			If (@exclude_future_terms=1)
			Begin
				Set @Update_statement = 'Update out Set mapErrorCode=97'
				Set @Update_statement = @Update_statement + ' From ' + @table_name + ' As out'
				Set @Update_statement = @Update_statement + ' Where out.' + @term_date_field_name + '>GetDate()'
				Set @Update_statement = @Update_statement + ' And out.mapErrorCode IS Null'
				Set @Update_statement = @Update_statement + ' And out.mapJobID=' + Cast(@map_job_id As VarChar)

				If (IsNull(@map_record_type,'') <> '')
					Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''

				If (@debug = 0)
				Begin
					Set @log_message = 'Excluding Future Terms:' + @table_name
					Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
					Exec (@Update_statement)
				End
				Else
				Begin
					Exec sp_PrIntVarCharMax @Update_statement
				End
			End

			/**********************************************************************************************
			Exclude Termed Records because they should only be sent for X Number of days
			/ **********************************************************************************************/
			Set @Update_statement = 'Update out Set mapErrorCode=98'
			Set @Update_statement = @Update_statement + ' From ' + @table_name + ' As out'
			Set @Update_statement = @Update_statement + ' Where out.mapTermedXDays> ' + Cast(IsNull(@include_n_days_termed,'0') As VarChar)
			Set @Update_statement = @Update_statement + ' And out.mapErrorCode IS Null'
			Set @Update_statement = @Update_statement + ' And out.mapIsTermed=1'
			Set @Update_statement = @Update_statement + ' And out.mapJobID=' + Cast(@map_job_id As VarChar)

			If (IsNull(@map_record_type,'') <> '')
				Set @Update_statement = @Update_statement + ' And out.mapRecordType=''' + @map_record_type + ''''

			If (@debug = 0)
			Begin
				Set @log_message = 'Excluding Terms Past X Days:' + @table_name
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
				Exec (@Update_statement)
			End
			Else
			Begin
				Exec sp_PrIntVarCharMax @Update_statement
			End
		End
	End Try

	Begin Catch

		--Get the SP name
		Select @sp_name = object_name(@@procid)

		-- Store the Error Message in the var
		Select @error_message = 'Error Number is:' + + Cast(ERROR_NUMBER() As VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @error_message = @sp_name + ' :: ' + IsNull(@error_message,'')

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0


		RAISERROR(@error_message, 16, 1)

	End Catch;
End



go
dba.stagetodbo
go
