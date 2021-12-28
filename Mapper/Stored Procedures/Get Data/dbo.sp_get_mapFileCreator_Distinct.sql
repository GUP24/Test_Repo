/****** Object:  Stored Procedure dbo.sp_get_mapFileCreator_Distinct    Script Date: 2002-06-05 3:36:58 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_mapFileCreator_Distinct]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_mapFileCreator_Distinct]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_mapFileCreator_Distinct    Script Date: 2002-06-05 3:36:58 PM ******/


/****** Object:  Stored Procedure dbo.sp_get_mapFileCreator_Distinct    Script Date: 3/15/2002 1:30:17 PM ******/
CREATE PROCEDURE [dbo].[sp_get_mapFileCreator_Distinct]
							@iEmpID	int,
							@iJobID	int

AS

SET NOCOUNT ON

SELECT	Distinct 
		FileDirectory, 
		ISNULL(FileNamePrefix, '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName], 
		EncryptFile, 
		mjf.*

FROM	mapFileCreator AS mfc
		LEFT JOIN mapJobsFTP AS mjf 
			ON 	mjf.mapJobsID = mfc.mapJobsID
			AND mjf.mapJobsFTPID = mfc.mapJobsFTPID
WHERE	mfc.mapJobsID = @iJobID

UNION

SELECT	Distinct 
		FileDirectory, 
		ISNULL(FileNamePrefix, '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName], 
		EncryptFile, 
		mjf.*
FROM	mapErrorReport AS mer
		LEFT JOIN mapJobsFTP AS mjf 
			ON 	mjf.mapJobsID = mer.mapJobsID
			AND mjf.mapJobsFTPID = mer.mapJobsFTPID
WHERE	mer.mapJobsID = @iJobID


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

