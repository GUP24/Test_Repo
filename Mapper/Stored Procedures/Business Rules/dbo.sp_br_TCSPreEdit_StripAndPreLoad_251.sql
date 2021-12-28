Create Procedure stage.sp_br_TCSPreEdit_StripAndPreLoad_251                                                                                                
      (                                                                                                
       @intClientID  as int,
       @intJobID  as int    
      )                                                                                                
As                                                                                                
Begin 
 
 set nocount on


/****************************************************************** 
Purpose : This Proc will strip non-ascii characters and load the data into the DataIOGenericTCS_251 for mapDirection = 0
 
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
declare @intJobRunLogID int 
Declare @intJobDataConfigDetailID int           
declare @PGPFile bit = 0
 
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
 

/************************************************************************* 
 GET JOB PARAMETERS 
*************************************************************************/ 
SET @varLogMsg = 'Get Job Parameters' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 

select @intJobDataConfigDetailID = convert(int,Value)
 from mapJobsRegistry
 where mapjobsID = @intJobID
 and KeyValue = 'mapJobDataConfigDetailID'



--declare @MatchExpression varchar(255) = '^ a-z0-9!"#$%&()*+,./;:<=>@`{|}~^_\''\-'
---- declare @MatchExpression varchar(255) = '^ a-z0-9/#&@:.,_\-'
-- declare @FullMatchExpression varchar(255) = '%['+@MatchExpression+']%'

	update mapJobsRegistry
	set Value = 0
	where mapJobsID = @intJobID
	and KeyValue = 'PGPFile'

	select @PGPFile = 1
	where exists (select *
				from DataIOGenericTCS_251
				where mapjobid = @intjobid
				and Field1 like '%BEGIN PGP MESSAGE%' or Field1 like '%<?xml version%')

	update mapJobsRegistry
	set Value = 1
	where mapJobsID = @intJobID
	and KeyValue = 'PGPFile'
	and @PGPFile = 1

	update DataIOGenericTCS_251
	set Field1 = dbo.fn_stripCharactersForTCS(left(Field1,3),'') + right(Field1,len(Field1)-3)
	from DataIOGenericTCS_251
	where mapjobid = @intJobID
	and len(Field1) > 3

	--update DataIOGenericTCS_251
	--set Field1 = dbo.fn_stripCharactersForTCS(Field1,@MatchExpression,' ')
	--	,Field20 = 'Invalid characters were provided.'
	--from DataIOGenericTCS_251
	--where mapjobid = @intJobID
	--and PatIndex(@FullMatchExpression, Field1) > 0
   ;with cte 
   as
   (
	   select mapRecordID,
		   ROW_NUMBER() over(order by mapRecordID) as RowNumber,
		   substring(Field1,1,2) as OriginalRecordType,
		   case
			when substring(Field1,2,1) = ','
				then '0' + left(Field1,1)
			else
				left(Field1,2)
			end as recordType
	   from DataIOGenericTCS_251
	   where mapjobid = @intJobID
	   and mapDirectionFlag = 1

   )

   update DataIOGenericTCS_251
	   set field11 = cte.RowNumber,
		   Field12 = cte.recordType,
		   Field13 = mapTCSValidationConfig.mapFileFormatsID,
		   Field14 = mapTCSValidationConfig.Validate,
		   Field15 = mapTCSValidationConfig.IncludeOnFile,
		   Field1 = case
						when cte.OriginalRecordType != cte.recordType
							then cte.recordType + substring(Field1,2,len(Field1)-1)
						else
							Field1
					end
   from DataIOGenericTCS_251
	   inner join cte
		   on DataIOGenericTCS_251.mapRecordID = cte.mapRecordID
		inner join mapTCSValidationConfig
			on cte.recordType = mapTCSValidationConfig.mapRecordType
   where mapjobid = @intJobID

   declare @CommaCount int

	select @CommaCount = max((len(Field1) - len(replace(Field1, ',','')))/len(','))
	from DataIOGenericTCS_251
	where mapjobid = @intJobID

	if @CommaCount > 20
	begin

		Set @varLogMsg = 'Identified file is comma-delimited'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		declare @SQL varchar(max) = ''

		select @SQL = convert(varchar(max),
			' if (object_id(''tempdb..##PreEditFinal_251'') is not null) drop table ##PreEditFinal_251 create table ##PreEditFinal_251 (RowNumber int, mapFileFormatsID int, mapRecordType varchar(2), IncludeOnFile bit, Validate bit, DataRow varchar(max), Field1 as substring(DataRow,0,1000))')

		exec(@SQL)

		declare @subSQL varchar(max) = ''


		declare @delimiter varchar(50) = ','

		if (object_id('tempdb..##RecordTypes_251') is not null) drop table ##RecordTypes_251

		create table ##RecordTypes_251
		(
			IdentityID int identity(1,1),
			RecordType	varchar(2)
		)

		insert into ##RecordTypes_251
		select distinct field12
		from DataIOGenericTCS_251 g
		where mapjobid = @intJobID

		create table #Initial
		(
			mapRecordID	bigint,
			mapFileFormatsID int,
			Field1 varchar(1000),
			Field11 varchar(255),
			Field12 varchar(255),
			Field13 varchar(255),
			Field14 varchar(255),
			Field15 varchar(255),
			AllXML XML
		)

		CREATE NONCLUSTERED INDEX ix_Initial_1
			ON [#Initial] ([mapFileFormatsID])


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
		from DataIOGenericTCS_251
		where mapjobid = @intJobID

		select @MaxIndex = max(IdentityID)
		from ##RecordTypes_251

		while @Index <= @MaxIndex
		begin

			select @RecordType = RecordType
			from ##RecordTypes_251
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
				cast('<M>' + replace(replace(Field1 ,'&','&amp;'), @delimiter, '</M><M>') + '</M>' as XML) as AllXML
			from DataIOGenericTCS_251 g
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

			select @subSQL = convert(varchar(max),
			' if (object_id(''tempdb..##PreEdit251' + @RecordType + ''') is not null) drop table ##PreEdit251' + @RecordType + ' select ''#PreEdit' + @RecordType + ''' as TableName,#Initial.mapFileFormatsID,#Initial.Field11 as RowNumber,#Initial.Field14 as Validate, #Initial.Field15 as IncludeOnFile,' + stuff((select distinct ',' 
										+ 'AllXML.value(''M[' + convert(varchar(5),FieldOrder) + ']'', ''varchar(1000)'') as ' + FieldName 
			from #Initial
				inner join #Layout
					on #Initial.mapFileFormatsID = #Layout.mapFileFormatsID
			for XML Path('')) ,1,1,'') + ' into ##PreEdit251' + @RecordType + ' from #Initial create index ix_' + @RecordType + ' on ##PreEdit251' + @RecordType + ' (RowNumber)')

			select @subSQL = @subSQL + convert(varchar(max),
				' if (object_id(''tempdb..##MaxLengthError251' + @RecordType + ''') is not null) drop table ##MaxLengthError251' + @RecordType + ' create table ##MaxLengthError251' + @RecordType + '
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
					insert into ##MaxLengthError251' + @RecordType + '
					select RowNumber, ''' + @ColumnName + ''' as FieldName, Position, 
						##PreEdit251' + @RecordType + '.' + @ColumnName + ' as FieldValue,
						convert(varchar(255),''' + @ColumnName + ' will be truncated.  The maximum Length for this field is '' + convert(varchar(10),#Layout.FieldLength)) as ErrorDescription
					from #Layout
						inner join ##PreEdit251' + @RecordType + '
							on 1=1
					where FieldOrder = ' + convert(varchar(10),@ColumnIndex) + '
						and isnull(#Layout.FieldTypeName,'''') != ''Decimal''
						and len(##PreEdit251' + @RecordType + '.' + @ColumnName + ') > #Layout.FieldLength')


				if @ColumnName = 'PostalCode'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''5'') + ' + @ColumnName + ',5)
						where isnumeric(' + @ColumnName + ') = 1
							and len(' + @ColumnName + ') < 5

						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''5'') + ' + @ColumnName + ',5)
						where isnumeric(' + @ColumnName + ') = 1
							and len(' + @ColumnName + ') > 5
							and len(' + @ColumnName + ') < 9')
				end

				if @ColumnName = 'HoursWorkedInPast12Months'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '

						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = case
													when ' + @ColumnName + ' like ''%.%''
														then right(replicate(''0'',''6'') + convert(varchar(10),convert(decimal(10,0),convert(decimal(8,2),' + @ColumnName + ') * 100.00)),6)
													when len(' + @ColumnName + ') < 5
														then right(replicate(''0'',''6'') + convert(varchar(8),convert(varchar(6),' + @ColumnName + ') + ''00''),6)
													when len(' + @ColumnName + ') >= 5
														then right(replicate(''0'',''6'') + convert(varchar(6),' + @ColumnName + '),6)
												end
						where isnumeric(' + @ColumnName + ') = 1')

				end
	

				if @FieldTypeName = 'Date'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = convert(varchar(10),convert(datetime,' + @ColumnName + '),101)
						where isdate(' + @ColumnName + ') = 1')
					
				end

				if @FieldTypeName = 'Numeric'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = stuff(' + @ColumnName + ', 1, patindex(''%[0-9]%'',' + @ColumnName + ')-1,'''')')
					
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = right(replicate(''0'',''' + convert(varchar(10),@FieldLength) + ''') + ' + @ColumnName + ',' + convert(varchar(10),@FieldLength) + ')
						where isnumeric(' + @ColumnName + ') = 1 ')

				end

				if @ColumnName = 'EmployeePostTaxContribution'
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = convert(int,convert(decimal(28,7),convert(decimal(28,10),convert(int,' + @ColumnName + ' * 1000.0)) / 1000.0) * 1000.0)
						where isnumeric(' + @ColumnName + ') = 1
						and ' + @ColumnName + ' like ''%.%'' 

						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = left(' + @ColumnName + ' + ''000000'',6)
						where isnumeric(' + @ColumnName + ') = 1
						and ' + @ColumnName + ' not like ''%.%'' ')


				end

				if @FieldTypeName = 'Decimal'
				begin
					begin
						select @subSQL = @subSQL + convert(varchar(max), '
							update ##PreEdit251' + @RecordType + '
							set ' + @ColumnName + ' = convert(int,convert(decimal(28,7),convert(decimal(28,10),convert(int,' + @ColumnName + ') * 100.0) / 100.0) * 100.0)
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' like ''%.%'' 

							update ##PreEdit251' + @RecordType + '
							set ' + @ColumnName + ' = left(' + @ColumnName + ' + ''00'',' + convert(varchar(10),@FieldLength) + ') 
							where isnumeric(' + @ColumnName + ') = 1
							and ' + @ColumnName + ' not like ''%.%'' ')
					end
				end


				if @ZeroPad = 1
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = replace(str(replace(' + @ColumnName + ',''|COMMA|'',''''), ' + convert(varchar(10),@FieldLength) + '), space(1), ''0'')
						where isnumeric(' + @ColumnName + ') = 1')
						
				end
				else
				begin
					select @subSQL = @subSQL + convert(varchar(max), '
						update ##PreEdit251' + @RecordType + '
						set ' + @ColumnName + ' = left(isnull(' + @ColumnName + ','''') + replicate('' '',''' + convert(varchar(10),@FieldLength) + '''),' + convert(varchar(10),@FieldLength) + ')')

				end

				if @ColumnName = 'FileVersion' and @RecordType = '01'
					begin
						select @subSQL = @subSQL + convert(varchar(max), '
							update ##PreEdit251' + @RecordType + '
							set FileVersion = ''''
							where FileVersion is null ')
					end



				select @ColumnIndex = @ColumnIndex + 1
			end

			select @ColumnNameFormula = substring(@ColumnNameFormula,0,len(@ColumnNameFormula))

			select @subSQL = @subSQL + convert(varchar(max),'
				alter table ##PreEdit251' + @RecordType + ' add DataRow as (' + @ColumnNameFormula + ')')


		
			select @subSQL = @subSQL + convert(varchar(max),'
			insert into ##PreEditFinal_251
			select RowNumber,
				mapFileFormatsID,
				RecordType,
				IncludeOnFile,
				Validate,
				replace(replace(DataRow,''|NONASCII|'',''|NONASCII|'' + replicate('' '',9)),''|COMMA|'',''|COMMA|'' + replicate('' '',6))
			from ##PreEdit251' + @RecordType)

	
			Set @varLogMsg = 'Inserting records into ##PreEditFinal_251 from ##PreEdit251' + @RecordType
	
			exec (@subSQL)

			Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



			select @Index = @Index + 1
		end





		Set @varLogMsg = 'Inserting position delimited output data into DataIOGenericTCS_251'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		insert into DataIOGenericTCS_251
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
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15)                        
		select @intJobID,
			@intJobRunLogID,
			0,
			1,
			@intClientID,
			null,
			null,
			null,
			RowNumber,
			RowNumber,
			RowNumber,
			Field1,
			RowNumber,
			mapRecordType,
			mapFileFormatsID,
			IncludeOnFile,
			Validate
		from ##PreEditFinal_251

		Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


		drop table #Initial
		drop table #Layout

	end
	else
	begin

		Set @varLogMsg = 'Copying output data into DataIOGenericTCS_251'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		insert into DataIOGenericTCS_251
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
		Field11,
		Field12,
		Field13,
		Field14,
		Field15)                        
		select @intJobID,
			@intJobRunLogID,
			0,
			1,
			@intClientID,
			null,
			null,
			null,
			Field11,
			Field11,
			Field11,
			Field1,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15
		from DataIOGenericTCS_251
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
			CustomerNumber as substring(DataRow,29,9),
			CustomerName as ltrim(rtrim(substring(DataRow,38,60))),
			EnrollmentType as ltrim(rtrim(substring(DataRow,98,1))),
			VersionNumber as ltrim(rtrim(substring(DataRow,386,15))),
			Field1 as substring(DataRow,0,1000),
			DatePartValue as substring(DataRow,3,10),
			HourPartValue as substring(DataRow,14,2),
			MinutePartValue as substring(DataRow,17,2),
			SecondPartValue as substring(DataRow,20,2),
			NanoSecPartValue as substring(DataRow,23,6),
			ProcessDateTime datetime
		 )

		 declare @TCSFileName varchar(255)
		declare @intNewAuditLogID int

		select @TCSFileName = Value
		from mapJobsRegistry
		where mapJobsID = @intJobID
		and KeyValue = 'TCSFileName'

		 insert into #RawHeaderData (RecordType, DataRow, RowNumber)
		 select Field12,
			convert(varchar(max),Field1) + convert(varchar(max),isnull(Field2,'')),
			Field11
		 from DataIOGenericTCS_251
		 where mapjobid = @intJobID
		 and mapDirectionFlag = 0
		 and Field12 = '01'

		update #RawHeaderData
		set DataRow = stuff(DataRow,23,6,'000000')
		where ltrim(rtrim(NanoSecPartValue)) = ''

		 update #RawHeaderData
		 set ProcessDateTime = convert(datetime,DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.000')
		 where isdate(DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)) = 1


		 INSERT INTO mapTCSAuditLog  
		 (  
		  [mapJobID],   
		  [OriginalFileName],   
		  [ArchiveFileName],
		  [TCSCustomerNumber],   
		  [ExtractDate],
		  TCSVersionNumber
		 )  
		 select distinct @intJobID,
			l.FileDirectory + @TCSFileName,
			l.FileArchiveDirectory + @TCSFileName,
			CustomerNumber,
			convert(varchar(25),ProcessDateTime,121) + '000',
			case
				when VersionNumber != ''
					then VersionNumber
			end
		 from #RawHeaderData r
			inner join mapFileLoadLocations l
				on l.mapJobsID = @intJobID


		 select @intNewAuditLogID = @@Identity  

		 if @intNewAuditLogID is null
		 begin

			 INSERT INTO mapTCSAuditLog  
			 (  
			  [mapJobID],   
			  [OriginalFileName],   
			  [ArchiveFileName]
			 )  
			 select distinct @intJobID,
				l.FileDirectory + @TCSFileName,
				l.FileArchiveDirectory + @TCSFileName
			 from mapFileLoadLocations l
			 where l.mapJobsID = @intJobID
				and @intNewAuditLogID is null

			 select @intNewAuditLogID = @@Identity  

		 end
		delete
		from mapJobsRegistry
		where mapjobsid = @intJobID
		and KeyValue = 'TCSAuditLogID'

		INSERT INTO mapJobsRegistry 
		(mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
		SELECT @intClientID,
			@intJobID, 
			'TCSAuditLogID', 
			@intNewAuditLogID, 
			GetDate(), 
			'MCC'

		insert into dbo.mapTCSErrorLog_251 (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
		select distinct convert(varchar(10),@intNewAuditLogID),
			convert(varchar(10),@intJobID),
			'',
			'01',
			jdc.Field1,
			jdc.Field3,
			jdc.Field4,
			'RecordType',
			'',
			1,
			getdate()
		from mapJobDataConfig jdc
		where jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
			and jdc.Field1 = '1085'
			and @PGPFile = 1


			DELETE 
			FROM mapJobsRegistry 
			Where mapJobsID=@intJobID 
				AND KeyValue='TCSCustomerNumber'

			INSERT INTO mapJobsRegistry 
				(mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
			SELECT top 1 @intClientID,
					@intJobID, 
					'TCSCustomerNumber', 
					CustomerNumber, 
					GetDate(), 
					'MCC'
			FROM #RawHeaderData

			if not exists (select *
							from #RawHeaderData)
			begin

				declare @MatchPosition int = len(@TCSFileName)-3
				declare @TCSCustomerNumber varchar(20) = substring(@TCSFileName,@MatchPosition-9,9)
				if left(@TCSCustomerNumber,3) != '330' 
					begin
						set @TCSCustomerNumber = null
					end

				INSERT INTO mapJobsRegistry 
					(mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
				SELECT top 1 @intClientID,
						@intJobID, 
						'TCSCustomerNumber', 
						@TCSCustomerNumber, 
						GetDate(), 
						'MCC'

			end


		if @CommaCount > 20
		begin

			select @index = 1
			while @Index <= @MaxIndex
			begin

				select @RecordType = RecordType
				from ##RecordTypes_251
				where IdentityID = @Index


				select @subSQL = convert(varchar(max), '
				insert into dbo.mapTCSErrorLog_251 (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
				select ' + convert(varchar(10),@intNewAuditLogID) + ',
					' + convert(varchar(10),@intJobID) + ',
					''' + @RecordType + ''',
					RowNumber,
					jdc.Field1 as RuleNumber,
					jdc.Field6 as ErrorDescription,
					jdc.Field7 as Severity,
					FieldName,
					FieldValue,
					Position,
					getdate()
				from ##MaxLengthError251' + @RecordType + '
					inner join mapJobDataConfig jdc
						on jdc.mapJobDataConfigDetailID = 338
							and jdc.Field3 = ''MaximumLength''
							and jdc.Field5 = FieldName')

				exec(@subSQL)

				select @Index = @Index + 1
			end
		end

		if (object_id('tempdb..##RecordTypes_251') is not null) drop table ##RecordTypes_251
		if (object_id('tempdb..##PreEditFinal_251') is not null) drop table ##PreEditFinal_251
		if (object_id('tempdb..##PreEdit25101') is not null) drop table ##PreEdit25101
		if (object_id('tempdb..##PreEdit25102') is not null) drop table ##PreEdit25102
		if (object_id('tempdb..##PreEdit25103') is not null) drop table ##PreEdit25103
		if (object_id('tempdb..##PreEdit25104') is not null) drop table ##PreEdit25104
		if (object_id('tempdb..##PreEdit25105') is not null) drop table ##PreEdit25105
		if (object_id('tempdb..##PreEdit25106') is not null) drop table ##PreEdit25106
		if (object_id('tempdb..##PreEdit25199') is not null) drop table ##PreEdit25199


END Try 
/********************************************************************************************** 
**********************************************************************************************/ 







 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)

	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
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
