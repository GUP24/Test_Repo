CREATE PROCEDURE stage.sp_br_Detect_Demographic_Change_Info_BAFF
	(
		@intEmployersID					as 	int,
		@intJobsID 						as 	int,
		@intFileLoadLogID				as 	int,
		@intTestMode					as 	int,
		@vcSourceInTableName			as	varchar(255),
		@vcTableName					as	varchar(255),
		@vcArchiveTableName				as	varchar(255),
		@vcArchiveHistoryTableName		as	varchar(255),
		@vcMapperID						as 	varchar(50) = 'SSN'
	)


AS

/******************************************************************
Purpose :	This Proc will detect changes between (2) Demographic feeds Tables
			1. An Archive Data Table
			2. An Archive History Data Table
			
			Using a mapFileLoadLogID provided to gather data from the History Table
			and a Source InTable 
			

Inputs  :   EmployersID
			JobID
			SourceInTableName 		- Table data is loaded into, for BAFF this could be BAFFInEmployees
			TableName 				- Table used to store original data and compared against archive
			ArchiveTableName 		- Data from previous run
			ArchiveHistoryTableName - History of previous runs
		
Returns :   None

Authors	:	Richard W Collins		02/12/2007	TD #2151 (BAEDI) and ITG #48162

History:	Richard W Collins		12/24/2008	TD #3337 (BAEDI) and ITG #95144
			Rearranged coding to allow for archival of change flag

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

EXEC	sp_br_Detect_Demographic_Change_Info_BAFF	nnn, nnn
*******************************************************************/

DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@intmapFileLoadLogID	int
DECLARE	@intPrevLoadLogID		int
DECLARE	@intmaxFileLoadLogID	int
DECLARE	@intDeleteLoadLogID		int
DECLARE @intLogHistory			int 

DECLARE @SQL 					varchar(1000)
DECLARE @SQL1 					nvarchar(1000)
DECLARE @paramdef 				nvarchar(1000)


/*
DECLARE	@intEmployersID 				int,
		@intJobsID 						int,
		@intFileLoadLogID				int, 
		@intTestMode					int,
		@vcSourceInTableName			varchar(255),
		@vcTableName					varchar(255),
		@vcArchiveTableName				varchar(255),
		@vcArchiveHistoryTableName		varchar(255),
		@vcMapperID						varchar(50)

SELECT	@intEmployersID 				=	xx, 
		@intJobsID 						=	xxx,
		@intFileLoadLogID				=	xxxxx,
		@intTestMode					=	0
		@vcSourceInTableName			=	'BAFFInEmployees',
		@vcTableName					=	'DataInBAFFEmployees',
		@vcArchiveTableName				=	'ArchiveDataInBAFFEmployees',
		@vcArchiveHistoryTableName		=	'ArchiveDataInBAFFEmployeesHistory',
		@vcMapperID						=	'SSN'
*/


IF @vcTableName IS NULL OR LEN(LTRIM(RTRIM(@vcTableName))) = 0
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END



/******************************************************************
		If maxloadlogid = loadlogid, the data has already
		been processed.
*******************************************************************/
SET @SQL =  
	'
	SELECT @intmaxFileLoadLogID =	max([mapFileLoadLogID])
	FROM	' + @vcArchiveHistoryTableName + ''

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @intmaxFileLoadLogID int OUTPUT'

Exec sp_executesql @SQL1, @paramdef, @intmaxFileLoadLogID Output

IF @intmaxFileLoadLogID = @intFileLoadLogID
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/******************************************************************
		Get previous mapFileLoadLogID
*******************************************************************/
SET @SQL =  
	'
	SELECT 	TOP 1 
			@intPrevLoadLogID 	= 	[mapFileLoadLogID]
	FROM	' + @vcArchiveHistoryTableName + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[mapFileLoadLogID] < ' + CAST(@intFileLoadLogID AS varchar) + '
	ORDER BY
			[mapFileLoadLogID] DESC
	'

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @intPrevLoadLogID int OUTPUT'

Exec sp_executesql @SQL1, @paramdef, @intPrevLoadLogID Output


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Clear Data In Table fopr Job
*******************************************************************/
SET @SQL =  
	'
	DELETE FROM ' + @vcTableName + '
	WHERE mapJobsID = ' + Cast(@intJobsID as varchar)

Set @SQL1 = N'' + ltrim(@SQL)+''

Exec sp_executesql @SQL1


/******************************************************************
		Clear Archive Data In Table for Job
*******************************************************************/
SET @SQL =  
	'
	DELETE FROM ' + @vcArchiveTableName + '
	WHERE mapJobsID = ' + Cast(@intJobsID as varchar)

Set @SQL1 = N'' + ltrim(@SQL)+''

Exec sp_executesql @SQL1


/******************************************************************
		Insert data from Source Inbound to Comparison Table
*******************************************************************/
SET @SQL =  
	'
	INSERT INTO ' + @vcTableName + '
	SELECT * FROM ' + @vcSourceInTableName + '
	WHERE mapJobsID = ' + Cast(@intJobsID as varchar)


Set @SQL1 = N'' + ltrim(@SQL)+''

Exec sp_executesql @SQL1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


IF(@intTestMode = 1)
	SET @intLogHistory = 0
ELSE
	SET @intLogHistory = 1
	




/******************************************************************
		Restore data from previous load to Archive table
		ArchiveDataInHistory	-->	ArchiveDataIn	
*******************************************************************/
EXEC	[dbo].[sp_br_Restore_DataFromArchive]	@intJobsID 					=	@intJobsID,
												@intmapFileLoadLogID		=	@intPrevLoadLogID,
												@vcArchiveTableName			=	@vcArchiveTableName,
												@vcArchiveHistoryTableName	=	@vcArchiveHistoryTableName


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END

/*
IF ISNULL(@intPrevLoadLogID, 0) = 0 
	BEGIN
		EXEC	[dbo].[sp_Change_Mark_New_Records_Custom] 	@intEmployersID 		=	@intEmployersID,
															@intJobsID 				=	@intJobsID,
															@varTableName			=	@vcTableName,
															@varArchiveTableName	=	@vcArchiveTableName,
															@varAdditionalClause		= 	'',
															@intAddBackTerm			= 	0,
															@intAddBackChange		= 	0,
															@varMapperID			= 	@vcMapperID,
															@intPrintSQLOnly		= 	0
	*/														
		/******************************************************************
				Restore data from current load to Archive table
				ArchiveDataInHistory	-->	ArchiveDataIn	
		*******************************************************************/
/*
		EXEC	[dbo].[sp_br_Restore_DataFromArchive]	@intJobsID 					=	@intJobsID,
														@intmapFileLoadLogID		=	@intFileLoadLogID,
														@vcArchiveTableName			=	@vcArchiveTableName,
														@vcArchiveHistoryTableName	=	@vcArchiveHistoryTableName															

		RETURN
*/
--	END


/******************************************************************
		Compare data from previous load to current load
		Mark ActionFlag w/ N == New & C == Change
*******************************************************************/
EXEC	[dbo].[sp_Change_Mark_New_Records_Custom] 	@intEmployersID 		=	@intEmployersID,
													@intJobsID 				=	@intJobsID,
													@varTableName			=	@vcTableName,
													@varArchiveTableName	=	@vcArchiveTableName,
													@varAdditionalClause		= 	'',
													@intAddBackTerm			= 	0,
													@intAddBackChange		= 	0,
													@varMapperID			= 	@vcMapperID,
													@intPrintSQLOnly		= 	0



/******************************************************************
		Archive current load data
		DataIn	-->	ArchiveDataIn	-->	ArchiveDataInHistory
*******************************************************************/
EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	@vcTableName,
											@varArchiveTableName			=	@vcArchiveTableName,
											@varArchiveHistoryTableName		=	@vcArchiveHistoryTableName,
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	@intLogHistory,
											@intLogErrorsToArchive			= 	0,
											@intPrintSQLOnly 				= 	0


/******************************************************************
		Delete non change data from Source DataIn table
*******************************************************************/
SET @SQL =  
	'
	DELETE  SD
	FROM	' + @vcSourceInTableName + ' as SD
			INNER JOIN ' + @vcTableName + ' as DI
				ON SD.[RecordID] = DI.[RecordID]
				AND SD.[mapJobsID] = DI.[mapJobsID]
	WHERE	DI.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		DI.[ActionFlag] IS NULL
	'

SET @SQL1 = N'' + ltrim(@SQL)+''


EXEC sp_executesql @SQL1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		Restore data from current load to Archive table
		ArchiveDataInHistory	-->	ArchiveDataIn	
*******************************************************************/
/*
EXEC	[dbo].[sp_br_Restore_DataFromArchive]	@intJobsID 					=	@intJobsID,
												@intmapFileLoadLogID		=	@intFileLoadLogID,
												@vcArchiveTableName			=	@vcArchiveTableName,
												@vcArchiveHistoryTableName	=	@vcArchiveHistoryTableName


*/
	
/******************************************************************
	Delete from archive history loadlogid prior to 6 months (180 days)
*******************************************************************/
SELECT 	@intDeleteLoadLogID = max(mapFileLoadLogID)
FROM  	dbo.mapFileLoadLog
WHERE 	mapJobsID = @intJobsID
AND 	loaddatetime < getdate() - 180

SET @SQL =  
	'
	DELETE
	FROM	' + @vcArchiveHistoryTableName + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[mapFileLoadLogID] < ' + CAST(@intDeleteLoadLogID AS varchar)

Set @SQL1 = N'' + ltrim(@SQL)+''

Exec sp_executesql @SQL1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! Invalid @vcTableName'
			WHEN 2 	THEN 'Error! Get previous mapFileLoadLogID.'
			WHEN 3 	THEN 'Error! Archive current load data.'
			WHEN 4 	THEN 'Error! Restore data from previous load to Archive table.'
			WHEN 5 	THEN 'Error! Compare data from previous load to current load.'
			WHEN 6 	THEN 'Error! Delete non change data from DataIn table.'
			WHEN 7 	THEN 'Error! Restore data from current load to Archive table.'
			WHEN 8 	THEN 'Error! Get current mapFileLoadLogID.'
			WHEN 9 	THEN 'Error! Delete old History data from ' + @vcArchiveHistoryTableName + ' table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
