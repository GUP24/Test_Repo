CREATE PROCEDURE stage.sp_TCS_Collect_Report_Data
						(  
							@intJobID    		int,
							@intClientID		int,
							@intSystemID		int,
							@intFileFormat		int,
							@varKeyField1		varchar(255),
							@varKeyField2		varchar(255),
							@varKeyField3		varchar(255),
							@varMapRecordType	varchar(10),
							@varAdditonalWhere	varchar(8000) = NULL,
							@intPrintSql		int = 0
						)  


AS

/******************************************************************
Purpose :	This Proc will collect report data

Inputs  :   
		
Returns :   None

Authors	:	Jeremy Gannaway			02/07/2010

History:	

Notes:		

DECLARE @intJobID int
DECLARE @intClientID		int
DECLARE	@intSystemID		int
DECLARE @intFileFormat		int
DECLARE @varKeyField1		varchar(255)
DECLARE @varKeyField2		varchar(255)
DECLARE @varKeyField3		varchar(255)
DECLARE	@varMapRecordType	varchar(10)
DECLARE	@intPrintSql		int

SET @intJobID			= 1401
SET @intClientID		= 20002
SET	@intSystemID		= 1
SET @intFileFormat		= 881
SET @varKeyField1		= 'CustomerNumber'
SET @varKeyField2		= 'SSN'
SET @varKeyField3		= 'LOB'
SET	@varMapRecordType	= '08'
SET	@intPrintSql		= 0

EXEC sp_TCS_Collect_Report_Data @intJobID,
								@intClientID,
								@intSystemID,
								@intFileFormat,
								@varKeyField1,
								@varKeyField2,
								@varKeyField3,
								@varMapRecordType,
								@intPrintSql
								
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)

DECLARE @vcRegValue				varchar(255)  
DECLARE @intJobRunLogID			int

DECLARE @varTableName			varchar(200)
DECLARE @varFieldName			varchar(200)
DECLARE @varSQL					varchar(8000)
DECLARE @varSQLGenericFields	varchar(8000)
DECLARE @varSQLFields			varchar(8000)
DECLARE @varSQLWhere			varchar(8000)

SET @varStoredProc	= 'sp_TCS_Collect_Report_Data'	

/******************************************************************
  Get Load Log ID
*******************************************************************/
	
SET @varLogMsg = 'Get Load Log ID'	

SELECT @intJobRunLogID = MAX(mapFileLoadLogID)
FROM MapFileLoadLog
WHERE mapJobsID = @intJobID

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/******************************************************************
  Get Table Name
*******************************************************************/
	
SET @varLogMsg = 'Get Table Name'	

SELECT TOP 1 @varTableName = TableName
FROM mapFieldFormats mff
	INNER JOIN mapTables mt
		ON mff.mapTablesID = mt.mapTablesID		
WHERE mff.mapFileFormatsID = @intFileFormat

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************
  Get Field Names
*******************************************************************/
	
SET @varLogMsg = 'Get Field Names'	

CREATE TABLE #Fields
(
	ID int IDENTITY (1, 1),
	FieldName varchar(200)
)

INSERT INTO #Fields
SELECT FieldName
FROM mapFieldFormats
WHERE mapFileFormatsID = @intFileFormat
	AND FileActive = 1
ORDER BY FieldOrder

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/******************************************************************
  CREATE DSQL
*******************************************************************/
	
SET @varLogMsg = 'CREATE DSQL'	

DECLARE @id		int
DECLARE @count	int

SET @id = 1
SELECT @count = COUNT(*) FROM #Fields

SET @varSQLGenericFields = ''
SET @varSQLFields = ''

WHILE @id <= @count
BEGIN
	SET @varSQLGenericFields = @varSQLGenericFields + '    ,Field' + CONVERT(varchar, @id) + CHAR(10)
	
	SELECT @varFieldName = FieldName
	FROM #Fields
	WHERE ID = @id

	SET @varSQLFields = @varSQLFields + '    ,' + @varFieldName + CHAR(10)
	SET	@id = @id + 1
END

SET @varSQL = 'INSERT INTO TCSCustomReporting( ' + CHAR(10) +
'     mapJobID ' + CHAR(10) +
'    ,mapJobRunLogID ' + CHAR(10) +
'    ,mapDirectionFlag ' + CHAR(10) +
'    ,mapSystemID ' + CHAR(10) +
'    ,mapClientID ' + CHAR(10) +
'    ,mapRecordType ' + CHAR(10) +
'    ,KeyField1 ' + CHAR(10) +
'    ,KeyField2 ' + CHAR(10) +
'    ,KeyField3 ' + CHAR(10) +
'$GenericFields$) ' + CHAR(10) +
'SELECT DISTINCT ' + CHAR(10) +
'     ' + CONVERT(varchar, @intJobID) + CHAR(10) +
'    ,' + CONVERT(varchar, @intJobRunLogID) + CHAR(10) +
'    ,1 ' + CHAR(10) +
'    ,' + CONVERT(varchar, @intSystemID) + CHAR(10) +
'    ,' + CONVERT(varchar, @intClientID) + CHAR(10) +
'    ,' + @varMapRecordType + CHAR(10) +
'    ,' + @varKeyField1 + CHAR(10) +
'    ,' + @varKeyField2 + CHAR(10) +
'    ,' + @varKeyField3 + CHAR(10) +
'$Fields$' + 
'FROM $TableName$ t ' + CHAR(10) +
'WHERE '

SET @varSQL = REPLACE(@varSQL, '$GenericFields$', @varSQLGenericFields)
SET @varSQL = REPLACE(@varSQL, '$Fields$', @varSQLFields)
SET @varSQL = REPLACE(@varSQL, '$TableName$', @varTableName)

IF EXISTS(	SELECT COLUMN_NAME
			FROM INFORMATION_SCHEMA.COLUMNS
			WHERE TABLE_NAME = @varTableName
				AND COLUMN_NAME = 'mapFileLoadLogID' )
BEGIN
	SET @varSQLWhere = 't.mapFileLoadLogID = ' + CONVERT(varchar, @intJobRunLogID) + CHAR(10)
END
ELSE IF EXISTS(	SELECT COLUMN_NAME
				FROM INFORMATION_SCHEMA.COLUMNS
				WHERE TABLE_NAME = @varTableName
					AND COLUMN_NAME = 'mapJobRunLogID' )
BEGIN
	SET @varSQLWhere = 't.mapJobRunLogID = ' + CONVERT(varchar, @intJobRunLogID) + CHAR(10)
END

IF EXISTS(	SELECT COLUMN_NAME
			FROM INFORMATION_SCHEMA.COLUMNS
			WHERE TABLE_NAME = @varTableName
				AND COLUMN_NAME = 'mapJobID' )
BEGIN
	SET @varSQLWhere = @varSQLWhere + '    AND t.mapJobID = ' + CONVERT(varchar, @intJobID)
END
ELSE IF EXISTS(	SELECT COLUMN_NAME
				FROM INFORMATION_SCHEMA.COLUMNS
				WHERE TABLE_NAME = @varTableName
					AND COLUMN_NAME = 'mapJobsID' )
BEGIN
	SET @varSQLWhere = @varSQLWhere + '    AND t.mapJobsID = ' + CONVERT(varchar, @intJobID)
END

IF NOT (@varAdditonalWhere IS NULL)
BEGIN
	SET @varSQLWhere = @varSQLWhere + ' ' + @varAdditonalWhere
END

SET @varSQL = @varSQL + @varSQLWhere

DROP TABLE #Fields

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

IF(@intPrintSQL = 1)
	PRINT @varSQL
ELSE
BEGIN

	/******************************************************************
	  Execute DSQL And Archive
	*******************************************************************/

	SET @varLogMsg = 'Execute DSQL And Archive'	
	
	DELETE FROM TCSCustomReporting
	WHERE mapJobID = @intJobID
	
	EXEC (@varSQL)

	DELETE FROM ArchiveTCSCustomReporting 
	WHERE mapJobId=@intJobID 
		AND mapDirectionFlag=1
		
	INSERT INTO ArchiveTCSCustomReporting 
	SELECT * 
	FROM ArchiveTCSCustomReportingHistory 
	WHERE mapJobId=@intJobID 
		AND mapDirectionFlag=1 
		AND mapArchiveIsCurrent=1
		
	CREATE TABLE #AllRecords 
	(
		CurrentDataIORecordID bigint,
		ArchiveDataIORecordID bigint,
		Match bit
	)

	INSERT INTO #AllRecords 
	SELECT 	A.mapRecordID,
		B.mapRecordID,Match = CASE 
		WHEN   (ISNULL(A.mapRecordType,'')=ISNULL(B.mapRecordType,'') 
			AND ISNULL(A.mapActionCode,'')=ISNULL(B.mapActionCode,'') 
			AND ISNULL(A.KeyField1,'')=ISNULL(B.KeyField1,'') 
			AND ISNULL(A.KeyField2,'')=ISNULL(B.KeyField2,'') 
			AND ISNULL(A.KeyField3,'')=ISNULL(B.KeyField3,'') 
			AND ISNULL(A.Field1,'')=ISNULL(B.Field1,'') 
			AND ISNULL(A.Field2,'')=ISNULL(B.Field2,'') 
			AND ISNULL(A.Field3,'')=ISNULL(B.Field3,'') 
			AND ISNULL(A.Field4,'')=ISNULL(B.Field4,'') 
			AND ISNULL(A.Field5,'')=ISNULL(B.Field5,'') 
			AND ISNULL(A.Field6,'')=ISNULL(B.Field6,'') 
			AND ISNULL(A.Field7,'')=ISNULL(B.Field7,'') 
			AND ISNULL(A.Field8,'')=ISNULL(B.Field8,'') 
			AND ISNULL(A.Field9,'')=ISNULL(B.Field9,'') 
			AND ISNULL(A.Field10,'')=ISNULL(B.Field10,'') 
			AND ISNULL(A.Field11,'')=ISNULL(B.Field11,'') 
			AND ISNULL(A.Field12,'')=ISNULL(B.Field12,'') 
			AND ISNULL(A.Field13,'')=ISNULL(B.Field13,'') 
			AND ISNULL(A.Field14,'')=ISNULL(B.Field14,'') 
			AND ISNULL(A.Field15,'')=ISNULL(B.Field15,'') 
			AND ISNULL(A.Field16,'')=ISNULL(B.Field16,'') 
			AND ISNULL(A.Field17,'')=ISNULL(B.Field17,'') 
			AND ISNULL(A.Field18,'')=ISNULL(B.Field18,'') 
			AND ISNULL(A.Field19,'')=ISNULL(B.Field19,'') 
			AND ISNULL(A.Field20,'')=ISNULL(B.Field20,'') 
			AND ISNULL(A.Field21,'')=ISNULL(B.Field21,'') 
			AND ISNULL(A.Field22,'')=ISNULL(B.Field22,'') 
			AND ISNULL(A.Field23,'')=ISNULL(B.Field23,'') 
			AND ISNULL(A.Field24,'')=ISNULL(B.Field24,'') 
			AND ISNULL(A.Field25,'')=ISNULL(B.Field25,'') 
			AND ISNULL(A.Field26,'')=ISNULL(B.Field26,'') 
			AND ISNULL(A.Field27,'')=ISNULL(B.Field27,'') 
			AND ISNULL(A.Field28,'')=ISNULL(B.Field28,'') 
			AND ISNULL(A.Field29,'')=ISNULL(B.Field29,'') 
			AND ISNULL(A.Field30,'')=ISNULL(B.Field30,'') 
			AND ISNULL(A.Field31,'')=ISNULL(B.Field31,'') 
			AND ISNULL(A.Field32,'')=ISNULL(B.Field32,'') 
			AND ISNULL(A.Field33,'')=ISNULL(B.Field33,'') 
			AND ISNULL(A.Field34,'')=ISNULL(B.Field34,'') 
			AND ISNULL(A.Field35,'')=ISNULL(B.Field35,'') 
			AND ISNULL(A.Field36,'')=ISNULL(B.Field36,'') 
			AND ISNULL(A.Field37,'')=ISNULL(B.Field37,'') 
			AND ISNULL(A.Field38,'')=ISNULL(B.Field38,'') 
			AND ISNULL(A.Field39,'')=ISNULL(B.Field39,'') 
			AND ISNULL(A.Field40,'')=ISNULL(B.Field40,'') 
			AND ISNULL(A.Field41,'')=ISNULL(B.Field41,'') 
			AND ISNULL(A.Field42,'')=ISNULL(B.Field42,'') 
			AND ISNULL(A.Field43,'')=ISNULL(B.Field43,'') 
			AND ISNULL(A.Field44,'')=ISNULL(B.Field44,'') 
			AND ISNULL(A.Field45,'')=ISNULL(B.Field45,'') 
			AND ISNULL(A.Field46,'')=ISNULL(B.Field46,'') 
			AND ISNULL(A.Field47,'')=ISNULL(B.Field47,'') 
			AND ISNULL(A.Field48,'')=ISNULL(B.Field48,'') 
			AND ISNULL(A.Field49,'')=ISNULL(B.Field49,'') 
			AND ISNULL(A.Field50,'')=ISNULL(B.Field50,'') 
			AND ISNULL(A.Field51,'')=ISNULL(B.Field51,'') 
			AND ISNULL(A.Field52,'')=ISNULL(B.Field52,'') 
			AND ISNULL(A.Field53,'')=ISNULL(B.Field53,'') 
			AND ISNULL(A.Field54,'')=ISNULL(B.Field54,'') 
			AND ISNULL(A.Field55,'')=ISNULL(B.Field55,'') 
			AND ISNULL(A.Field56,'')=ISNULL(B.Field56,'') 
			AND ISNULL(A.Field57,'')=ISNULL(B.Field57,'') 
			AND ISNULL(A.Field58,'')=ISNULL(B.Field58,'') 
			AND ISNULL(A.Field59,'')=ISNULL(B.Field59,'') 
			AND ISNULL(A.Field60,'')=ISNULL(B.Field60,'') 
			AND ISNULL(A.Field61,'')=ISNULL(B.Field61,'') 
			AND ISNULL(A.Field62,'')=ISNULL(B.Field62,'') 
			AND ISNULL(A.Field63,'')=ISNULL(B.Field63,'') 
			AND ISNULL(A.Field64,'')=ISNULL(B.Field64,'') 
			AND ISNULL(A.Field65,'')=ISNULL(B.Field65,'') 
			AND ISNULL(A.Field66,'')=ISNULL(B.Field66,'') 
			AND ISNULL(A.Field67,'')=ISNULL(B.Field67,'') 
			AND ISNULL(A.Field68,'')=ISNULL(B.Field68,'') 
			AND ISNULL(A.Field69,'')=ISNULL(B.Field69,'') 
			AND ISNULL(A.Field70,'')=ISNULL(B.Field70,'')) THEN 1 ELSE 0 
		END 
	FROM TCSCustomReporting AS A 
		FULL OUTER JOIN ArchiveTCSCustomReporting AS B 
			ON ISNULL(A.KeyField1,'')=ISNULL(B.KeyField1,'') 
			AND ISNULL(A.KeyField2,'')=ISNULL(B.KeyField2,'') 
			AND ISNULL(A.KeyField3,'')=ISNULL(B.KeyField3,'') 
			AND ISNULL(A.[mapDirectionFlag],1)=1 
			AND ISNULL(B.[mapDirectionFlag],1)=1 
			AND ISNULL(A.[mapJobId],@intJobID) =@intJobID 
			AND ISNULL(B.[mapJobId],@intJobID) =@intJobID 
	WHERE ISNULL(A.[mapDirectionFlag],1)=1 
		AND ISNULL(B.[mapDirectionFlag],1)=1
		AND ISNULL(A.[mapJobId],@intJobID) =@intJobID
		AND ISNULL(B.[mapJobId],@intJobID) =@intJobID
		
	UPDATE H  
	SET H.mapArchiveEndDate = GetDate(),
		H.mapArchiveIsDeleted=1,
		H.mapArchiveIsCurrent=0,
		H.mapArchiveDeleteLogID= @intJobRunLogID 
	FROM ArchiveTCSCustomReportingHistory H  
		INNER JOIN #AllRecords A 
			ON H.mapRecordId = A.ArchiveDataIORecordID
	WHERE A.ArchiveDataIORecordID IS NOT NULL 
		AND A.CurrentDataIORecordID IS NULL
		
	UPDATE H  
	SET H.mapArchiveEndDate = GetDate(),
		H.mapArchiveIsCurrent=0 
	FROM ArchiveTCSCustomReportingHistory H  
		INNER JOIN #AllRecords A 
			ON H.mapRecordId = A.ArchiveDataIORecordID
	WHERE A.ArchiveDataIORecordID IS NOT NULL 
		AND A.CurrentDataIORecordID IS NOT NULL 
		AND A.Match=0
		
	UPDATE H  
	SET  H.mapArchiveEndLogID= @intJobRunLogID 
	FROM ArchiveTCSCustomReportingHistory H  
		INNER JOIN #AllRecords A 
			ON H.mapRecordId = A.ArchiveDataIORecordID
	WHERE A.ArchiveDataIORecordID IS NOT NULL 
		AND A.CurrentDataIORecordID IS NOT NULL 
		AND A.Match=1
		
	INSERT INTO ArchiveTCSCustomReportingHistory 
	(
		mapArchiveBeginDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapArchiveBeginLogID,
		mapArchiveEndLogID,
		mapArchiveIsCurrent,
		mapArchiveIsDeleted,
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapErrorCode, 
		mapRecordType,
		mapActionCode,
		KeyField1,
		KeyField2,
		KeyField3,
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		Field7,
		Field8,
		Field9,
		Field10,
		Field11,
		Field12,
		Field13,
		Field14,
		Field15,
		Field16,
		Field17,
		Field18,
		Field19,
		Field20,
		Field21,
		Field22,
		Field23,
		Field24,
		Field25,
		Field26,
		Field27,
		Field28,
		Field29,
		Field30,
		Field31,
		Field32,
		Field33,
		Field34,
		Field35,
		Field36,
		Field37,
		Field38,
		Field39,
		Field40,
		Field41,
		Field42,
		Field43,
		Field44,
		Field45,
		Field46,
		Field47,
		Field48,
		Field49,
		Field50,
		Field51,
		Field52,
		Field53,
		Field54,
		Field55,
		Field56,
		Field57,
		Field58,
		Field59,
		Field60,
		Field61,
		Field62,
		Field63,
		Field64,
		Field65,
		Field66,
		Field67,
		Field68,
		Field69,
		Field70)    
	SELECT GetDate(), 
		C.mapJobID, 
		C.mapJobRunLogID,
		C.mapJobRunLogID,
		C.mapJobRunLogID,
		1,
		0, 
		C.mapDirectionFlag, 
		C.mapSystemID, 
		C.mapClientID, 
		C.mapErrorCode, 
		mapRecordType,
		C.mapActionCode,
		C.KeyField1,
		C.KeyField2,
		C.KeyField3,
		C.Field1,
		C.Field2,
		C.Field3,
		C.Field4,
		C.Field5,
		C.Field6,
		C.Field7,
		C.Field8,
		C.Field9,
		C.Field10,
		C.Field11,
		C.Field12,
		C.Field13,
		C.Field14,
		C.Field15,
		C.Field16,
		C.Field17,
		C.Field18,
		C.Field19,
		C.Field20,
		C.Field21,
		C.Field22,
		C.Field23,
		C.Field24,
		C.Field25,
		C.Field26,
		C.Field27,
		C.Field28,
		C.Field29,
		C.Field30,
		C.Field31,
		C.Field32,
		C.Field33,
		C.Field34,
		C.Field35,
		C.Field36,
		C.Field37,
		C.Field38,
		C.Field39,
		C.Field40,
		C.Field41,
		C.Field42,
		C.Field43,
		C.Field44,
		C.Field45,
		C.Field46,
		C.Field47,
		C.Field48,
		C.Field49,
		C.Field50,
		C.Field51,
		C.Field52,
		C.Field53,
		C.Field54,
		C.Field55,
		C.Field56,
		C.Field57,
		C.Field58,
		C.Field59,
		C.Field60,
		C.Field61,
		C.Field62,
		C.Field63,
		C.Field64,
		C.Field65,
		C.Field66,
		C.Field67,
		C.Field68,
		C.Field69,
		C.Field70 
	FROM TCSCustomReporting C  
		INNER JOIN #AllRecords A 
			ON C.mapRecordId = A.CurrentDataIORecordID
	WHERE 	(A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) 
		OR 
		(A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)
	 
	DROP TABLE #AllRecords

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	IF @@ERROR != 0   
	 BEGIN  
	  SET @intError = 1  
	  GOTO ERRORHANDLER  
	 END	
END

DELETE FROM TCSCustomReporting
WHERE mapJobID = @intJobID

DELETE FROM ArchiveTCSCustomReporting 
WHERE mapJobId = @intJobID 
	AND mapDirectionFlag=1
	
RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varStoredProc = OBJECT_NAME(@@PROCID)


	
	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
