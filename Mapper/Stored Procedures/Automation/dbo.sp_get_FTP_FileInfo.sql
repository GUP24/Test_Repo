CREATE PROCEDURE stage.sp_get_FTP_FileInfo
							@iEmpID	int,
							@iJobID	int

AS

SET NOCOUNT ON

/*
DECLARE @iEmpID int
DECLARE @iJobID int

SET		@iEmpID = xxx
SET		@iJobID = xxx

EXEC sp_get_FTP_FileInfo	@iEmpID, @iJobID
*/

IF (@iEmpID < 0 OR @iJobID < 0)
	BEGIN
		SELECT	DISTINCT
				[FileDirectory],
				ISNULL([FileNamePrefix], '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName],
				[EncryptFile],
				FC.[mapJobFileCompressionID],
				FC.[mapJobsEncryptionTypeID],
				mjf.*
		FROM	mapFileCreator AS mfc
				LEFT JOIN mapJobFileCompressionFileCreator AS FCFC
					ON 	FCFC.[mapFileCreatorID] = mfc.[mapFileCreatorID]
				LEFT JOIN mapJobFileCompression AS FC
					ON 	FC.[mapJobFileCompressionID] = FCFC.[mapJobFileCompressionID]
				INNER JOIN mapJobsFTP AS mjf
					ON 	mjf.[mapJobsID] = mfc.[mapJobsID]
					AND mjf.[mapJobsFTPID] = mfc.[mapJobsFTPID]
				INNER JOIN mapJobs as j
					ON	j.[mapJobsID]	=	mjf.[mapJobsID]
		WHERE	j.[ActiveJob] = 1
		
		UNION

		SELECT	DISTINCT
				[FileDirectory],
				ISNULL([FileNamePrefix], '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName],
				[EncryptFile],
				FC.[mapJobFileCompressionID],
				FC.[mapJobsEncryptionTypeID],
				mjf.*
		FROM	mapErrorReport AS mer
				LEFT JOIN mapJobFileCompressionErrorReport AS FCER
					ON FCER.[mapErrorReportID] = mer.[mapErrorReportID]
				LEFT JOIN mapJobFileCompression AS FC
					ON FC.[mapJobFileCompressionID] = FCER.[mapJobFileCompressionID]
				INNER JOIN mapJobsFTP AS mjf ON mjf.[mapJobsID] = mer.[mapJobsID]
					AND mjf.[mapJobsFTPID] = mer.[mapJobsFTPID]
				INNER JOIN mapJobs as j
					ON	j.[mapJobsID]	=	mjf.[mapJobsID]
		WHERE	j.[ActiveJob] = 1
	END
ELSE
	BEGIN
		SELECT	DISTINCT
				[FileDirectory],
				ISNULL([FileNamePrefix], '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName],
				[EncryptFile],
				FC.[mapJobFileCompressionID],
				FC.[mapJobsEncryptionTypeID],
				mjf.*

		FROM	mapFileCreator AS mfc
				LEFT JOIN mapJobFileCompressionFileCreator AS FCFC
					ON FCFC.[mapFileCreatorID] = mfc.[mapFileCreatorID]
				LEFT JOIN mapJobFileCompression AS FC
					ON FC.[mapJobFileCompressionID] = FCFC.[mapJobFileCompressionID]
				INNER JOIN mapJobsFTP AS mjf
					ON mjf.[mapJobsID] = mfc.[mapJobsID]
					AND mjf.[mapJobsFTPID] = mfc.[mapJobsFTPID]

		WHERE	mfc.[mapEmployersID] = @iEmpID
		AND		mfc.[mapJobsID] = @iJobID

		UNION

		SELECT	DISTINCT
				[FileDirectory],
				ISNULL([FileNamePrefix], '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName],
				[EncryptFile],
				FC.[mapJobFileCompressionID],
				FC.[mapJobsEncryptionTypeID],
				mjf.*

		FROM	mapErrorReport AS mer
				LEFT JOIN mapJobFileCompressionErrorReport AS FCER
					ON FCER.[mapErrorReportID] = mer.[mapErrorReportID]
				LEFT JOIN mapJobFileCompression AS FC
					ON FC.[mapJobFileCompressionID] = FCER.[mapJobFileCompressionID]
				INNER JOIN mapJobsFTP AS mjf ON mjf.[mapJobsID] = mer.[mapJobsID]
					AND mjf.[mapJobsFTPID] = mer.[mapJobsFTPID]

		WHERE	mer.[mapEmployersID] = @iEmpID
		AND		mer.[mapJobsID] = @iJobID
		
		UNION
		
		SELECT	DISTINCT   
				ISNULL([ExportPathPrefix], ''),
				ISNULL([ExportPath], ''),
				Convert(Bit, CASE WHEN FC.[mapJobFileCompressionID] IS NULL THEN 0 ELSE 1 END),  
				FC.[mapJobFileCompressionID],  
				FC.[mapJobsEncryptionTypeID],
				mjf.*
			
		FROM	mapJobSSRSReportConfig AS rc
				LEFT JOIN mapJobFileCompression AS FC  
					ON FC.[mapJobFileCompressionID] = rc.[mapJobFileCompressionID]
					AND FC.[mapJobsID] = rc.[mapJobID]
				INNER JOIN mapJobsFTP mjf
					ON mjf.[mapJobsID] = rc.[mapJobID]
					AND mjf.[mapJobsFTPID] = rc.[mapJobsFTPID]

		WHERE	rc.[mapJobID] = @iJobID  
	END	

RETURN


go
dba.stagetodbo
go
