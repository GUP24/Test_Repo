CREATE PROCEDURE stage.sp_get_Archive_File_Paths
(
	@intJobID int,
	@bitIncludeAppServerPaths bit = 0
)
AS

/******************************************************************
Purpose : This Proc will get the archive file path(s) for a job

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  	06/13/2012

History	: Richard W Collins	03/27/2014 
	  QC #191246 (IN310028) - Fix to add SSRS Paths to Union

Notes	:

DECLARE @intJobID 			as int
DECLARE @bitIncludeAppServerPaths 	as bit

SET @intJobID = 3213
SET @bitIncludeAppServerPaths = 1

EXEC sp_get_Archive_File_Paths @intJobID, @bitIncludeAppServerPaths

*******************************************************************/

DECLARE @varEnvironment VARCHAR(25)
DECLARE @varServerName VARCHAR(50)
DECLARE @varBasePath VARCHAR(255) = '\\caedat09\BenAdmin\public\Engineering\Data Interfaces\'

/*

DECLARE @intJobID 			as int
DECLARE @bitIncludeAppServerPaths 	as bit

SET @intJobID = 3213
SET @bitIncludeAppServerPaths = 1

*/

SELECT @varEnvironment = DataBaseName, @varServerName = ServerName
FROM mapServerAddresses
WHERE mapServerAddressesID = 10

SELECT DISTINCT
	'In' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileArchiveDirectory,2) = 'D:' 
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(FileArchiveDirectory,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(FileArchiveDirectory,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(FileArchiveDirectory,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(FileArchiveDirectory,'D:', @varBasePath + 'Production')
			END				
		ELSE FileArchiveDirectory
	END as FileArchivePath	
FROM (	SELECT LTRIM(RTRIM(mfll.FileArchiveDirectory)) as FileArchiveDirectory, mfll.FileName
		FROM mapFileLoadLocations mfll	
		WHERE mfll.FileArchiveDirectory IS NOT NULL
			AND LEFT(LTRIM(RTRIM(mfll.FileArchiveDirectory)),2) IN ('D:','\\')
			AND mfll.mapJobsID = @intJobID ) tmp

UNION

SELECT DISTINCT
	'Out' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileDirectory,2) = 'D:' 
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Production')
			END				
		ELSE FileDirectory
	END as FileArchivePath	
FROM (	SELECT 
			CASE
				WHEN RIGHT(LTRIM(RTRIM(mfc.FileDirectory)),1) = '\' THEN LTRIM(RTRIM(mfc.FileDirectory)) + 'Archive\' 
				ELSE LTRIM(RTRIM(mfc.FileDirectory)) + '\Archive\'
			END as FileDirectory,
			ISNULL(mfc.FileNamePrefix, '') + ISNULL(mfc.FileName, '') + ISNULL(mfc.FileNameSuffix, '') as FileName
		FROM mapFileCreator mfc	
		WHERE LEFT(LTRIM(RTRIM(mfc.FileDirectory)),2) IN ('D:','\\')
			AND mfc.mapJobsID = @intJobID) tmp
		
UNION

SELECT DISTINCT
	'In-AppServer' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileArchiveDirectory,2) = 'D:' THEN REPLACE(FileArchiveDirectory,'D:','\\' + @varServerName)
		ELSE FileArchiveDirectory
	END as FileArchivePath	
FROM (	SELECT LTRIM(RTRIM(mfll.FileArchiveDirectory)) as FileArchiveDirectory, mfll.FileName
		FROM mapFileLoadLocations mfll	
		WHERE mfll.FileArchiveDirectory IS NOT NULL
			AND LEFT(LTRIM(RTRIM(mfll.FileArchiveDirectory)),2) = 'D:'
			AND mfll.mapJobsID = @intJobID 
			AND @bitIncludeAppServerPaths = 1) tmp

UNION

SELECT DISTINCT
	'Out-AppServer' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileDirectory,2) = 'D:' THEN REPLACE(FileDirectory,'D:','\\' + @varServerName)		
		ELSE FileDirectory
	END as FileArchivePath	
FROM (	SELECT 
			CASE
				WHEN RIGHT(LTRIM(RTRIM(mfc.FileDirectory)),1) = '\' THEN LTRIM(RTRIM(mfc.FileDirectory)) + 'Archive\' 
				ELSE LTRIM(RTRIM(mfc.FileDirectory)) + '\Archive\'
			END as FileDirectory,
			ISNULL(mfc.FileNamePrefix, '') + ISNULL(mfc.FileName, '') + ISNULL(mfc.FileNameSuffix, '') as FileName
		FROM mapFileCreator mfc	
		WHERE LEFT(LTRIM(RTRIM(mfc.FileDirectory)),2) = 'D:'
			AND mfc.mapJobsID = @intJobID 
			AND @bitIncludeAppServerPaths = 1) tmp

-- BEGIN QC #191246 MODS
UNION

SELECT DISTINCT
	'Out-AppServer' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileDirectory,2) = 'D:' THEN REPLACE(FileDirectory,'D:','\\' + @varServerName)		
		ELSE FileDirectory
	END as FileArchivePath	
FROM (	SELECT 
			CASE
				WHEN RIGHT(LTRIM(RTRIM(mfc.ExportPathPrefix)),1) = '\' THEN LTRIM(RTRIM(mfc.ExportPathPrefix)) + 'Archive\' 
				ELSE LTRIM(RTRIM(mfc.ExportPathPrefix)) + '\Archive\'
			END as FileDirectory,
			mfc.ExportPath as FileName
		FROM mapJobSSRSReportConfig mfc	
		WHERE LEFT(LTRIM(RTRIM(mfc.ExportPathPrefix)),2) = 'D:'
			AND mfc.mapJobID = @intJobID 
			AND @bitIncludeAppServerPaths = 1) tmp



UNION

SELECT DISTINCT
	'Out' as Direction,
	FileName as BaseFileName,
	CASE
		WHEN LEFT(FileDirectory,2) = 'D:' 
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(FileDirectory,'D:', @varBasePath + 'Production')
			END				
		ELSE FileDirectory
	END as FileArchivePath	
FROM (	SELECT 
			CASE
				WHEN RIGHT(LTRIM(RTRIM(mfc.ExportPathPrefix)),1) = '\' THEN LTRIM(RTRIM(mfc.ExportPathPrefix)) + 'Archive\' 
				ELSE LTRIM(RTRIM(mfc.ExportPathPrefix)) + '\Archive\'
			END as FileDirectory,
			mfc.ExportPath as FileName
		FROM mapJobSSRSReportConfig mfc	
		WHERE LEFT(LTRIM(RTRIM(mfc.ExportPathPrefix)),2) IN ('D:','\\')
			AND mfc.mapJobID = @intJobID) tmp
		


-- END QC #191246 MODS



RETURN

GO

EXEC DBA.StageToDbo

GO
