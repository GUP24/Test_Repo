DECLARE	@varPre		varchar(5)

SET		@varPre = '_45_'

--Change the Name
UPDATE	mapFileCreator
SET		FileNamePrefix = CASE WHEN FileNamePrefix IS NULL THEN @varPre
							WHEN LEN(FileNamePrefix) > 0 THEN  @varPre + FileNamePrefix
							END




/*
--Convert the Name Back
UPDATE	mapFileCreator
SET		FileNamePrefix = CASE WHEN LEN(FileNamePrefix) = 4 THEN NULL
							WHEN LEN(FileNamePrefix) > 4 THEN  SUBSTRING(FileNamePrefix, 5,LEN(FileNamePrefix) - 4 )
							END

*/