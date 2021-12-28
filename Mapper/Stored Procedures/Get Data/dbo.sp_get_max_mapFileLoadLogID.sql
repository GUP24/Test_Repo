/****** Object:  Stored Procedure dbo.sp_get_max_mapFileLoadLogID    Script Date: 2002-09-25 4:14:50 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_max_mapFileLoadLogID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_max_mapFileLoadLogID]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_mapFileLoadLogID    Script Date: 2002-09-25 4:14:50 PM ******/

/****** Object:  Stored Procedure dbo.sp_get_max_mapFileLoadLogID    Script Date: 2002-05-16 12:04:37 PM ******/
create procedure [dbo].[sp_get_max_mapFileLoadLogID] (@intmapJobsID	AS int)
											
as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		05/16/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			To get the max mapFileLoadLogID for a job.
**
** MODIFICATION HISTORY
**
*/

set nocount on

SELECT	TOP 1 *
FROM	mapFileLoadLog
WHERE	mapJobsID = @intmapJobsID
ORDER BY
		FileDateTime DESC

END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

