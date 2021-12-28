CREATE  PROCEDURE stage.sp_dt_Transfer_Mapper_Data_From_Prod_To_Dev_For_Job
								(
								@intmapJobsID		as int,
								@intDataOut			as int	= 0,
								@intArchive			as int = 0,
								@intHistory			as int = 0,
								@intAncientHistory	as int = 0,
								@intLoadLogID		as int = 0,
								@varServer			as varchar(255) = 'CAESSQLNNNH124',
								@varDB				as varchar(255) = 'Mapper_50'
								)

AS


/******************************************************************
Purpose :	This Proc will transfer data for all tables use in a job from the
			desired environment to development environment

Inputs  :   @vcTableName
		
Returns :   None

Authors	:	Thuy Bui			02/27/2004

History:	Thuy Bui			02/27/2004	Created

			Thuy Bui			10/22/2004	Use new Mapper production server
			
			Richard W. Collins	09/11/2007	Modified to use AncientHistory Tables.
			
			Gopala				11/05/2007	Modified to use the new production server
											CAESSQLNNNH124

Notes:		

Sample:

exec 	sp_dt_Transfer_Mapper_Data_From_Prod_To_Dev_For_Job	xx, xx
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
	
DECLARE	@varTemp		varchar(5000)
DECLARE	@varSQL			varchar(8000)
DECLARE	@varmapJobsID	varchar(10)
DECLARE	@varLS			varchar(255)


/*
DECLARE	@intmapJobsID		as int
DECLARE	@intDataOut			as int
DECLARE	@intArchive			as int
DECLARE	@intHistory			as int
DECLARE @intAncientHistory   as int
DECLARE @intLoadLogID		as int
DECLARE	@varServer			as varchar(255)
DECLARE	@varDB				as varchar(255)



SELECT	@intmapJobsID		= xxx,
		@intDataOut			= 0,
		@intArchive			= 0,
		@intHistory			= 0,
		@intAncientHistory  = 0
		@intLoadLogID		= 0,
		@varServer			= 'caedbsp39\lob1',
		@varDB				= 'Mapper_50'
*/


SET @varmapJobsID = CAST(@intmapJobsID AS varchar)


SET @varLS = '[' + @varServer + '].[' + @varDB + '].[dbo].['


DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT 	DISTINCT
		TableName,
		ArchiveTableName,
		HistoryTableName,
		ExternalTableName
FROM	mapJobs AS mj
		INNER JOIN mapJobsFileFormats 	AS mjff ON mjff.[mapJobsID] 		= 	mj.[mapJobsID]
		INNER JOIN mapFieldFormats		AS mff	ON mff.[mapFileFormatsID] 	= 	mjff.[mapFileFormatsID]
		INNER JOIN mapTables			AS mt	ON mt.[mapTablesID]			=	mff.[mapTablesID]
WHERE   mj.[mapJobsID] = @intmapJobsID

DECLARE
    @vcTableName		varchar(255),
    @vcArchiveTableName	varchar(255),
    @vcHistoryTableName	varchar(255),
    @vcAncientHistoryTableName	varchar(255)

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @vcTableName, @vcArchiveTableName, @vcHistoryTableName,  @vcAncientHistoryTableName

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	IF @vcTableName IS NOT NULL
    		BEGIN
    			IF @intDataOut = 1
    				BEGIN
						-- DATAOUT table
						PRINT 	'-- Purge the data for the load
						DELETE
						FROM	' + @vcTableName + '
						WHERE	mapJobsID = ' + @varmapJobsID

						PRINT	''
						PRINT	''

						PRINT	'INSERT	INTO ' + @vcTableName + '('
						select 	CASE name
									WHEN 'RecordID' THEN char(9) + '--[' + name + '],'
									WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
									ELSE char(9) + '[' + name + '],'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
						ORDER BY
								Column_id

						PRINT	char(9) + ')'

						PRINT	char(9) + '('

						PRINT	char(9) + 'SELECT DISTINCT'

						select 	CASE name
									WHEN 'RecordID' 	THEN char(9) + '--' + name + ', ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
						ORDER BY
								Column_id

						PRINT	'FROM	' + @varLS + @vcTableName + '] AS P'
						PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
						PRINT	char(9) + ')'

						PRINT	''
						PRINT	''
					END
					
				IF @intArchive = 1
				BEGIN
					
	    			-- ArchiveDATAOUT table
					PRINT 	'-- Purge the data for the load
					DELETE
					FROM	' + @vcArchiveTableName + '
					WHERE	mapJobsID = ' + @varmapJobsID
					
					PRINT	''
					PRINT	''
					
					PRINT	'INSERT	INTO ' + @vcArchiveTableName + '('
					select 	CASE name
								WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
								ELSE char(9) + '[' + name + '],'
							END
					FROM 	sys.columns 
					WHERE 	object_id = object_id(N'[dbo].[' + @vcArchiveTableName + ']') 
					AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
					ORDER BY
							column_id
	
					PRINT	char(9) + ')'
	
					PRINT	char(9) + '('
	
					PRINT	char(9) + 'SELECT DISTINCT'
	
					select 	CASE name
								WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
								ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
							END
					FROM 	sys.columns 
					WHERE 	object_id = object_id(N'[dbo].[' + @vcArchiveTableName + ']') 
					AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
					ORDER BY
							column_id
	
					PRINT	'FROM	' + @varLS + @vcArchiveTableName + '] AS P'
					PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
					PRINT	char(9) + ')'
	
					PRINT	''
					PRINT	''
				END
				
				IF @intHistory = 1
				BEGIN
					IF @intLoadLogID = 0
					BEGIN
		    			-- ArchiveDATAOUT History table
						PRINT 	'-- Purge the data for the load
						DELETE
						FROM	' + @vcHistoryTableName + '
						WHERE	mapJobsID = ' + @varmapJobsID
						
						PRINT	''
						PRINT	''
						
						PRINT	'INSERT	INTO ' + @vcHistoryTableName + '('
						select 	CASE name
									WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
									ELSE char(9) + '[' + name + '],'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcHistoryTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
	
						ORDER BY
								column_id
		
						PRINT	char(9) + ')'
		
						PRINT	char(9) + '('
		
						PRINT	char(9) + 'SELECT DISTINCT'
		
						select 	CASE name
									WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcHistoryTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
						ORDER BY
								column_id
		
						PRINT	'FROM	' + @varLS + @vcHistoryTableName + '] AS P'
						PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
						PRINT	char(9) + ')'
		
						PRINT	''
						PRINT	''
					END
					ELSE
					BEGIN
		    			-- ArchiveDATAOUT History table
						PRINT 	'-- Purge the data for the load
						DELETE
						FROM	' + @vcArchiveTableName + '
						WHERE	mapJobsID = ' + @varmapJobsID
						
						PRINT	''
						PRINT	''
						
						PRINT	'INSERT	INTO ' + @vcArchiveTableName + '('
						select 	CASE name
									WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
									ELSE char(9) + '[' + name + '],'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcHistoryTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
						
						ORDER BY
								column_id
		
						PRINT	char(9) + ')'
		
						PRINT	char(9) + '('
		
						PRINT	char(9) + 'SELECT DISTINCT'
		
						select 	CASE name
									WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
								END
						FROM 	sys.columns 
						WHERE 	object_id = object_id(N'[dbo].[' + @vcHistoryTableName + ']') 
						AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
						ORDER BY
								column_id
		
						PRINT	'FROM	' + @varLS + @vcHistoryTableName + '] AS P'
						PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
						PRINT	'AND [mapFileLoadLogID] = ' + Cast(@intLoadLogID as varchar)
						PRINT	char(9) + ')'
		
						PRINT	''
						PRINT	''					
					END
				END
				
				-- Ancient History Section
				IF @intAncientHistory = 1
					BEGIN
						IF @intLoadLogID = 0
						BEGIN
							-- ArchiveDATAOUT History table
							PRINT 	'-- Purge the data for the load
							DELETE
							FROM	' + @vcAncientHistoryTableName + '
							WHERE	mapJobsID = ' + @varmapJobsID

							PRINT	''
							PRINT	''

							PRINT	'INSERT	INTO ' + @vcAncientHistoryTableName + '('
							select 	CASE name
										WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
										ELSE char(9) + '[' + name + '],'
									END
							FROM 	sys.columns 
							WHERE 	object_id = object_id(N'[dbo].[' + @vcAncientHistoryTableName + ']') 
							AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1

							ORDER BY
									column_id

							PRINT	char(9) + ')'

							PRINT	char(9) + '('

							PRINT	char(9) + 'SELECT DISTINCT'

							select 	CASE name
										WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
										ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									END
							FROM 	sys.columns 
							WHERE 	object_id = object_id(N'[dbo].[' + @vcAncientHistoryTableName + ']') 
							AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
							ORDER BY
									column_id

							PRINT	'FROM	' + @varLS + @vcAncientHistoryTableName + '] AS P'
							PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
							PRINT	char(9) + ')'

							PRINT	''
							PRINT	''
						END
						ELSE
						BEGIN
							-- ArchiveDATAOUT History table
							PRINT 	'-- Purge the data for the load
							DELETE
							FROM	' + @vcHistoryTableName + '
							WHERE	mapJobsID = ' + @varmapJobsID

							PRINT	''
							PRINT	''

							PRINT	'INSERT	INTO ' + @vcHistoryTableName + '('
							select 	CASE name
										WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
										ELSE char(9) + '[' + name + '],'
									END
							FROM 	sys.columns 
							WHERE 	object_id = object_id(N'[dbo].[' + @vcAncientHistoryTableName + ']') 
							AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1

							ORDER BY
									column_id

							PRINT	char(9) + ')'

							PRINT	char(9) + '('

							PRINT	char(9) + 'SELECT DISTINCT'

							select 	CASE name
										WHEN 'ActionFlag' 	THEN char(9) + 'P.[' + name + '] ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
										ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
									END
							FROM 	sys.columns 
							WHERE 	object_id = object_id(N'[dbo].[' + @vcAncientHistoryTableName + ']') 
							AND 	OBJECTPROPERTY(object_id, N'IsTable') = 1
							ORDER BY
									column_id

							PRINT	'FROM	' + @varLS + @vcAncientHistoryTableName + '] AS P'
							PRINT	'WHERE	[mapJobsID] = ' + @varmapJobsID
							PRINT	'AND [mapFileLoadLogID] = ' + Cast(@intLoadLogID as varchar)
							PRINT	char(9) + ')'

							PRINT	''
							PRINT	''					
						END
				END
				
				
				
				
				
			END
    END
    
    FETCH NEXT FROM Csr INTO @vcTableName, @vcArchiveTableName, @vcHistoryTableName, @vcAncientHistoryTableName
    
END

CLOSE Csr
DEALLOCATE Csr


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
