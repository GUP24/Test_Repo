Create Procedure stage.sp_Master_Archive (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int =0,
	@debug BIT =0)

As
Begin

	/******************************************************
	Procedure : sp_Master_Archive

	Purpose : This SP will Execute the steps required to perform archiving On the Output Tables
	associated with the Jobs Interface Type

	Input parameters : @client_id,@map_job_id ,@map_queue_id, @debug

	Output parameters : None

	Return code : None

	Dependencies : None

	Revision history : Exec sp_Master_Archive 22034,2966,99999,1

	Example :
	Date Author Reference Change Description
	03/01/13 G FINN QC# Initial version

	*******************************************************/
	Set NoCount On

	Declare @error_number Int
	Declare @log_message VarChar(2000)
	Declare @error_message VarChar(2000)
	Declare @sp_name VarChar(100)
	Declare @out_Table_prefix VarChar(300)
	Declare @Table_count Int
	Declare @Table_position Int
	Declare @Table_id Int
	Declare @Table_name VarChar(100)
	Declare @archive_Table_name VarChar(100)
	Declare @history_Table_name VarChar(100)
	Declare @termed_changed_flag char(5)
	Declare @field_list VarChar(MAX)
	Declare @field_change_list VarChar(MAX)
	Declare @Join_fields VarChar(MAX)
	Declare @Select_statement VarChar(MAX)
	Declare @delete_statement VarChar(MAX)
	Declare @Insert_statement VarChar(MAX)
	Declare @update_statement VarChar(MAX)
	Declare @recordColumnCount Int
	Declare @recordColumnPosition Int
	Declare @recordIDCount Int
	Declare @recordIDPosition Int
	Declare @varIDField VarChar(100)
	Declare @varField VarChar(100)
	Declare @varSQLInsUpd VarChar(MAX)
	Declare @varSQLSelect VarChar(MAX)
	Declare @varSQL VarChar(MAX)

	Begin Try

		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		Set @log_message = 'Starting Archive Process:'
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

		/*************************************************************************
		Get Output Table Prefix
		*************************************************************************/
		Set @log_message = 'Get Output Table Prefix:'
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

		Select	@out_Table_prefix = IT.OutputTablePrefix
		From mapJobs J
		Inner Join mapInterfaceTypes IT On J.mapInterfaceTypeID=IT.mapInterfaceTypeID
		Where	J.mapJobsID = @map_job_id

		Set @log_message = @log_message + @out_Table_prefix
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

		-- Get the List of Tables to Archive
		Set @log_message = 'Get the List of Tables to Archive'
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

		Create Table #tmpTables (
			record_position Int identity(1,1),
			Table_id Int,
			Table_name VarChar(100),
			archive_Table_name VarChar(100),
			history_Table_name VarChar(100),
			termed_changed_flag Char(5))

		Insert Into #tmpTables (
			Table_id,
			Table_name,
			archive_Table_name,
			history_Table_name,
			termed_changed_flag)
		Select Distinct
			mt.mapTablesId,
			mt.TableName,
			mt.ArchiveTableName,
			mt.HistoryTableName,
			mjtc.TermedChangedFlag
		From mapTables mt
		Left Join mapJobsTrackChanges mjtc
			On	mt.mapTablesId = mjtc.mapTablesID
			And mjtc.mapJobsId=@map_job_id
		Where TableName Like @out_Table_prefix + '%'
		Order By TableName

		Select @Table_count = count(*), @Table_position = 1 From #tmpTables

		-- Loop through all the Tables
		While (@Table_position <= @Table_count)
		Begin

			Select
				@Table_id = Table_id,
				@Table_name = Table_name,
				@archive_Table_name = archive_Table_name,
				@history_Table_name = history_Table_name,
				@termed_changed_flag = termed_changed_flag
			From #tmpTables
			Where record_position = @Table_position

			If @archive_Table_name Is Not Null
			Begin
				Set @log_message = 'Starting Archive for Table:' + @Table_name
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

				Create Table #tmpColumns (
					recordPosition Int identity(1,1),
					Name VarChar(100),
					xType Int)

				-- Get field names and their datatypes for the current Table
				Insert Into #tmpColumns (Name, xType)
				Select '[' + c.Name + ']', c.system_type_id
				From sys.columns c
				Inner Join sys.objects o
					On c.object_ID = o.object_ID
				Where	o.type = 'U'
					And o.Name = @Table_name
					And c.Name Not IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapQueueID', 'mapClientID','mapTermedXDays','mapArchiveRecordID')

				/**********************************************************************************
				Update the Archive Table with the most Current Data in the Historic Archive Table
				**********************************************************************************/

				Set @delete_statement = 'Delete From ' + @archive_Table_name + ' Where mapJobId=' + Cast (@map_job_id as VarChar)
				Set @Insert_statement = 'Insert Into ' + @archive_Table_name + ' Select * From ' + @history_Table_name + ' Where mapJobId = ' + CAST(@map_job_id as VarChar) + ' And mapArchiveIsCurrent=1'

				If (@debug = 1)
				Begin
					Exec sp_PrintVarCharMax @delete_statement
					Exec sp_PrintVarCharMax @Insert_statement
				End
				Else
				Begin
					Set @log_message = 'Reading current Archive:' + @Table_name
					Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
					Exec (@delete_statement)
					Exec (@Insert_statement)
				End

				/**********************************************************************************
				Create a Temporary Table and Join the Current DataSet with the Archive DataSet
				**********************************************************************************/

				Create Table #AllRecords
				(
				out_record_id bigint,
				archive_record_id bigint,
				match bit
				)

				--Determine Join Clause
				Set @Join_fields=Null
				Select @Join_fields = Coalesce(@Join_fields + ' And ', '') + 'IsNull(out.' + [FieldName] + ','''') = IsNull(arc.' + [FieldName] + ','''')' From mapTablesPrimaryKeys Where mapTablesid = @Table_id
				Set @Join_fields = @Join_fields + ' And IsNull(out.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') = ' + CAST(@map_job_id AS VarChar)
				Set @Join_fields = @Join_fields + ' And IsNull(arc.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') = ' + CAST(@map_job_id AS VarChar)

				--JG - Added logic When defining @varFieldChangeList
				Set @field_change_list = Null
				Select @field_change_list = Case
												When xType IN (106) Then Coalesce(@field_change_list + ' And ', '') + 'IsNull(CONVERT(VarChar, out.' + [Name] + '),'''')=IsNull(CONVERT(VarChar, arc.' + [Name] + '),'''')'
												Else Coalesce(@field_change_list + ' And ', '') + 'IsNull(out.' + [Name] + ','''')=IsNull(arc.' + [Name] + ','''')'
											End
				From #tmpColumns

				--Perform full outer Join On DataIO Table and corresponding Archive Table and place in Temp Table
				Set @Select_statement = 'Insert Into #AllRecords '
				Set @Select_statement = @Select_statement + 'Select out.mapRecordID,arc.mapRecordID,Match = Case When (' + IsNull(@field_change_list,'1=1') + ') Then 1 Else 0 End'
				Set @Select_statement = @Select_statement + ' From ' + @Table_name + ' AS out Full Outer Join ' + @archive_Table_name + ' AS arc'
				Set @Select_statement = @Select_statement + ' On ' + @Join_fields
				Set @Select_statement = @Select_statement + ' Where IsNull(out.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') =' + CAST(@map_job_id AS VarChar)
				Set @Select_statement = @Select_statement + ' And IsNull(arc.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') =' + CAST(@map_job_id AS VarChar)
				Set @Select_statement = @Select_statement + ' And IsNull(out.mapActionCode,''A'') <> ''' + IsNull(@termed_changed_flag,'TC') + ''''

				If (@debug = 0)
				Begin
					Set @log_message = 'Comparing Data:' + @Table_name
					Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
					Exec (@Select_statement)
					If Exists (Select Count(out_record_id)From #AllRecords Group By out_record_id Having Count (out_record_id) > 1)
						RAISERROR('There are duplicate Key Fields - the Archiving process cannot be completed for duplicates!',16,1)
					If Exists (Select Count(archive_record_id)From #AllRecords Group By archive_record_id Having Count (archive_record_id) > 1)
						RAISERROR('There are duplicate Key Fields - the Archiving process canNot be completed for duplicates!',16,1)
				End
				Else
				Begin
					Print ('Create Table #AllRecords (out_record_id bigint,archive_record_id bigint,Match bit)')
					Exec sp_PrintVarCharMax @Select_statement
				End

				/**********************************************************************************
				Perform the Updates to the History Table
				**********************************************************************************/
				Declare @delete_records_statement VarChar(MAX)
				Declare @change_records_statement VarChar(MAX)
				Declare @no_change_records_statement VarChar(MAX)
				Declare @new_changed_records_Insert_statement VarChar(MAX)
				Declare @new_changed_records_Select_statement VarChar(MAX)
				Declare @field_Select_list VarChar(MAX)
				Declare @field_Insert_list VarChar(MAX)

				Set @delete_records_statement = Null
				Set @change_records_statement = Null
				Set @no_change_records_statement = Null
				Set @new_changed_records_Insert_statement = Null
				Set @new_changed_records_Select_statement = Null
				Set @field_Select_list = Null
				Set @field_Insert_list = Null

				--Deleted Records
				Set @delete_records_statement =
				' Update hst Set ' +
				'hst.mapDataChangeDate=GetDate(),hst.mapArchiveEndDate = GetDate(),hst.mapArchiveIsDeleted=1,' +
				'hst.mapArchiveIsCurrent=0,hst.mapArchiveDeleteQueueID= ' + CAST(@map_queue_id AS VarChar(10)) +
				' From ' + @history_Table_name + ' hst ' +
				'Inner Join #AllRecords tmp On hst.mapRecordId = tmp.archive_record_id ' +
				'Where tmp.archive_record_id IS Not Null And tmp.out_record_id IS Null'

				--Changed Records
				Set @change_records_statement =
				' Update hst Set ' +
				'hst.mapDataChangeDate=GetDate(),hst.mapArchiveEndDate = GetDate(),hst.mapArchiveIsCurrent=0 ' +
				'From ' + @history_Table_name + ' hst ' +
				'Inner Join #AllRecords tmp On hst.mapRecordId = tmp.archive_record_id ' +
				'Where tmp.archive_record_id IS Not Null And tmp.out_record_id IS Not Null And tmp.Match=0'

				--No Change Records
				Set @no_change_records_statement =
				' Update hst Set ' +
				'hst.mapDataChangeDate=GetDate(),hst.mapArchiveEndQueueID= ' + CAST(@map_queue_id AS VarChar(10)) +
				' From ' + @history_Table_name + ' hst ' +
				'Inner Join #AllRecords tmp On hst.mapRecordId = tmp.archive_record_id ' +
				'Where tmp.archive_record_id IS Not Null And tmp.out_record_id IS Not Null And tmp.Match=1'

				-- New/Changed Records Inserts
				Select @field_Insert_list = Coalesce(@field_Insert_list + ',', '') + [Name] From #tmpColumns
				Select @field_Select_list = Coalesce(@field_Select_list + ',out.', '') + [Name] From #tmpColumns

				Set @new_changed_records_Insert_statement =
				' Insert Into ' + @history_Table_name +
				' (mapDataChangeDate,mapArchiveBeginDate, mapJobID, mapArchiveBeginQueueID,mapArchiveEndQueueID,mapArchiveIsCurrent,mapArchiveIsDeleted, mapClientID, '
				+ @field_Insert_list + ') '

				Set @new_changed_records_Select_statement =
				'Select GetDate(), GetDate(), out.mapJobID, out.mapQueueID,out.mapQueueID,1,0, out.mapClientID, '
				+ @field_Select_list
				+ ' From ' + @Table_name + ' out ' +
				'Inner Join #AllRecords tmp On out.mapRecordId = tmp.out_record_id ' +
				'Where (tmp.archive_record_id IS Null And tmp.out_record_id IS Not Null) OR ' +
				'(tmp.archive_record_id IS Not Null And tmp.out_record_id IS Not Null And tmp.Match=0)'

				If (@debug = 0)
				Begin
					Begin Transaction
					Exec (@delete_records_statement)
					Exec (@change_records_statement)
					Exec (@no_change_records_statement)
					Exec (@new_changed_records_Insert_statement + @new_changed_records_Select_statement )
					Commit Transaction
					Exec (@delete_statement)
				End
				Else
				Begin
					Exec sp_PrintVarCharMax @delete_records_statement
					Exec sp_PrintVarCharMax @change_records_statement
					Exec sp_PrintVarCharMax @no_change_records_statement
					Exec sp_PrintVarCharMax @new_changed_records_Insert_statement
					Exec sp_PrintVarCharMax @new_changed_records_Select_statement
					Print ('Drop Table #AllRecords')
					Exec sp_PrintVarCharMax @delete_statement
				End

				Drop Table #tmpColumns
				Drop Table #AllRecords

			End

			Set @Table_position = @Table_position + 1
		End

	End Try

	Begin Catch

		If (@@TRANCOUNT>0 And @debug = 0) Rollback Transaction
		--Get the SP Name
		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @error_message = 'Error Number is:' + + Cast(ERROR_NUMBER() as VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as VarChar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @error_message = @sp_name + ' :: ' + IsNull(@error_message,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0

		RAISERROR(@error_message, 16, 1)

	End Catch;
End


go
dba.stagetodbo
go
