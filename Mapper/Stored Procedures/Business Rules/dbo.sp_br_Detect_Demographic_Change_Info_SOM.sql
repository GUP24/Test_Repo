CREATE PROCEDURE stage.sp_br_Detect_Demographic_Change_Info_SOM
	(
		@intEmployersID	as 	int,
		@intJobsID 		as 	int,
		@vcTableName	as	varchar(255)
	)


AS

/******************************************************************
Purpose :	This Proc will detect changes between 2 Demographic feed

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		04/13/2006

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

EXEC	sp_br_Detect_Demographic_Change_Info_SOM	nnn, nnn
*******************************************************************/

DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@intmapFileLoadLogID	int
DECLARE	@intPrevLoadLogID		int
DECLARE	@intmaxFileLoadLogID	int
DECLARE	@intDeleteLoadLogID		int

DECLARE	@vcArchiveHistoryTN		varchar(255)

DECLARE @SQL 					varchar(1000)
DECLARE @SQL1 					nvarchar(1000)
DECLARE @paramdef 				nvarchar(1000)


/*
DECLARE	@intEmployersID 		as 	int,
		@intJobsID 				as 	int,
		@vcTableName			as	varchar(255)

SELECT	@intEmployersID 		=	86, 
		@intJobsID 				=	838,
		@vcTableName			=	'DataInStateofMichiganEM'
*/


IF @vcTableName IS NULL OR LEN(LTRIM(RTRIM(@vcTableName))) = 0
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

	
/******************************************************************
		Get current mapFileLoadLogID from DataIn table
*******************************************************************/
SET @SQL =  
	'
	SELECT 	DISTINCT
			@intmapFileLoadLogID 	= 	[mapFileLoadLogID]
	FROM	' + @vcTableName + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	'

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @intmapFileLoadLogID int OUTPUT'

Exec sp_executesql @SQL1, @paramdef, @intmapFileLoadLogID Output


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


IF @intmapFileLoadLogID IS NULL OR @intmapFileLoadLogID = 0 
	RETURN


/******************************************************************
		Assummed that the History table is 'Archive' + @vcTableName + 'History'
*******************************************************************/
SET @vcArchiveHistoryTN = 'Archive' + @vcTableName + 'History'


/******************************************************************
		If maxloadlogid = loadlogid, the data has already
		been processed.
*******************************************************************/
SET @SQL =  
	'
	SELECT @intmaxFileLoadLogID =	max([mapFileLoadLogID])
	FROM	' + @vcArchiveHistoryTN + ''

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @intmaxFileLoadLogID int OUTPUT'

Exec sp_executesql @SQL1, @paramdef, @intmaxFileLoadLogID Output

IF @intmaxFileLoadLogID = @intmapFileLoadLogID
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
	FROM	' + @vcArchiveHistoryTN + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[mapFileLoadLogID] < ' + CAST(@intmapFileLoadLogID AS varchar) + '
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
		Archive current load data
		DataIn	-->	ArchiveDataIn	-->	ArchiveDataInHistory
*******************************************************************/
EXEC	[dbo].[sp_br_ArchiveDataOut]	@intEmployersID 			=	@intEmployersID, 
										@intJobsID 					=	@intJobsID,
										@intTestMode 				=	0,
										@intLogHistory				= 	1,
										@intLogErrorsToArchive		= 	0,
										@intPrintSQLOnly 			= 	0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		Restore data from previous load to Archive table
		ArchiveDataInHistory	-->	ArchiveDataIn	
*******************************************************************/
EXEC	[dbo].[sp_br_Restore_ArchiveData]	@intJobsID 				=	@intJobsID,
											@intmapFileLoadLogID	=	@intPrevLoadLogID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


IF ISNULL(@intPrevLoadLogID, 0) = 0 
	BEGIN
		EXEC	[dbo].[sp_Change_Mark_New_Records] 	@mapEmployersId 	=	@intEmployersID,
													@mapJobsId 			=	@intJobsID,
													@vcAdditionalClause	= 	'',
													@intAddBackTerm		= 	0,
													@intAddBackChange	= 	0,
													@varMapperID		= 	'EMPLOYEEID',
													@intPrintSQLOnly	= 	0
		
		
		RETURN
	END


/******************************************************************
		UsePreviousBASEPAYRATE
*******************************************************************/
DECLARE	@vcUsePreviousBASEPAYRATE	varchar(255)


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'UsePreviousBASEPAYRATE', @vcUsePreviousBASEPAYRATE OUTPUT

IF ISNULL(@vcUsePreviousBASEPAYRATE, '0') = '1'
	BEGIN
		SET @SQL =  
			'
			UPDATE	DI
			SET		[BASEPAYRATE]	=	ADI.[BASEPAYRATE]
			FROM	' + @vcTableName + ' AS DI
					INNER JOIN Archive' + @vcTableName + ' AS ADI	ON	ADI.[mapJobsID]		=	DI.[mapJobsID]
																	AND	ADI.[EMPLOYEEID]	=	DI.[EMPLOYEEID]
			WHERE	DI.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			'

		SET @SQL1 = N'' + ltrim(@SQL)+''


		EXEC sp_executesql @SQL1
	

		IF @@ERROR !=0
			BEGIN
				SET @intError = 9

				GOTO ERRORHANDLER
			END
	END
	
	
/******************************************************************
		Compare data from previous load to current load
		Mark ActionFlag w/ N == New & C == Change
*******************************************************************/
EXEC	[dbo].[sp_Change_Mark_New_Records] 	@mapEmployersId 	=	@intEmployersID,
											@mapJobsId 			=	@intJobsID,
											@vcAdditionalClause	= 	'',
											@intAddBackTerm		= 	0,
											@intAddBackChange	= 	0,
											@varMapperID		= 	'EMPLOYEEID',
											@intPrintSQLOnly	= 	0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/******************************************************************
		Delete non change data from DataIn table
*******************************************************************/
SET @SQL =  
	'
	DELETE
	FROM	' + @vcTableName + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[ActionFlag] IS NULL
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
EXEC	[dbo].[sp_br_Restore_ArchiveData]	@intJobsID 				=	@intJobsID,
											@intmapFileLoadLogID	=	@intmapFileLoadLogID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update BASEPAYRATE w/ new value
*******************************************************************/
IF ISNULL(@vcUsePreviousBASEPAYRATE, '0') = '1'
	BEGIN
		SET @SQL =  
			'
			UPDATE	DI
			SET		[BASEPAYRATE]	=	ADI.[BASEPAYRATE]
			FROM	' + @vcTableName + ' AS DI
					INNER JOIN Archive' + @vcTableName + ' AS ADI	ON	ADI.[mapJobsID]		=	DI.[mapJobsID]
																	AND	ADI.[EMPLOYEEID]	=	DI.[EMPLOYEEID]
			WHERE	DI.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			'

		SET @SQL1 = N'' + ltrim(@SQL)+''


		EXEC sp_executesql @SQL1
	

		IF @@ERROR !=0
			BEGIN
				SET @intError = 10

				GOTO ERRORHANDLER
			END
	END
	
	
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
	FROM	' + @vcArchiveHistoryTN + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		[mapFileLoadLogID] < ' + CAST(@intDeleteLoadLogID AS varchar)

Set @SQL1 = N'' + ltrim(@SQL)+''

Exec sp_executesql @SQL1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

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
			WHEN 9 	THEN 'Error! UsePreviousBASEPAYRATE.'
			WHEN 10 THEN 'Error! Update BASEPAYRATE w/ new value.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
