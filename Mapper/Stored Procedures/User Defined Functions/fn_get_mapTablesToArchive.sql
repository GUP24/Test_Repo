
CREATE FUNCTION [dbo].[fn_get_mapTablesToArchive]
(
	-- Add the parameters for the function here
	@intJobID int	 
)
RETURNS 
@tables TABLE 
(
	-- Add the column definitions for the TABLE variable here
	mapTablesId INT, 
	TableName varchar(100), 
	ArchiveTableName varchar(100), 
	HistoryTableName varchar(100),
	TermedChangedFlag char(5),
	CustomTablesDefined bit
)
AS
BEGIN

	DECLARE @intBusinessAreaID INT
	DECLARE @intInterfaceTypeID INT
	--get biz area and interface type
	SELECT @intBusinessAreaID = mapBusinessAreaID, @intInterfaceTypeID = mj.mapInterfaceTypeID
	FROM mapJobs mj
		INNER JOIN mapInterfaceTypes it
			ON mj.mapInterfaceTypeID = it.mapInterfaceTypeID
	WHERE mj.mapJobsID = @intJobID
	
	-- Fill the table variable with the rows for your result set
	IF EXISTS (SELECT 1 FROM mapJobsTables WHERE mapJobsID = @intJobID)
	BEGIN
		INSERT INTO @tables (mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, mt.ArchiveTableName, mt.HistoryTableName, mjtc.TermedChangedFlag, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
			LEFT JOIN mapJobsTrackChanges mjtc
				ON mt.mapTablesId = mjtc.mapTablesID 
				AND mjtc.mapJobsId = @intJobID
		WHERE jt.mapJobsID = @intJobID
			AND ArchiveTable = 1
		ORDER BY mt.TableName			
	END
	ELSE IF EXISTS (SELECT 1 FROM mapJobsTables WHERE mapInterfaceTypeID = @intInterfaceTypeID)
	BEGIN
		INSERT INTO @tables (mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, mt.ArchiveTableName, mt.HistoryTableName, mjtc.TermedChangedFlag, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
			LEFT JOIN mapJobsTrackChanges mjtc
				ON mt.mapTablesId = mjtc.mapTablesID 
				AND mjtc.mapJobsId = @intJobID
		WHERE mapInterfaceTypeID = @intInterfaceTypeID
			AND ArchiveTable = 1
		ORDER BY mt.TableName
	END
	ELSE IF EXISTS (SELECT 1 FROM mapJobsTables WHERE mapBusinessAreaID = @intBusinessAreaID)
	BEGIN
		INSERT INTO @tables (mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, mt.ArchiveTableName, mt.HistoryTableName, mjtc.TermedChangedFlag, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
			LEFT JOIN mapJobsTrackChanges mjtc
				ON mt.mapTablesId = mjtc.mapTablesID 
				AND mjtc.mapJobsId = @intJobID
		WHERE mapBusinessAreaID = @intBusinessAreaID
			AND ArchiveTable = 1
		ORDER BY mt.TableName
	END
	ELSE
	BEGIN
		INSERT INTO @tables (mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, mt.ArchiveTableName, mt.HistoryTableName, mjtc.TermedChangedFlag, 0
		FROM mapTables mt                                
			LEFT JOIN mapJobsTrackChanges mjtc
				ON mt.mapTablesId = mjtc.mapTablesID 
				AND mjtc.mapJobsId = @intJobID
		WHERE TableName LIKE 'DATAIO%'
			AND TableName NOT LIKE 'DataIO834%'
			AND TableName NOT LIKE 'DataIOESO%'
		ORDER BY TableName
	END

	RETURN 
END

go
dba.stagetodbo
go
