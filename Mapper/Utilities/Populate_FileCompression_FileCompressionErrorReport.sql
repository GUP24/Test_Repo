
DELETE mapJobFileCompressionFileCreator
DELETE mapJobFileCompressionErrorReport
DELETE mapJobEncryption
DELETE mapJobZip
DELETE mapJobFileCompression


DECLARE Csr CURSOR FOR
SELECT	DISTINCT
		mapErrorReportID,
		mapJobsID,
		ISNULL(FileDirectory, '') + ISNULL(FileNamePrefix, '') + ISNULL(FileName, '') + ISNULL(FileNameSuffix, '')

FROM	mapErrorReport
WHERE	EncryptFile = 1
AND		mapJobsFTPID IS NOT NULL

DECLARE
    @imapErrorReportID			int,
    @imapJobsID					int,
    @imapJobFileCompressionID	int,
    @imapJobsEncryptionTypeID	int,
    @vcFN						varchar(4000),
    @vcCurrentFN				varchar(4000)

SET NOCOUNT ON

SET	@imapJobFileCompressionID = 1
SET @imapJobsEncryptionTypeID = 1	-- 1==PGP, 2==DynaZip

OPEN Csr

FETCH NEXT FROM Csr INTO @imapErrorReportID, @imapJobsID, @vcFN

SET @vcCurrentFN = ''

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	IF @vcCurrentFN != @vcFN
    		BEGIN
				-- Populate mapJobFileCompression table
				INSERT	INTO mapJobFileCompression(
						[mapJobFileCompressionID],
						[mapJobsID],
						[mapJobsEncryptionTypeID]
						)
						(
						SELECT 	
								@imapJobFileCompressionID,                                      -- [mapJobFileCompressionID]
								@imapJobsID,                                                    -- [mapJobsID]
								@imapJobsEncryptionTypeID                                     	-- [mapJobsEncryptionTypeID]
						)


				-- Populate mapJobFileCompressionErrorReport table
				INSERT	INTO mapJobFileCompressionErrorReport(
						[mapErrorReportID],
						[mapJobsID],
						[mapJobFileCompressionID]
						)
						(
						SELECT 	
								@imapErrorReportID,                                             -- [mapErrorReportID]
								@imapJobsID,                                                    -- [mapJobsID]
								@imapJobFileCompressionID                                      -- [mapJobFileCompressionID]
						)
				
				
				SET	@vcCurrentFN = @vcFN
				SET	@imapJobFileCompressionID = @imapJobFileCompressionID + 1
			END
    END
    
	FETCH NEXT FROM Csr INTO @imapErrorReportID, @imapJobsID, @vcFN
END

CLOSE Csr
DEALLOCATE Csr