SELECT	*
FROM	[10.25.136.32].Mapper_45.dbo.mapProcessOrder FC4
		INNER JOIN mapProcessOrder FC5 ON FC4.mapJobsID = FC5.mapJobsID
								AND ISNULL(FC4.ProcessOrder,-1) = ISNULL(FC5.ProcessOrder,-1)
WHERE	ISNULL(FC4.mapFunctionsID,'') <> ISNULL(FC5.mapFunctionsID,'')
OR	ISNULL(FC4.UsesMapFileLoadLogID,'') <> ISNULL(FC5.UsesMapFileLoadLogID,'')
OR	ISNULL(FC4.mapFunctionsID,'') <> ISNULL(FC5.mapFunctionsID,'')
OR	ISNULL(FC4.Value,'') <> ISNULL(FC5.Value,'')
OR	ISNULL(FC4.ProcessDescription,'') <> ISNULL(FC5.ProcessDescription,'')
OR	ISNULL(FC4.ActiveProcess,'') <> ISNULL(FC5.ActiveProcess,'')
OR	ISNULL(FC4.WebActive,'') <> ISNULL(FC5.WebActive,'')



	