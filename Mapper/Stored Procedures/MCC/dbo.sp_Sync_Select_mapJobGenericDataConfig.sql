
  CREATE PROCEDURE [stage].[sp_Sync_Select_mapJobGenericConfig]  
        (  
        @intEmployersID as int,   
        @intJobsID  as int  
        )  
    
AS  
    
/******************************************************************  
Purpose : This Proc will
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Richard Collins  08/14/2014
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @varValue varchar(255)  
  
exec  sp_Sync_Select_mapJobGenericDataConfig 7001, 1450  
  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
  
BEGIN TRY  
  
SELECT [mapJobGenericConfigID]  
      ,[mapClientID]  
      ,[mapJobID]  
      ,[ConfigField]  
      ,[ConfigValue]  
      ,[ConfigExcludeFlag]  
      ,[ActiveConfiguration]  
      ,[DataChangeDate]  
      ,[AuditLogonID] 
  FROM   
  [mapJobGenericConfig]  
WHERE   
  mapJobID = @intJobsID  
  
  
END TRY  
  
BEGIN CATCH  
  
 --Get the SP Name from the SysObjects Table  
 SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID  
  
 -- Store the Error Message in the var  
 SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()  
   
 RAISERROR(@varMessage, 16, 1)  
  
 END CATCH;  
  
 GO
 
EXEC dba.StageToDBO  
GO