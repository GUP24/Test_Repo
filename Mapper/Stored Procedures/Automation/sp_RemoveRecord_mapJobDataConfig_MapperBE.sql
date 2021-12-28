CREATE PROCEDURE stage.sp_RemoveRecord_mapJobDataConfig_MapperBE          
(              
     @mapJobDataConfigID INT           
)         
AS               
          
/******************************************************************          
Purpose : This Proc will delete a record from the mapJobDataConfig through Mapper Business Edition    
          
Returns :   None          
          
Authors : Rebecca Curran  04/24/2015       
    
History: 04/24/2015  : Initial Creation      
         
Notes:            
          
Sample:  exec sp_RemoveRecord_mapJobDataConfig_MapperBE 6      
         
          
*******************************************************************/          
          
          
DECLARE @varMessage  varchar(255)          
DECLARE @varSPName  varchar(50)          
          
BEGIN TRY          
          
DELETE     
FROM mapJobDataConfig    
WHERE mapJobDataConfigID = @mapJobDataConfigID    
    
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
