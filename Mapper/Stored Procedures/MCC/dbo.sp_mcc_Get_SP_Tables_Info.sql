CREATE PROCEDURE stage.sp_mcc_Get_SP_Tables_Info
	(
		@intJobsID 	AS int,
		@iTest		AS int = 0
	)


AS


/******************************************************************
Purpose :	This Proc will return information for the main tables & sp used by a job

Inputs  :   JobID
		
Returns :   None

Authors	:	Thuy Bui 	05/05/2006

History:	

Notes:		

Sample:

EXEC 	sp_mcc_Get_SP_Tables_Info	@intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
DECLARE	@intJobsID 	AS int,
		@iTest		AS int

SELECT	@intJobsID 	=	xxx,
		@iTest		=	1
*/

CREATE TABLE #t
	(
		ID		int IDENTITY(1, 1),
		Name	varchar(255)
	)
      

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapTables, mapTablesID
*******************************************************************/
INSERT	INTO #t

SELECT	
		DISTINCT
		t.[TableName]
FROM	mapJobsFileFormats AS jff
		INNER JOIN mapFieldFormats AS fld	ON	fld.[mapFileFormatsID]	=	jff.[mapFileFormatsID]
		INNER JOIN mapTables AS t			ON	t.[mapTablesID]			=	fld.[mapTablesID]
											AND	t.[TableName]			IS	NOT NULL
WHERE	jff.[mapJobsID] = @intJobsID
AND		jff.[Active] = 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	

INSERT	INTO #t

SELECT	
		DISTINCT
		t.[ArchiveTableName]
FROM	mapJobsFileFormats AS jff
		INNER JOIN mapFieldFormats AS fld	ON	fld.[mapFileFormatsID]	=	jff.[mapFileFormatsID]
		INNER JOIN mapTables AS t			ON	t.[mapTablesID]			=	fld.[mapTablesID]
											AND	t.[ArchiveTableName]	IS	NOT NULL
WHERE	jff.[mapJobsID] = @intJobsID
AND		jff.[Active] = 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END
	

INSERT	INTO #t

SELECT	
		DISTINCT
		t.[HistoryTableName]
FROM	mapJobsFileFormats AS jff
		INNER JOIN mapFieldFormats AS fld	ON	fld.[mapFileFormatsID]	=	jff.[mapFileFormatsID]
		INNER JOIN mapTables AS t			ON	t.[mapTablesID]			=	fld.[mapTablesID]
											AND	t.[HistoryTableName]	IS	NOT NULL
WHERE	jff.[mapJobsID] = @intJobsID
AND		jff.[Active] = 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END
	

/******************************************************************
		mapBusinessRules
*******************************************************************/
INSERT	INTO #t

SELECT	
		DISTINCT
		[SQLorSP]
FROM	mapBusinessRules
WHERE	[mapJobsID] = @intJobsID
AND		[Active] = 1
AND		[SQLorSP] LIKE '%sp_%'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
	

/******************************************************************
		mapJobsRegistry
*******************************************************************/
INSERT	INTO #t

SELECT	
		DISTINCT
		[Value]
FROM	mapJobsRegistry
WHERE	[mapJobsID] = @intJobsID
AND		[Value] IS NOT NULL
AND		[Value] LIKE '%sp_%'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
	

/******************************************************************
		Only keep sp name. Trim off the rest
*******************************************************************/
DECLARE Csr CURSOR FOR

SELECT	DISTINCT
		[ID],
		[Name]
FROM   	#t     
WHERE  	PATINDEX('%EXEC%', [Name]) > 0


DECLARE
	@iID			int,
    @vcName			varchar(255),
    @vcCleanName	varchar(255),
    @iPos			int

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @iID, @vcName

WHILE (@@fetch_status <> -1)
	BEGIN

		IF (@@FETCH_STATUS <> -2)

		BEGIN
			--	Trim off EXEC
			SET @vcCleanName = REPLACE(@vcName, 'EXEC ', '')

			--	Find the space after sp name
			SET @iPos = PATINDEX('% %', @vcCleanName)

			--	Only keep sp name
			SET @vcCleanName = LTRIM(RTRIM(LEFT(@vcCleanName, @iPos)))
			
			--	Update data
			UPDATE	t
			SET		[Name] = @vcCleanName
			FROM	#t AS t
			WHERE	[ID] = @iID
		END

		FETCH NEXT FROM Csr INTO @iID, @vcName
	END


CLOSE Csr
DEALLOCATE Csr


IF @iTest = 1
	BEGIN
		SELECT	*
		FROM	#t
	END
	
	
/******************************************************************
		Get sp & table information
*******************************************************************/
SELECT 	so.name as [Object Name], 
		convert(varchar, so.create_date, 101) as [Object Creation Date]
FROM 	sys.objects so
		INNER JOIN #t AS t on t.[Name]	=	so.[Name]
WHERE 	so.type IN ('p', 'u')
and		so.is_ms_shipped != 1
ORDER BY
		so.type,
		so.name


DROP TABLE #t


RETURN


ERRORHANDLER:
	DROP TABLE #t


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a Problem w/ Error: ' + CAST(@intError AS varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
