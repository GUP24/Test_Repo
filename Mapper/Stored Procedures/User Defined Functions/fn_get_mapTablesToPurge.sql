
CREATE FUNCTION [dbo].[fn_get_mapTablesToPurge]
(
	-- Add the parameters for the function here
	@intJobID int	 
)
RETURNS 
@tableNames TABLE 
(
	-- Add the column definitions for the TABLE variable here
	mapTablesId int,
	TableName varchar(100),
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
		INSERT INTO @tableNames (mapTablesId, TableName, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
		WHERE mapJobsID = @intJobID
			AND PurgeTable = 1
		ORDER BY mt.TableName
	END
	ELSE IF EXISTS (SELECT 1 FROM mapJobsTables WHERE mapInterfaceTypeID = @intInterfaceTypeID)
	BEGIN
		INSERT INTO @tableNames (mapTablesId, TableName, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
		WHERE mapInterfaceTypeID = @intInterfaceTypeID
			AND PurgeTable = 1
		ORDER BY mt.TableName
	END
	ELSE IF EXISTS (SELECT 1 FROM mapJobsTables WHERE mapBusinessAreaID = @intBusinessAreaID)
	BEGIN
		INSERT INTO @tableNames (mapTablesId, TableName, CustomTablesDefined)
		SELECT DISTINCT mt.mapTablesId, mt.TableName, 1
		FROM mapJobsTables jt
			INNER JOIN mapTables mt
				ON jt.mapTablesID = mt.mapTablesID
		WHERE mapBusinessAreaID = @intBusinessAreaID
			AND PurgeTable = 1
		ORDER BY mt.TableName
	END
	ELSE
	BEGIN
		INSERT INTO @tableNames (mapTablesId, TableName, CustomTablesDefined)
		SELECT DISTINCT mapTablesId, TableName, 0
		FROM mapTables mt
		WHERE TableName LIKE 'DATAIO%' OR mapTableTypeID = 15
		ORDER BY TableName
	END

	RETURN 
END



go
dba.stagetodbo
go
