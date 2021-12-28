if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP_for_Russell]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP_for_Russell]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE procedure [dbo].[sp_update_mapJobsFTP_for_Russell] 
	(	
		@intJobsID 	AS int
	)

as

BEGIN
	/*
	** PRODUCTION DATE:
	**
	** CREATION DATE:			09/27/2006
	** AUTHOR: 					Thuy Bui
	** PURPOSE: 				To update a record from mapJobsQueue for Russell so that
	**							Scheduler know which file to pick up from the FTP server
	**
	** MODIFICATION HISTORY:
	**
	*/

	set nocount on

	DECLARE	@dtFileDate					AS smalldatetime
	DECLARE	@intmapJobsFrequencyTypeID 	AS int
	DECLARE	@intTablesID 				AS int

	DECLARE	@cFileName					AS char(12)	
	DECLARE	@cFileExt					AS char(8)	
	DECLARE	@cNewDate					AS char(8)	
	DECLARE	@cNewFullFileName 			AS varchar(50)

	DECLARE	@intError				int
	DECLARE	@varMessage				varchar(255)
	DECLARE	@varSPName				varchar(50)
	DECLARE @varStoredProc			varchar(200)
	DECLARE @varLogMsg				varchar(200)
	DECLARE	@intLogLoadID			int

	/*
	DECLARE	@intJobsID 	AS int

	SELECT 	@intJobsID 	= 937
	*/

	SET @cFileName = 'russell_H01_'
	SET @cFileExt = '.txt.pgp'
	SET	@intLogLoadID = -1

	SET @varLogMsg = '@dtFileDate'

	SELECT	@dtFileDate = MAX(CAST(ScheduledDate AS datetime))
	FROM	mapJobsQueue
	WHERE	mapJobsID = @intJobsID

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	SET @varLogMsg = '@intmapJobsFrequencyTypeID'

	SELECT	@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID						
	FROM	mapJobsQueue
	WHERE	mapJobsID = @intJobsID
	AND		CAST(ScheduledDate AS datetime) = @dtFileDate

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	SET @varLogMsg = '@cNewDate'

	SELECT	@cNewDate = 
				CASE @intmapJobsFrequencyTypeID
					WHEN 2 THEN CONVERT(char(8), DateAdd(day, 1, @dtFileDate), 112)
					WHEN 3 THEN CONVERT(char(8), DateAdd(day, 7, @dtFileDate), 112)
					WHEN 4 THEN CONVERT(char(8), DateAdd(day, 14, @dtFileDate), 112)
					WHEN 5 THEN CONVERT(char(8), DateAdd(month, 1, @dtFileDate), 112)
					WHEN 6 THEN CONVERT(char(8), DateAdd(day, 15, @dtFileDate), 112)
					WHEN 7 THEN CONVERT(char(8), DateAdd(month, 3, @dtFileDate), 112)
					WHEN 8 THEN CONVERT(char(8), DateAdd(month, 6, @dtFileDate), 112)
					WHEN 9 THEN CONVERT(char(8), DateAdd(month, 12, @dtFileDate), 112)
					WHEN 10 THEN 
						-- The dates are in the table
						(
						SELECT 	TOP 1 
								CONVERT(char(8), CAST(SendDate AS smalldatetime), 112)
						FROM 	mapJobsSendDate
						WHERE	TablesID = @intTablesID
						AND		CAST(SendDate AS smalldatetime) >= GETDATE()
						ORDER BY
								CAST(SendDate AS smalldatetime) 
						)
					ELSE CONVERT(char(8), @dtFileDate, 112)
				END

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	SET @varLogMsg = '@cNewFullFileName'

	SET @cNewFullFileName = @cFileName +
							@cNewDate +
							@cFileExt

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	-- SELECT @cNewFullFileName


	SET @varLogMsg = 'GetFileName'

	UPDATE	mjq
	SET		GetFileName = @cNewFullFileName
	FROM	mapJobsFTP AS mjq
	WHERE	mapJobsID = @intJobsID
	AND		GetFileName IS NOT NULL

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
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
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	RAISERROR(@varMessage, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

