
CREATE PROCEDURE stage.sp_utl_Error_mapDataSet
			(
				@intDataSetID		int,
				@intErrorCode		int,
				@intPrintSQLOnly	int = 0
			)


AS


/******************************************************************
Purpose :	This Procedure will error all records for each dstable in a dataset 
		with the mapDataSetID passed into the procedure with the error code passed in
		
		Note deletion will not occur for mapDataSets where MasterDataSet = 1
		
Inputs  :   	intDataSetID	  	mapDataSetID to error data from
		intErrorCode		Value of Error Flag to set
		intPrintSQLOnly		Set to 1 to PRINT instead of EXECUTING SQL
			    	
		
Returns :   	none

Authors	:	Richard W Collins	3/6/2014
		New SP documented in QC #189419

History:	

Notes:

DECLARE	@intDataSetID		int
DECLARE	@intErrorCode		int
DECLARE	@intPrintSQLOnly	int

SET 	@intDataSetID		= x
SET	@intErrorCode		= 1
SET	@intPrintSQLOnly	= 1

EXEC sp_utl_Error_mapDataSet @intDataSetID, @intErrorCode, @intPrintSQLOnly


*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)

/*
	DECLARE	@intDataSetID		int
	DECLARE	@intPrintSQLOnly	int
	DECLARE	@intErrorCode		int
	
	SET 	@intDataSetID		= x
	SET	@intPrintSQLOnly	= 1
	SET	@intErrorCode		= 1
*/


 
DECLARE @intRecordCount as int
DECLARE @intRecordMax as int
DECLARE @varTableName as varchar(50)

DECLARE @varSQL as varchar(MAX)


SET NOCOUNT ON

-- Determine if this data set exists and if so perform data set counts
IF(EXISTS(SELECT * FROM mapDataSet WHERE mapDataSetID = @intDataSetID))
BEGIN

	-- Create a temp table to hold all ds table names
	CREATE TABLE #dsTables
	(
		RecordID int identity(1,1),
		TableName varchar(50)
	)
	-- Load all ds tables into temp table
	INSERT INTO #dsTables
	SELECT TableName from mapTables where mapTableTypeID = 16

	-- determine the maximum record ID 
	SELECT @intRecordMax = MAX(RecordID) from #dsTables

	-- init record counter
	SET @intRecordCount = 1

	-- Loop through all records in temp table and create
	-- dynamic SQL to copy from the Source mapDataSetID into the
	-- new destination mapDataSetID

	WHILE(@intRecordCount <= @intRecordMax)
	BEGIN
		-- Save dsTableName
		SELECT @varTableName = TableName FROM #dsTables
		WHERE RecordID = @intRecordCount

		-- Build SELECT COUNT(*) SQL
		SELECT @varSQL = 'UPDATE D SET mapErrorCode = ' + CAST(@intErrorCode as varchar) + ' FROM ' + @varTableName + ' D WHERE mapDataSetID = ' + CAST(@intDataSetID as varchar)

		IF(@intPrintSQLOnly = 1)
		BEGIN
		-- DEBUG PRINT
			PRINT (@varSQL)
		END
		ELSE
		BEGIN
		-- EXECUTE Dynamic SQL
			EXEC (@varSQL)
		END
		-- Increment Record Count
		SET @intRecordCount = @intRecordCount + 1
	END

	DROP TABLE #dsTables
	

END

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