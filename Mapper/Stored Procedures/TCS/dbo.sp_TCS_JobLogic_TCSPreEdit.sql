Create Procedure stage.sp_TCS_JobLogic_TCSPreEdit                                                                                                
      (                                                                                                
       @intClientID  as int,                                                                                                
       @intJobID  as int,                                                                                                
       @intSystemID  as int,                                                                                                
       @intJobRunLogID  as int,                                                                                                
       @intTestMode  as int,                                                                                                
       @intAuditMode  as int,                                                                                                
       @intTrackChanges as int                                                                                               
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run FML job-specific logic for TCS Pre-Edit
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 5/7/2020
 
History : 
 
Notes : 
 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @dteRunDate    DateTime 
Declare @dteReportingPeriodStart  DateTime 
Declare @dteReportingPeriodEnd   DateTime 
Declare @key     varchar(30) 
declare @DivisionNumber varchar(255)   
 
 
DECLARE @intCountOfDetailRecords   int 
 
/* 
 Declare @intClientID  int 
 Declare @intJobID   int 
 Declare @intJobRunLogID  int 
 Declare @intTestMode  int 
 Declare @intAuditMode  int 
 Declare @intTrackChanges int 
 
 Set  @intClientID  = 20036 
 SET @intJobID  = 3407 
 SET @intJobRunLogID  = -1 
 SET @intTestMode   = 1 
 SET @intAuditMode  = 0 
 SET @intTrackChanges = 0 
*/ 
Begin Try 
 
Set @varStoredProc = object_name(@@procid)
 
 declare @MatchExpression varchar(255) = '^ a-z0-9/#&@:.,_\-'
 declare @FullMatchExpression varchar(255) = '%['+@MatchExpression+']%'

	update dataiogeneric
	set Field1 = dbo.fn_stripCharacters(left(Field1,3),@MatchExpression,'') + right(Field1,len(Field1)-3)
	from dataiogeneric
	where mapjobid = @intJobID

	update dataiogeneric
	set Field1 = dbo.fn_stripCharacters(Field1,@MatchExpression,' ')
		,Field2 = dbo.fn_stripCharacters(Field2,@MatchExpression,' ')
		,Field20 = 'Invalid characters were provided.'
	from dataiogeneric
	where mapjobid = @intJobID
	and (PatIndex(@FullMatchExpression, Field1) > 0
		or PatIndex(@FullMatchExpression, Field2) > 0)

   ;with cte 
   as
   (
	   select mapRecordID,
		   ROW_NUMBER() over(order by mapRecordID) as RowNumber,
		   left(Field1,2) as recordType
	   from dataiogeneric
	   where mapjobid = @intJobID

   )

   update dataiogeneric
	   set field11 = cte.RowNumber,
		   Field12 = cte.recordType,
		   Field13 = mapTCSValidationConfig.mapFileFormatsID,
		   Field14 = mapTCSValidationConfig.Validate,
		   Field15 = mapTCSValidationConfig.IncludeOnFile
   from dataiogeneric
	   inner join cte
		   on dataiogeneric.mapRecordID = cte.mapRecordID
		inner join mapTCSValidationConfig
			on cte.recordType = mapTCSValidationConfig.mapRecordType
   where mapjobid = @intJobID

   declare @CommaCount int

	select @CommaCount = max((len(Field1) - len(replace(Field1, ',','')))/len(','))
	from dataiogeneric
	where mapjobid = @intJobID

	if @CommaCount > 20
	begin

		Set @varLogMsg = 'Identified file is comma-delimited'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		declare @SQL varchar(max) = ''

		select @SQL = convert(varchar(max),
			' if (object_id(''tempdb..##PreEditFinal'') is not null) drop table tempdb..##PreEditFinal create table ##PreEditFinal (RowNumber int, mapFileFormatsID int, mapRecordType varchar(2), IncludeOnFile bit, Validate bit, DataRow varchar(max), Field1 as substring(DataRow,0,255), Field2 as case when len(DataRow) > 255 then substring(DataRow,255,len(DataRow)-255 + 1) else null end)')

		exec(@SQL)

		declare @subSQL varchar(max) = ''


		declare @delimiter varchar(50) = ','

		create table #RecordTypes
		(
			IdentityID int identity(1,1),
			RecordType	varchar(2)
		)

		insert into #RecordTypes
		select distinct field12
		from dataiogeneric g
		where mapjobid = @intJobID
		--and field12 = '02'

		create table #Initial
		(
			mapRecordID	int,
			mapFileFormatsID int,
			Field1 varchar(255),
			Field11 varchar(255),
			Field12 varchar(255),
			Field13 varchar(255),
			Field14 varchar(255),
			Field15 varchar(255),
			AllXML XML
		)

		create table #Layout
		(
			mapFileFormatsID int,
			FieldOrder int,
			FieldName varchar(255),
			FieldTypeName varchar(50),
			FieldLength int,
			Position int,
			ZeroPad int,
			IncludeOnFile bit,
			Validate bit,
			RecordType varchar(2)
		)

		declare @Index int = 1
		declare @MaxIndex int
		declare @RecordType varchar(2)
		declare @ColumnIndex int = 1
		declare @MaxColumnIndex int 
		declare @ColumnName varchar(255)
		declare @FieldTypeName varchar(255)
		declare @FieldLength int
		declare @ZeroPad int
		declare @IncludeOnFile bit
		declare @Validate bit
		declare @MaxRowNumber int
		declare @TableName varchar(255)
		declare @ColumnNameFormula varchar(max)

		select @MaxRowNumber = max(convert(int,Field11))
		from dataiogeneric
		where mapjobid = @intJobID

		select @MaxIndex = max(IdentityID)
		from #RecordTypes

		while @Index <= @MaxIndex
		begin

			select @RecordType = RecordType
			from #RecordTypes
			where IdentityID = @Index

			delete
			from #Initial

			insert into #Initial
			select mapRecordID,
				Field13 as mapFileFormatsID,
				Field1,
				Field11,
				Field12,
				Field13,
				Field14,
				Field15,
				cast('<M>' + replace(replace(Field1 + isnull(Field2,''),'&','&amp;'), @delimiter, '</M><M>') + '</M>' as XML) as AllXML
			from dataiogeneric g
			where exists (select *
							from mapFieldFormats AS F                  
								INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
								LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
								LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID           
							where g.Field13 = f.mapFileFormatsID
								and F.FileActive  =  1    )
			and mapjobid = @intJobID
			and Field12 = @RecordType
			and mapDirectionFlag = 1




			delete
			from #Layout

			insert into #Layout
			select distinct f.mapFileFormatsID,
				f.FieldOrder,
				f.FieldName,
				FT.FieldTypeName,
				F.Length,
				F.PositionStart,
				F.ZeroPad,
				FV.IncludeOnFile,
				FV.Validate,
				FV.mapRecordType
			from mapFieldFormats AS F                  
				INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
				LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
				LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID   
			where FV.mapRecordType = @RecordType
			and f.fileactive = 1
			order by f.FieldOrder

			--select @RecordType as RecordType, '#Initial',*
			--from #Initial


			--select @RecordType as RecordType, '#Layout',*
			--from #Layout

			select @subSQL = convert(varchar(max),
			' if (object_id(''tempdb..##PreEdit' + @RecordType + ''') is not null) drop table tempdb..##PreEdit' + @RecordType + ' select ''#PreEdit' + @RecordType + ''' as TableName,#Initial.mapFileFormatsID,#Initial.Field11 as RowNumber,#Initial.Field14 as Validate, #Initial.Field15 as IncludeOnFile,' + stuff((select distinct ',' 
										+ 'AllXML.value(''M[' + convert(varchar(5),FieldOrder) + ']'', ''varchar(255)'') as ' + FieldName 
			from #Initial
				inner join #Layout
					on #Initial.mapFileFormatsID = #Layout.mapFileFormatsID
			for XML Path('')) ,1,1,'') + ' into ##PreEdit' + @RecordType + ' from #Initial create index ix_' + @RecordType + ' on ##PreEdit' + @RecordType + ' (RowNumber)')

			select @subSQL = @subSQL + convert(varchar(max),
				' create table #MaxLengthError' + @RecordType + '
					(RowNumber int, FieldName varchar(255), Position int, FieldValue varchar(255), ErrorDescription varchar(255)
					) ')

			select @ColumnNameFormula = ''
	
			select @ColumnIndex = 1

			select @MaxColumnIndex = max(FieldOrder)
			from #Layout

			while @ColumnIndex <= @MaxColumnIndex
			begin

				select @ColumnName = FieldName
					,@FieldTypeName = FieldTypeName
					,@FieldLength = FieldLength
					,@ZeroPad = ZeroPad
					,@IncludeOnFile = IncludeOnFile
					,@Validate = Validate
				from #Layout
				where @ColumnIndex = FieldOrder

				select @ColumnNameFormula = @ColumnNameFormula + convert(varchar(max),@ColumnName + '+')


				select @subSQL = @subSQL + convert(varchar(max), '
					insert into #MaxLengthError' + @RecordType + '
					select RowNumber, ''' + @ColumnName + ''' as FieldName, Position, 
						##PreEdit' + @RecordType + '.' + @ColumnName + ' as FieldValue,
						convert(varchar(255),''' + @ColumnName + ' will be truncated.  The maximum Length for this field is '' + convert(varchar(10),#Layout.FieldLength)) as ErrorDescription
					from #Layout
						inner join ##PreEdit' + @RecordType + '
							on 1=1
					where FieldOrder = ' + convert(varchar(10),@ColumnIndex) + '
						and isnull(#Layout.FieldTypeName,'''') != ''Decimal''
						and len(##PreEdit' + @RecordType + '.' + @ColumnName + ') > #Layout.FieldLength')


				if @ColumnName = 'PostalCode'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''5'') + ' + @ColumnName + ',5)
						where isnumeric(' + @ColumnName + ') = 1
							and len(' + @ColumnName + ') < 5

						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''5'') + ' + @ColumnName + ',5)
						where isnumeric(' + @ColumnName + ') = 1
							and len(' + @ColumnName + ') > 5
							and len(' + @ColumnName + ') < 9')
				end
	

				if @FieldTypeName = 'Date'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = convert(varchar(10),convert(datetime,' + @ColumnName + '),101)
						where isdate(' + @ColumnName + ') = 1')
					
				end

				if @FieldTypeName = 'Numeric'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = stuff(' + @ColumnName + ', 1, patindex(''%[0-9]%'',' + @ColumnName + ')-1,'''')')
					
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''' + convert(varchar(10),@FieldLength) + ''') + ' + @ColumnName + ',' + convert(varchar(10),@FieldLength) + ')
						where isnumeric(' + @ColumnName + ') = 1 ')

				end

				if @FieldTypeName = 'Decimal'
				begin
					if @ColumnName = 'EmployeePostTaxContribution'
					begin
						select @subSQL = @subSQL + convert(varchar(max), '
							update ##PreEdit' + @RecordType + '
							set ' + @ColumnName + ' = convert(int,convert(decimal(28,7),convert(decimal(28,10),convert(int,' + @ColumnName + ') * 1000.0) / 1000.0) * 1000.0)
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' like ''%.%'' 

							update ##PreEdit' + @RecordType + '
							set ' + @ColumnName + ' = ''000''
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' not like ''%.%'' ')


					end
					else
					begin
						select @subSQL = @subSQL + convert(varchar(max), '
							update ##PreEdit' + @RecordType + '
							set ' + @ColumnName + ' = convert(int,convert(decimal(28,7),convert(decimal(28,10),convert(int,' + @ColumnName + ') * 100.0) / 100.0) * 100.0)
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' like ''%.%'' 

							update ##PreEdit' + @RecordType + '
							set ' + @ColumnName + ' = ''00''
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' not like ''%.%'' ')
					end
				end


				if @ZeroPad = 1
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''' + convert(varchar(10),@FieldLength) + ''') + isnull(' + @ColumnName + ',''''),' + convert(varchar(10),@FieldLength) + ')')
						
				end
				else
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate('' '',''' + convert(varchar(10),@FieldLength) + ''') + isnull(' + @ColumnName + ',''''),' + convert(varchar(10),@FieldLength) + ')')

				end

				select @ColumnIndex = @ColumnIndex + 1
			end

			select @ColumnNameFormula = substring(@ColumnNameFormula,0,len(@ColumnNameFormula))

			select @subSQL = @subSQL + convert(varchar(max),'
				alter table ##PreEdit' + @RecordType + ' add DataRow as (' + @ColumnNameFormula + ')')


			select @subSQL = @subSQL + convert(varchar(max), '
			insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
			select ' + convert(varchar(10),@intJobRunLogID) + ',
				' + convert(varchar(10),@intJobID) + ',
				''' + @RecordType + ''',
				RowNumber,
				ErrorDescription,
				3,
				FieldName,
				FieldValue,
				Position,
				getdate()
			from #MaxLengthError' + @RecordType)
		
			select @subSQL = @subSQL + convert(varchar(max),'
			insert into ##PreEditFinal
			select RowNumber,
				mapFileFormatsID,
				RecordType,
				IncludeOnFile,
				Validate,
				DataRow
			from ##PreEdit' + @RecordType)

	
			Set @varLogMsg = 'Inserting records into ##PreEditFinal from ##PreEdit' + @RecordType
	
			exec (@subSQL)

			Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



			select @Index = @Index + 1
		end

		Set @varLogMsg = 'Inserting position delimited output data into DataIOGeneric'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		insert into DataIOGeneric
		( mapJobID,                        
		 mapJobRunLogID,                        
		 mapDirectionFlag,                        
		 mapSystemID,                        
		 mapClientID,                        
		 mapRecordType,                        
		 mapActionCode,                        
		 mapErrorCode,                        
		 KeyField1,                        
		 KeyField2,                        
		 KeyField3
		,Field1
		,Field2
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15)                        
		select @intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			null,
			null,
			null,
			RowNumber,
			RowNumber,
			RowNumber,
			Field1,
			Field2,
			RowNumber,
			mapRecordType,
			mapFileFormatsID,
			IncludeOnFile,
			Validate
		from ##PreEditFinal

		Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


		drop table #Initial
		drop table #Layout
		drop table #RecordTypes

	end
	else
	begin

		Set @varLogMsg = 'Copying output data into DataIOGeneric'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		insert into DataIOGeneric
		( mapJobID,                        
		 mapJobRunLogID,                        
		 mapDirectionFlag,                        
		 mapSystemID,                        
		 mapClientID,                        
		 mapRecordType,                        
		 mapActionCode,                        
		 mapErrorCode,                        
		 KeyField1,                        
		 KeyField2,                        
		 KeyField3,
		Field1,
		Field2,
		Field11,
		Field12,
		Field13,
		Field14,
		Field15)                        
		select @intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			null,
			null,
			null,
			Field11,
			Field11,
			Field11,
			Field1,
			Field2,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15
		from DataIOGeneric
		where mapjobid = @intjobid

		Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	end
 
 
 create table #RawHeaderData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	MapperCustomerName varchar(255),
	MapperTCSActiveDate datetime,
	ProcessDateTimeString as substring(DataRow,3,26),
	DatePartValue as substring(DataRow,3,10),
	HourPartValue as substring(DataRow,14,2),
	MinutePartValue as substring(DataRow,17,2),
	SecondPartValue as substring(DataRow,20,2),
	NanoSecPartValue as substring(DataRow,23,6),
	CustomerNumber as substring(DataRow,29,9),
	CustomerName as ltrim(rtrim(substring(DataRow,38,60))),
	EnrollmentType as ltrim(rtrim(substring(DataRow,98,1))),
	VersionNumber as ltrim(rtrim(substring(DataRow,386,15))),
	Field1 as substring(DataRow,0,255),
	Field2 as case when len(DataRow) > 255 then substring(DataRow,255,len(DataRow)-255 + 1) else null end,
	NanoSecondUpdated varchar(6),
	ProcessDateTime datetime
 )

 insert into #RawHeaderData (RecordType, DataRow, RowNumber)
 select Field12,
	convert(varchar(max),Field1) + convert(varchar(max),isnull(Field2,'')),
	Field11
 from DataIOGeneric
 where mapjobid = @intJobID
 and mapDirectionFlag = 0
 and Field12 = '01'

 
 update #RawHeaderData
 set ProcessDateTime = convert(datetime,DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3))
 where isdate(DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)) = 1

 update #RawHeaderData
 set MapperCustomerName = mapTCSCustomerConfig.CustomerName,
	MapperTCSActiveDate = mapTCSCustomerConfig.TCSActiveDate
 from #RawHeaderData
	left join mapTCSCustomerConfig
		on #RawHeaderData.CustomerNumber = mapTCSCustomerConfig.CustomerNumber
	
DELETE 
FROM mapJobsRegistry 
Where mapJobsID=@intJobID 
	AND KeyValue='TCSCustomerNumber'

INSERT INTO mapJobsRegistry 
	(mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
SELECT @intClientID,
		@intJobID, 
		'TCSCustomerNumber', 
		CustomerNumber, 
		GetDate(), 
		'MCC'
FROM #RawHeaderData

declare @TCSFileName varchar(255)
declare @intNewAuditLogID int

select @TCSFileName = Value
from mapJobsRegistry
where mapJobsID = @intJobID
and KeyValue = 'TCSFileName'

 INSERT INTO mapTCSAuditLog  
 (  
  [mapJobID],   
  [OriginalFileName],   
  [TCSCustomerNumber],   
  [ExtractDate],
  TCSVersionNumber
 )  
 select @intJobID,
	@TCSFileName,
	CustomerNumber,
	ProcessDateTime,
	case
		when VersionNumber != ''
			then VersionNumber
	end
 from #RawHeaderData

 select @intNewAuditLogID = @@Identity  

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intJobRunLogID),
		convert(varchar(10),@intJobID),
		@RecordType,
		RowNumber,
		'The customer name on this file (' + CustomerName + ') does not match that in Unum''s database (' + MapperCustomerName + ')',
		3,
		'',
		'',
		38,
		getdate()
	from #RawHeaderData
	where CustomerName != MapperCustomerName
		and isdate(MapperTCSActiveDate) = 1


	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intJobRunLogID),
		convert(varchar(10),@intJobID),
		@RecordType,
		RowNumber,
		'The timestamp was changed to 000000 as it was entered incorrectly',
		3,
		'Timestamp',
		NanoSecPartValue,
		3,
		getdate()
	from #RawHeaderData
	where NanoSecPartValue not like '%[^0-9]%'

	update #RawHeaderData
	set NanoSecondUpdated = NanoSecPartValue

	update #RawHeaderData
	set NanoSecondUpdated = '000000'
	where NanoSecPartValue not like '%[^0-9]%'


	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intJobRunLogID),
		convert(varchar(10),@intJobID),
		@RecordType,
		RowNumber,
		'Part of the timestamp was changed as it was entered incorrectly',
		3,
		'Timestamp',
		NanoSecPartValue,
		3,
		getdate()
	from #RawHeaderData
	where len(NanoSecPartValue) < 6

	update #RawHeaderData
	set NanoSecondUpdated = left(NanoSecPartValue + replicate('0',6),6)
	where len(NanoSecPartValue) < 6

	update #RawHeaderData
	set DataRow = SUBSTRING(DataRow,1,22) + NanoSecondUpdated + SUBSTRING(DataRow,29,len(DataRow)-29+1)

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intJobRunLogID),
		convert(varchar(10),@intJobID),
		@RecordType,
		RowNumber,
		'The Timestamp on this file (' + convert(varchar(30),ProcessDateTime,126) + ') is not greater than what is already in the Unum database (' + convert(varchar(30),mapTCSAuditLog.LoadEndTime,126) + ')',
		1,
		'Timestamp',
		convert(varchar(30),ProcessDateTime,126),
		3,
		getdate()
	from #RawHeaderData
		inner join mapTCSAuditLog
			on LoadComplete = 1
				and LoadResult = 1
				and TCSCustomerNumber = #RawHeaderData.CustomerNumber
				and LoadEndTime >= ProcessDateTime

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intJobRunLogID),
		convert(varchar(10),@intJobID),
		@RecordType,
		RowNumber,
		'The Timestamp on this file is not a valid date/time.',
		1,
		'Timestamp',
		ProcessDateTimeString,
		3,
		getdate()
	from #RawHeaderData
	where ProcessDateTime is null


	update DataIOGeneric
	set Field1 = #RawHeaderData.Field1,
		Field2 = #RawHeaderData.Field2
	from #RawHeaderData
	where mapjobid = @intJobID
		 and mapDirectionFlag = 0
		 and Field12 = '01'

 drop table #RawHeaderData


END Try 
/********************************************************************************************** 
**********************************************************************************************/ 







 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 
 RaisError(@varMessage, 16, 1) 
 
End Catch 
End 
go
dba.stagetodbo
go
