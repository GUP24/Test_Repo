create procedure stage.sp_br_RestoreArchiveFromAncientHistory
						(
						@intJobsID 			int,
						@intFileLoadLogID 	int = 0,
						@intPrintSQLOnly	int = 0
						)

AS


/******************************************************************
Purpose :	This Proc will restore data from ArchiveHistory tables
			into the Archive% tables 
			
			OR
			
			This Proc will restore data from ArchiveAncientHistory tables
			into the Archive% tables 
			
			(Depending on availability of the data for a given mapFileLoadLogID)
			


Inputs  :  	@intJobsID, @intFileLoadLogID
		
Returns :  	None

History	:	Richard W Collins	11/15/2007	TD #2654 (BAEDI) and ITG #67960

			Richard W Collins	05/15/2008	TD #2945 (BAEDI) and ITG #80144
			Fixed issue with finding most recent ArchiveHistory
		
			Gopala				05/16/2008	TD #2945 (BAEDI) AND ITG #80144
			Fixed issue with finding most recent ArchiveHistory
			
			Richard W Collins	06/11/2009	TD #3443 (BAEDI)
			Added coding to support multiple AncientHistory tables

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varSQL						varchar(8000)
DECLARE @varNSQL					nvarchar(4000)
DECLARE	@varArchiveTableName		varchar(500)
DECLARE	@varHistoryTableName		varchar(500)
DECLARE	@varAncientHistoryTableName	varchar(500)
DECLARE	@intMapFileFormatsID		int
DECLARE @paramdef					nvarchar(200)	
DECLARE @intCur			int
DECLARE @intTot			int
DECLARE @intMFF			int

SET 	@intMFF = 0

CREATE TABLE #AR
		(
			RecordID				int Identity(1,1),
			mapFileFormatsID 		int
		)
		
INSERT INTO #AR (mapFileFormatsID)
SELECT 	mapFileFormatsID
FROM 	mapJobsFileFormats
WHERE 	mapJobsID = @intJobsID
AND 	[Active]=1
			
SELECT @intTot = COUNT(*)
FROM #AR

SET @intCur = 0

--TD #2945 (changed it from < to >) -- BSG
WHILE (@intTot> @intCur)
BEGIN
		
	SET @intCur = @intCur + 1

	SELECT 		
			@varArchiveTableName = ArchiveTableName,
			@varHistoryTableName = HistoryTableName,
			@varAncientHistoryTableName = ExternalTableName  --Ancient History Table name
	FROM 	mapTables MT
			INNER JOIN mapFieldFormats MFF
				ON MT.mapTablesID = MFF.mapTablesID
			INNER JOIN #AR a
				ON a.[mapFileFormatsID] = MFF.[mapFileFormatsID]
	WHERE	a.[RecordID] = @intCur
	
	
	--Delete all Records from the Archive Table
	SET	@varSQL = '
	DELETE	ADO
	FROM	' + @varArchiveTableName + ' ADO '

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)	
		
	
	-- If no value, use most recent mapFileLoadLogID
	IF(@intFileLoadLogID = 0)
	BEGIN
		--BSG TD #2945 (added nvarchar(500), , removed DECLARE @intMFF)
		SET @varNSQL = N'SELECT DISTINCT @intMFF = mapFileLoadLogID FROM ' + CAST(@varHistoryTableName as nvarchar(500)) + ' WHERE mapJobsID = ' + Cast(@intJobsID as nvarchar)
	
		SET @paramdef = N'@intMFF int output'
	
		EXEC sp_executesql @varNSQL, @paramdef, @intMFF OUTPUT	
		
		SET @intFileLoadLogID = @intMFF
		
	
	END
	

	-- Check to see if mapFileLoadLogID is in ArhciveTable and if so restore from there
	IF(@intFileLoadLogID > 0)
	BEGIN
	
		IF(@intMFF = 0)
		BEGIN
			-- TD #2945 (Missing ISNULL) --BSG (added nvarchar(500), removed DECLARE @intMFF)
			--SET @varNSQL = N'SELECT DISTINCT @intMFF = mapFileLoadLogID,0 FROM ' + CAST(@varHistoryTableName as nvarchar) + ' WHERE mapFileLoadLogID = ' + Cast(@intFileLoadLogID as nvarchar) + ' SET @intMFF = ISNULL(@intMFF,0) '
			SET @varNSQL = N'SELECT DISTINCT @intMFF = ISNULL(mapFileLoadLogID,0) FROM ' + CAST(@varHistoryTableName as nvarchar(500)) + ' WHERE mapFileLoadLogID = ' + Cast(@intFileLoadLogID as nvarchar) + ' SET @intMFF = ISNULL(@intMFF,0) '
		
			SET @paramdef = N' @intMFF int output'
			
			EXEC sp_executesql @varNSQL, @paramdef, @intMFF OUTPUT	
			
			-- IF found in History, restore from History
			IF(ISNULL(@intMFF,0) != 0)
			BEGIN
				-- Restore from History -- TD #2945 BSG Changed INSERT INTO FROM @varHistoryTableName to @varArchiveTableName 
				SET	@varSQL = '
				INSERT	INTO ' + @varArchiveTableName + '
				SELECT	*
				FROM	' + @varHistoryTableName + '
				WHERE	mapFileLoadLogID = ' + CAST(@intFileLoadLogID as varchar) 
			
			END
			ELSE
			BEGIN
				-- Restore from AncientHistory -- TD #2945 BSG Changed INSERT INTO FROM @varHistoryTableName to @varArchiveTableName 
				SET	@varSQL = '
				INSERT	INTO ' + @varArchiveTableName + '
				SELECT	*
				FROM	' + @varAncientHistoryTableName + '
				WHERE	mapFileLoadLogID = ' + CAST(@intFileLoadLogID as varchar) 	
			
			END
		
		END
		
		IF (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)	
		
		-- TD #3443
		SET	@intMFF = 0
	END
			


END


DROP TABLE #AR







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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
