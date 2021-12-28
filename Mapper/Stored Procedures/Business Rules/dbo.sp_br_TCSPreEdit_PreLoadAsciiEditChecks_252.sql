Create Procedure stage.sp_br_TCSPreEdit_PreLoadAsciiEditChecks_252                                                                                                
      (                                                                                                
       @intClientID  as int,
       @intJobID  as int 
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run TCS PreEdit load ASCII edit checks.
 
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

if (object_id('tempdb..##PreEdit25201') is not null) drop table ##PreEdit25201
if (object_id('tempdb..##PreEdit25202') is not null) drop table ##PreEdit25202
if (object_id('tempdb..##PreEdit25203') is not null) drop table ##PreEdit25203
if (object_id('tempdb..##PreEdit25204') is not null) drop table ##PreEdit25204
if (object_id('tempdb..##PreEdit25205') is not null) drop table ##PreEdit25205
if (object_id('tempdb..##PreEdit25206') is not null) drop table ##PreEdit25206
if (object_id('tempdb..##PreEdit25299') is not null) drop table ##PreEdit25299


 create table #RawData
 (
	RecordType		varchar(2),
	DataRow			varchar(max),
	RowNumber		varchar(255),
	mapFileFormatsID int
 )

 insert into #RawData (RecordType, DataRow, RowNumber, mapFileFormatsID)
 select Field12,
	convert(varchar(max),Field1),
	Field11,
	Field13
 from DataIOGenericTCS_252
 where mapjobid = @intJobID
 and mapDirectionFlag = 0
 
CREATE NONCLUSTERED INDEX ix_RawData_1
ON #RawData ([RecordType])
INCLUDE ([RowNumber])


		declare @subSQL varchar(max) = ''


		declare @delimiter varchar(50) = ','

		create table #RecordTypes
		(
			IdentityID int identity(1,1),
			RecordType	varchar(2)
		)

		insert into #RecordTypes
		select distinct field12
		from DataIOGenericTCS_252 g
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
				' if (object_id(''tempdb..##PreEdit252' + @RecordType + ''') is not null) drop table ##PreEdit252' + @RecordType 
				+ ' create table ##PreEdit252' + @RecordType 
				+ ' ( TableName varchar(50), mapFileFormatsID int, RowNumber int, '
				+ @ColumnNameList + ' )'

				+ ' insert into ##PreEdit252' + @RecordType 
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

				--declare @declareMatchExpressionSQL varchar(max) = '					

				--	declare @MatchExpression varchar(255) = ''^ a-z0-9!"#$%&()*+,./;:<=>@`{|}~^_\''''\-''
				--	declare @FullMatchExpression varchar(255) = ''%[''+@MatchExpression+'']%''

				--	select @MatchExpression
				--'


				--declare @declareMatchExpressionSQL varchar(max) = '					
				--	declare @MatchExpression varchar(255) = ''^ a-z0-9/#&\''''@:.,_\-''
				--	declare @FullMatchExpression varchar(255) = ''%[''+@MatchExpression+'']%''
				--'


				declare @errorLogSQLWithEmployeeID varchar(max) = 'insert into dbo.mapTCSErrorLog_252 (mapAuditLogID, mapJobID, mapRecordType, EmployeeID, RowNumber, RuleNumber, ErrorDescription,Severity, FieldName, FieldValue, FieldPosition, CreateDate)'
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

				select @subSQL = @startSQL + convert(varchar(max), '

					select ' + convert(varchar(10),@intNewAuditLogID) + ',
						' + convert(varchar(10),@intJobID) + ',
						''' + @RecordType + ''',
						' + @employeeIDColumn + ' 
						RowNumber,
						jdc.Field1 as RuleNumber,
						jdc.Field3 as ErrorDescription,
						jdc.Field4 as Severity,
						''' + @ColumnName + ''',
						dbo.fn_stripCharactersForTCS(' + @ColumnName + ',''?''),
						' + convert(varchar(10),@Position) + ',
						getdate()
					from ##PreEdit252' + @RecordType + '
						inner join mapJobDataConfig jdc
							on jdc.mapJobDataConfigDetailID = ' + convert(varchar(10),@intJobDataConfigDetailID) + '
								and jdc.Field3 = ''Invalid ASCII Characters removed''
					where ' + @ColumnName + ' like ''%|NONASCII|%''')

				exec(@subSQL)

				select @ColumnIndex = @ColumnIndex + 1
			end



			select @Index = @Index + 1
		end


	update DataIOGenericTCS_252
	set Field1 = dbo.fn_stripCharactersForTCS(Field1,'?')
	from DataIOGenericTCS_252
	where mapjobid = @intJobID
	and Field1 like '%|NONASCII|%'
	and mapDirectionFlag = 0

	update DataIOGenericTCS_252
	set Field1 = replace(Field1,'|comma|',',')
	from DataIOGenericTCS_252
	where mapjobid = @intJobID
	and Field1 like '%|comma|%'
	and mapDirectionFlag = 0

if (object_id('tempdb..##PreEdit25201') is not null) drop table ##PreEdit25201
if (object_id('tempdb..##PreEdit25202') is not null) drop table ##PreEdit25202
if (object_id('tempdb..##PreEdit25203') is not null) drop table ##PreEdit25203
if (object_id('tempdb..##PreEdit25204') is not null) drop table ##PreEdit25204
if (object_id('tempdb..##PreEdit25205') is not null) drop table ##PreEdit25205
if (object_id('tempdb..##PreEdit25206') is not null) drop table ##PreEdit25206
if (object_id('tempdb..##PreEdit25299') is not null) drop table ##PreEdit25299

drop table #Initial
drop table #Layout
drop table #RecordTypes

 drop table #RawData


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
