Create Procedure stage.sp_Master_MarkActionCodes (
	@map_job_id INT,
	@map_queue_id INT ,
	@map_archive_queue_id INT ,
	@table_id int,
	@file_format_id int,
	@record_type VarChar(10),
	@table_name VarChar(100),
	@archive_table_name VarChar(100),
	@new_flag char(5),
	@changed_flag char(5),
	@termed_flag char(5),
	@termed_changed_flag char(5),
	@add_back_term bit,
	@add_back_term_change bit,
	@Join_clause VarChar(300),
	@debug int=0)

/******************************************************
Procedure : sp_Master_MarkActionCodes

Purpose : This SP will Execute the steps required to mark the Action Codes on the Output Tables
			Mark the Records in the Table as 'N' for the new ones.
			Mark the Records in the Table as 'C' for the changed ones
			Mark the Records in the Table as 'T' for the termed ones
			Mark the Records in the Table as 'TC' for the termed ones because of change

Input parameters : @map_job_id,@map_queue_id,@table_id,@file_format_id,@record_type,
					@table_name,@archive_table_name,@new_flag,@changed_flag,@termed_flag,@termed_changed_flag,
					@add_back_term,@add_back_term_change,@Join_clause,@debug

Output parameters : None

Return code : None

Dependencies : None

Revision history :

Date Author Reference Change Description
	03/01/13 G FINN QC# Initial version

Example: Exec sp_Master_MarkActionCodes
					@map_job_id=2966,
					@map_queue_id=222,
					@map_archive_queue_id=111 ,
					@table_id=1690,
					@file_format_id=1516,
					@record_type='D',
					@table_name = 'out_cra_stdfml_generic',
					@archive_table_name='archive_cra_stdfml_generic',
					@new_flag='A' ,
					@changed_flag='C',
					@termed_flag='D',
					@termed_changed_flag='TC',
					@add_back_term=1,
					@add_back_term_change=1,
					@Join_clause='out.KeyField1=arc.KeyField1 and out.KeyField2 = arc.KeyField2',
					@debug=1
*******************************************************/
As

Begin

	Set NoCount On

	Declare @error_number int
	Declare @log_message VarChar(2000)
	Declare @error_message VarChar(2000)
	Declare @sp_name VarChar(100)
	Declare @update_statement VarChar(MAX)
	Declare @term_statement VarChar(MAX)
	Declare @term_changed_statement VarChar(MAX)
	Declare @Select_statement VarChar(MAX)
	Declare @ins_statement VarChar(MAX)
	Declare @field_list VarChar(MAX)
	Declare @field_change_list VarChar(MAX)
	Declare @Join_fields VarChar(MAX)


	/*
	Declare @map_job_id INT,
	Declare @map_queue_id INT =0,
	Declare @table_id int,
	Declare @file_format_id int,
	Declare @record_type VarChar(10),
	Declare @table_name VarChar(100),
	Declare @archive_table_name VarChar(100),
	Declare @new_flag char(5),
	Declare @changed_flag char(5),
	Declare @termed_flag char(5),
	Declare @termed_changed_flag char(5),
	Declare @add_back_term bit,
	Declare @add_back_term_change bit,
	Declare @Join_clause VarChar(300),
	Declare @debug int=0

	Select	@map_job_id=1450,
			@map_queue_id=222,
			@table_id=1504,
			@file_format_id=1516,
			@record_type='IB',
			@table_name = 'DataIOGeneric',
			@archive_table_name='ArchiveDataIOGeneric',
			@new_flag='A' ,
			@changed_flag='C',
			@termed_flag='D',
			@termed_changed_flag='TC',
			@add_back_term=1,
			@add_back_term_change=1,
			@Join_clause='out.KeyField1=arc.KeyField1 and out.KeyField2 = arc.KeyField2',
			@debug=1
	*/

	Begin Try

		Select @sp_name = object_name(@@procid)

		If		@archive_table_name Is Not Null 
			And Exists(Select sc.* From sys.objects so Inner Join sys.columns sc on so.object_id = sc.object_id Where so.type = 'u'
			And so.name = @archive_table_name)
		Begin
			Set @log_message = 'Starting Track Changes for Table:'+ @table_name
			Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message

			Create Table #allrecords (
				out_record_id bigint,
				archive_record_id bigint,
				match bit)

			--Determine Join Clause
			Set @Join_fields= @Join_clause + ' And out.[mapJobId] = arc.[mapJobId]'

			--Determine Full Field List to extract From Archive table
			Select @field_list = Coalesce(@field_list + ', ', '') + '[' + [Name] + ']' From sys.columns Where [object_id] = object_id(N'[dbo].[' + @table_name + ']') AND Is_Identity=0 Order By [column_id]

			--Determine Fields to Track
			Select @field_change_list = COALESCE(@field_change_list + ' AND ', '') + Case
																						When (Select system_type_id From sys.columns Where [object_id] = object_id(N'[dbo].[' + @table_name + ']') AND Name = [FieldName]) <> 106
																							Then 'IsNull (out.[' + [FieldName] + '],'''') = IsNull (arc.[' + [FieldName] + '],'''')'
																						Else 'IaNull (CONVERT(VarChar, out.[' + [FieldName] + ']),'''') = IsNull (CONVERT(VarChar, arc.[' + [FieldName] + ']),'''')'
																					End
			From mapFieldFormats MFF
			Where	[CompareChanges] = 1
				And [mapTablesID] = @table_id
				And mapfileformatsid=@file_format_id

			--Perform full outer Join on Output table and corresponding Archive Table and place in Temp Table
			Set @Select_statement = 'Insert Into #allrecords '
			Set @Select_statement = @Select_statement + 'Select out.mapRecordID,arc.mapRecordID,Match = Case When (' + IsNull(@field_change_list,'1=1') + ') Then 1 Else 0 End'
			Set @Select_statement = @Select_statement + ' From ' + @table_name + ' As out Full Outer Join ' + @archive_table_name + ' As arc'
			Set @Select_statement = @Select_statement + ' On ' + @Join_fields
			Set @Select_statement = @Select_statement + ' Where IsNull(out.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') = ' + CAST(@map_job_id AS VarChar)
			Set @Select_statement = @Select_statement + ' AND IsNull(arc.[mapJobId],' + CAST(@map_job_id AS VarChar) + ') = ' + CAST(@map_job_id AS VarChar)
			If (IsNull(@record_type,'') <> '')
				Set @Select_statement = @Select_statement + ' And (out.mapRecordType=''' + @record_type + ''' or arc.mapRecordType = ''' + @record_type + ''')'

			--Mark all New Records --
			--Mark all Changed Records ---

			Set @update_statement = 'Update out Set mapActionCode= '
			Set @update_statement = @update_statement + ' Case When a.archive_record_id IS Null Then ''' + IsNull(RTrim(@new_flag),'N') + ''' When a.archive_record_id Is Not Null And Match=0 Then ''' + IsNull(RTrim(@changed_flag),'N') + ''' Else Null'
			Set @update_statement = @update_statement + ' End, mapArchiveRecordID=a.archive_record_id'
			Set @update_statement = @update_statement + ' From ' + @table_name + ' As out '
			Set @update_statement = @update_statement + ' Inner Join #allrecords AS a ON out.mapRecordId = a.out_record_id '
			Set @update_statement = @update_statement + ' Left Join ' + @archive_table_name + ' As arc On arc.mapRecordId = a.archive_record_id '


			Set @field_list = Replace(@field_list,'[mapErrorCode]','Null')
			Set @field_list = Replace(@field_list,'[mapArchiveRecordID]','Null')
			Set @field_list = Replace(@field_list,'[mapActionCode]','''' + IsNull(RTrim(@termed_flag) + '''','T'''))
			Set @field_list = Replace(@field_list,'[mapIsTermed]',CAST(1 AS VarChar))
			Set @field_list = Replace(@field_list,'[mapTermedXDays]', 'Case When (mapIsTermed=1) Then (Select Count(*) From mapJobsQueue Where mapJobsID = ' + CAST(@map_job_id AS VarChar) + ' AND mapJobsQueueID >= arc.mapArchiveBeginQueueID and mapJobsQueueID <= '
			+ CAST(@map_archive_queue_id AS VarChar) + ') Else 0 End' )
			Set @field_list = Replace(@field_list,'[mapQueueID]',CAST(@map_queue_id AS VarChar))

			--Add Back Termed Records From Archive Table--
			IF (@add_back_term=1)
			Begin
				Set @term_statement = 'Insert Into ' + @table_name + ' Select ' + @field_list+ ' From ' + @archive_table_name + ' As arc Inner Join #allrecords As a On arc.mapRecordId = a.archive_record_id Where a.out_record_id Is Null'
			End

			--Add Back Termed Changed Records From Archive Table --

			IF (@add_back_term_change=1)
			Begin
				Set @field_list = Replace(@field_list,IsNull('''' + RTrim(@termed_flag) + ''',','''T'','),IsNull('''' + RTrim(@termed_changed_flag) + ''',','''TC'','))
				Set @term_changed_statement = 'Insert Into ' + @table_name + ' Select ' + @field_list+ ' From ' + @archive_table_name + ' AS arc Inner Join #AllRecords As a On arc.mapRecordId = a.archive_record_id Where a.out_record_id IS Not Null And Match=0'
			End

			IF (@debug = 0)
			Begin
				Set @log_message = 'Performing Comparison'
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
				Exec (@Select_statement)
				Set @log_message = 'Updating mapActionCodes'
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
				Exec (@update_statement)
				Set @log_message = 'Adding Back Terms'
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
				Exec (@term_statement)
				Set @log_message = 'Adding back Term Changes'
				Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_message
				Exec (@term_changed_statement)
			End
			Else
			Begin
				Print ('CREATE TABLE #allrecords (out_record_id bigint,archive_record_id bigint,match bit)')
				Exec sp_PrintVarCharMax @Select_statement
				Exec sp_PrintVarCharMax @update_statement
				Exec sp_PrintVarCharMax @term_statement
				Exec sp_PrintVarCharMax @term_changed_statement
			End
		End

	End Try
	Begin Catch

		--Get the SP name
		Select @sp_name = object_name(@@procid)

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
