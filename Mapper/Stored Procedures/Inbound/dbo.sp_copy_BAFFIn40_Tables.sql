create procedure stage.sp_copy_BAFFIn40_Tables (	@intmapEmployersID 	AS int,
													@intmapJobsID 		AS int,
													@intPrintSQLOnly    AS int = 0)

as

BEGIN
/******************************************************************  
Purpose : 	Copy data from DataIn tables to ArchiveDataIn tables
  
Inputs  :   JobID  
    
Returns :   None  
  
Authors : 	Hung Bui  							05/09/2002 
  
History: 	Thuy Bui				Modified 	07/09/2004	
			Added FAST_FORWARD to cursor creation
			
			Richard W Collins 		Modified  	8/24/2005
		   	Replaced TRUNC. with DELETE FROM per TD #4018  
		   	Added Error handling and Debug Print Parameter
			 
   
Notes:    
  
Sample:  
  
DECLARE @intmapEmployersID 	int
DECLARE @intmapJobsID		int
  
SET		@intmapEmployersID = xx
SET		@intmapJobsID = xx
		

exec  sp_copy_BAFFIn40_Tables @intmapEmployersID,@intmapJobsID
   
*******************************************************************/  

DECLARE	@intError		int
DECLARE	@varMessage		varchar(1000)
DECLARE	@varSPName		varchar(255)


SET NOCOUNT ON

DECLARE	@vcTableName 	varchar(255)
DECLARE	@vcArchiveTable	varchar(255)
DECLARE	@vcSQL			varchar(8000)

-- Create a cursor to get all the table names used
-- These could be BAFF inbound tables or not
DECLARE Csr_TableNames cursor FAST_FORWARD for

SELECT	DISTINCT mt.TableName, mt.ArchiveTableName
FROM	mapJobsFileFormats AS mjff
		INNER JOIN mapFieldFormats AS mff ON mff.mapFileFormatsID = mjff.mapFileFormatsID
		INNER JOIN mapTables AS mt ON mt.mapTablesID = mff.mapTablesID
WHERE	mjff.mapJobsID = @intmapJobsID
AND		mjff.Active = 1
AND		mff.FileActive = 1
AND		mff.TableActive = 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

OPEN Csr_TableNames

FETCH NEXT FROM Csr_TableNames INTO @vcTableName, @vcArchiveTable

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@fetch_status <> -2)
    BEGIN
		-- DELETE Archive table
		SET @vcSQL = 'DELETE FROM ' + @vcArchiveTable
		
		If (@intPrintSQLOnly = 1)
			PRINT (@vcSQL)
		ELSE
			EXEC (@vcSQL)	
			
		-- Copy data from DataIn tables to Archive tables
		SET @vcSQL = 
		'INSERT INTO ' + @vcArchiveTable + '
		SELECT	*
		FROM	' + @vcTableName + '
		WHERE	mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
		AND		mapJobsID = ' + CAST(@intmapJobsID AS varchar)
		
		If (@intPrintSQLOnly = 1)
			PRINT (@vcSQL)
		ELSE
			EXEC (@vcSQL)	
    END

    FETCH NEXT FROM Csr_TableNames INTO @vcTableName, @vcArchiveTable
END

CLOSE Csr_TableNames
DEALLOCATE Csr_TableNames

END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem opening the cursor'
			WHEN 2 THEN 'Error There was a Problem Deleting from the tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
