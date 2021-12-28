SELECT	me.EmployerName, mj.mapEmployersID, FC4.mapJobsID,
	FC4.mapConfigID, FC5.mapConfigID,
		FC4.TestMode, FC5.TestMode,
		FC4.NextYearMode, FC5.NextYearMode,
		FC4.OutBoundChangesOnly, FC5.OutBoundChangesOnly
FROM	[10.25.136.32].Mapper_45.dbo.mapJobsPrefs FC4
		INNER JOIN mapJobsPrefs FC5 ON FC4.mapJobsID = FC5.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapJobs mj on FC4.mapJobsID = mj.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapEmployers me on me.mapEmployersID = mj.mapEmployersID
WHERE	mj.ActiveJob = 1
AND		(
/*			ISNULL(FC4.mapConfigID,'') <> ISNULL(FC5.mapConfigID,'')
		OR	*/ ISNULL(FC4.TestMode,'') <> ISNULL(FC5.TestMode,'')
		OR	ISNULL(FC4.NextYearMode	,'') <> ISNULL(FC5.NextYearMode	,'')
		OR	ISNULL(FC4.OutBoundChangesOnly,'') <> ISNULL(FC5.OutBoundChangesOnly,'')
		)
ORDER BY
	mj.mapEmployersID,
	mj.mapJobsID

SELECT	me.EmployerName, mj.mapEmployersID, FC4.mapJobsID,
	FC4.mapConfigID, FC5.mapConfigID,
		FC4.TestMode, FC5.TestMode,
		FC4.NextYearMode, FC5.NextYearMode,
		FC4.OutBoundChangesOnly, FC5.OutBoundChangesOnly
FROM	[10.25.136.32].Mapper_45.dbo.mapJobsPrefs FC4
		LEFT JOIN mapJobsPrefs FC5 ON FC4.mapJobsID = FC5.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapJobs mj on FC4.mapJobsID = mj.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapEmployers me on me.mapEmployersID = mj.mapEmployersID
WHERE	mj.ActiveJob = 1
AND		(
/*			ISNULL(FC4.mapConfigID,'') <> ISNULL(FC5.mapConfigID,'')
		OR	*/ ISNULL(FC4.TestMode,'') <> ISNULL(FC5.TestMode,'')
		OR	ISNULL(FC4.NextYearMode	,'') <> ISNULL(FC5.NextYearMode	,'')
		OR	ISNULL(FC4.OutBoundChangesOnly,'') <> ISNULL(FC5.OutBoundChangesOnly,'')
		)
ORDER BY
	mj.mapEmployersID,
	mj.mapJobsID


UPDATE	FC5
SET	TestMode = FC4.TestMode,
	NextYearMode = FC4.NextYearMode,
	OutBoundChangesOnly = FC4.OutBoundChangesOnly
FROM	[10.25.136.32].Mapper_45.dbo.mapJobsPrefs FC4
		INNER JOIN mapJobsPrefs FC5 ON FC4.mapJobsID = FC5.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapJobs mj on FC4.mapJobsID = mj.mapJobsID
		INNER JOIN [10.25.136.32].Mapper_45.dbo.mapEmployers me on me.mapEmployersID = mj.mapEmployersID
WHERE	mj.ActiveJob = 1
AND		(
/*			ISNULL(FC4.mapConfigID,'') <> ISNULL(FC5.mapConfigID,'')
		OR	*/ ISNULL(FC4.TestMode,'') <> ISNULL(FC5.TestMode,'')
		OR	ISNULL(FC4.NextYearMode	,'') <> ISNULL(FC5.NextYearMode	,'')
		OR	ISNULL(FC4.OutBoundChangesOnly,'') <> ISNULL(FC5.OutBoundChangesOnly,'')
		)
