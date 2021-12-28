CREATE PROCEDURE stage.sp_get_SI_Report_Log_Details
(
	@UserID varchar(50),
	@LastName varchar(50),
	@EmailAddress varchar(200),
	@ReportID INT,
	@SerialNo INT
)

AS

/*************************************************************************
Purpose :	Returns Log Details
Inputs	:	
Returns	:	
Created	:	03/06/2013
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
 Return Log Details
*************************************************************************/

SELECT 	
	AL.ExecutionEndTime as ExecutionTime, 
	AL.mapSiReportAuditLogID as Serial#, 
	RR.UserID,
	RR.FirstName, 
	RR.LastName, 
	RC.BASReportID, 	
	RC.Policy, 
	RR.EmailAddress,
	CASE
		WHEN LEFT(AL.FilePath,2) = 'D:' 
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Production')
			END				
		ELSE AL.FilePath
	END as ReportPath
FROM mapSiReportAuditLog AL
	INNER JOIN mapSiReportConfig RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
	INNER JOIN mapSiReportRecipient RR
		ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
WHERE RR.UserID LIKE '%' + @UserID + '%'
		OR RR.LastName LIKE '%' + @LastName + '%'
		OR RR.EmailAddress LIKE '%' + @EmailAddress + '%' 
		OR RC.BASReportID = @ReportID
		OR AL.mapSiReportAuditLogID = @SerialNo

UNION
		
SELECT 	
	AL.ExecutionEndTime as ExecutionTime, 
	AL.mapSiReportAuditLogID as Serial#, 
	RR.UserID,
	RR.FirstName, 
	RR.LastName, 
	RC.BASReportID, 	
	RC.Policy, 
	RR.EmailAddress,
	CASE
		WHEN LEFT(AL.FilePath,2) = 'D:' 
		THEN	
			CASE @varEnvironment
				WHEN 'DEVELOPMENT' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Test')
				WHEN 'ACCEPTANCE' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Acceptance')
				WHEN 'RELEASE_TEST' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'ReleaseTest')
				WHEN 'PRODUCTION' THEN REPLACE(AL.FilePath,'D:', @varBasePath + 'Production')
			END				
		ELSE AL.FilePath
	END as ReportPath
FROM mapSiReportAuditLog AL
	INNER JOIN mapSiReportConfigHistory RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
		AND RC.ActionFlag = 'D'
	INNER JOIN mapSiReportRecipient RR
		ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
WHERE RR.UserID LIKE '%' + @UserID + '%'
		OR RR.LastName LIKE '%' + @LastName + '%'
		OR RR.EmailAddress LIKE '%' + @EmailAddress + '%' 
		OR RC.BASReportID = @ReportID
		OR AL.mapSiReportAuditLogID = @SerialNo		
ORDER BY ExecutionTime
	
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
