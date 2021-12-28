/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA    Script Date: 2002-06-06 3:46:49 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA    Script Date: 2002-06-06 3:46:49 PM ******/


/****** Object:  Stored Procedure dbo.sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA    Script Date: 4/18/2002 5:07:00 PM ******/
CREATE procedure [dbo].[sp_update_mapJobsFTP_GetFileName_Sapient_C02_BCBSMA] (	@intEmployersID AS int, 
																				@intJobsID 		AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			01/31/2003
** AUTHOR: 					Hung Bui
** PURPOSE: 				To update mapJobsFTP.GetFileName field so that the Scheduler know which file 
**							to pick up from the FTP server for processing
**
** MODIFICATION HISTORY:	
**
*/

set nocount on

DECLARE	@intJobID	AS int

DECLARE	@vcDate		AS varchar(25)	

/*
DECLARE	@intEmployersID AS int
DECLARE	@intJobsID 		AS int
SELECT 	@intEmployersID = 18
SELECT 	@intJobsID 		= 133
*/

SET @intJobID = 228

-- Get current FileName that was sent to Lou
SELECT	@vcDate = FileName
FROM	mapFileCreator
WHERE	mapJobsID = @intJobID


-- Update this job to the same file name
UPDATE	FC
SET		FileName = @vcDate
FROM	mapFileCreator AS FC
WHERE	mapJobsID = @intJobsID


UPDATE	ftp
SET		GetFileName = LEFT(GetFileName, CHARINDEX('_', GetFileName, 1)) + @vcDate + RIGHT(GetFileName, 4)
FROM	mapJobsFTP AS ftp
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


UPDATE	mfll
SET		FileName = LEFT(FileName, CHARINDEX('_', FileName, 1)) + @vcDate 
FROM	mapFileLoadLocations AS mfll
WHERE	mapJobsID = @intJobsID
AND		FileName IS NOT NULL


END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

