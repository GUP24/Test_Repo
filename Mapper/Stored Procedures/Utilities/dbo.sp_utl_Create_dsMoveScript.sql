
CREATE PROCEDURE [stage].[sp_utl_Create_dsMoveScript]
(
	@varTableName  		varchar(100),
	@vardsTableName 	varchar(100)
)

AS

/******************************************************************
Purpose :	This Proc will create a script and print it to generate a
		move SQL statement to migrate test data set dsTable specified into the Table specified
		for a given mapDataSetID
		
Inputs  :	vardsTableName 	 - Name of ds source table to create a ds Table from
		varTableName 	 - Name of destination table to insert ds Table into
				
Returns :   

Authors :	Richard W Collins	03/13/2014
		New SP documented in QC #189419

History :	

Notes   :

DECLARE	@varTableName		varchar(100)
DECLARE	@vardsTableName		varchar(100)

SET 	@varTableName		= 'DataIOMember'
SET 	@vardsTableName		= 'dsDataIOMember'



EXEC sp_utl_Create_dsMoveScript @varTableName, @vardsTableName

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)

DECLARE @varSQL as varchar(MAX)
DECLARE @varFieldSQL as varchar(MAX)
DECLARE @varFieldSQL2 as varchar(MAX)
DECLARE @varBATLFields as varchar(MAX)
DECLARE @varBATLValues as varchar(MAX)

DECLARE @intCurField as int
DECLARE @intMaxFields as int

/*
	DECLARE	@varTableName		varchar(100)
	DECLARE	@vardsTableName		varchar(100)


	SET 	@varTableName		= 'DataIOMember'
	SET 	@vardsTableName		= 'dsDataIOMember'

*/

SET NOCOUNT ON

-- Add all columns into temp table 
SELECT 
	C.ORDINAL_POSITION as RecordID,
	C.COLUMN_NAME,
	C.IS_NULLABLE,
	C.DATA_TYPE,
	C.CHARACTER_MAXIMUM_LENGTH
INTO #tc 
FROM INFORMATION_SCHEMA.TABLES t
	INNER JOIN INFORMATION_SCHEMA.COLUMNS c
		on t.TABLE_NAME = c.TABLE_NAME
WHERE t.TABLE_NAME = @varTableName
AND c.COLUMN_NAME != 'mapRecordID'
ORDER BY c.ORDINAL_POSITION ASC

SET @varBATLFields = 
'    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode'

SET @varBATLValues = 
'
   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode'

-- Save Column count
SELECT @intMaxFields = COUNT(*) FROM #tc

-- Skip the first 10 fields as these are hard coded into the script for all BATL tables
SET @intCurField= 11

SET @varFieldSQL2 = ''

SET @varSQL = '


/***************************************************************

' + @vardsTableName + ' Copy to ' + @varTableName + '

***************************************************************/
SET 	@varLogMsg = ''' + @vardsTableName + ' Copy''


INSERT INTO ' + @varTableName + '
(
' + @varBATLFields


-- Loop through all fields and place into Create table script for new ds Table
WHILE(@intCurField <= @intMaxFields)
BEGIN

	SELECT @varFieldSQL =  +
	CASE WHEN @intCurField = 1 THEN '[' + COLUMN_NAME + '] '
	ELSE ',[' + COLUMN_NAME + '] ' END
	FROM #tc t
	WHERE t.RecordID = @intCurField

	SET @varFieldSQL2 = @varFieldSQL2 + 
	'
	' + @varFieldSQL
	
	SET @varSQL = @varSQL +
	'
	' + @varFieldSQL
	
	

	SET @intCurField = @intCurField + 1

END

SET @varSQL = @varSQL +
')
SELECT
' + @varBATLValues



SET @varSQL = @varSQL + 
	'
	' + @varFieldSQL2
	

SET @varSQL = @varSQL + 
'
FROM ' + @vardsTableName + ' 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  '

	

-- PRINT SQL Script
PRINT (@varSQL)


DROP TABLE #tc

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOFML to DataIOFML tables'
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO