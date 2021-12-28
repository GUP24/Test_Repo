CREATE PROCEDURE stage.sp_get_mapFileCreator_Distinct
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

go
dba.stagetodbo
go
