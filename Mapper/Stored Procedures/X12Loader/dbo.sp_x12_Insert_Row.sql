CREATE PROCEDURE stage.sp_x12_Insert_Row
	(
		@intJobID int,
		@segmentId varchar(10), 
		@segmentText varchar(1000),
		@delimeter char(1),
		@parentRecordId int = NULL,
		@parentSegmentId varchar(10) = NULL,
		@loopId int = NULL,
		@id int = -1 output
	)
AS

/******************************************************************  
Purpose :  This Proc insert a row to the appropriate x12IO table  
  
Inputs  :
    
Returns :
  
Authors :	Jeremy Gannaway		08/10/2011  
  
History	:	

Notes:  

DECLARE @intJobID int
DECLARE @segmentId varchar(10)
DECLARE @segmentText varchar(1000)
DECLARE @delimeter char(1)
DECLARE @parentRecordId int
DECLARE @parentSegmentId varchar(10)
DECLARE @loopId

SET @intJobID = 1639
SET @segmentID = 'ISA'
SET @segmentText = '00*          *00*          *ZZ*SECRET         *ZZ*SECRET         *100513*1201*^*00501*100000001*0*T*:~'
SET @delimeter = '*'
SET @loopId = 1

*******************************************************************/  

DECLARE @intError   int  
DECLARE @varMessage   varchar(2000)  
DECLARE @varSPName   varchar(100)  
DECLARE @varLogMsg   varchar(255) 
DECLARE	@vcRegValue			varchar(255)

DECLARE @count int
DECLARE @tableName varchar(100)

DECLARE @intJobRunLogID int
DECLARE @intDirectionFlag int
DECLARE @intSystemID int
DECLARE @intClientID int

SET @intDirectionFlag = 1
SET @intSystemID = 1
SET @id = -1
SET @count = 0

SET	@varSPName = 'sp_DataIO_Purge_Per_Job'  

/******************************************************************  
   Get ClientID 
*******************************************************************/   
SET @varLogMsg = 'Get ClientID'   
  
SELECT @intClientID = mapEmployersID
FROM mapJobs 
WHERE mapJobsID = @intJobID
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END 

/******************************************************************  
   Get CurrentJobRunLogID 
*******************************************************************/   
SET @varLogMsg = 'Get CurrentJobRunLogID'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'CurrentJobRunLogID',  
							@vcRegValue OUTPUT  
							         
SET @intJobRunLogID = CONVERT(int, @vcRegValue)
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
   Create DSQL and Insert Row 
*******************************************************************/   
SET @varLogMsg = 'Create DSQL and Insert Row '  

IF (@segmentID IS NOT NULL)
BEGIN
	SELECT @tableName = Name 
	FROM sys.objects 
	WHERE type = 'U' 
		AND Name = 'x12IO' + @segmentId
END
ELSE
BEGIN
	SET @varLogMsg = 'The value for @segmentID should not be null'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1) 
	RETURN
END

IF (@tableName IS NOT NULL)
BEGIN
	
	DECLARE @sql nvarchar(MAX)
	SET @sql = 'INSERT INTO ' + @tableName + char(13) + 'SELECT GETDATE()'
	SET @sql =  @sql + 
				', ' + convert(varchar, @intJobID) + 
				', ' + convert(varchar, @intJobRunLogID) + 
				', ' + convert(varchar, @intDirectionFlag) + 
				', ' + convert(varchar, @intSystemID) + 
				', ' + convert(varchar, @intClientID) + 
				', NULL, NULL, NULL ' 
	
	IF (@parentRecordId IS NULL)
		SET @sql = @sql + ', NULL'
	ELSE
		SET @sql = @sql + ', ' + convert(varchar, @parentRecordId)

	IF (@parentSegmentId IS NULL)
		SET @sql = @sql + ', NULL'
	ELSE
		SET @sql = @sql + ', ''' + @parentSegmentId + ''''

	IF (@loopId IS NULL)
		SET @sql = @sql + ', NULL'
	ELSE
		SET @sql = @sql + ', ' + convert(varchar, @loopId)
	
	CREATE TABLE #tmp (id int IDENTITY(1,1),col1 varchar(255)) 

	INSERT INTO #tmp 
	SELECT * FROM dbo.SplitWithNulls(@segmentText,@delimeter)	

	SELECT @count = count(*)
	FROM #tmp

	DECLARE @diff int

	SELECT @diff = COUNT(sys.columns.name)
		FROM sys.objects 
		JOIN sys.columns ON sys.objects.object_id = sys.columns.object_id
		JOIN sys.types ON sys.columns.system_type_id=sys.types.system_type_id
	   WHERE sys.objects.type='U'
		AND sys.objects.name = @tableName
		AND sys.columns.name NOT IN ('mapDataChangeDate','mapJobID',	'mapJobRunLogID','mapDirectionFlag',
									'mapSystemID','mapClientID','mapRecordType','mapActionCode',
									'mapErrorCode','RecordID','ParentRecordID','ParentSegmentID','LoopID')	
	
	WHILE @count < @diff
	BEGIN
		INSERT INTO #tmp
		SELECT NULL
		
		SET @count = @count + 1
	END

	DECLARE @recId int
	SET @recId = 1	

	WHILE @recId <= @count
	BEGIN
		DECLARE @t varchar(255)
		SELECT @t = col1
		FROM #tmp
		WHERE id = @recId
		
		IF (@t IS NULL)
			SET @sql = @sql + ', NULL'
		ELSE
			SET @sql = @sql + ', ''' + @t + ''''

		SET @recId = @recId + 1
	END	
	DECLARE @out int
	
	PRINT @sql
	SET @sql = @sql + ';SELECT @out = scope_identity();'
	EXEC sp_executesql @sql, N'@out int output', @out output


	SET @id = @out

	DROP TABLE #tmp
END
ELSE
BEGIN
	SET @varLogMsg = 'Could not find a table matching segment ' + @segmentId
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1) 
	RETURN
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END 

RETURN

ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error - There was a problem inserting a row into the x12IO tables.'  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 


go
dba.stagetodbo
go
