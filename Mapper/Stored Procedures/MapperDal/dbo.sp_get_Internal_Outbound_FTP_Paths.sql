CREATE PROCEDURE stage.sp_get_Internal_Outbound_FTP_Paths
(
	@intJobID int
)
AS

/******************************************************************
Purpose : This Proc will get the outbound FTP path(s) for a job

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  06/13/2012

History	:

Notes	:

*******************************************************************/

SELECT DISTINCT
	CASE
		WHEN URL IS NULL THEN '' 
		WHEN URL IN ('PRDFTP02','PRDFTP10') THEN '\\' + URL + '\'
		WHEN RIGHT(URL, 1) <> '\' THEN URL + '\'	
		ELSE URL	
	END +
	CASE
		WHEN Path IS NULL THEN ''
		WHEN Path = '' THEN ''
		WHEN Path = '\' THEN ''
		WHEN LEFT(Path, 1) = '\' AND RIGHT(Path, 1) = '\' THEN SUBSTRING(Path, 2, LEN(Path) - 1)
		WHEN LEFT(Path, 1) = '\' THEN SUBSTRING(Path, 2, LEN(Path) - 1) + '\'
		WHEN RIGHT(Path, 1) <> '\' THEN Path + '\'		
		ELSE Path
	END as InternalFTPPath,
	FileName	
FROM (	SELECT f.mapJobsID, LTRIM(RTRIM(REPLACE(f.URL,'/','\'))) as URL, LTRIM(RTRIM(REPLACE(f.Path,'/','\'))) as Path, LTRIM(RTRIM(REPLACE(ISNULL(mfc.FileNamePrefix,'') + ISNULL(mfc.FileName,'') + ISNULL(mfc.FileNameSuffix,''),'/','\'))) as FileName
		FROM mapJobsFTP f
			INNER JOIN mapFileCreator mfc
				ON f.mapJobsFTPID = mfc.mapJobsFTPID
			INNER JOIN mapProcessOrder mpo				
				ON f.mapJobsID = mpo.mapJobsID
		WHERE mpo.mapFunctionsID = 39
			AND f.mapJobsID = @intJobID ) tmp
WHERE URL IN ('PRDFTP02','PRDFTP10') OR LEFT(URL, 2) = '\\'
	
RETURN

GO

EXEC DBA.StageToDbo

GO
