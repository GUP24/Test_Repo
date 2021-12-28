
DECLARE Csr CURSOR FOR
SELECT	DISTINCT
		mapFileCreatorID,
		mapJobsID,
		ISNULL(FileDirectory, '') + ISNULL(FileNamePrefix, '') + ISNULL(FileName, '') + ISNULL(FileNameSuffix, '')
FROM	mapFileCreator
WHERE	EncryptFile = 1
AND		mapJobsFTPID IS NOT NULL

DECLARE
    @mapFileCreatorID			int,
    @imapJobsID					int,
    @imapJobFileCompressionID	int,
    @imapJobsEncryptionTypeID	int,
    @vcFN						varchar(4000),
    @vcCurrentFN				varchar(4000)

SET NOCOUNT ON

SELECT	@imapJobFileCompressionID = MAX(ISNULL(mapJobFileCompressionID, 0)) + 1
FROM	mapJobFileCompression

SET @imapJobsEncryptionTypeID = 1	-- 1==PGP, 2==DynaZip

OPEN Csr

FETCH NEXT FROM Csr INTO @mapFileCreatorID, @imapJobsID, @vcFN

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


				-- Populate mapJobFileCompressionFileCreator table
				INSERT	INTO mapJobFileCompressionFileCreator(
						[mapFileCreatorID],
						[mapJobsID],
						[mapJobFileCompressionID]
						)
						(
						SELECT 	
								@mapFileCreatorID,                                             -- [mapErrorReportID]
								@imapJobsID,                                                    -- [mapJobsID]
								@imapJobFileCompressionID                                      -- [mapJobFileCompressionID]
						)


				SET	@vcCurrentFN = @vcFN
				SET	@imapJobFileCompressionID = @imapJobFileCompressionID + 1
			END
    END
    
	FETCH NEXT FROM Csr INTO @mapFileCreatorID, @imapJobsID, @vcFN
END

CLOSE Csr
DEALLOCATE Csr


truncate table mapjobencryption

insert	into mapjobencryption
select	distinct mjfc.mapjobfilecompressionid,
		mjfc.mapjobsid,
		mje.keyname,
		mje.keydescription,
		mje.active
from	mapjobfilecompression as mjfc
		inner join mapjobfilecompressionfilecreator as mjfcfc
			on mjfcfc.mapjobsid = mjfc.mapjobsid
			and mjfcfc.mapjobfilecompressionid = mjfc.mapjobfilecompressionid
		inner join mapjobsencryption as mje
			on mje.mapjobsid = mjfc.mapjobsid
