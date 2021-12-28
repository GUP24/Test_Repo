/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable    Script Date: 2002-09-04 10:16:50 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Change_MoveToArchiveTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Change_MoveToArchiveTable]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable    Script Date: 2002-09-04 10:16:50 AM ******/

/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable	Script Date: 7/13/2001 ******/
/******Procedure to delete exisitng data in the Table Log Data Load******/
CREATE procedure dbo.sp_Change_MoveToArchiveTable (	@mapEmployersId int,
			     									@mapJobsId int)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
			We go through and mark all the records with an 'I' in the 
			client specific table while comparing it to the Client
			Specific Archive Table.
		
Inputs  :   EmployersId		@mapEmployersId 
			JobID			@mapJobsId 

Returns :   None

Authors :	Christopher Richards	Created		8/6/01		
			Hung Bui				Modified	09/04/2002
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varTableName			varchar(255)
DECLARE @varArchiveTableName	varchar(255)
DECLARE @intMapFileFormatsID	int
DECLARE @varSQL					varchar(8000)
DECLARE @varComp				varchar(8000)
DECLARE @varFieldName			varchar(255)


--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FOR

SELECT 	mapFileFormatsID
FROM 	mapJobsFileFormats
WHERE 	mapJobsID = @mapJobsID
AND 	[Active]=1


OPEN FileFormatsCursor

	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		
		--Get the Table Name and the Archive Table Name
		SELECT 	@varTableName = TableName, 
				@varArchiveTableName = ArchiveTableName
		FROM 	mapTables MT
				INNER JOIN mapFieldFormats MFF 
					ON MT.mapTablesID = MFF.mapTablesID
		WHERE 	mapFileFormatsID = @intMapFileFormatsID

		IF @varArchiveTableNAme IS NOT NULL
		BEGIN
			--Delete the Records from the Archive Table that are in DataOut table
			SET @varSQL = '
				DELETE 
				FROM 	' + @varArchiveTableName + ' AS ADO
						INNER JOIN ' + @varTableName + ' AS DO
							ON DO.[mapJobsID] = ADO.[mapJobsID]
							AND DO.[PersonsMapperID] = ADO.[PersonsMapperID]
				WHERE 	ADO.mapJobsID = ' + CAST(@mapJobsID as varchar) + '
				AND		DO.[ActionFlag] IS NOT NULL'
				
			--Print @varSQL
			EXEC (@varSQL)

			SET @varSQL = '
				INSERT 	INTO ' + @varArchiveTableName + ' 
				
				SELECT 	* 
				FROM 	' + @varTableName + ' 
				WHERE	mapJobsID = ' + CAST(@mapJobsID as varchar) + '
				AND		ActionFlag IS NOT NULL'
				
			--Print @varSQL
			EXEC (@varSQL)
		END

		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

