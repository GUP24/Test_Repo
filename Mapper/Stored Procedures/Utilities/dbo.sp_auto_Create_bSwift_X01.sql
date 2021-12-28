CREATE PROCEDURE [stage].[sp_auto_Create_bSwift_X01]
(
	@intEmployerID int,			
	@varFileName varchar(255),
	@intNewbSwiftClientID int,
	@varNewEmployerName varchar(50),
	@varSafeEmployerName varchar(50),
	@intNewJobID int = NULL output
)

AS

/*************************************************************************
Purpose :	Creates a bSwift X01 interface

Inputs	:	@intEmployerID - EmployerID to create the job under (if null a
							 new employer is to be created)
							 			
			@varFileName - xml file name that bSwift will send			
			
			@intNewbSwiftClientID - unique bSwift Client identifier (passed
									in if a new employer is to be created)			
									
			@varNewEmployerName - the name of a new employer	
			
			@varSafeEmployerName - the employer name (new or existing) with 
									invalid file path characters stripped		
Returns	:	

Created	:	04/29/2013

History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intTemplateJobID int = 2232
DECLARE @intTemplateEmpID int = 99999

BEGIN TRAN
BEGIN TRY

IF (@varFileName IS NULL)
	RAISERROR('Not enough information provided - the XML file name was not provided!', 16, 1)

IF (@intEmployerID IS NULL)
BEGIN
	IF (@intNewbSwiftClientID IS NULL OR @varNewEmployerName IS NULL)
		RAISERROR('Not enough information provided - the bSwift ClientID or Client Name was not provided!', 16, 1)
	
	/*********************************************************************
	 Create New Employer
	*********************************************************************/
	EXEC sp_get_New_Employer_For_Business_Area 	 
		 @intBusinessAreaID		= 3
		,@varEmployerName		= @varNewEmployerName
		,@intSourceExternalID	= @intNewbSwiftClientID
		,@varExcludeEmpList		= '24,68,99999'
		,@intNewEmployerID		= @intEmployerID output
END

/*************************************************************************
 Copy Template Job
*************************************************************************/
EXEC sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intEmployerID, @intNewJobID output

/******************************************************************  
  Clean Up Business Rule Names  
*******************************************************************/  
UPDATE mbr
SET RuleName = REPLACE(RuleName,'COPY OF ','')
FROM mapBusinessRules mbr
WHERE mapJobsID = @intNewJobID
	AND RuleName LIKE 'COPY OF %'

/*************************************************************************
 Update FileLoadLocations
*************************************************************************/
UPDATE fll
SET FileDirectory = REPLACE(FileDirectory, 'ClientName', @varSafeEmployerName),
	FileArchiveDirectory = REPLACE(FileArchiveDirectory, 'ClientName', @varSafeEmployerName),
	FileName = REPLACE(FileName, 'ClientName', @varSafeEmployerName)
FROM mapFileLoadLocations fll
WHERE mapJobsID = @intNewJobID

/*************************************************************************
 Create AutoLoadConfig
*************************************************************************/
UPDATE mapJobs
SET JobName = 'X01 XML Load'
WHERE mapJobsID = @intNewJobID


/*************************************************************************
 Create AutoLoadConfig
*************************************************************************/
INSERT INTO mapAutoLoadConfig
(
	mapClientID,
	mapJobsID,
	FilePath,
	FileName,
	IsActive,
	CopyFileToLoadLocation,
	HasSubfolders
)
SELECT TOP 1
	 @intEmployerID		-- mapClientID
	,@intNewJobID		-- mapJobsID
	,FilePath			-- FilePath
	,@varFileName		-- FileName
	,1					-- IsActive
	,1					-- CopyFileToLoadLocation
	,0					-- HasSubfolders
FROM mapAutoLoadConfig
WHERE mapJobsID = @intTemplateJobID

END TRY
BEGIN CATCH
	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION

	RAISERROR(@varMessage, 16, 1)

END CATCH

IF @@TRANCOUNT > 0
	COMMIT TRANSACTION;

GO

EXEC DBA.StageToDBO

GO
