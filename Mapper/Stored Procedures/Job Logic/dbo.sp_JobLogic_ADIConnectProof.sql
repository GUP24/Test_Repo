CREATE PROCEDURE [STAGE].[sp_JobLogic_ADIConnectProof]  
(  
 @intClientID  as int,  
 @intJobID  as int,  
 @intSystemID  as int,  
 @intJobRunLogID  as int,  
 @intTestMode  as int,  
 @intAuditMode  as int,  
 @intTrackChanges as int  
)  
  
AS  
  
/******************************************************************  
Purpose :  
  
Returns : None  
  
Authors : Larry Huse 8/31/2020
     
History : 

Notes :  
  
*******************************************************************/  

DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
declare @intArchiveLoadLogID int

declare @FileFormatsID int = 3883

  
BEGIN TRY  
  
SET @varSPName = object_name(@@procid)    
  
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)


   ;with cte 
   as
   (
	   select mapRecordID,
		   ROW_NUMBER() over(order by mapRecordID) as RowNumber
	   from dataiogeneric_1
	   where mapjobid = @intJobID

   )

   insert into DataIOGeneric_LargeKeys 
   ([mapJobID],
	[mapJobRunLogID],
	[mapDirectionFlag],
	[mapSystemID],
	[mapClientID],
	[mapRecordType],
	[mapActionCode],
	[mapErrorCode],
	[Field1],
	[Field2],
	[Field3],
	[Field4],
	[Field5],
	[Field6],
	[Field7],
	[Field8],
	[Field9],
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field18],
	[Field19],
	[Field20],
	[Field21],
	[Field22],
	[Field23],
	[Field24],
	[Field25],
	[Field26],
	[Field27],
	[Field28],
	[Field29],
	[Field30],
	[Field31],
	[Field32],
	[Field33],
	[Field34],
	[Field35],
	[Field36],
	[Field37],
	[Field38],
	[Field39],
	[Field40],
	[Field41],
	[Field42],
	[Field43],
	[Field44],
	[Field45],
	[Field46],
	[Field47],
	[Field48],
	[Field49],
	[Field50],
	[Field51],
	[Field52],
	[Field53],
	[Field54],
	[Field55],
	[Field56],
	[Field57],
	[Field58],
	[Field59],
	[Field60],
	[Field61],
	[Field62],
	[Field63],
	[Field64],
	[Field65],
	[Field66],
	[Field67],
	[Field68],
	[Field69],
	[Field70],
	[Field71],
	[Field72],
	[Field73],
	[Field74],
	[Field75],
	[Field76],
	[Field77],
	[Field78],
	[Field79],
	[Field80],
	[Field81],
	[Field82],
	[Field83],
	[Field84],
	[Field85],
	[Field86],
	[Field87],
	[Field88],
	[Field89],
	[Field90],
	[Field91],
	[Field92],
	[Field93],
	[Field94],
	[Field95],
	[Field96],
	[Field97],
	[Field98],
	[Field99],
	[Field100]
	)
   select [mapJobID],
	[mapJobRunLogID],
	0,
	[mapSystemID],
	[mapClientID],
	'HDR',
	null,
	null,
	[Field1],
	[Field2],
	[Field3],
	[Field4],
	[Field5],
	[Field6],
	[Field7],
	[Field8],
	[Field9],
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field18],
	[Field19],
	[Field20],
	[Field21],
	[Field22],
	[Field23],
	[Field24],
	[Field25],
	[Field26],
	[Field27],
	[Field28],
	[Field29],
	[Field30],
	[Field31],
	[Field32],
	[Field33],
	[Field34],
	[Field35],
	[Field36],
	[Field37],
	[Field38],
	[Field39],
	[Field40],
	[Field41],
	[Field42],
	[Field43],
	[Field44],
	[Field45],
	[Field46],
	[Field47],
	[Field48],
	[Field49],
	[Field50],
	[Field51],
	[Field52],
	[Field53],
	[Field54],
	[Field55],
	[Field56],
	[Field57],
	[Field58],
	[Field59],
	[Field60],
	[Field61],
	[Field62],
	[Field63],
	[Field64],
	[Field65],
	[Field66],
	[Field67],
	[Field68],
	[Field69],
	[Field70],
	[Field71],
	[Field72],
	[Field73],
	[Field74],
	[Field75],
	[Field76],
	[Field77],
	[Field78],
	[Field79],
	[Field80],
	[Field81],
	[Field82],
	[Field83],
	[Field84],
	[Field85],
	[Field86],
	[Field87],
	[Field88],
	[Field89],
	[Field90],
	[Field91],
	[Field92],
	[Field93],
	[Field94],
	[Field95],
	[Field96],
	[Field97],
	[Field98],
	[Field99],
	[Field100]

   from DataioGeneric_1 g
	inner join cte c
		on g.mapRecordID = c.mapRecordID
			and c.RowNumber = 1
                       
	declare @DateTimestampFieldIndex int = -1
	declare @PartnercaseIDFieldIndex int = -1
	declare @ColIndex int = 1
	declare @sql varchar(max)
	declare @ColumnFound bit = 0
	declare @RecordCount int

	declare @Results table (ColumnIndex int)

	while @ColIndex < 101 and @ColumnFound = 0
	begin
		select @sql = 'select ' + convert(varchar(10),@ColIndex) 
			+ ' from DataIOGeneric_LargeKeys where mapJobID = ' + convert(varchar(10),@intJobID)
			+ ' and Field' + convert(varchar(10),@colIndex) + ' = ''DATE_TIMESTAMP'''
	
		insert into @Results
		exec (@sql)

		select @RecordCount = count(*)
		from @Results

		if @RecordCount > 0
		begin
			select @DateTimestampFieldIndex = ColumnIndex
			from @Results

			select @ColumnFound = 1
		end

		select @ColIndex = @ColIndex + 1

	end

	delete
	from @Results

	select @ColIndex = 1
	select @ColumnFound = 0
	
	while @ColIndex < 101 and @ColumnFound = 0
	begin
		select @sql = 'select ' + convert(varchar(10),@ColIndex) 
			+ ' from DataIOGeneric_LargeKeys where mapJobID = ' + convert(varchar(10),@intJobID)
			+ ' and Field' + convert(varchar(10),@colIndex) + ' = ''PARTNERCASE_ID'''

		insert into @Results
		exec (@sql)

		select @RecordCount = count(*)
		from @Results

		if @RecordCount > 0
		begin
			select @PartnercaseIDFieldIndex = ColumnIndex
			from @Results

			select @ColumnFound = 1
		end

		select @ColIndex = @ColIndex + 1

	end


	select @ColIndex = 1
	while @ColIndex < 101
	begin
		select @sql = '
			update mapFieldFormats
			set FieldOrder = ' + convert(varchar(10),@ColIndex) + '
			where mapFileFormatsID = ' + convert(varchar(10),@FileFormatsID) + '
				and FieldName = ''Field' + convert(varchar(10),@ColIndex) + '''' 

		exec (@sql)

		select @ColIndex = @ColIndex + 1
	end

	if @PartnercaseIDFieldIndex > 1
	begin

		update mapFieldFormats
		set FieldOrder = 0
		where mapFileFormatsID = @FileFormatsID
			and FieldOrder = @PartnerCaseIDFieldIndex

		update mapFieldFormats
		set FieldOrder = FieldOrder + 1
		where mapFileFormatsID = @FileFormatsID
			and FieldOrder < @PartnerCaseIDFieldIndex
			and FieldOrder > 0
		
		update mapFieldFormats
		set FieldOrder = 1
		where mapFileFormatsID = @FileFormatsID
			and FieldOrder = 0

	end


	select @sql = '
	;with cte 
   as
   (
	   select mapRecordID,
		   ROW_NUMBER() over(order by mapRecordID) as RowNumber
	   from dataiogeneric_1
	   where mapjobid = ' + convert(varchar(10),@intJobID) + '

   )

   insert into DataIOGeneric_LargeKeys 
   ([mapJobID],
	[mapJobRunLogID],
	[mapDirectionFlag],
	[mapSystemID],
	[mapClientID],
	[mapRecordType],
	[mapActionCode],
	[mapErrorCode],
	KeyField1,
	KeyField2,
	KeyField3,
	[Field1],
	[Field2],
	[Field3],
	[Field4],
	[Field5],
	[Field6],
	[Field7],
	[Field8],
	[Field9],
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field18],
	[Field19],
	[Field20],
	[Field21],
	[Field22],
	[Field23],
	[Field24],
	[Field25],
	[Field26],
	[Field27],
	[Field28],
	[Field29],
	[Field30],
	[Field31],
	[Field32],
	[Field33],
	[Field34],
	[Field35],
	[Field36],
	[Field37],
	[Field38],
	[Field39],
	[Field40],
	[Field41],
	[Field42],
	[Field43],
	[Field44],
	[Field45],
	[Field46],
	[Field47],
	[Field48],
	[Field49],
	[Field50],
	[Field51],
	[Field52],
	[Field53],
	[Field54],
	[Field55],
	[Field56],
	[Field57],
	[Field58],
	[Field59],
	[Field60],
	[Field61],
	[Field62],
	[Field63],
	[Field64],
	[Field65],
	[Field66],
	[Field67],
	[Field68],
	[Field69],
	[Field70],
	[Field71],
	[Field72],
	[Field73],
	[Field74],
	[Field75],
	[Field76],
	[Field77],
	[Field78],
	[Field79],
	[Field80],
	[Field81],
	[Field82],
	[Field83],
	[Field84],
	[Field85],
	[Field86],
	[Field87],
	[Field88],
	[Field89],
	[Field90],
	[Field91],
	[Field92],
	[Field93],
	[Field94],
	[Field95],
	[Field96],
	[Field97],
	[Field98],
	[Field99],
	[Field100]
	)
	select [mapJobID],
	[mapJobRunLogID],
	0,
	[mapSystemID],
	[mapClientID],
	''DTL'',
	[mapActionCode],
	[mapErrorCode],
	Field' + convert(varchar(10),@PartnercaseIDFieldIndex) + ' as KeyField1,
	'

	select @ColIndex = 1
	declare @KeyField2PositionThrough int = 2

	if @PartnercaseIDFieldIndex <= @KeyField2PositionThrough
	begin
		select @KeyField2PositionThrough = @KeyField2PositionThrough + 1
		select @ColIndex = @ColIndex + 1
	end

	if @DateTimestampFieldIndex <= @KeyField2PositionThrough
	begin
		select @KeyField2PositionThrough = @KeyField2PositionThrough + 1
		select @ColIndex = @ColIndex + 1
	end

	while @ColIndex <= @KeyField2PositionThrough
	begin
		if @ColIndex != @PartnercaseIDFieldIndex and @ColIndex != @DateTimestampFieldIndex
		begin
			select @sql = @sql + 'isnull(Field' + convert(varchar(10),@ColIndex) + ',''~'') + '
		end

		select @colIndex = @colIndex + 1
	end

	select @sql = left(@sql,len(@sql)-2) + ',
	'

	select @ColIndex = @KeyField2PositionThrough
	while @ColIndex < 101
	begin
		if @ColIndex != @PartnercaseIDFieldIndex and @ColIndex != @DateTimestampFieldIndex
		begin
			select @sql = @sql + 'isnull(Field' + convert(varchar(10),@ColIndex) + ',''~'') + '
		end

		select @colIndex = @colIndex + 1
	end

		select @sql = left(@sql,len(@sql)-2) + ',
		'

	select @ColIndex = 1

	while @ColIndex < 101
	begin
		select @sql = @sql + 'Field' + convert(varchar(10),@ColIndex) + ','
		select @colIndex = @colIndex + 1
	end

		select @sql = left(@sql,len(@sql)-1) + '

   from DataioGeneric_1 g
			inner join cte c
		on g.mapRecordID = c.mapRecordID
			and c.RowNumber > 1'	   

	exec(@sql)
			    
END TRY                      
                        
                      
                      
BEGIN CATCH                       
                      
   --Get the SP Name
   SELECT @varSPName = object_name(@@PROCID)
                      
   -- Store the Error Message in the var                      
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                      
                         
   --This will Raise the Error with the SP Name :: Error Message Set Above                      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
                         
   /*************************************************************************                      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                      
   *************************************************************************/                      
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                      
                         
                         
   RAISERROR(@varMessage, 16, 1)                      
                      
END CATCH                      

GO

EXEC DBA.StageToDBO

GO