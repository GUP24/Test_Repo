/****** Object:  Stored Procedure dbo.sp_get_FieldFormats_For_Job    Script Date: 2002-05-13 3:23:37 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_FieldFormats_For_Job]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_FieldFormats_For_Job]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_FieldFormats_For_Job    Script Date: 2002-05-13 3:23:37 PM ******/
create procedure [dbo].[sp_get_FieldFormats_For_Job](	@intmapEmployersID 	AS int,
														@intmapJobsID		AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		04/25/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			To retrieve all field formats used for a particular job
**
** MODIFICATION HISTORY
**
*/

SELECT	mt.TableName, mrt.RecordType, mff.*
FROM	mapJobsFileFormats AS mjff
			INNER JOIN mapFieldFormats AS mff ON mff.mapFileFormatsID = mjff.mapFileFormatsID
			INNER JOIN mapTables AS mt ON mt.mapTablesID = mff.mapTablesID
			INNER JOIN mapRecordTypes AS mrt ON mrt.mapRecordTypesID = mt.mapRecordTypesID
WHERE	mapJobsID = @intmapJobsID
AND		mjff.Active = 1
AND		mff.FileActive = 1
AND		mff.TableActive = 1

ORDER BY
		mt.TableName,
		FieldOrder

END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

