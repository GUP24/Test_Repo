create PROCEDURE stage.sp_Insert_mapJobDataConfig_MapperBE      
(          
	@mapJobDataConfigID INT      
	,@mapClientID INT      
	,@mapJobID INT      
	,@mapJobDataConfigDetailID INT   
	,@ActiveConfiguration BIT    
	,@Field1 VARCHAR(255)  
	,@Field2 VARCHAR(255)  
	,@Field3 VARCHAR(255)  
	,@Field4 VARCHAR(255)  
	,@Field5 VARCHAR(255)  
	,@Field6 VARCHAR(255)  
	,@Field7 VARCHAR(255)  
	,@Field8 VARCHAR(255)  
	,@Field9 VARCHAR(255)  
	,@Field10 VARCHAR(255)  
	,@Field11 varchar(255)
	,@Field12 varchar(255)
	,@Field13 varchar(255)
	,@Field14 varchar(255)
	,@Field15 varchar(255)
	,@Field16 varchar(255)
	,@Field17 varchar(255)
	,@Field18 varchar(255)
	,@Field19 varchar(255)
	,@Field20 varchar(255)
	,@Field21 varchar(255)
	,@Field22 varchar(255)
	,@Field23 varchar(255)
	,@Field24 varchar(255)
	,@Field25 varchar(255)
	,@Field26 varchar(255)
	,@Field27 varchar(255)
	,@Field28 varchar(255)
	,@Field29 varchar(255)
	,@Field30 varchar(255)
	,@BenefitID VARCHAR(50)      
	,@PlanID VARCHAR(50)      
	,@TierID VARCHAR(50)      
	,@CoverageBeginDate SMALLDATETIME    
	,@CoverageEndDate SMALLDATETIME    
	,@DataChangeDate SMALLDATETIME    
	,@AuditLogonID VARCHAR(50)    
	,@newmapJobDataConfigID INT OUTPUT         
)     
AS      
     
      
/******************************************************************      
Purpose : This Proc will  insert records into mapJobDataConfig from Mapper BE and return the newmapJobDataConfigID 
      
Returns :   newmapJobDataConfigID (required to insert records into higher regions      
      
Authors :	Rebecca Curran  04/24/2015  
      
History:	04/24/2015 : Initial Creation
	     
Larry Huse 8/10/16 - Added Fields 11-30 - QC #206413

Notes:        
      
Sample:  
     
      
*******************************************************************/      
      
      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
BEGIN TRY      
      
INSERT INTO [mapJobDataConfig]      
      ([mapClientID]      
      ,[mapJobID] 
      ,mapJobDataConfigID  
      ,[mapJobDataConfigDetailID]     
      ,[ActiveConfiguration]     
      ,[Field1]  
      ,[Field2]  
      ,[Field3]  
      ,[Field4]  
      ,[Field5]  
      ,[Field6]  
      ,[Field7]  
      ,[Field8]  
      ,[Field9]  
      ,[Field10]  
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
      ,[BenefitID]      
      ,[PlanID]      
      ,[TierID]      
      ,[CoverageBeginDate]      
      ,[CoverageEndDate]  
      ,[DataChangeDate]      
      ,[AuditLogonID])     
VALUES(      
       @mapClientID       
      ,@mapJobID 
      ,(Select Max (mapJobDataConfigID) + 1 From mapJobDataConfig)
      ,@mapJobDataConfigDetailID  
      ,@ActiveConfiguration     
      ,@Field1  
      ,@Field2  
      ,@Field3  
      ,@Field4  
      ,@Field5  
      ,@Field6  
      ,@Field7  
      ,@Field8  
      ,@Field9  
      ,@Field10  
	,@Field11
	,@Field12
	,@Field13
	,@Field14
	,@Field15
	,@Field16
	,@Field17
	,@Field18
	,@Field19
	,@Field20
	,@Field21
	,@Field22
	,@Field23
	,@Field24
	,@Field25
	,@Field26
	,@Field27
	,@Field28
	,@Field29
	,@Field30
      ,@BenefitID  
      ,@PlanID    
      ,@TierID      
      ,@CoverageBeginDate  
      ,@CoverageEndDate  
      ,@DataChangeDate      
      ,@AuditLogonID   
 )      
      
SELECT @newmapJobDataConfigID = SCOPE_IDENTITY()  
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
