create procedure stage.sp_check_ftp_email_attachments  
(  
	@intmapJobsId as int  
)  
  
AS  
  
/******************************************************************  
Purpose :	This Proc will check the FTP job to see if source file is 
			in email attachements  
  
Inputs  :   mapJobsID = intmapJobsID  
    
Returns :   None  
  
Authors :	Ben Knox			27-Sept-2011  
  
History:	Jeremy Gannaway		12/27/2011
			-Modified to check against the mapJobsEmailTo table instead
			of the mapJobsEmailBodySubjectToMappings table
			
			Jeremy Gannaway		04/29/2013
			-Modified to include files from the mapJobSSRSReportConfig table
   
Notes:    
  
Sample:  
*******************************************************************/  
  
DECLARE @intError  int
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50) 

SET NOCOUNT ON

IF EXISTS(SELECT * FROM mapJobsEmailTo WHERE mapJobsID = @intmapJobsId and eeEmailTypesID = 6 and Active = 1)
BEGIN  
	Select Distinct  
		CASE SUBSTRING(FC.FileDirectory, LEN(FC.FileDirectory), 1) WHEN '\' THEN RTrim (IsNull (FC.FileDirectory,''))  
		ELSE RTrim (IsNull (FC.FileDirectory,'')) + '\' END  + RTrim (IsNull (FC.FileNamePrefix,'')) + RTrim (IsNull (FC.FileName,'')) + RTrim (IsNull (FC.FileNameSuffix,'')) as FullFileName  
	From mapFileCreator FC  
	Where mapJobsId = @intmapJobsID  
	And ActiveFileCreatorStep = 1  
	
	Union
	
	Select Distinct  
		RTRIM(ISNULL(RC.ExportPathPrefix,'')) + RTRIM(ISNULL(RC.ExportPath,''))
	From mapJobSSRSReportConfig RC
	Where mapJobID = @intmapJobsID
END    
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was an error retrieving attachment names.'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  

 RETURN 

go
dba.stagetodbo
go
