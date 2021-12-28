/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_for_Ptek_P01    Script Date: 2002-06-06 3:46:49 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP_for_Ptek_P01]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP_for_Ptek_P01]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_for_Ptek_P01    Script Date: 2002-06-06 3:46:49 PM ******/


/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_for_Ptek_P01    Script Date: 4/18/2002 5:07:00 PM ******/
CREATE procedure [dbo].[sp_update_mapJobsFTP_for_Ptek_P01] (	@intEmployersID AS int, 
																@intJobsID 		AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/06/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To update a record from mapJobsQueue for Precept DI job 216 so that
**							Scheduler know which file to pick up from the FTP server
**
** MODIFICATION HISTORY:	06/06/2002		HTB		CREATED
**							06/26/2002		HTB		MODIFIED	"CAST(ScheduledDate AS datetime) = @dtFileDate"
**
*/

set nocount on

DECLARE	@intmapJobsFrequencyTypeID 	AS int
DECLARE	@dtFileDate					AS smalldatetime
DECLARE	@intTablesID 				AS int

DECLARE	@cFileName					AS char(4)	
DECLARE	@cUnderScore 				AS char(1)	
DECLARE	@cFileExt					AS char(4)	
DECLARE	@cNewDate					AS char(8)	

DECLARE	@cFMTDate 					AS varchar(8)

/*
	DECLARE	@intEmployersID	int
	DECLARE	@intJobsID		int

	SET	@intEmployersID		= 1
	SET	@intJobsID			= 17
*/

SET @cFileName = 'Ptek'
SET @cUnderScore = '_'
SET @cFileExt = '.xls'

SELECT	@dtFileDate = MAX(CAST(ScheduledDate AS datetime))
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID

SELECT	@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID						
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID
AND		CAST(ScheduledDate AS datetime) = @dtFileDate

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

SET @cFMTDate = @cNewDate


UPDATE	mfll
SET		FileName = @cFileName + @cFMTDate + SUBSTRING(FileName, 13, 8)
FROM	mapFileLoadLocations AS mfll
WHERE	mapJobsID = @intJobsID
AND		FileName IS NOT NULL


UPDATE	mjf
SET		GetFileName = @cFileName + @cFMTDate + SUBSTRING(GetFileName, 13, 12)
FROM	mapJobsFTP AS mjf
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

