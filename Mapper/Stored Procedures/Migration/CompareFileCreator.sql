SELECT	fc4.MAPjOBSid,FC4.FileDirectory,FC5.FileDirectory,FC4.FileNamePrefix ,FC5.FileNamePrefix,FC4.FileName	 ,FC5.FileName	,
		FC4.FileNameSuffix ,FC5.FileNameSuffix,FC4.mapFileTypesID ,FC5.mapFileTypesID,FC4.ArchiveFile ,FC5.ArchiveFile,
		FC4.EncryptFile ,FC5.EncryptFile,FC4.mapJobsFTPID ,FC5.mapJobsFTPID,FC4.mapDelimTypesID ,FC5.mapDelimTypesID,
		FC4.PrintHeader ,FC5.PrintHeader,FC4.mapFileCreatorStandardID ,FC5.mapFileCreatorStandardID
FROM	[10.25.136.32].Mapper_45.dbo.mapFileCreator FC4
		INNER JOIN mapFileCreator FC5 ON FC4.mapJobsID = FC5.mapJobsID
								AND isnull(FC4.mapFileFormatsID,-1) = isnull(FC5.mapFileFormatsID,-1)
								AND	ISNULL(FC4.ProcessOrder,-1) = isnull(FC5.ProcessOrder,-1)
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapJobs mj on FC4.mapJobsID = mj.mapJobsID
WHERE	mj.ActiveJob = 1
AND		(
			ISNULL(FC4.FileDirectory,'') <> ISNULL(FC5.FileDirectory,'')
		OR	ISNULL(FC4.FileNamePrefix,'') <> ISNULL(FC5.FileNamePrefix,'')
		OR	ISNULL(FC4.FileName	,'') <> ISNULL(FC5.FileName	,'')
		OR	ISNULL(FC4.FileNameSuffix,'') <> ISNULL(FC5.FileNameSuffix,'')
		OR	ISNULL(FC4.mapFileTypesID,'') <> ISNULL(FC5.mapFileTypesID,'')
		OR	ISNULL(FC4.ArchiveFile,'') <> ISNULL(FC5.ArchiveFile,'')
		OR	ISNULL(FC4.EncryptFile,'') <> ISNULL(FC5.EncryptFile,'')
		OR	ISNULL(FC4.mapJobsFTPID,'') <> ISNULL(FC5.mapJobsFTPID,'')
		OR	ISNULL(FC4.mapDelimTypesID,'') <> ISNULL(FC5.mapDelimTypesID,'')
		OR	ISNULL(FC4.PrintHeader,'') <> ISNULL(FC5.PrintHeader,'')
		OR	ISNULL(FC4.mapFileCreatorStandardID,'') <> ISNULL(FC5.mapFileCreatorStandardID,'')
		)
		