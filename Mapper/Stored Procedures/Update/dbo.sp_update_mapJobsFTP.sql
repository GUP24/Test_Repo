/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP    Script Date: 2002-06-06 3:46:49 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP    Script Date: 2002-06-06 3:46:49 PM ******/


/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP    Script Date: 4/18/2002 5:07:00 PM ******/
CREATE procedure [dbo].[sp_update_mapJobsFTP] (	@intEmployersID AS int, 
												@intJobsID 		AS int,
												@vcFileName		AS varchar)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			09/05/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To update a record from mapJobsFTP so that Scheduler know which file to pick up 
**							from the FTP server
**
** MODIFICATION HISTORY:
**
*/

set nocount on

DECLARE	@dtFileDate					AS smalldatetime
DECLARE	@intmapJobsFrequencyTypeID 	AS int

DECLARE	@cUnderScore 				AS char(1)	
DECLARE	@cFileExt					AS char(8)	
DECLARE	@cNewDate					AS char(8)	
DECLARE	@cNewFullFileName 			AS varchar(50)


SET @cUnderScore = '_'
SET @cFileExt = '.txt.pgp'

SELECT	@dtFileDate = MAX(CAST(ScheduledDate AS datetime)),
		@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID						
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID
GROUP BY
		ScheduledDate, mapJobsFrequencyTypeID

SELECT	@cNewDate = 
			CASE @intmapJobsFrequencyTypeID
				WHEN 2 THEN CAST(DateAdd(day, 1, @dtFileDate) AS char(8))
				WHEN 3 THEN CAST(DateAdd(day, 7, @dtFileDate) AS char(8))
				WHEN 4 THEN CAST(DateAdd(day, 14, @dtFileDate) AS char(8))
				WHEN 5 THEN CAST(DateAdd(month, 1, @dtFileDate) AS char(8))
				WHEN 6 THEN CAST(DateAdd(day, 15, @dtFileDate) AS char(8))
				WHEN 7 THEN CAST(DateAdd(month, 3, @dtFileDate) AS char(8))
				WHEN 8 THEN CAST(DateAdd(month, 6, @dtFileDate) AS char(8))
				WHEN 9 THEN CAST(DateAdd(month, 12, @dtFileDate) AS char(8))
				ELSE CAST(@dtFileDate AS char(8))
			END

SET @cNewFullFileName = @vcFileName +
					@cUnderScore +
					CAST(YEAR(@cNewDate) AS varchar) +
					RIGHT('0' + CAST(MONTH(@cNewDate) AS varchar), 2) + 
					RIGHT('0' + CAST(DAY(@cNewDate) AS varchar), 2) +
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

