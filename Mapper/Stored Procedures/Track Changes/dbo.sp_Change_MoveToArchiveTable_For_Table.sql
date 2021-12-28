/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable    Script Date: 2002-09-04 10:16:50 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Change_MoveToArchiveTable_For_Table]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Change_MoveToArchiveTable_For_Table]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable    Script Date: 2002-09-04 10:16:50 AM ******/

/****** Object:  Stored Procedure dbo.sp_Change_MoveToArchiveTable	Script Date: 7/13/2001 ******/
/******Procedure to delete exisitng data in the Table Log Data Load******/
CREATE procedure dbo.sp_Change_MoveToArchiveTable_For_Table 
											(	
											@mapEmployersId int,
			     							@mapJobsId 		int,
			     							@varTableName	varchar(500)
			     							)
			     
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

DECLARE @varArchiveTableName	varchar(255)
DECLARE @intMapFileFormatsID	int
DECLARE @varSQL					varchar(8000)
DECLARE @varComp				varchar(8000)
DECLARE @varFieldName			varchar(255)


--Get the Table Name and the Archive Table Name
SELECT 	TOP 1 @varArchiveTableName = ArchiveTableName
FROM 	mapTables MT
WHERE 	TableName = @varTableName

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
ELSE
	
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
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
			WHEN 1 THEN 'There was no Archive History Table Defined for ' + ISNULL(@varTableName,'')
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

