
CREATE PROCEDURE [stage].[sp_utl_Create_dsTable]
(
	@varTableName  		varchar(100),
	@intPrintSQLOnly 	int = 0
)

AS

/******************************************************************
Purpose :	This Proc will create a script and print or execute it to generate a
		new dsTable.  This script should only be run for tables with the first 10
		fields as BATL standard fields:
		
		mapRecordID
		mapDataChangeDate
		mapJobID
		mapJobRunLogID
		mapDirectionFlag
		mapSystemID
		mapClientID
		mapRecordType
		mapActionCode
		mapErrorCode 
		
		Note also this script will add a record to mapTables for the new dsTable
		if it does not already exist

Inputs  :	varTableName 	 - Name of source table to create a ds Table from
		intPrintSQLOnly  - 0 to execute SQL, 1 to Print SQL
		
Returns :   

Authors :	Richard W Collins	03/13/2014
		New SP documented in QC #189419

History :	

Notes   :

DECLARE	@varTableName		varchar(100)
DECLARE	@intPrintSQLOnly	int

SET 	@varTableName		= 'DataIOMember'
SET	@intPrintSQLOnly	= 1


EXEC sp_utl_Create_dsTable @varTableName, @intPrintSQLOnly

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)

DECLARE @varSQL as varchar(MAX)
DECLARE @varFieldSQL as varchar(MAX)

DECLARE @intCurField as int
DECLARE @intMaxFields as int

/*
	DECLARE	@varTableName		varchar(100)
	DECLARE	@intPrintSQLOnly	int

	SET 	@varTableName		= 'DataIOMember'
	SET	@intPrintSQLOnly	= 1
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
ORDER BY c.ORDINAL_POSITION ASC


-- Save Column count
SELECT @intMaxFields = COUNT(*) FROM #tc

-- Skip the first 10 fields as these are hard coded into the script for all BATL tables
SET @intCurField= 11


SET @varSQL = 'SET ANSI_NULLS ON


SET QUOTED_IDENTIFIER ON


SET ANSI_PADDING ON


if exists (select * from sysobjects where id = object_id(N''[dbo].[ds' + @varTableName + ']'')  and OBJECTPROPERTY(id, N''IsTable'') = 1)
drop table [dbo].[ds' + @varTableName + ']


CREATE TABLE [dbo].[ds' + @varTableName + '](
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
	[mapJobID] [int] NOT NULL,
	[mapJobRunLogID] [int] NOT NULL,
	[mapDirectionFlag] [int] NOT NULL,
	[mapSystemID] [int] NOT NULL,
	[mapClientID] [int] NOT NULL,
	[mapRecordType] [varchar](10) NULL,
	[mapActionCode] [varchar](10) NULL,
	[mapErrorCode] [int] NULL,	
'

-- Loop through all fields and place into Create table script for new ds Table
WHILE(@intCurField <= @intMaxFields)
BEGIN

	SELECT @varFieldSQL = '[' + COLUMN_NAME + '] ' +
	CASE WHEN DATA_TYPE = 'varchar' THEN 'varchar(' + CAST(CHARACTER_MAXIMUM_LENGTH as varchar)+ ') '
	     WHEN DATA_TYPE = 'nchar' THEN 'nchar(' + CAST(CHARACTER_MAXIMUM_LENGTH as varchar)+ ') '
	ELSE DATA_TYPE + ' ' END + 
	CASE WHEN IS_NULLABLE = 'YES' THEN ' NULL ' ELSE ' NOT NULL ' END + ', '
	FROM #tc t
	WHERE t.RecordID = @intCurField

	SET @varSQL = @varSQL +
	'
	' + @varFieldSQL
	
	

	SET @intCurField = @intCurField + 1

END

SET @varSQL = @varSQL + '
 mapDataSetID [int] NULL,
 CONSTRAINT [PK_ds' + @varTableName + '] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 50) ON [PRIMARY]
) ON [PRIMARY]



SET ANSI_PADDING OFF


DECLARE @intMaxTableID as int

IF(NOT EXISTS(SELECT * FROM mapTables WHERE TableName = ''ds' + @varTableName + '''))
BEGIN

	SELECT @intMaxTableID = MAX(mapTablesID) from mapTables
	
	insert into mapTables
(
	 mapTablesID
	,IsTempTable
	,TableName
	,ArchiveTableName
	,HistoryTableName
	,ExternalTableName
	,mapRecordTypesID
	,ArchiveData
	,mapTableTypeID
)
select
	@intMaxTableID + 1
	,0
	,''ds' + @varTableName +'''
	,null
	,null
	,null
	,null
	,null
	,16
	
	

END

'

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