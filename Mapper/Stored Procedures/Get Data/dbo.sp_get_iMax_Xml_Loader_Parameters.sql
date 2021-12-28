CREATE PROCEDURE stage.sp_get_iMax_Xml_Loader_Parameters
(
	@intJobID int
)

AS

/*************************************************************************
Purpose :	Returns parameters for the iMax XML Loader SSIS Package
Inputs	:	
Returns	:	
Created	:	10/15/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intClientID int
DECLARE @varXmlPath varchar(8000)
DECLARE @varXsdPath varchar(8000)

BEGIN TRY

/*************************************************************************
 Get Client ID
*************************************************************************/
SELECT @intClientID = mapEmployersID
FROM mapJobs
WHERE mapJobsID = @intJobID

/*************************************************************************
 Get Xml and Xsd Paths
*************************************************************************/
SELECT @varXmlPath = CASE WHEN FileDirectory NOT LIKE '%\' THEN FileDirectory + '\' ELSE FileDirectory END + FileName
FROM mapFileLoadLocations
WHERE mapJobsID = @intJobID

SELECT @varXsdPath = Value
FROM mapJobsRegistry
WHERE mapJobsID = @intJobID
	AND KeyValue = 'XSDLocation'

/*************************************************************************
 Translate Xml and Xsd Paths
*************************************************************************/
EXEC sp_Util_Translate_Path_LFS_to_UNC @varXmlPath, @varXmlPath OUTPUT
EXEC sp_Util_Translate_Path_LFS_to_UNC @varXsdPath, @varXsdPath OUTPUT

/*************************************************************************
 Parameter Checking
*************************************************************************/
IF (@varXmlPath IS NULL)
BEGIN
	RAISERROR('XML path must be defined!  Check mapFileLoadLocations table!', 16, 1)
END

IF (@varXsdPath IS NULL)
BEGIN
	RAISERROR('XSD path must be defined!  Check mapJobsRegistry table (XSDLocation KeyValue)!', 16, 1)
END

/*************************************************************************
 Return Parameters
*************************************************************************/
SELECT 
	CONVERT(varchar, @intClientID) as ClientID,
	@varXmlPath as XmlPath,
	@varXsdPath as XsdPath

	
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
