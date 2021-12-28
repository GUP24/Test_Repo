CREATE PROCEDURE stage.sp_br_UpdateCOBRAFlags
								(
								@intEmployersID 				as int, 
								@intJobsID 						as int,
								@varDOTableName					as varchar(200),
								@intCOBRAProducts				as int,
								@varAryCOBRARecordIDFieldNames	as varchar(4000),
								@varErrorFlagFieldName 			as varchar(75) = 'ErrorFlag',
								@intDebugPrint					as int = 0
								)
AS
/******************************************************************
Purpose :	This Proc will load the mapExecuteStatments table on Mapper to update all COBRA records on Campus
			
Inputs  :   @intEmployersID					=	Mapper EmployersID
			@intJobsID						=	Mapper Job ID
			@varDOTableName 				= 	Name of the DataOutTable - ex. DataOutARESC09UnumVoluntaryLife
			@intCOBRAProducts 				= 	# of COBRA products per DOTable Record.
			@varAryCOBRARecordIDFieldNames 	= 	String delimited by "," with COBRA RecordID Field Names
			@varErrorFlagFieldName			=	Field Name containing the ErrorFlag
			@intDebugPrint					=	Set to 1 for Debug Print Only
		
Returns :   None
Authors	:	Richard W Collins		03/16/2006
History:	Richard W Collins		03/16/2006		Created		TD #922 (BAEDI) 
Notes:		
Sample:
DECLARE		@intEmployersID					int
DECLARE		@intJobsID						int
DECLARE 	@varDOTableName					varchar(200)
DECLARE		@intCOBRAProducts				int
DECLARE		@varAryCOBRARecordIDFieldNames	varchar(4000)
DECLARE		@varErrorFlagFieldName			varchar(75)
DECLARE		@intDebugPrint					int
SET 		@intEmployersID					= 	957
SET			@intJobsID 						= 	778
SET			@varDOTableName					= 	'DataOutActivisionC07ADPCOBRAPart'
SET			@intCOBRAProducts				=	5
SET			@varAryCOBRARecordIDFieldNames	= 	'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP'
SET			@varErrorFlagFieldName			=	'ErrorFlag'
SET			@intDebugPrint					=	0
	
exec 		sp_br_UpdateCOBRAFlags 			@intEmployersID, @intJobsID, @varDOTableName, @intCOBRAProducts, @intProducts,
											@varAryCOBRARecordIDFieldNames, @varErrorFlagFieldName, @intDebugPrint
*******************************************************************/
DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE	@varCOBRAProductFieldName	varchar(200)
DECLARE @varSQL						varchar(8000)
DECLARE @intProductCount			int
DECLARE @intCOBRARecordCount		int
DECLARE @intCOBRATotalRecordCount	int
DECLARE @intCOBRACurrentRecordCount	int
DECLARE @intTableRecordID			int
DECLARE @intSendFlag				int
DECLARE @intLSServerAddressesID		int
/*
	DECLARE		@intEmployersID					int
	DECLARE		@intJobsID						int
	DECLARE 	@varDOTableName					varchar(200)
	DECLARE		@intCOBRAProducts				int
	DECLARE		@varAryCOBRARecordIDFieldNames	varchar(4000)
	DECLARE		@varErrorFlagFieldName			varchar(75)
	DECLARE		@intDebugPrint					int
	
	SET 		@intEmployersID					= 	957
	SET			@intJobsID 						= 	778
	SET			@varDOTableName					= 	'DataOutActivisionC07ADPCOBRAPart'
	SET			@intCOBRAProducts				=	5
	SET			@varAryCOBRARecordIDFieldNames	= 	'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP'
	SET			@varErrorFlagFieldName			=	'ErrorFlag'
	SET			@intDebugPrint					=	1
*/
SET NOCOUNT ON
/*************************************************************************
	Get Source Server Address ID for mapExecuteStatements so COBRA records
	will be updated in the correct Campus database
*************************************************************************/
SELECT	@intLSServerAddressesID = mj.[SourceServerAddressID]
FROM	mapJobs mj
WHERE	mj.[mapJobsID] = @intJobsID
/*************************************************************************
	Create a temp table to hold a single Product's COBRA TableRecordIDs
*************************************************************************/
CREATE TABLE #tmpCOBRA
(
	RecordID	int Identity(1,1),
	SendFlag	int,
	COBRAFieldName varchar(200),
	TableRecordID		int
)
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
	Loop through all products 1...n and populate #tmpCOBRA with all
	COBRA records for each product and build mapExecuteStatements 
	for each record
*************************************************************************/
SET @intProductCount = 0
SET	@intCOBRATotalRecordCount = 0
SET @intCOBRARecordCount = 0
WHILE @intProductCount < @intCOBRAProducts
	BEGIN
		SET @intProductCount = @intProductCount + 1
		SET	@varCOBRAProductFieldName = dbo.mapAryValue(@varAryCOBRARecordIDFieldNames, @intProductCount, ',')
		IF (@intDebugPrint = 1)
			PRINT ('Field #' + cast(@intProductCount as varchar) + ' = ' + @varCOBRAProductFieldName)
		
		/*************************************************************************
			Load SendStatusFlag COBRA records into #tmpCOBRA
		*************************************************************************/	
		SET @varSQL = '	INSERT INTO #tmpCOBRA (TableRecordID, SendFlag, COBRAFieldName)
						SELECT ' + @varCOBRAProductFieldName + ', 1, ''' + @varCOBRAProductFieldName + ''' 
					  	FROM   ' + @varDOTableName + ' as t
					  	WHERE	t.[mapJobsID] = ' + cast(@intJobsID as varchar) + '
					  	AND		t.[' + @varErrorFlagFieldName + '] IS NULL
					  	AND		t.[' + @varCOBRAProductFieldName + '] IS NOT NULL '
					  	
		IF (@intDebugPrint = 1)
			PRINT (@varSQL)
		
		EXEC (@varSQL)			  	
			
		/*************************************************************************
			Load Errored SendStatusFlag COBRA records into #tmpCOBRA
		*************************************************************************/	
		SET @varSQL = '	INSERT INTO #tmpCOBRA (TableRecordID, SendFlag, COBRAFieldName)
						SELECT ' + @varCOBRAProductFieldName + ', 2, ''' + @varCOBRAProductFieldName + ''' 
					  	FROM   ' + @varDOTableName + ' as t
					  	WHERE	t.[mapJobsID] = ' + cast(@intJobsID as varchar) + '
					  	AND		t.[' + @varErrorFlagFieldName + '] IS NOT NULL
					  	AND		t.[' + @varCOBRAProductFieldName + '] IS NOT NULL '
					  	
		IF (@intDebugPrint = 1)
			PRINT (@varSQL)
		
		EXEC (@varSQL)			  	
		
		IF (@intDebugPrint = 1)
			BEGIN
				SELECT * FROM #tmpCOBRA
			END
			
		/*************************************************************************
			Populate mapExecuteStatements for a given Product on this COBRA Feed
			based on the records loaded to #tmpCOBRA
		*************************************************************************/	
		SELECT 	@intCOBRACurrentRecordCount = Count(*)
		FROM 	#tmpCOBRA
		
		IF (@intDebugPrint = 1)
			PRINT ('Total COBRA Record Count for ' + @varCOBRAProductFieldName + ' = ' + cast(@intCOBRACurrentRecordCount as varchar))
					
		SET @intCOBRATotalRecordCount = @intCOBRATotalRecordCount + @intCOBRACurrentRecordCount 
		WHILE @intCOBRARecordCount < @intCOBRATotalRecordCount
			BEGIN
				SET @intCOBRARecordCount = @intCOBRARecordCount + 1
				
				SELECT	@intTableRecordID 	= 	TableRecordID,
						@intSendFlag		=	SendFlag
				FROM	#tmpCOBRA t
				WHERE	t.[RecordID] = @intCOBRARecordCount
					
				SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = ' + cast(@intSendFlag as varchar) + ', 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordID as varchar)
				
				IF (@intDebugPrint = 1)
					BEGIN
						PRINT ('Record #' + cast(@intCOBRARecordCount as varchar))				
						PRINT ('INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) ')				
						PRINT ('Values (' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intJobsID as varchar) + ', ' + Cast(@intLSServerAddressesID as varchar) + ', ''' + @varSQL + ''', 0)')				
					END
				ELSE
					BEGIN
						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed)
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END
				
			END -- WHILE @intCOBRARecordCount < @intCOBRATotalRecordCount
			
		
		/*************************************************************************
			Prepare #tmpCOBRA for next product
		*************************************************************************/	
		DELETE FROM #tmpCOBRA 			
		
	END  -- While @intProductCount < @intCOBRAProducts
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
	Insert mapExecuteStatments SQL for Opt-out COBRA Records
*************************************************************************/
SET @varSQL = 	
			'
			UPDATE PDCC 
			SET 	SendStatusFlag = 2, 
					AuditLogonID = -99 
			FROM 	[PersonDependentCobraCoverage] AS PDCC 
					INNER JOIN Options AS O 
						ON 	PDCC.[ProductsID] 	= 	O.[ProductsID]
						AND PDCC.[OptionsID] 	= 	O.[OptionsID]
			WHERE 	PDCC.[SendStatusFlag] = 0 
			AND 	PDCC.[RecordStatusFlag] = 0 
			AND 	O.[OptOutFlag] = 1
			'
IF (@intDebugPrint = 1)
	BEGIN
		PRINT ('Final mapExecuteStatement for OptOut Records')				
		PRINT ('INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) ')				
		PRINT ('Values (' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intJobsID as varchar) + ', ' + Cast(@intLSServerAddressesID as varchar) + ', ''' + @varSQL + ''', 0)')				
	END
ELSE
	BEGIN
		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed)
		Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	END
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
	Clear up 
*************************************************************************/
DROP TABLE #tmpCOBRA
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
RETURN
ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem Creating a #tmp table.'
			WHEN 2 THEN 'Error There was a problem Populating the #DO Table.'
			WHEN 3 THEN 'Error There was a problem Populating the #Active Table.'
			WHEN 4 THEN 'Error There was a problem Populating the #Termed Table.'
			WHEN 5 THEN 'Error There was a problem Updating the Main DOTable.'
			WHEN 6 THEN 'Error There was a problem Dropping a #tmp table.'
			
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
