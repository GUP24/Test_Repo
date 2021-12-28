/****** Object:  Stored Procedure dbo.sp_get_mapDelimTypesID    Script Date: 2002-05-24 12:09:28 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_mapDelimTypesID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_mapDelimTypesID]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_mapDelimTypesID    Script Date: 2002-05-24 12:09:28 PM ******/
create procedure [dbo].[sp_get_mapDelimTypesID]	(@intmapEmployersID	AS int,
												@intmapJobsID		AS int)
												
as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		05/24/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			To retrieve the delimiter id
**
** MODIFICATION HISTORY
**
*/

set nocount on

SELECT	ISNULL(mapDelimTypesID, 1) AS mapDelimTypesID, ISNULL(PrintHeader, 0) AS PrintHeader
FROM	mapFileCreator
WHERE	mapEmployersID = @intmapEmployersID
AND		mapJobsID = @intmapJobsID

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
