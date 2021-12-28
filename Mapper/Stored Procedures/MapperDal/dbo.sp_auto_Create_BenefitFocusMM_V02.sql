CREATE PROCEDURE [stage].[sp_auto_Create_BenefitFocusMM_V02]
(
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varFileNameFormat varchar(10),
	@varBFGroupID varchar(20),
	@intNewJobID int = NULL output
)

AS

/*************************************************************************
Purpose :	Creates a BenefitFocusMM V02 interface

Created	:	03/05/2014

History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intClientID int = 30004
DECLARE @intTemplateJobID int = 3146
DECLARE @intTemplateEmpID int = 99999

BEGIN TRAN
BEGIN TRY

/*************************************************************************
 Copy Template Job
*************************************************************************/
EXEC sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID output

/******************************************************************  
  Clean Up Business Rule Names  
*******************************************************************/  
UPDATE mbr
SET RuleName = REPLACE(RuleName,'COPY OF ','')
FROM mapBusinessRules mbr
WHERE mapJobsID = @intNewJobID
	AND RuleName LIKE 'COPY OF %'

/*************************************************************************
 Update FileCreator
*************************************************************************/
UPDATE mfc
SET  FileNamePrefix = @varFileNamePrefix
	,FileName = @varFileName
	,FileNameSuffix = @varFileNameSuffix
	,FileDirectory = REPLACE(FileDirectory,'?ClientName?',@varSafeClientName)
	,DataChangeDate = GETDATE()
	,AuditLogonID = SUSER_SNAME()
FROM mapFileCreator mfc
WHERE mapJobsID = @intNewJobID

/*************************************************************************
 Update mapJobsRegistry StaticFileName (if applicable)
*************************************************************************/
IF (ISNUMERIC(@varFileNameFormat) = 1)
BEGIN
	EXEC sp_update_Job_Registry_Value @intNewJobID, 'StaticFileName', @varFileNameFormat
END

/*************************************************************************
 Update Job Name
*************************************************************************/
UPDATE mapJobs
SET JobName = 'Demo Update - ' + LEFT(@varNewClientName, 36)
WHERE mapJobsID = @intNewJobID

/*************************************************************************
 Populate mapJobVBGroup
*************************************************************************/
INSERT INTO mapJobVBGroup
(
	 mapJobID
	,GroupID
	,GroupDescription
	,ConversionValue
	,Active
	,DataChangeDate
	,AuditLogonID
)
SELECT
	 @intNewJobID
	,@varBFGroupID
	,@varNewClientName
	,NULL
	,1
	,GETDATE()
	,SUSER_SNAME()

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
