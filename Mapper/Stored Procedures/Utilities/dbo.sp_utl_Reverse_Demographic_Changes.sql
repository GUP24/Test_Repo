

DECLARE @intRecordCount  	int  
DECLARE @intTotalRecords	int  
DECLARE @intmapJobsID		int  
DECLARE @intCurrTableID		int  

DECLARE @vcSQL				varchar(8000)
DECLARE @vcSET				varchar(8000)


SET @intmapJobsID = xxx

CREATE TABLE #tbl  
	(  
		RecordID   			int  IDENTITY(1, 1) NOT NULL,  
		TableID				int,
		TableName			varchar(255),
		FieldName			varchar(255),
		CurrentFieldValue	varchar(255),
		NewFieldValue		varchar(255)
	)  

/*************************************************************************  
		Fill temp table with data
*************************************************************************/   
INSERT INTO #tbl 
		(
		[TableID],
		[TableName],
		[FieldName],
		[CurrentFieldValue],
		[NewFieldValue]
		)  

SELECT  
		[TableID],
		[TableName],
		[FieldName],
		[CurrentFieldValue],
		[NewFieldValue]
FROM  	mapLogChanges
WHERE  	[mapJobsID] = @intmapJobsID  
AND		[FieldName] IN ('eeClassID', 'ClassDate')
ORDER BY
		[TableID]


-- Get record count of all the Tables we are tracking changes on  
SELECT 	@intTotalRecords = Count(*)   
FROM 	#tbl  
  
   
SET @intRecordCount = 0  
SET @intCurrTableID = 0

  
DECLARE	@iTableID				int,
		@vcTableName			varchar(255),
		@vcFieldName			varchar(255),
		@vcCurrentFieldValue	varchar(255),
		@vcNewFieldValue		varchar(255)
		
		
SET @vcSQL = ''
SET @vcSET = ''
		
--	Loop Through all record
WHILE (@intRecordCount < @intTotalRecords) 
  	BEGIN  
   		SET @intRecordCount = @intRecordCount + 1  

		SELECT 	
				@iTableID 				= [TableID],
				@vcTableName 			= [TableName],
				@vcFieldName 			= [FieldName],
				@vcCurrentFieldValue 	= [CurrentFieldValue],
				@vcNewFieldValue 		= [NewFieldValue]
		FROM	#tbl
		WHERE	[RecordID] = @intRecordCount
		
		
		/*************************************************************************  
				Customize coding
		*************************************************************************/   
		IF (@intCurrTableID != @iTableID) SET @intCurrTableID = @iTableID
		
		WHILE (@intCurrTableID = @iTableID) 
			BEGIN
				IF ( charindex( 'date', @vcFieldName ) > 0 )
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ''' + @vcCurrentFieldValue + ''','
				ELSE
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ' + @vcCurrentFieldValue + ','
			END

		SET @vcSQL = 
			'
			UPDATE	tn' + '
			SET		' + LEFT(@vcSET, LEN(@vcSET) - 1) + '
			FROM	' + @vcTableName + ' AS tn
			WHERE	[PersonsID] = ' + CAST(@iTableID AS varchar)

		PRINT @vcSQL

		SET @vcSET = ''
   	END
   
DROP Table #tbl  
