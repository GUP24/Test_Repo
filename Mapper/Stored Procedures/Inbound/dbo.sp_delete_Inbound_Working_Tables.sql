CREATE procedure stage.sp_delete_Inbound_Working_Tables(	@intmapEmployersID 	AS int,
															@intmapJobsID		AS int,
															@intPrintSQLOnly 	AS int = 0)

as
/******************************************************************
Purpose :   To DELETE working tables used in the inbound process

Inputs  :   EmployersID			@intmapEmployersID 
			JobID				@intmapJobsID 
		
Returns :   None

Authors :	Hung Bui				Created		04/26/2002

			Thuy Bui				Modified	07/09/2004
			Added FAST_FORWARD to cursor creation
			
			Richard Collins			Modified	08/23/2005
			Added Error Handling and Comment Block
			Added Debug Print parameter
			Replaced TRUNC. with Delete TD #4018
			
			Richard Collins			Modified	07/22/2008
			Replaced logic to use TableTypes 3,5
			
			Richard Collins			Modified	02/07/2009
			Replaced logic to use InboundWorkingTable flag
			
			Jeremy Gannaway			Modified	11/12/2010
			Added logic to add where clauses to dynamic sql
			in case multiple jobs are running concurrently.	
			
			Sean Macklin			Modified	15/15/2017
			Added logic to add where clauses to dynamic sql
			
Notes:

Sample:

DECLARE 	@intmapEmployersID 		int
DECLARE 	@intmapJobsID			int
SET 		@intmapEmployersID 		= xx
SET 		@intmapJobsID 			= xxx


exec 		sp_delete_Inbound_Working_Tables @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(1000)
DECLARE	@varSPName		varchar(255)

/*

DECLARE @intmapEmployersID 	int
DECLARE @intmapJobsID		int
SET 	@intmapEmployersID 	= xx
SET 	@intmapJobsID 		= xxx

*/

set nocount on

DECLARE	@vcTableName 	varchar(255)
DECLARE	@vcArchiveTable	varchar(255)
DECLARE	@vcSQL			Nvarchar(4000)

-- Create a cursor to get all the table names used
-- These could be BAFF inbound tables or not
DECLARE Csr_TableNames cursor FAST_FORWARD for

SELECT	mt.TableName, 
		mt.ArchiveTableName
FROM	mapTables AS mt
		INNER JOIN mapTableTypes mtt
			ON mtt.mapTableTypeID = mt.mapTableTypeID
WHERE	mtt.InboundWorkingTable = 1
--IN (3,5) --(3 INBOUND, 5 Versioned Persons table)


OPEN Csr_TableNames

FETCH NEXT FROM Csr_TableNames INTO @vcTableName, @vcArchiveTable

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@fetch_status <> -2)

    BEGIN

		IF(ISNULL(@vcTableName,'') != '')
		BEGIN
			SET @vcSQL = N'DELETE FROM ' + @vcTableName
				IF EXISTS 
				(
					SELECT COLUMN_NAME 
					FROM INFORMATION_SCHEMA.Columns 
					WHERE TABLE_NAME = @vcTableName
						AND COLUMN_NAME in ('mapJobsID')
				) 
					SET @vcSQL = @vcSQL + ' WHERE mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
				ELSE IF EXISTS 
				(
					SELECT COLUMN_NAME 
					FROM INFORMATION_SCHEMA.Columns 
					WHERE TABLE_NAME = @vcTableName
						AND COLUMN_NAME in ('EmployersID')
				) 
					SET @vcSQL = @vcSQL + ' WHERE EmployersID = ' + Cast(@intmapEmployersID as nvarchar)
				ELSE
					SET @vcSQL = ' '
			
			If (@intPrintSQLOnly = 1)
				PRINT (@vcSQL)
			ELSE
				EXEC sp_executesql @vcSQL
		END

		IF(ISNULL(@vcArchiveTable,'') != '')
		BEGIN
			SET @vcSQL = N'DELETE FROM ' + @vcArchiveTable 
			
				IF EXISTS 
				(
					SELECT COLUMN_NAME 
					FROM INFORMATION_SCHEMA.Columns 
					WHERE TABLE_NAME = @vcArchiveTable
						AND COLUMN_NAME in ('mapJobsID')
				) 
					SET @vcSQL = @vcSQL + ' WHERE mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
				ELSE IF EXISTS 
				(
					SELECT COLUMN_NAME 
					FROM INFORMATION_SCHEMA.Columns 
					WHERE TABLE_NAME = @vcArchiveTable
						AND COLUMN_NAME in ('EmployersID')
				) 
					SET @vcSQL = @vcSQL + ' WHERE EmployersID = ' + Cast(@intmapEmployersID as nvarchar)
				ELSE
					SET @vcSQL = ' '
			
			If (@intPrintSQLOnly = 1)
				PRINT (@vcSQL)
			ELSE
				EXEC sp_executesql @vcSQL
		END
		
    END

    FETCH NEXT FROM Csr_TableNames INTO @vcTableName, @vcArchiveTable
END    
CLOSE Csr_TableNames
DEALLOCATE Csr_TableNames


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



-- Delete data in the BAFFInErrRecord table
SET @vcSQL = N'DELETE FROM BAFFInErrRecord WHERE mapJobsID = ' + Cast(@intmapJobsID as nvarchar)

If (@intPrintSQLOnly = 1)
	PRINT (@vcSQL)
ELSE
	EXEC sp_executesql @vcSQL
	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END



RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFF Tables.'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables.'
			WHEN 3 THEN 'Error There was a Problem Deleting the BAFFInErrRecords for this job.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
