CREATE PROCEDURE stage.sp_mcc_Get_Jobs
(
	@bitActiveJobs bit,
	@intEmployersID int,
	@intBusinessAreaID int,	
	@intJobID int = null
)

AS

/******************************************************************
Purpose	:	This Proc will get a list of jobs based on the parameters
			passed in.

Inputs	:

Returns	:

Authors	:	Jeremy Gannaway  10/16/2012

History	:

Notes	:

*******************************************************************/

IF (@intBusinessAreaID IS NULL)
	SET @intBusinessAreaID = -1

SELECT DISTINCT 
	--'[' + I.mapInterfaceTypeName + '] [' + J.JobName + '] [' + CONVERT(varchar, J.mapJobsID) + ']' as JobDisplay
	CAST('[' + I.mapInterfaceTypeName + '] ' + J.JobName as char(65)) + ' [' + CONVERT(varchar, J.mapJobsID) + ']' as JobDisplay
	,J.mapJobsID
	,J.JobName
	,J.Direction
	,I.mapInterfaceTypeID
	,I.mapInterfaceTypeName
	,I.mapBusinessAreaID
FROM mapEmployers E
	INNER JOIN mapJobs J
		ON E.mapEmployersID = J.mapEmployersID
	INNER JOIN mapInterfaceTypes I
		ON ISNULL(J.mapInterfaceTypeID, -1) = I.mapInterfaceTypeID
WHERE E.mapEmployersID = @intEmployersID
	AND I.mapBusinessAreaID = @intBusinessAreaID
	AND ((@bitActiveJobs = 1 AND J.ActiveJob = 1) OR (@bitActiveJobs = 0))
	AND ((@intJobID IS NULL) OR (J.mapJobsID = @intJobID))
ORDER BY JobDisplay

RETURN

GO

EXEC DBA.StageToDbo

GO
