CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobDataConfigDetail    
(        
 
	 @mapJobDataConfigDetailID INT 
	,@mapJobID INT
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
	,@DisplayName VARCHAR(100)
	,@bSwiftConfiguration BIT
	,@GenericConfiguration BIT
	,@DataChangeDate SMALLDATETIME  
	,@AuditLogonID VARCHAR(50)         
)   
AS    
   
    
/******************************************************************    
Purpose : This Proc will  insert or update data in the destination region     
    
Returns :   None    
    
Authors :	Rebecca Curran  02/24/2015
    
History:	02/24/2015 : Initial creation

Larry Huse 8/10/16 - Added Fields 11-30  - QC #206413

Notes:      
    
*******************************************************************/    
    
    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
BEGIN TRY    
    

INSERT INTO [mapJobDataConfigDetail]    
      ([mapJobDataConfigDetailID]   
      ,[mapJobID] 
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
	  ,[DisplayName]
	  ,[bSwiftConfiguration]
	  ,[GenericConfiguration]
	  ,[DataChangeDate]    
      ,[AuditLogonID])     
VALUES(    
	 @mapJobDataConfigDetailID  
	,@mapJobID     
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
	,@DisplayName 
	,@bSwiftConfiguration 
	,@GenericConfiguration 
	,@DataChangeDate   
	,@AuditLogonID   
 )    
    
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
