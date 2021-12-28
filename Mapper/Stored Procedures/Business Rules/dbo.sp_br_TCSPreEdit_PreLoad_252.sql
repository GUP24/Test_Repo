Create Procedure stage.sp_br_TCSPreEdit_PreLoad_252                                                                                                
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
			mapRecordID	bigint,
			mapFileFormatsID int,
			Field1 varchar(1000),
			Combined as Field1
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
		declare @TableName varchar(255)
		declare @Position int
		declare @ColumnNameFormula varchar(max)
		declare @ColumnNameList varchar(max)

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
				Field1
			from DataIOGenericTCS_252 g
			where exists (select *
							from mapFieldFormats AS F                  
								INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
								LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
								LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID           
							where g.Field13 = f.mapFileFormatsID
								and F.FileActive  =  1    )
			and mapjobid = @intJobID
			and Field12 = @RecordType
			and mapDirectionFlag = 0

			update #Initial
			set Field1 = substring(Field1,0,23) + '000000' + substring(Field1,29,1971)
			where @RecordType = '01'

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
				from #Layout
				where @ColumnIndex = FieldOrder

			select @ColumnNameFormula = @ColumnNameFormula 
				+ convert(varchar(max),' substring(Combined,' 
					+ convert(varchar(10),@Position) + ',' 
					+ convert(varchar(10),@FieldLength) + ') as ' + @ColumnName + ',')
			select @ColumnNameList = @ColumnNameList + @ColumnName + ','


				 

				select @ColumnIndex = @ColumnIndex + 1
			end

			select @TableName = case
									when @RecordType = '01'
										then 'DataIOTCSValidationHeader_252'
									when @RecordType = '02'
										then 'DataIOTCSValidationDemo_252'
									when @RecordType = '03'
										then 'DataIOTCSValidationCoverage_252'
									when @RecordType = '04'
										then 'DataIOTCSValidationDeduction_252'
									when @RecordType = '05'
										then 'DataIOTCSValidationFMLA1_252'
									when @RecordType = '06'
										then 'DataIOTCSValidationFMLA2_252'
									when @RecordType = '99'
										then 'DataIOTCSValidationTrailer_252'
								end

			
			declare @StandardFieldNames varchar(max) = ' (mapJobID, mapJobRunLogID, mapSystemID, mapClientID, '
			
			select @subSQL = convert(varchar(max), ' insert into ' + @TableName +
				@StandardFieldNames 
				+ substring(@columnNameList,0,len(@ColumnNameList)) + ') SELECT ' +
				convert(varchar(max),
					convert(varchar(10),@intjobid) + ' as mapJobID, ' +
					convert(varchar(10),@intJobRunLogID) + ' as mapJobRunLogID, ' +
					'1 as mapSystemID, ' +
					convert(varchar(10),@intClientID) + ' as mapClientID, ') +
				convert(varchar(max), substring(@ColumnNameFormula,0,len(@columnNameFormula))
				+ ' from #Initial'))


			--select @subSQL

			exec (@subSQL)





			select @Index = @Index + 1
		end

drop table #Initial
drop table #Layout
drop table #RecordTypes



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
