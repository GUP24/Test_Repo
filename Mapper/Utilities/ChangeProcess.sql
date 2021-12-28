if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Change_Mark_New_Records]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Change_Mark_New_Records]
GO


/****** Object:  Stored Procedure dbo.sp_Change_Mark_New_Records	Script Date: 7/13/2001 ******/
/******Procedure to delete exisitng data in the Table Log Data Load******/
CREATE procedure sp_Change_Mark_New_Records (@mapEmployersId int,
			     			@mapJobsId int)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
		We go through and mark all the records with an 'I' in the 
		client specific table while comparing it to the Client
		Specific Archive Table.
		
Inputs  :   	EmployersId		@mapEmployersId 
		JobID			@mapJobsId 

--		@mapFileFormatsID	This is the ID Associated with
					the Field Formats.  More than 1
					client could be using the same
					table, but we could define another
					FileFormat to identify other 
					unique prefs....(zero pad, Track Changes...etc)
					
Returns :   	None

Authors :	Christopher Richards	Created		8/6/01		
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varTableName		varchar(255)
DECLARE @varArchiveTableName	varchar(255)
DECLARE @intMapFileFormatsID	int
DECLARE @varSQL			varchar(8000)
DECLARE @varComp		varchar(8000)
DECLARE @varFieldName		varchar(255)


--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FOR
SELECT mapFileFormatsID
FROM mapJobsFileFormats
WHERE mapJobsID = @mapJobsID
	AND [Active]=1


OPEN FileFormatsCursor

	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		
		--Get the Table Name and the Archive Table Name
		SELECT TOP 1 @varTableName = TableName, @varArchiveTableName = ArchiveTableName
		FROM mapTables MT
			INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID
		WHERE mapFileFormatsID = @intMapFileFormatsID

		IF @varArchiveTableNAme IS NOT NULL
		BEGIN
		
			-- Identify all the records that are New - Need to be inserted
			SET @varSQL = 'UPDATE ' + @varTableName +
					' SET ActionFlag = ''I''
					WHERE PersonsID  NOT IN (Select PersonsID FROM ' + 
						@varArchiveTableName + ' WHERE mapJobsID = ' + CAST(@mapJobsID as varchar) + ')
					AND mapJobsID = ' + CAST(@mapJobsID as varchar)
			--Print @varSQL
			Exec (@varSQL)
			
			--Compare the Archive Table and the Data Table
			DECLARE FieldNameCursor CURSOR FOR
			SELECT FieldName
			FROM mapFieldFormats
			WHERE CompareChanges = 1
				AND mapFileFormatsID = @intMapFileFormatsID
				
			OPEN FieldNameCursor
			
				FETCH NEXT FROM FieldNameCursor INTO @varFieldName
				
				SET @varSQL = 'UPDATE A
						SET ActionFlag = 
							CASE '
				
				SET @varComp = ''
				
				WHILE @@FETCH_STATUS = 0
				BEGIN
				
					SET @varComp = @varComp + ' WHEN A.' + @varFieldName +
						' <> B.' + @varFieldName + ' THEN ''C'''
					
					FETCH NEXT FROM FieldNameCursor INTO @varFieldName
				END
			
			CLOSE FieldNameCursor
			DEALLOCATE FieldNameCursor
			
			IF @varComp <> ''
			BEGIN
				SET @varSQL = @varSQL + @varComp + ' END
				FROM ' + @varTableName + ' A 
					INNER JOIN ' + @varArchiveTableName + ' B ON A.PersonsID = B.PersonsID
				WHERE A.mapJobsID = ' + CAST(@mapJobsID as varchar) + 
					' AND B.mapJobsID = ' + CAST(@mapJobsID as varchar)

				--Print @varSQL
				EXEC (@varSQL)

			END
		
		END

		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor

GO




/*********************************************************************************************
*********************************************************************************************
*********************************************************************************************
*********************************************************************************************
*********************************************************************************************/



if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Change_MoveToArchiveTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Change_MoveToArchiveTable]
GO

/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable	Script Date: 7/13/2001 ******/
/******Procedure to delete exisitng data in the Table Log Data Load******/
CREATE procedure sp_Change_MoveToArchiveTable (@mapEmployersId int,
			     			@mapJobsId int)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
		We go through and mark all the records with an 'I' in the 
		client specific table while comparing it to the Client
		Specific Archive Table.
		
Inputs  :   	EmployersId		@mapEmployersId 
		JobID			@mapJobsId 

Returns :   	None

Authors :	Christopher Richards	Created		8/6/01		
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varTableName		varchar(255)
DECLARE @varArchiveTableName	varchar(255)
DECLARE @intMapFileFormatsID	int
DECLARE @varSQL			varchar(8000)
DECLARE @varComp		varchar(8000)
DECLARE @varFieldName		varchar(255)


--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FOR
SELECT mapFileFormatsID
FROM mapJobsFileFormats
WHERE mapJobsID = @mapJobsID
	AND [Active]=1


OPEN FileFormatsCursor

	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		
		--Get the Table Name and the Archive Table Name
		SELECT TOP 1 @varTableName = TableName, @varArchiveTableName = ArchiveTableName
		FROM mapTables MT
			INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID
		WHERE mapFileFormatsID = @intMapFileFormatsID

		IF @varArchiveTableNAme IS NOT NULL
		BEGIN
		
			--Delete the New Records from the Archive Table
			SET @varSQL = 'DELETE FROM ' + @varArchiveTableName + 
				' WHERE PersonsID IN (Select PersonsID FROM ' + @varTableName + 
					' WHERE mapJobsID = ' + CAST(@mapJobsID as varchar) + ' AND ActionFlag IS NOT NULL)
				AND mapJobsID = ' + CAST(@mapJobsID as varchar)
			--Print @varSQL
			EXEC (@varSQL)
					


			SET @varSQL = 'INSERT INTO ' + @varArchiveTableName + 
					' SELECT * FROM ' + @varTableName + 
					' WHERE ActionFlag IS NOT NULL
						AND mapJobsID = ' + CAST(@mapJobsID as varchar)
			--Print @varSQL
			EXEC (@varSQL)
		END

		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor


GO