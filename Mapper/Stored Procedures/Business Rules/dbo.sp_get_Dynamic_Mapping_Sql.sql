CREATE PROCEDURE stage.sp_get_Dynamic_Mapping_Sql
(
	@intJobsID int,
	@intDMTableID int,
	@bitSelectOnly bit = 0,
	@bitPrintSql bit = 0
)

AS

/*************************************************************************
Purpose :	Returns Sql for Dynamic Mapping for a specific job/dmtable
Inputs	:	@intJobsID		- job identifier
			@intDMTableID	- dynamic mapping table identifier
			@bitSelectOnly	- when true only the select statement is returned
							  otherwise, the insert/select is returned
Returns	:	
Created	:	02/23/2014
History	:	Richard W Collins  03/02/2015
            Added comment block to Insert Statement to prevent accidentally executing an insert

            Richard W Collins  12/09/2015
            Added coding for varPlanYear and varGeneric and esoPolicyNumber

			Richard W Collins  06/15/2016        QC #205948 
		    Added call to  sp_br_DataIO_DynamicMappingRegistry
		    to return configured @token string replacements from
		    mapDMRegistry per job.

			Scott Powell 11/11/2016             QC's 206665, 206666, 206667
			Increase size of fields from 1000, 5000, 8000 to Max as SQL was exceeding set limits
						
*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intDefaultJobId INT = -1
DECLARE @intClientID INT

DECLARE @vcVars VARCHAR(MAX)
DECLARE @vcTableName VARCHAR(100)
DECLARE @vcFromClause VARCHAR(MAX)
DECLARE @vcWhereClause VARCHAR(MAX)
DECLARE @vcRegValue VARCHAR(255)
DECLARE @varPlanYear VARCHAR(25)
DECLARE @varPolicyNumber as varchar(50)
DECLARE @varGeneric as varchar(255)


DECLARE @vcNewLine VARCHAR(2) = CHAR(10)
DECLARE @vcTab CHAR(1) = CHAR(9)
DECLARE @vcSql VARCHAR(MAX)

DECLARE @dteRunDate DATETIME
DECLARE @intJobRunLogID INT

DECLARE @mappings table
(
	InsertFieldName varchar(MAX),
	DynamicMapping varchar(MAX)
)

BEGIN TRY

SET NOCOUNT ON

/*************************************************************************
 Get DM Parameters
*************************************************************************/

SELECT @intClientID = mapEmployersID
FROM mapJobs 
WHERE mapJobsID = @intJobsID

EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobsID,
						 'JobRunDate',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dteRunDate = CONVERT(VARCHAR(10), GETDATE(), 101)
END
ELSE
BEGIN
	SET @dteRunDate = CONVERT(DATETIME, @vcRegValue)
END

EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobsID,
						 'CurrentJobRunLogID',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @intJobRunLogID = -1
END
ELSE
BEGIN
	SET @intJobRunLogID = CONVERT(INT, @vcRegValue)
END


EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobsID,
						 'PlanYear',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @varPlanYear = ''
END
ELSE
BEGIN
	SET @varPlanYear = CONVERT(varchar, @vcRegValue)
END



EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobsID,
						 'DynamicMapping_Generic',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL)
BEGIN
	SET @varGeneric = ''
END
ELSE
BEGIN
	SET @varGeneric = CONVERT(varchar, @vcRegValue)
END


EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobsID,
						 'esoPolicyNumber',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL)
BEGIN
	SET @varPolicyNumber = ''
END
ELSE
BEGIN
	SET @varPolicyNumber = CONVERT(varchar, @vcRegValue)
END

SET @vcVars =
'DECLARE @intClientID INT = ' + CONVERT(varchar, @intClientID) + '
DECLARE @intEmployersID INT = ' + CONVERT(varchar, @intClientID) + '
DECLARE @intJobID INT = ' + CONVERT(varchar, @intJobsID) + '
DECLARE @intJobsID INT = ' + CONVERT(varchar, @intJobsID) + '
DECLARE @intSystemID INT = 1
DECLARE @intJobRunLogID INT = ' + CONVERT(varchar, @intJobRunLogID) + '
DECLARE @intFileLoadLogID INT = ' + CONVERT(varchar, @intJobRunLogID) + '
DECLARE @dteJobRunDate DATETIME = ''' + CONVERT(varchar,@dteRunDate,101) + '''
DECLARE @varGeneric varchar(255) = ''' + @varGeneric + '''
DECLARE @varPolicyNumber varchar (50) = ''' + @varPolicyNumber + '''
DECLARE @varPlanYear varchar (25) = ''' + CONVERT(varchar,@varPlanYear,101) + '''' + @vcNewLine + @vcNewLine

/*************************************************************************
 Get DM TableName
*************************************************************************/
SELECT @vcTableName = TableName
FROM mapTables mt
WHERE mt.mapTablesID = (SELECT mapTablesID FROM mapDMTable WHERE mapDMTableID = @intDMTableID)


/*************************************************************************
 Special rule for DatIO - This is done in sp_DM_GetFromClauseForTable so
 just including it here for consistency
*************************************************************************/
IF(@vcTableName LIKE 'DataIO%')
	SET @intDefaultJobId = -2

/*************************************************************************
 Get the from and where clause giving priority to the job specific config
*************************************************************************/
SELECT @vcFromClause = f.FromWhereClause, @vcWhereClause = w.FromWhereClause
FROM mapDMTableClause tc
	LEFT JOIN mapDMClause f
		ON f.mapDMClauseID = tc.mapDMFromClauseID
	LEFT JOIN mapDMClause w
		ON w.mapDMClauseID = tc.mapDMWhereClauseID
WHERE (tc.mapJobsID = @intJobsID or tc.mapJobsID = @intDefaultJobId)
	AND tc.mapDMTableID = @intDMTableID
ORDER BY tc.mapJobsID

/*************************************************************************
 Create a table of source fields and corresponding dynamic mappings
*************************************************************************/
INSERT @mappings
SELECT
	 ISNULL(JobLevel.InsertFieldName, Defaults.InsertFieldName) as InsertFieldName
	,CASE ISNULL(JobLevel.mapDMMapTypeID, Defaults.mapDMMapTypeID)
		--Table/Field Mapping
		WHEN 1
		THEN ISNULL(JobLevel.SelectTableAlias, Defaults.SelectTableAlias) + '.' + ISNULL(JobLevel.SelectFieldName, Defaults.SelectFieldName)
		--NULL
		WHEN 2
		THEN 'NULL'
		--Constant
		WHEN 3
		THEN ISNULL(JobLevel.SelectConstant, Defaults.SelectConstant)
		--Special
		WHEN 4
		THEN ISNULL(JobLevel.SelectSpecialFieldData, Defaults.SelectSpecialFieldData)
	 END as DynamicMapping
FROM
	(	
		SELECT *
		FROM mapDMField
		WHERE mapJobsID = @intJobsID
			AND mapDMTableID = @intDMTableID
	) JobLevel

	FULL JOIN
	(	
		SELECT *
		FROM mapDMField
		WHERE mapJobsID = @intDefaultJobId
			AND mapDMTableID = @intDMTableID
	) Defaults
	
		ON JobLevel.InsertFieldName = Defaults.InsertFieldName
ORDER BY ISNULL(JobLevel.ColumnOrder, Defaults.ColumnOrder)




IF (@bitSelectOnly = 0)
BEGIN
	SET @vcSql = @vcVars +
	    '/* ' + @vcNewLine +
		'INSERT INTO ' + @vcTableName + @vcNewLine +
		'(' + @vcNewLine +
		@vcTab + ' ' + STUFF((SELECT @vcNewLine + @vcTab + ',' + InsertFieldName FROM @mappings FOR XML PATH(''), TYPE).value('.', 'varchar(max)'),1,3,'') + @vcNewLine +
		')' + @vcNewLine +
		'*/ ' + @vcNewLine +
		'SELECT DISTINCT ' + @vcNewLine +	
		@vcTab + ' ' + STUFF((SELECT @vcNewLine + @vcTab + ',' + DynamicMapping FROM @mappings FOR XML PATH(''), TYPE).value('.', 'varchar(max)'),1,3,'') + @vcNewLine +
		@vcFromClause + @vcNewLine +
		@vcWhereClause
END
ELSE
BEGIN
	SET @vcSql = @vcVars +
		'SELECT DISTINCT ' + @vcNewLine +	
		@vcTab + ' ' + STUFF((SELECT @vcNewLine + @vcTab + ',' + DynamicMapping + ' as ' + InsertFieldName FROM @mappings FOR XML PATH(''), TYPE).value('.', 'varchar(max)'),1,3,'') + @vcNewLine +
		@vcFromClause + @vcNewLine +
		@vcWhereClause
END




/*************************************************************
	QC #205948 - call to generate results from @vcSql with
					configured records in 
*************************************************************/		
				
-- Return DynamicMapping_Generic if Defined in mapDMRegistry
-- and replace tokens in @varSQL

EXEC sp_mapGetDBRegValue @intClientID,                                                           
	@intJobsID,                                                           
	'DynamicMappingRegistry',                                                          
	@vcRegValue OUTPUT                                                          

IF(ISNULL(@vcRegValue,0) = 1)
BEGIN
  EXEC sp_br_DataIO_DynamicMappingRegistry @intJobsID, @intJobRunLogID, @vcSql OUTPUT
END



/*************************************************************************
 Return the Sql
*************************************************************************/



SELECT @vcSql as DynamicSql

IF (@bitPrintSql = 1)
	PRINT @vcSql

--PRINT 'END OF CATCH'	



END TRY
BEGIN CATCH
        
        PRINT 'BEGINNING OF CATCH'	
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
