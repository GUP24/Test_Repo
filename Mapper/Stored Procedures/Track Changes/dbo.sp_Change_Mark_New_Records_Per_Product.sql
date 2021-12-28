create procedure stage.sp_Change_Mark_New_Records_Per_Product (	
														@intEmployersID 		int,		
														@intJobsID 				int,
														@varActionFlagFieldName	varchar(50),
														@intCompareChangesFlag	int,
														@intFileFormatsID		int,
														@intTablesID			int,
														@intAddBackTerm			int = 0,
														@vcAdditionalClause		varchar(500) = '',
														@varMapperID			varchar(50) = 'MapperID',
														@intPrintSQLOnly		int = 0
													)
			     
/******************************************************************
Purpose :   This stored procedure will mark a given set of fields from the mapFieldFormats 
			with a given CompareChangesFlag value as New, Changed or termed for a given set of
			records.
		
Inputs  :   @intEmployersID 			- 	Mapper Employer ID		
			@intJobsID					- 	Mapper Job ID			
			@varActionFlagFieldName		- 	Field Name containing the Action Flag for those fields needing track changes
			@intCompareChangesFlag		- 	Value in the CompareChanges field in mapFieldFormats designating the field as part of this track change
			@intFileFormatsID			-	mapFileFormatID
			@intTablesID				-	mapTablesID
			@intAddBackTerm				-	Flag set to 1 adds terminations back
			@vcAdditionalClause			-	Additional SQL to join for all track changes (N,C, or T)
			@varMapperID				-	Default ID to join records (MapperID but can also be PersonsID, DependentsMapperID, etc)
			@intPrintSQLOnly			-	Debug Print.
					
Returns :   None

Authors :	Richard W Collins		03/13/2006

History:	Richard W Collins		03/13/2006		Created		TD #1114 (BAEDI) - New functionality for several jobs
												
Example:	

DECLARE		@intEmployersID				int
DECLARE		@intJobsID					int
DECLARE		@varActionFlagFieldName		varchar(50)
DECLARE		@intCompareChangesFlag		int
DECLARE		@intFileFormatsID			int
DECLARE		@intTablesID				int
DECLARE		@intAddBackTerm				int

SET			@intEmployersID				=	72
SET			@intJobsID					=	861
SET			@varActionFlagFieldName		=	'ActionFlag14'
SET			@intCompareChangesFlag		=	14
SET			@intFileFormatsID			=	637
SET			@intTablesID				=	626
SET			@intAddBackTerm				=	1


EXEC sp_Change_Mark_New_Records_Per_Product		@intEmployersID, @intJobsID, @varActionFlagFieldName, @intCompareChangesFlag, 
												@intFileFormatsID, @intTablesID, @intAddBackTerm


*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE @varComp					varchar(8000)
DECLARE @varFieldName				varchar(200)

DECLARE @varSQL						varchar(8000)
DECLARE @varSQLWhere				varchar(8000)
DECLARE @varADOSQLWhere				varchar(8000)
DECLARE @intTrackChangesFieldCount	int
DECLARE @intLoopCount				int
DECLARE	@varDOTableName				varchar(100)
DECLARE	@varADOTableName			varchar(100)


/*
DECLARE		@intEmployersID				int
DECLARE		@intJobsID					int
DECLARE		@varActionFlagFieldName		varchar(50)
DECLARE		@intCompareChangesFlag		int
DECLARE		@intFileFormatsID			int
DECLARE		@intTablesID				int
DECLARE		@intAddBackTerm				int
DECLARE		@vcAdditionalClause			varchar(500)	
DECLARE		@varMapperID				varchar(50)	
DECLARE		@intPrintSQLOnly			int

SET			@intEmployersID				=	72
SET			@intJobsID					=	861
SET			@varActionFlagFieldName		=	'ActionFlag14'
SET			@intCompareChangesFlag		=	14
SET			@intFileFormatsID			=	637
SET			@intTablesID				=	626
SET			@intAddBackTerm				=	1
SET			@vcAdditionalClause			=	''
SET			@varMapperID				=	'MapperID'
SET			@intPrintSQLOnly			=	1

*/

/*****************************
	Get # of fields to track changes on for a particular product
*****************************/
SELECT 	@intTrackChangesFieldCount = Count(*)
FROM	mapFieldFormats
WHERE	mapTablesID 		= 	@intTablesID
AND		mapFileFormatsID 	= 	@intFileFormatsID
AND		CompareChanges		=	@intCompareChangesFlag

IF(@intTrackChangesFieldCount <= 0)
	GOTO EXITPROCEDURE


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Create a temp table to hold all of the mapFieldFormats (generates ID for each)
	and populate with field names
*************************************************************************/
CREATE TABLE #mff
(
	mapFieldFormatID int Identity(1,1)  NOT NULL,
	FieldName varchar(100) NULL
)

INSERT INTO #mff
SELECT  m.[FieldName]
FROM	mapFieldFormats m
WHERE	m.[mapTablesID] 		= 	@intTablesID
AND		m.[mapFileFormatsID] 	= 	@intFileFormatsID
AND		m.[CompareChanges]		=	@intCompareChangesFlag

IF(@intPrintSQLOnly != 0)
	BEGIN
		PRINT '---- #mff Table ----'
		SELECT * from #mff
		Order by mapFieldFormatID ASC
	END

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	
/*****************************
	Get DO and ADO table names
*****************************/
SELECT 	@varDOTableName		= TableName,
		@varADOTableName	= ArchiveTableName
FROM	mapTables
WHERE	mapTablesID = @intTablesID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END

/*****************************
	Build a String containing all Fields
	we are using for a given ProductBAFFCode
	to determine if this is a new product record

	i.e. 'EEEffectiveDate IS NULL AND EEVolume IS NULL AND EETermDate IS NULL'
*****************************/
SET @varSQLWhere = ''

SELECT  @varSQLWhere = @varSQLWhere + ' AND B.' + m.[FieldName] + ' IS NULL '
FROM	#mff m


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END

/*****************************
	Identify all the records that are New
	ActionFlag = N
*****************************/
SET @varSQL = 
	'
	UPDATE 	A
	SET 	[' + @varActionFlagFieldName + '] = ''N''
	FROM	' + @varDOTableName + ' AS A
			LEFT JOIN ' + @varADOTableName + ' AS B
				ON 	B.[mapJobsID] 	= 	A.[mapJobsID]
				AND B.[' + @varMapperID + '] 	= 	A.[' + @varMapperID + '] ' +
				ISNULL(@vcAdditionalClause, '') + '
	WHERE 	A.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		A.[ErrorFlag] IS NULL
	' + @varSQLWhere

					
IF(@intPrintSQLOnly = 0)
	EXEC (@varSQL)
ELSE
    Print @varSQL	

    
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END

/*****************************
	Compare the Archive Table and the Data Table and marked record with 'C' if it changed
	ActionFlag = C
*****************************/
SET @varSQL = '
				UPDATE 	A
				SET 	[' + @varActionFlagFieldName + '] = 
				CASE '

SET @intLoopCount = 0
SET @varComp = ''

While @intLoopCount < @intTrackChangesFieldCount
	BEGIN
		SET	@intLoopCount = @intLoopCount + 1
		
		SELECT 	@varFieldName = [FieldName]
		FROM 	#mff m
		WHERE 	[mapFieldFormatID] = @intLoopCount
				
		
		SET @varComp = @varComp + ' WHEN ISNULL(CAST(A.[' + @varFieldName + '] AS varchar),'''') != ISNULL(CAST(B.[' + @varFieldName + '] AS varchar),'''') THEN ''C'''
	END
	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END	
	
IF @varComp <> ''
	BEGIN
		SET @varSQL = @varSQL + @varComp + ' END
		FROM 	' + @varDOTableName + ' AS A 
				INNER JOIN ' + @varADOTableName + ' AS B 
					ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
					AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
					ISNULL(@vcAdditionalClause, '') + '
		WHERE 	A.[mapJobsID] = ' + CAST(@intJobsID as varchar)

		IF(@intPrintSQLOnly = 0)
			EXEC (@varSQL)
		ELSE
			Print @varSQL
	END
	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
/*****************************
	Add Back Termed Product Records
	ActionFlag = T
*****************************/

IF @intAddBackTerm = 1
	BEGIN
		SET @varSQL = '
			UPDATE A 	
			SET 	'

		SET @intLoopCount = 0
		SET @varComp = ''

		While @intLoopCount < @intTrackChangesFieldCount
			BEGIN
				SET @intLoopCount = @intLoopCount + 1
		
				SELECT 	@varFieldName = [FieldName]
				FROM 	#mff m
				WHERE 	[mapFieldFormatID] = @intLoopCount
						
				SET @varComp = @varComp + @varFieldName + ' = B.[' + @varFieldName + '] '
				IF (@intLoopCount < @intTrackChangesFieldCount)
					SET @varComp = @varComp + ', '
				ELSE
					SET @varComp = @varComp + ', ' + @varActionFlagFieldName + ' = ''T'''
					
			END		
	
		IF @varComp <> ''
			BEGIN
				SET @varSQLWhere = ''
				SET @varADOSQLWhere = ''
				
				SELECT  @varSQLWhere = @varSQLWhere + ' AND A.' + m.[FieldName] + ' IS NULL '
				FROM	#mff m
				
				
				SET @varSQL = @varSQL + @varComp + '
					FROM 	' + @varDOTableName + ' AS A 
					INNER JOIN ' + @varADOTableName + ' AS B 
						ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
						AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] 
						' +	ISNULL(@vcAdditionalClause, '') + '
					WHERE 	B.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
							' + @varSQLWhere
					

				IF(@intPrintSQLOnly = 0)
					EXEC (@varSQL)
				ELSE
					Print @varSQL
				
				-- Clear any T flags set when no data is added back from the archive.
					
				SET @varSQL = '	UPDATE A 
								SET		[' + @varActionFlagFieldName + '] = NULL 
								FROM	[' + @varDOTableName + '] A 
								WHERE	A.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
						        ' + @varSQLWhere
								
				IF(@intPrintSQLOnly = 0)
					EXEC (@varSQL)
				ELSE
					Print @varSQL
				
					
			END
	END


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Clear up 
*************************************************************************/
DROP TABLE #mff

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


RETURN


EXITPROCEDURE:
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem Creating the #mff table.'
			WHEN 2 THEN 'Error There was a problem Getting DO and ADO table names'
			WHEN 3 THEN 'Error There was a problem with varWHERESql for New records'
			WHEN 4 THEN 'Error There was a problem with setting ActionFlag = N'
			WHEN 5 THEN 'Error There was a problem getting varComp for Changed records.'
			WHEN 6 THEN 'Error There was a problem with setting ActionFlag = C'
			WHEN 7 THEN 'Error There was a problem Adding back terms ActionFlag = T'
			WHEN 8 THEN 'Error There was a problem Dropping the #mff table.'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
