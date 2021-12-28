CREATE PROCEDURE [stage].[sp_get_Email_Encryption_Details]  
       @iEmpID int,  
       @iJobID int  
  
AS  
  
SET NOCOUNT ON  

/******************************************************************  
Purpose :	This Proc will get the Encryption Details for attachments
Inputs  :       
Returns :   None    
Authors :	Jeremy Gannaway		08/22/2011    
History :   Jeremy Gannaway		04/28/2013
			-Added code to also pull from mapJobSSRSReportConfig

DECLARE @iEmpID int  
DECLARE @iJobID int  
  
SET  @iEmpID = xxx  
SET  @iJobID = xxx  
  
EXEC sp_get_Email_Encryption_Details @iEmpID, @iJobID  
  
*******************************************************************/   

SELECT DISTINCT   
	[FileDirectory],   
	ISNULL([FileNamePrefix], '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName],   
	[EncryptFile],  
	FC.[mapJobFileCompressionID],  
	FC.[mapJobsEncryptionTypeID]
	
FROM mapFileCreator AS mfc  
LEFT JOIN mapJobFileCompressionFileCreator AS FCFC  
	ON FCFC.[mapFileCreatorID] = mfc.[mapFileCreatorID]  
LEFT JOIN mapJobFileCompression AS FC  
	ON FC.[mapJobFileCompressionID] = FCFC.[mapJobFileCompressionID]

WHERE mfc.[mapEmployersID] = @iEmpID  
	AND mfc.[mapJobsID] = @iJobID
	AND mfc.[mapJobsFTPID] IS NULL
	AND mfc.[EncryptFile] = 1
	
UNION

SELECT DISTINCT   
	ISNULL([ExportPathPrefix], ''),
	ISNULL([ExportPath], ''),   
	CASE WHEN FC.[mapJobFileCompressionID] IS NULL THEN 0 ELSE 1 END,  
	FC.[mapJobFileCompressionID],  
	FC.[mapJobsEncryptionTypeID]
	
FROM mapJobSSRSReportConfig AS rc
LEFT JOIN mapJobFileCompression AS FC  
	ON FC.[mapJobFileCompressionID] = rc.[mapJobFileCompressionID]
	AND FC.[mapJobsID] = rc.[mapJobID]

WHERE rc.[mapJobID] = @iJobID  
	AND rc.[mapJobsFTPID] IS NULL
	AND FC.[mapJobFileCompressionID] IS NOT NULL
	
RETURN  
  
GO

EXEC DBA.StageToDBO

GO 