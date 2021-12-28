Create Procedure stage.sp_br_TCSPreEdit_PreLoadEditChecks                                                                                                
      (                                                                                                
       @intClientID  as int,
       @intJobID  as int 
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run TCS PreEdit load edit checks.
 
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
declare @intNewAuditLogID int
Declare @intJobDataConfigDetailID int           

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
 

 select @intJobDataConfigDetailID = convert(int,Value)
 from mapJobsRegistry
 where mapjobsID = @intJobID
 and KeyValue = 'mapJobDataConfigDetailID'

/************************************************************************* 
 GET JOB PARAMETERS 
*************************************************************************/ 
SET @varLogMsg = 'Get Job Parameters' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 


EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'TCSAuditLogID', 
       @vcRegValue OUTPUT 
 
SET  @intNewAuditLogID = @vcRegValue 

if (object_id('tempdb..##PreEdit01') is not null) drop table ##PreEdit01
if (object_id('tempdb..##PreEdit02') is not null) drop table ##PreEdit02
if (object_id('tempdb..##PreEdit03') is not null) drop table ##PreEdit03
if (object_id('tempdb..##PreEdit04') is not null) drop table ##PreEdit04
if (object_id('tempdb..##PreEdit05') is not null) drop table ##PreEdit05
if (object_id('tempdb..##PreEdit06') is not null) drop table ##PreEdit06
if (object_id('tempdb..##PreEdit99') is not null) drop table ##PreEdit99


 create table #RawData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	mapFileFormatsID int
 )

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
	HourDividerValue as substring(DataRow,16,1),
	MinutePartValue as substring(DataRow,17,2),
	MinuteDividerValue as substring(DataRow,19,1),
	SecondPartValue as substring(DataRow,20,2),
	SecondDividerValue as substring(DataRow,22,1),
	NanoSecPartValue as substring(DataRow,23,6),
	CustomerNumber as substring(DataRow,29,9),
	CustomerName as ltrim(rtrim(substring(DataRow,38,60))),
	EnrollmentType as ltrim(rtrim(substring(DataRow,98,1))),
	VersionNumber as ltrim(rtrim(substring(DataRow,386,15))),
	Field1 as substring(DataRow,0,1000),
	NanoSecondUpdated varchar(6),
	ProcessDateTime datetime,
	UpdatedRow bit default (0)
 )

 
 create table #RawDemoData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	PostalCode as substring(DataRow,246,11),
	CountryCode as substring(DataRow,257,2),
	Field1 as substring(DataRow,0,1000),
	PostalCodeUpdated varchar(11),
	UpdatedRow bit default (0)
 )

 
create table #RawNonHeaderOrTrailerData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	EmployeeID as substring(DataRow,11,20),
	Field1 as substring(DataRow,0,1000),
	EmployeeIDUpdated varchar(20),
	UpdatedRow bit default (0)
 )

 
 create table #RawTrailerData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	DemoRecordCountString	as substring(DataRow,12,9),
	CoverageRecordCountString as substring(DataRow,21,10),
	DeductionRecordCountString as substring(DataRow,31,9),
	FMLA1RecordCountString as substring(DataRow,40,9),
	FMLA2RecordCountString as substring(DataRow,49,9),
	DemoRecordCount int,
	CoverageRecordCount int,
	DeductionRecordCount int,
	FMLA1RecordCount int,
	FMLA2RecordCount int
 )

 insert into #RawData (RecordType, DataRow, RowNumber, mapFileFormatsID)
 select Field12,
	convert(varchar(max),Field1),
	Field11,
	Field13
 from DataIOGenericTCS
 where mapjobid = @intJobID
 and mapDirectionFlag = 0
 
CREATE NONCLUSTERED INDEX ix_RawData_1
ON #RawData ([RecordType])
INCLUDE ([RowNumber])


 insert into #RawHeaderData (RecordType, DataRow, RowNumber)
 select RecordType,
	DataRow,
	RowNumber
 from #RawData
 where RecordType = '01'
 
  insert into #RawDemoData (RecordType, DataRow, RowNumber)
 select RecordType,
	DataRow,
	RowNumber
 from #RawData
 where RecordType = '02'

 CREATE NONCLUSTERED INDEX ix_RawDemoData_1
ON [dbo].[#RawDemoData] ([RowNumber],[UpdatedRow])
INCLUDE ([DataRow])

  insert into #RawNonHeaderOrTrailerData (RecordType, DataRow, RowNumber)
 select RecordType,
	DataRow,
	RowNumber
 from #RawData
 where RecordType in ('02','03','04','05','06','07','08')

 CREATE NONCLUSTERED INDEX ix_RawNonHeaderOrTrailerData_1
ON [dbo].[#RawNonHeaderOrTrailerData] ([RecordType])

   insert into #RawTrailerData (RecordType, DataRow, RowNumber)
 select RecordType,
	DataRow,
	RowNumber
 from #RawData
 where RecordType = '99'



 update #RawHeaderData
 set ProcessDateTime = convert(datetime,DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.000')
 where isdate(DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)) = 1
 and HourDividerValue in ('.',' ',':','-')
 and MinuteDividerValue in ('.',' ',':','-')
 and SecondDividerValue in ( '.',' ',':','-')

 update #RawHeaderData
 set MapperCustomerName = mapTCSCustomerConfig.CustomerName,
	MapperTCSActiveDate = mapTCSCustomerConfig.TCSActiveDate
 from #RawHeaderData
	left join mapTCSCustomerConfig
		on #RawHeaderData.CustomerNumber = mapTCSCustomerConfig.CustomerNumber
	
	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		replace(replace(jdc.Field3,'$0',CustomerName),'$1',MapperCustomerName),
		jdc.Field4,
		jdc.Field2,
		'',
		38,
		getdate()
	from #RawHeaderData
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1084'
	where isdate(MapperTCSActiveDate) = 1
		and left(dbo.fn_StripCharacters(upper(CustomerName),'^A-Z0-9',''),10) != left(dbo.fn_StripCharacters(upper(MapperCustomerName),'^A-Z0-9',''),10)
		--and CustomerName != MapperCustomerName


	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		jdc.Field3,
		jdc.Field4,
		'Timestamp',
		NanoSecPartValue,
		3,
		getdate()
	from #RawHeaderData
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1901'
	where NanoSecPartValue like '%[^0-9]%'

	update #RawHeaderData
	set NanoSecondUpdated = NanoSecPartValue

	update #RawHeaderData
	set NanoSecondUpdated =  replicate('0',6)
		,UpdatedRow = 1
	where NanoSecPartValue like '%[^0-9]%'

	update #RawHeaderData
	set DataRow = SUBSTRING(DataRow,1,22) + NanoSecondUpdated + SUBSTRING(DataRow,29,len(DataRow)-29+1)
	where UpdatedRow = 1

	update #RawHeaderData
	 set ProcessDateTime = convert(datetime,DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)),
		UpdatedRow = 0
	 where isdate(DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)) = 1
	and UpdatedRow = 1

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		jdc.Field3,
		jdc.Field4,
		'Timestamp',
		NanoSecPartValue,
		3,
		getdate()
	from #RawHeaderData
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1902'
	where len(NanoSecPartValue) < 6

	update #RawHeaderData
	set NanoSecondUpdated = left(NanoSecPartValue + replicate('0',6),6),
		UpdatedRow = 1
	where len(NanoSecPartValue) < 6

	update #RawHeaderData
	set DataRow = SUBSTRING(DataRow,1,22) + NanoSecondUpdated + SUBSTRING(DataRow,29,len(DataRow)-29+1)
	where UpdatedRow = 1

	update #RawHeaderData
	 set ProcessDateTime = convert(datetime,DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)),
		UpdatedRow = 0
	 where isdate(DatePartValue + ' ' + HourPartValue + ':' + MinutePartValue + ':' + SecondPartValue + '.' + substring(NanoSecPartValue,0,3)) = 1
	and UpdatedRow = 1

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		replace(replace(jdc.Field3,'$0',convert(varchar(30),ProcessDateTime,126)),'$1',ExtractDate),
		jdc.Field4,
		'Timestamp',
		convert(varchar(30),ProcessDateTime,126),
		3,
		getdate()
	from #RawHeaderData
		inner join mapTCSAuditLog
			on LoadComplete = 1
				and LoadResult = 1
				and TCSCustomerNumber = #RawHeaderData.CustomerNumber
				and convert(datetime,left(ExtractDate,10) + ' ' + substring(ExtractDate,12,2) + ':' + substring(ExtractDate,15,2) + ':' + substring(ExtractDate,18,6)) = 
					(select max(convert(datetime,left(a2.ExtractDate,10) + ' ' + substring(a2.ExtractDate,12,2) + ':' + substring(a2.ExtractDate,15,2) + ':' + substring(a2.ExtractDate,18,6)))
						from mapTCSAuditLog a2
						where mapTCSAuditLog.TCSCustomerNumber = a2.TCSCustomerNumber
							and a2.LoadComplete = 1
							and a2.LoadResult = 1)
				and convert(datetime,left(ExtractDate,10) + ' ' + substring(ExtractDate,12,2) + ':' + substring(ExtractDate,15,2) + ':' + substring(ExtractDate,18,6)) >= ProcessDateTime
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1903'

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		jdc.Field3,
		jdc.Field4,
		'Timestamp',
		ProcessDateTimeString,
		3,
		getdate()
	from #RawHeaderData
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1904'
	where ProcessDateTime is null


	update DataIOGenericTCS
	set Field1 = #RawHeaderData.Field1
	from DataIOGenericTCS
		inner join #RawHeaderData
			on DataIOGenericTCS.Field11 = #RawHeaderData.RowNumber
	where mapjobid = @intJobID
		 and mapDirectionFlag = 0
		 and Field12 = '01'
		 and UpdatedRow = 1

	update #RawDemoData
	set PostalCodeUpdated = PostalCode

	update #RawDemoData
	set PostalCodeUpdated = left(replace(PostalCode,' ','') + replicate('0',11),11),
		UpdatedRow = 1
	where CountryCode = 'US'

	update #RawDemoData
	set DataRow = SUBSTRING(DataRow,1,245) + PostalCodeUpdated + SUBSTRING(DataRow,257,len(DataRow)-257+1)
	where UpdatedRow = 1

	update DataIOGenericTCS
	set Field1 = #RawDemoData.Field1
	from DataIOGenericTCS
		inner join #RawDemoData
			on DataIOGenericTCS.Field11 = #RawDemoData.RowNumber
	where mapjobid = @intJobID
		 and mapDirectionFlag = 0
		 and Field12 = '02'
		 and UpdatedRow = 1

	update #RawNonHeaderOrTrailerData
	set EmployeeIDUpdated = EmployeeID

	update #RawNonHeaderOrTrailerData
	set EmployeeIDUpdated = left(ltrim(rtrim(EmployeeID)) + replicate(' ',20),20),
		UpdatedRow = 1
	where EmployeeID != left(ltrim(rtrim(EmployeeID)) + replicate(' ',20),20)

	update #RawNonHeaderOrTrailerData
	set DataRow = SUBSTRING(DataRow,1,10) + EmployeeIDUpdated + SUBSTRING(DataRow,31,len(DataRow)-31+1)
	where updatedrow = 1

	update DataIOGenericTCS
	set Field1 = #RawNonHeaderOrTrailerData.Field1
	from DataIOGenericTCS
		inner join #RawNonHeaderOrTrailerData
			on DataIOGenericTCS.Field11 = #RawNonHeaderOrTrailerData.RowNumber
	where mapjobid = @intJobID
		 and mapDirectionFlag = 0
		 and Field12 in ('02','03','04','05','06','07','08')
		 and UpdatedRow = 1

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select distinct convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		RecordType,
		RowNumber,
		jdc.Field1,
		jdc.Field3,
		jdc.Field4,
		'RecordType',
		RecordType,
		1,
		getdate()
	from #RawData
		inner join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
				and jdc.Field1 = '1085'
	where RecordType not in ('01','02','03','04','05','06','07','08','99')

	insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)
	select distinct convert(varchar(10),@intNewAuditLogID),
		convert(varchar(10),@intJobID),
		DataIOGenericTCS.Field12,
		DataIOGenericTCS.Field11,
		jdc.Field1,
		jdc.Field3,
		jdc.Field4,
		'RecordType',
		DataIOGenericTCS.Field12,
		1,
		getdate()

	 from DataIOGenericTCS
			inner join mapJobDataConfig jdc
				on jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID
					and jdc.Field1 = '1085'
	 where DataIOGenericTCS.mapjobid = @intJobID
	 and mapDirectionFlag = 1
		and not exists (select *
						from #RawData)


		declare @subSQL varchar(max) = ''


		declare @delimiter varchar(50) = ','

		create table #RecordTypes
		(
			IdentityID int identity(1,1),
			RecordType	varchar(2)
		)

		insert into #RecordTypes
		select distinct field12
		from DataIOGenericTCS g
		where mapjobid = @intJobID
		and mapDirectionFlag = 0
		--and Field12 = '01'


		create table #Initial
		(
			RowNumber int,
			mapFileFormatsID int,
			DataRow varchar(max)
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
			RecordType varchar(2),
			ValidationType int,
			RegExORSQLStatement varchar(max),
			MinRange varchar(50),
			MaxRange varchar(50),
			ValidationSeverity int,
			ValidationErrorMessage varchar(200),
			mapRequired int,
			MinLength int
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
		declare @TableName varchar(255)
		declare @Position int
		declare @ColumnNameFormula varchar(max)
		declare @ColumnNameList varchar(max)
		declare @ValidationType int
		declare @RegexOrSQLStatement varchar(max)
		declare @MinRange varchar(50)
		declare @MaxRange varchar(50)
		declare @ValidationSeverity int
		declare @ValidationErrorMessage varchar(200)
		declare @Required int
		declare @MinLength int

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
			select RowNumber,
				mapFileFormatsID,
				DataRow
			from #RawData g
			where exists (select *
							from mapFieldFormats AS F                  
								INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
								LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
								LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID           
							where g.mapFileFormatsID = f.mapFileFormatsID
								and F.FileActive  =  1    )
			and RecordType = @RecordType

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
				FV.mapRecordType,
				V.mapValidationType,
				V.mapRegExORSQLStatement,
				V.mapMinRange,
				V.mapMaxRange,
				F.mapValidationSeverity,
				F.mapValidationErrorMessage,
				F.mapRequiredID,
				f.MinLength
			from mapFieldFormats AS F                  
				INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
				LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
				LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID   
			where FV.mapRecordType = @RecordType
			and f.fileactive = 1
			order by f.FieldOrder



			select @ColumnNameFormula = ''
			select @ColumnNameList = ''
	
			select @ColumnIndex = 1

			select @MaxColumnIndex = max(FieldOrder)
			from #Layout

			while @ColumnIndex <= @MaxColumnIndex
			begin

				select @ColumnName = FieldName
					,@FieldTypeName = FieldTypeName
					,@Position = Position
					,@FieldLength = FieldLength
					,@ZeroPad = ZeroPad
					,@IncludeOnFile = IncludeOnFile
					,@Validate = Validate
					,@ValidationType = ValidationType
					,@RegexOrSQLStatement = RegExORSQLStatement
					,@MinRange = MinRange
					,@MaxRange = MaxRange
					,@ValidationSeverity = ValidationSeverity
					,@ValidationErrorMessage = ValidationErrorMessage
					,@Required = mapRequired
					,@MinLength = MinLength
				from #Layout
				where @ColumnIndex = FieldOrder

			select @ColumnNameFormula = @ColumnNameFormula 
				+ convert(varchar(max),' substring(DataRow,' 
					+ convert(varchar(10),@Position) + ',' 
					+ convert(varchar(10),@FieldLength) + ') as ' + @ColumnName + ',')
			select @ColumnNameList = @ColumnNameList + @ColumnName + ' varchar(255),'


				 

				select @ColumnIndex = @ColumnIndex + 1
			end

			if @MaxColumnIndex is not null
			begin


				select @subSQL = convert(varchar(max),
				' if (object_id(''tempdb..##PreEdit' + @RecordType + ''') is not null) drop table ##PreEdit' + @RecordType 
				+ ' create table ##PreEdit' + @RecordType 
				+ ' ( TableName varchar(50), mapFileFormatsID int, RowNumber int, '
				+ @ColumnNameList + ' )'

				+ ' insert into ##PreEdit' + @RecordType 
				+ ' select ''#PreEdit' + @RecordType + ''', mapFileFormatsID, RowNumber, ' 
				+ substring(@ColumnNameFormula,0,len(@ColumnNameFormula))
				+ ' from #Initial'
				)

				--select @subSQL

				exec (@subSQL)
			end
			
			select @ColumnIndex = 1

			select @MaxColumnIndex = max(FieldOrder)
			from #Layout

			while @ColumnIndex <= @MaxColumnIndex
			begin

				select @ColumnName = FieldName
					,@FieldTypeName = FieldTypeName
					,@Position = Position
					,@FieldLength = FieldLength
					,@ZeroPad = ZeroPad
					,@IncludeOnFile = IncludeOnFile
					,@Validate = Validate
					,@ValidationType = ValidationType
					,@RegexOrSQLStatement = RegExORSQLStatement
					,@MinRange = MinRange
					,@MaxRange = MaxRange
					,@ValidationSeverity = ValidationSeverity
					,@ValidationErrorMessage = ValidationErrorMessage
					,@Required = mapRequired
				from #Layout
				where @ColumnIndex = FieldOrder


				declare @errorLogSQLWithEmployeeID varchar(max) = 'insert into dbo.mapTCSErrorLog (mapAuditLogID, mapJobID, mapRecordType, EmployeeID, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)'
				declare @errorLogSQLWithoutEmployeeID varchar(max) = replace(@errorLogSQLWithEmployeeID,'EmployeeID,','')
				
				declare @startSQL varchar(max)
				declare @employeeIDColumn varchar(max) = ''

				if @RecordType = '01' or @RecordType = '99'
				begin
					select @startSQL = convert(varchar(max), @errorLogSQLWithoutEmployeeID)

				end
				else
				begin
					select @startSQL = convert(varchar(max), @errorLogSQLWithEmployeeID)
					select @employeeIDColumn = 'EmployeeID,'
				end

				if @Required = 1
				begin
					select @subSQL = @startSQL + convert(varchar(max), '
					select ' + convert(varchar(10),@intNewAuditLogID) + ',
						' + convert(varchar(10),@intJobID) + ',
						''' + @RecordType + ''',
						' + @employeeIDColumn + ' 
						RowNumber,
						jdc.Field1 as RuleNumber,
						jdc.Field6 as ErrorDescription,
						jdc.Field7 as Severity,
						''' + @ColumnName + ''',
						' + @ColumnName + ',
						' + convert(varchar(10),@Position) + ',
						getdate()
					from ##PreEdit' + @RecordType + '
						inner join mapJobDataConfig jdc
							on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
								and jdc.mapJobDataConfigDetailID = 338
								and jdc.Field3 = ''Field Required''
								and jdc.Field5 = ''' + @ColumnName + '''
					where len(ltrim(rtrim(' + @ColumnName + '))) = 0
					')

					exec(@subSQL)

					if @MinLength > 0
					begin

						select @subSQL = @startSQL + convert(varchar(max), '
						select ' + convert(varchar(10),@intNewAuditLogID) + ',
							' + convert(varchar(10),@intJobID) + ',
							''' + @RecordType + ''',
							' + @employeeIDColumn + ' 
							RowNumber,
							jdc.Field1 as RuleNumber,
							jdc.Field6 as ErrorDescription,
							jdc.Field7 as Severity,
							''' + @ColumnName + ''',
							' + @ColumnName + ',
							' + convert(varchar(10),@Position) + ',
							getdate()
						from ##PreEdit' + @RecordType + '
							inner join mapJobDataConfig jdc
								on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
									and jdc.mapJobDataConfigDetailID = 338
									and jdc.Field3 = ''Minimum Length''
									and jdc.Field5 = ''' + @ColumnName + '''
						where len(ltrim(rtrim(' + @ColumnName + '))) < ' + convert(varchar(10),@MinLength))

						exec(@subSQL)						
					end
					
				end
				
				if @FieldTypeName = 'Date'
				begin

					select @subSQL = @startSQL + convert(varchar(max), '
					select ' + convert(varchar(10),@intNewAuditLogID) + ',
						' + convert(varchar(10),@intJobID) + ',
						''' + @RecordType + ''',
						' + @employeeIDColumn + ' 
						RowNumber,
						jdc.Field1 as RuleNumber,
						jdc.Field6 as ErrorDescription,
						jdc.Field7 as Severity,
						''' + @ColumnName + ''',
						' + @ColumnName + ',
						' + convert(varchar(10),@Position) + ',
						getdate()
					from ##PreEdit' + @RecordType + '
						inner join mapJobDataConfig jdc
							on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
								and jdc.mapJobDataConfigDetailID = 338
								and jdc.Field3 = ''Date Field Type''
								and jdc.Field5 = ''' + @ColumnName + '''
					where len(ltrim(rtrim(' + @ColumnName + '))) >0
						and isdate(' + @ColumnName + ') = 0')

					exec(@subSQL)								
				end 

				if @FieldTypeName = 'Numeric' 
				begin

					select @subSQL = @startSQL + convert(varchar(max), '
					select ' + convert(varchar(10),@intNewAuditLogID) + ',
						' + convert(varchar(10),@intJobID) + ',
						''' + @RecordType + ''',
						' + @employeeIDColumn + ' 
						RowNumber,
						jdc.Field1 as RuleNumber,
						jdc.Field6 as ErrorDescription,
						jdc.Field7 as Severity,
						''' + @ColumnName + ''',
						' + @ColumnName + ',
						' + convert(varchar(10),@Position) + ',
						getdate()
					from ##PreEdit' + @RecordType + '
						inner join mapJobDataConfig jdc
							on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
								and jdc.mapJobDataConfigDetailID = 338
								and jdc.Field3 = ''Numeric Field Type''
								and jdc.Field5 = ''' + @ColumnName + '''
					where len(ltrim(rtrim(' + @ColumnName + '))) >0
						and isnumeric(' + @ColumnName + ') = 0')

					exec(@subSQL)		
					

				end 

				if @FieldTypeName = 'Decimal'
					begin

						select @subSQL = @startSQL + convert(varchar(max), '
						select ' + convert(varchar(10),@intNewAuditLogID) + ',
							' + convert(varchar(10),@intJobID) + ',
							''' + @RecordType + ''',
							' + @employeeIDColumn + ' 
							RowNumber,
							jdc.Field1 as RuleNumber,
							jdc.Field6 as ErrorDescription,
							jdc.Field7 as Severity,
							''' + @ColumnName + ''',
							' + @ColumnName + ',
							' + convert(varchar(10),@Position) + ',
							getdate()
						from ##PreEdit' + @RecordType + '
							inner join mapJobDataConfig jdc
								on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
									and jdc.mapJobDataConfigDetailID = 338
									and jdc.Field3 = ''Decimal Field Type''
									and jdc.Field5 = ''' + @ColumnName + '''
						where len(ltrim(rtrim(' + @ColumnName + '))) >0
							and try_cast(' + @ColumnName + ' as decimal(38,10)) is null')

						exec(@subSQL)		
					
					end

					if @ValidationType = 1
					begin

						select @subSQL = @startSQL + convert(varchar(max), '
						select ' + convert(varchar(10),@intNewAuditLogID) + ',
							' + convert(varchar(10),@intJobID) + ',
							''' + @RecordType + ''',
							' + @employeeIDColumn + ' 
							RowNumber,
							jdc.Field1 as RuleNumber,
							jdc.Field6 as ErrorDescription,
							jdc.Field7 as Severity,
							''' + @ColumnName + ''',
							' + @ColumnName + ',
							' + convert(varchar(10),@Position) + ',
							getdate()
						from ##PreEdit' + @RecordType + '
							inner join mapJobDataConfig jdc
								on jdc.mapJobID = ' + convert(varchar(10),@intJobID) + '
									and jdc.mapJobDataConfigDetailID = 338
									and jdc.Field3 = ''Validation Type''
									and jdc.Field5 = ''' + @ColumnName + '''
						where patindex(''' + @RegexOrSQLStatement + ''', ' + @ColumnName + ') > 0')

						exec(@subSQL)		
					end
				select @ColumnIndex = @ColumnIndex + 1
			end



			select @Index = @Index + 1
		end


if (object_id('tempdb..##PreEdit01') is not null) drop table ##PreEdit01
if (object_id('tempdb..##PreEdit02') is not null) drop table ##PreEdit02
if (object_id('tempdb..##PreEdit03') is not null) drop table ##PreEdit03
if (object_id('tempdb..##PreEdit04') is not null) drop table ##PreEdit04
if (object_id('tempdb..##PreEdit05') is not null) drop table ##PreEdit05
if (object_id('tempdb..##PreEdit06') is not null) drop table ##PreEdit06
if (object_id('tempdb..##PreEdit99') is not null) drop table ##PreEdit99

drop table #Initial
drop table #Layout
drop table #RecordTypes

 drop table #RawHeaderData
 drop table #RawDemoData
 drop table #RawNonHeaderOrTrailerData
 drop table #RawData
 drop table #RawTrailerData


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
