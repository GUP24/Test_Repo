/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Brocade    Script Date: 2002-06-06 3:46:49 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP_GetFileName_Brocade]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Brocade]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Brocade    Script Date: 2002-06-06 3:46:49 PM ******/


/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Brocade    Script Date: 4/18/2002 5:07:00 PM ******/
CREATE procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Brocade] (	@intEmployersID AS int, 
																	@intJobsID 		AS int,
																	@vcFileName		AS varchar(255))

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			09/18/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To update mapJobsFTP.GetFileName field so that the Scheduler know which file 
**							to pick up from the FTP server for processing
**
** MODIFICATION HISTORY:
**
*/

set nocount on

DECLARE	@dtFileDate					AS smalldatetime
DECLARE	@intmapJobsFrequencyTypeID 	AS int
DECLARE	@intTablesID 				AS int

DECLARE	@cUnderScore 				AS char(1)	
DECLARE	@cDash		 				AS char(1)	
DECLARE	@cFileExt					AS char(8)	
DECLARE	@cNewDate					AS char(8)	
DECLARE	@cNewFullFileName 			AS varchar(50)

/*
DECLARE	@intEmployersID AS int
DECLARE	@intJobsID 		AS int
DECLARE	@vcFileName 	AS varchar(255)
SELECT 	@intEmployersID = 15
SELECT 	@intJobsID = 223
SELECT 	@vcFileName = 'bc_p01_data'
*/

SET @cUnderScore = '_'
SET @cDash = '-'
SET @cFileExt = '.txt.pgp'

SELECT	@dtFileDate = MAX(CAST(ScheduledDate AS datetime)),
		@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID,
		@intTablesID = TablesID						
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID
GROUP BY
		ScheduledDate, 
		mapJobsFrequencyTypeID,
		TablesID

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

SET @cNewFullFileName = @vcFileName +
					@cUnderScore +
					@cNewDate +
					@cFileExt

-- SELECT @cNewFullFileName


UPDATE	mjq
SET		GetFileName = @cNewFullFileName
FROM	mapJobsFTP AS mjq
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

