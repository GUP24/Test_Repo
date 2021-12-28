CREATE PROCEDURE stage.sp_Sync_Select_mapJobDataConfigDetail    
(    
        @intEmployersID as int,       
        @intJobsID  as int      )    
AS    
      
/******************************************************************    
Purpose :	This Proc will select the mapJobDataConfigDetail data from the source region
    
Inputs  :	JobID    
      
Returns :   None    
    
Authors :	Rebecca Curran  02/24/2015
    
History:    02/24/2015 : Initial Creation

Larry Huse 8/9/16 - Added Fields 11-30  - QC #206413


Sample:		EXEC sp_Sync_Select_mapJobDataConfigDetail 1234
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
    
BEGIN TRY    
    
SELECT 	 
	 mapJobDataConfigDetailID  
	,mapJobID     
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field10
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29]
	,[Field30]
	,DisplayName 
	,bSwiftConfiguration 
	,GenericConfiguration 
	,DataChangeDate   
	,AuditLogonID   
FROM     
	[mapJobDataConfigDetail]    
WHERE     
	mapJobID = @intJobsID    
    
END TRY    
    
BEGIN CATCH    
    
 --Get the SP Name    
 SELECT @varSPName = OBJECT_NAME(@@PROCID)    
    
 -- Store the Error Message in the var    
 SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()    
     
 RAISERROR(@varMessage, 16, 1)    
    
 END CATCH;    

go
dba.stagetodbo
go
