--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_Merge_ApplyFieldRelations]
	(
		@intJobsID 				int,
		@intLogLoadID			int,
		@intPrintSQLOnly		int = 0
		
	)
					     
						
/******************************************************************
Purpose :   Set all Sync Table & Fields to the values in Campus for those
			fields which Mapper does not own
			

Inputs  :   JobID
			
				
Author	:	Richard W Collins 		04/21/2008	TD# 3457 (BAEDI) and ITG #102768

History:	

Notes:		
	SourceTableName = Campus version of table in Mapper  (PersonsCampus)
	DestTableName   = Campus Sync version of Table in mapper (PersonsSync)
	FieldName		= Campus version of field in SourceTableName (PersonsCampus.HireDate)
	DestFieldName	= Campus Sync version of field in DestTableName (PersonsSync.HireDate)
	
Sample:

DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intPrintSQLOnly	int


SET @intJobsID 				= 1087
SET @intLogLoadID 			= -1
SET @intPrintSQLOnly		= 1

EXEC 	sp_Merge_ApplyFieldRelations 	@intJobsID,@intLogLoadID, @intPrintSQLOnly


*******************************************************************/

AS

/*

DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intPrintSQLOnly	int


SET @intJobsID 				= 1087
SET @intLogLoadID 			= -1
SET @intPrintSQLOnly		= 1


*/

SET NOCOUNT ON

DECLARE @varStoredProc				varchar(200)
DECLARE @varLogMsg					varchar(200)

DECLARE @intTotalFieldRelations 	int
DECLARE @intCurFieldRelations 		int

DECLARE @varSQL						varchar(8000)

DECLARE @varSourceTableName			varchar(255)
DECLARE @varDestTableName			varchar(255)
DECLARE @varFieldName				varchar(255)
DECLARE @varDestFieldName			varchar(255)
DECLARE @intNumericValue			int

SET @varStoredProc = 'sp_Merge_ApplyFieldRelations'

SET @varLogMsg = 'Load FieldRelations into tmp table'

SET @intCurFieldRelations = 0


CREATE TABLE #t
(
	RecordID int identity(1,1) NOT NULL,
	SourceTableName varchar(255),
	DestTableName varchar(255),
	FieldName varchar(255),
	DestFieldName varchar(255),
	NumericValue int
)

INSERT INTO #t (SourceTableName, DestTableName, FieldName, DestFieldName,NumericValue)
SELECT SourceTableName, DestTableName, FieldName, DestFieldName, NumericValue
FROM mapFieldRelations
WHERE mapJobsID = @intJobsID
AND UpdateFlag = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			



SELECT 	@intTotalFieldRelations = count(*)
FROM 	#t



WHILE(@intCurFieldRelations < @intTotalFieldRelations)
BEGIN

	
	SET @intCurFieldRelations = @intCurFieldRelations + 1
	
	SET @varLogMsg = 'Execute FieldRelation #' + CAST(@intCurFieldRelations as varchar)
	
	SELECT
		@varSourceTableName 	= 	SourceTableName	,
		@varDestTableName		=	DestTableName	,
		@varFieldName			=	FieldName		,
		@varDestFieldName		=	DestFieldName	,
		@intNumericValue		=	NumericValue
	FROM	#t t
	WHERE	t.RecordID = @intCurFieldRelations
	
	SET @varLogMsg = 'Execute FieldRelation #' + CAST(@intCurFieldRelations as varchar) + ' ' + @varDestTableName + '.' + @varDestFieldName
	
	IF( @intNumericValue = 1)
	BEGIN
		SET @varSQL = 'UPDATE B SET ' + @varDestFieldName + ' = A.' + @varFieldName + ' FROM ' + @varDestTableName + ' B INNER JOIN ' + @varSourceTableName + ' A ON A.PersonsID = B.PersonsID AND ISNULL(A.' + @varFieldName + ',''0'') != ISNULL(B.' + @varDestFieldName + ',''0'') WHERE A.mapJobsID = ' + Cast(@intJobsID as varchar)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
	END
	ELSE
	BEGIN
		SET @varSQL = 'UPDATE B SET ' + @varDestFieldName + ' = A.' + @varFieldName + ' FROM ' + @varDestTableName + ' B INNER JOIN ' + @varSourceTableName + ' A ON A.PersonsID = B.PersonsID AND ISNULL(A.' + @varFieldName + ','''') != ISNULL(B.' + @varDestFieldName + ','''') WHERE A.mapJobsID = ' + Cast(@intJobsID as varchar)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

	END
	IF(@intPrintSQLOnly = 1)
	BEGIN
		PRINT @varSQL	
	END
	ELSE
	BEGIN
		EXEC(@varSQL)
	END


END


DROP TABLE #t


SET NOCOUNT OFF


--EXEC DBA.StageToDBO