SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_mapJobsPrefs_info    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_mapJobsPrefs_info]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_mapJobsPrefs_info]
GO

CREATE PROCEDURE [dbo].[sp_get_mapJobsPrefs_info]
	@iJobID	int

AS

SELECT	*

FROM		mapJobsPrefs

WHERE	mapJobsID = @iJobID

RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

