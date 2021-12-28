create procedure stage.sp_Change_Mark_Dependent_Records (	
														@intmapEmployersID 		int,		
														@intmapJobsID 			int,
														@vcAdditionalClause		varchar(500) = '',
														@varMapperID			varchar(50) = 'PersonsID',
														@intPrintSQLOnly		int = 0
													)
			     
/******************************************************************
Purpose :   This stored procedure will mark a given set of fields from the mapFieldFormats 
			with a given CompareChangesFlag value as New, Changed or termed for a given set of
			records.
		
Inputs  :   @intmapEmployersID 			- 	Mapper Employer ID		
			@intmapJobsID					- 	Mapper Job ID			
			@intPrintSQLOnly			-	Debug Print.
					
Returns :   None

Authors :	Gopala					10/01/2008

History:	
												
Example:	

DECLARE		@intmapEmployersID				int
DECLARE		@intmapJobsID					int
DECLARE		@varActionFlagFieldName		varchar(50)
DECLARE		@intCompareChangesFlag		int
DECLARE		@intFileFormatsID			int
DECLARE		@intTablesID				int
DECLARE		@intAddBackTerm				int

SET			@intmapEmployersID				=	72
SET			@intmapJobsID					=	861
SET			@varActionFlagFieldName		=	'ActionFlag14'
SET			@intCompareChangesFlag		=	14
SET			@intFileFormatsID			=	637
SET			@intTablesID				=	626
SET			@intAddBackTerm				=	1


EXEC sp_Change_Mark_Dependent_Records			@intmapEmployersID, @intmapJobsID

*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE @varComp					varchar(8000)
DECLARE @varFieldName				varchar(200)
DECLARE @varCampusPersonsID			varchar(200) 

DECLARE @varSQL						varchar(8000)
DECLARE @varSQLWhere				varchar(8000)
DECLARE @varADOSQLWhere				varchar(8000)
DECLARE @intTrackChangesFieldCount	int
DECLARE @intLoopCount				int
DECLARE	@varDOTableName				varchar(100)
DECLARE	@varCampusTableName			varchar(100)


/*
DECLARE		@intmapEmployersID				int
DECLARE		@intmapJobsID					int
DECLARE		@intPrintSQLOnly			int
DECLARE		@vcAdditionalClause			varchar(500)	
DECLARE		@varMapperID				varchar(50)	

SET			@intmapEmployersID				=	119
SET			@intmapJobsID					=	1236
SET			@intPrintSQLOnly			=	1
SET			@varMapperID				=	'PersonsID'

*/

SET	@varDOTableName				= 'Dependents66'
SET	@varCampusTableName			= 'DependentsCampus'
SET @varCampusPersonsID			= 'CampusPersonsID'


/*****************************
	Get # of fields to track changes on for a particular product
*****************************/
SELECT 	@intTrackChangesFieldCount = Count(*)
FROM mapFieldFormats FF
INNER JOIN mapTables MT ON MT.mapTablesID = FF.mapTablesID
INNER JOIN mapJobsFileFormats JFF ON JFF.mapFileFormatsID = FF.mapFileFormatsID
WHERE JFF.mapJobsID = @intmapJobsID
AND MT.TableName = @varDOTableName
AND FF.CompareChanges = 1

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
SELECT FF.FieldName
FROM mapFieldFormats FF
INNER JOIN mapTables MT ON MT.mapTablesID = FF.mapTablesID
INNER JOIN mapJobsFileFormats JFF ON JFF.mapFileFormatsID = FF.mapFileFormatsID
WHERE JFF.mapJobsID = @intmapJobsID
AND MT.TableName = @varDOTableName
AND FF.CompareChanges = 1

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
	Compare the Dependents66 and the DependentsCampus and mark record with 'C' if it changed
	ActionFlag = C
*****************************/

SET @intLoopCount = 0

While @intLoopCount < @intTrackChangesFieldCount
	BEGIN
		SET	@intLoopCount = @intLoopCount + 1
		
		SELECT 	@varFieldName = [FieldName]
		FROM 	#mff m
		WHERE 	[mapFieldFormatID] = @intLoopCount
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 5
				GOTO 	ERRORHANDLER
			END	
	
		SET @varSQL = 		'
			INSERT INTO mapChangesReport
			SELECT ' + CAST(@intmapEmployersID AS VARCHAR(10)) + ',' +	CAST(@intmapJobsID AS VARCHAR(10))	+ ',' + 'A.SSN'	+ ',' + 'A.FirstName' + 
							+ ',' + 'A.LastName' + ',' + 
		''''+'Dependents.' + @varFieldName+'''' +	',' + 	
		'B.[' + @varFieldName + ']' +  ', A.[' + @varFieldName + '] ' + ',' + 'A.DataChangeDate' + 
					'
					FROM 	' + @varDOTableName + ' AS A 
					INNER JOIN ' + @varCampusTableName + ' AS B 
					ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
					AND A.[' + @varCampusPersonsID + '] 	= 	B.[' + @varMapperID + '] 
					' +	'AND ISNULL(A.[' + @varFieldName + '],'''')    <>  ISNULL(B.[' + @varFieldName + '],'''')' + 
					'	
					WHERE 	A.[mapJobsID] = ' + CAST(@intmapJobsID as varchar) 
					+ ' AND A.[ChangeFlag] = ''U'''

		IF(@intPrintSQLOnly = 0)
			EXEC (@varSQL)
		ELSE
			Print @varSQL
	
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 6
				GOTO 	ERRORHANDLER
			END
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
