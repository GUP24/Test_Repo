/****** Object:  Stored Procedure dbo.sp_update_mapFileLoadLog_FileDateTime    Script Date: 2002-05-03 11:36:55 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapFileLoadLog_FileDateTime]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapFileLoadLog_FileDateTime]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapFileLoadLog_FileDateTime    Script Date: 2002-05-03 11:36:55 AM ******/
create procedure [dbo].[sp_update_mapFileLoadLog_FileDateTime] (@intmapEmployersID	AS int,
								@intmapJobsID		AS int,
								@dtFileDateTime	AS datetime)
																
as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		05/03/2002
** AUTHOR: 			Hung Bui
** PURPOSE: 			To update mapFileLoadLog's FileDateTime for a job
**
** MODIFICATION HISTORY
**
*/

set nocount on

UPDATE  	mfll
SET    		FileDateTime = @dtFileDateTime
FROM		[dbo].[mapFileLoadLog] AS mfll
WHERE  	mapFileLoadLogID = 
		(SELECT    MAX(mapfileloadlogid) 
		FROM       [dbo].[mapFileLoadLog] 
		WHERE      mapJobsID = @intmapJobsID)

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

