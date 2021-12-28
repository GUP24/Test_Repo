CREATE PROC [stage].[sp_get_Job_Column_For_Table] 
(
	@vcTableName VARCHAR(256)
)

AS

/*************************************************************************
Purpose :	Returns the job identifier column name for a table
Inputs	:	vcTableName	- the name of the table
Returns	:	The name of the job identifier column, if found
Created	:	09/02/2014
History	:	

*************************************************************************/

SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME IN ('mapJobID', 'mapJobsID')
	AND TABLE_NAME = @vcTableName
	AND TABLE_SCHEMA = 'DBO'

GO

EXEC DBA.StageToDBO

GO