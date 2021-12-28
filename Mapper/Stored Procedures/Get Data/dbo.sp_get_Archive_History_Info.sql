CREATE PROCEDURE stage.sp_get_Archive_History_Info
	(
		@intJobsID 	AS int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			03/03/2005

History:	Richard W Collins	12/28/2007	TD #2722 - Added NextYearFlag to Restore archive grid

Notes:		

Sample:

exec 	sp_get_Archive_History_Info	211
*******************************************************************/

-- Stops the message indicating the number of rows affected by a Transact-SQL statement from being returned as part of the results.
SET NOCOUNT ON

-- When SET XACT_ABORT is ON, if a Transact-SQL statement raises a run-time error, the entire transaction is terminated and rolled back.
SET XACT_ABORT ON

-- OFF, no warning is issued.
SET ANSI_WARNINGS OFF


DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcHistory		varchar(75)

DECLARE	@vcSQL			varchar(4000)


/*
DECLARE	@intJobsID 	AS int

SET		@intJobsID 	= xxx
*/


IF @intJobsID IS NULL
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

DECLARE	@vcDirection	AS varchar(50)

SELECT	@vcDirection	=	Direction
FROM	mapJobs
WHERE	[mapJobsID]		=	@intJobsID


IF UPPER(ISNULL(@vcDirection, '')) = 'IN'
	RETURN
	
	
SELECT	
		TOP 1
		@vcHistory = T.[HistoryTableName]
FROM	mapJobsFileFormats AS FF
		INNER JOIN mapFieldFormats 	AS 	Fld		ON	Fld.[mapFileFormatsID]	=	FF.[mapFileFormatsID]
		INNER JOIN mapTables		AS	T		ON	T.[mapTablesID]			=	Fld.[mapTablesID]
												AND	(
														T.[HistoryTableName]	NOT LIKE '%Header%' AND
														T.[HistoryTableName]	NOT LIKE '%Trailer%' 
													)
WHERE	FF.[mapJobsID] = @intJobsID


IF @@ERROR != 0 OR @@ROWCOUNT = 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


SET	@vcSQL = 
	'
	SELECT
			DISTINCT
			tn.[mapFileLoadLogID],
			mfll.[CompletedDateTime],
			mjl.[NextYearMode] as NY
	FROM	' + @vcHistory + ' AS tn
			LEFT JOIN mapFileLoadLog AS mfll 	ON 	mfll.[mapFileLoadLogID] = tn.[mapFileLoadLogID]
			LEFT JOIN mapJobsLog mjl ON mjl.mapJobsID = mfll.mapJobsID
									 AND mjl.mapFileLoadLogID = mfll.mapFileLoadLogID
	WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	ORDER BY
			tn.[mapFileLoadLogID]
	'
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


-- OFF, no warning is issued.
SET ANSI_WARNINGS ON


RETURN


ERRORHANDLER:
	-- OFF, no warning is issued.
	SET ANSI_WARNINGS ON

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! @intJobsID can not be NULL.'
			WHEN 2 THEN 'Error! There was a Problem getting HistoryTableName.'
			WHEN 3 THEN 'Error! There was a Problem getting mapFileLoadLogID.'
			ELSE		'Encountered Unknown error!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
