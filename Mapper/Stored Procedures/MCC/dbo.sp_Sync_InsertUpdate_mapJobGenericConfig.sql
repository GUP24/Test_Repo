CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobGenericConfig  
        (  
  
      @mapJobGenericConfigID INT  
      ,@mapClientID INT  
      ,@mapJobID INT  
      ,@ConfigField VARCHAR(50)  
      ,@ConfigValue VARCHAR(255)  
      ,@ConfigExcludeFlag BIT
	  ,@ActiveConfiguration bit
	  ,@DataChangeDate SMALLDATETIME
	  ,@AuditLogonID VARCHAR(50)  
	  
  )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will   
  
    
Returns :   None  
  
Authors :  Richard Collins  08/14/2014
  
History:   
  
Notes:    
  
Sample:  
  
exec sp_Sync_InsertUpdate_mapJobGenericConfig 6,7023,1621,null,12345,null,null,null,1,'2014-03-07','UP\ADI13'
  
  
  
*******************************************************************/  
  

  
  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
BEGIN TRY  
  
INSERT INTO [mapJobGenericConfig]  
      (
      [mapClientID]  
      ,[mapJobID]  
      ,[ConfigField]  
      ,[ConfigValue]  
      ,[ConfigExcludeFlag]  
      ,[ActiveConfiguration]  
      ,[DataChangeDate]  
      ,[AuditLogonID]  
	) 
VALUES(  
       @mapClientID   
      ,@mapJobID   
      ,@ConfigField   
      ,@ConfigValue   
      ,@ConfigExcludeFlag   
      ,@ActiveConfiguration   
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
