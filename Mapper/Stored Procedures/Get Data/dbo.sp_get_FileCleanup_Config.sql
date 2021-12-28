CREATE PROCEDURE stage.sp_get_FileCleanup_Config

AS

/*************************************************************************
Purpose :	Returns Details for the FileCleanup plugin
Inputs	:	
Returns	:	
Created	:	07/15/2013
History	:	

*************************************************************************/
SET NOCOUNT ON

DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @varEnvironment VARCHAR(25)
DECLARE @varServerName VARCHAR(50)
DECLARE @varBasePath VARCHAR(255) = '\\caedat09\BenAdmin\public\Engineering\Data Interfaces\'

BEGIN TRY

/*************************************************************************
 Get Environment Info
*************************************************************************/

SELECT @varEnvironment = DataBaseName, @varServerName = ServerName
FROM mapServerAddresses
WHERE mapServerAddressesID = 10

/*************************************************************************
 Return Details
*************************************************************************/

SELECT 
	mapJobID as JobID,
	FileName,
	FileNamePattern,
	KeepLastXFiles,
	CleanDataFolder,	
	ArchiveFilePath as LocalArchivePath,
	
	CASE
		WHEN LEFT(ArchiveFilePath,2) = 'D:'
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(ArchiveFilePath,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(ArchiveFilePath,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(ArchiveFilePath,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(ArchiveFilePath,'D:', @varBasePath + 'Production')
			END
		WHEN ArchiveFilePath LIKE '\\' + @varServerName + '\%'
		THEN			
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(ArchiveFilePath,'\\' + @varServerName, @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(ArchiveFilePath,'\\' + @varServerName, @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(ArchiveFilePath,'\\' + @varServerName, @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(ArchiveFilePath,'\\' + @varServerName, @varBasePath + 'Production')
			END		
	END as FileArchivePath
FROM
(
	SELECT mfcc.mapJobID
		, ISNULL(mfll.FileName, '') as FileName
		, ISNULL(mfcc.FileNamePattern,'') as FileNamePattern
		, ISNULL(KeepLastXFiles,-1) as KeepLastXFiles
		, CleanDataFolder
		, mfll.FileArchiveDirectory + CASE WHEN SUBSTRING(RTRIM(mfll.FileArchiveDirectory), LEN(RTRIM(mfll.FileArchiveDirectory)), 1) = '\' THEN '' ELSE '\' END as ArchiveFilePath
	FROM mapJobFileCleanupConfig mfcc
		LEFT JOIN mapFileLoadLocations mfll
			ON mfcc.mapJobID = mfll.mapJobsID
			AND mfcc.CleanupInboundFiles = 1
	
	UNION ALL

	SELECT mfcc.mapJobID
		, ISNULL(mfc.FileNamePrefix, '') + ISNULL(mfc.FileName, '') + ISNULL(mfc.FileNameSuffix, '') as FileName
		, ISNULL(mfcc.FileNamePattern,'') as FileNamePattern
		, ISNULL(KeepLastXFiles,-1)	as KeepLastXFiles
		, CleanDataFolder
		, mfc.FileDirectory + CASE WHEN SUBSTRING(RTRIM(mfc.FileDirectory), LEN(RTRIM(mfc.FileDirectory)), 1) = '\' THEN 'Archive\' ELSE '\Archive\' END as ArchiveFilePath
	FROM mapJobFileCleanupConfig mfcc
		LEFT JOIN mapFileCreator mfc
			ON mfcc.mapJobID = mfc.mapJobsID
			AND mfcc.CleanupOutboundFiles = 1	
) x
WHERE ArchiveFilePath IS NOT NULL
	
END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;


go
dba.stagetodbo
go
