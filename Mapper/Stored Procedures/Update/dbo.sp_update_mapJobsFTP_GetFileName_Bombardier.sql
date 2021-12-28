/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Bombardier    Script Date: 2002-06-06 3:46:49 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP_GetFileName_Bombardier]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Bombardier]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Bombardier    Script Date: 2002-06-06 3:46:49 PM ******/


/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Bombardier    Script Date: 4/18/2002 5:07:00 PM ******/
CREATE procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Bombardier] (	@intEmployersID AS int, 
																		@intJobsID 		AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			01/21/2003
** AUTHOR: 					Hung Bui
** PURPOSE: 				To update mapJobsFTP.GetFileName field so that the Scheduler know which file 
**							to pick up from the FTP server for processing
**
** MODIFICATION HISTORY:	Thuy Bui	07/22/2004	Will not update file load location file name
**
*/

set nocount on

DECLARE	@dtFileDate					AS smalldatetime
DECLARE	@intmapJobsFrequencyTypeID 	AS int
DECLARE	@intTablesID 				AS int

DECLARE	@cNewDate					AS char(8)	

/*
DECLARE	@intEmployersID AS int
DECLARE	@intJobsID 		AS int
SELECT 	@intEmployersID = 28
SELECT 	@intJobsID 		= 324
*/


-- Ex: 01212003_bombardier_h01data_dallas.xls


SELECT	@dtFileDate = MAX(CAST(ScheduledDate AS datetime))
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID


SELECT	@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID,
		@intTablesID = TablesID						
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

UPDATE	ftp
SET		GetFileName = SUBSTRING(@cNewDate, 5, 4) + LEFT(@cNewDate, 4) + SUBSTRING(GetFileName, 9, LEN(GetFileName) - LEN(@cNewDate))
FROM	mapJobsFTP AS ftp
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


/*
UPDATE	mfll
SET		FileName = SUBSTRING(@cNewDate, 5, 4) + LEFT(@cNewDate, 4) + SUBSTRING(FileName, 9, LEN(FileName) - LEN(@cNewDate))
FROM	mapFileLoadLocations AS mfll
WHERE	mapJobsID = @intJobsID
AND		FileName IS NOT NULL
*/


END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

