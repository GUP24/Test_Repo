create procedure stage.sp_DataIO_ImportDate_Check      
       (        
        @intClientID int,        
        @intJobID  int        
       )        
        
        
AS        
        
        
/******************************************************************        
Purpose : This Proc will check the number of days old the BSwift Data is.      
    If there is an entry named 'Max_BSwift_AgeInDays' in the Job Registry then the SP will raise an error if the import date is greater than this .        
        
Inputs  :   ClientID        
   JobID        
        
Returns :   None        
        
Authors : Gaye Finn   11/29/2010        
        
History:         
        
      01/10/2012 G Finn - Check for no BSwift Data  
Notes:        
        
*******************************************************************/        
        
DECLARE @varMessage  varchar(2000)        
DECLARE @varSPName  varchar(100)        
DECLARE @varLogMsg  varchar(255)        
      
DECLARE @vcRegValue   varchar(255)        
DECLARE @BSwiftAgeInDays int        
        
        
BEGIN TRY      
      
-- Get the registry key value for 'Max_BSwift_AgeInDays'      
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,         
       'Max_BSwift_AgeInDays',        
       @vcRegValue OUTPUT        
               
IF(@vcRegValue IS NOT NULL)        
 BEGIN        
        
    SET @BSwiftAgeInDays = (Select DISTINCT DATEDIFF(dd,DateImported,GetDate()) from BSwiftMember Where mapClientId=@intClientID)      
 IF @BSwiftAgeInDays > Cast(@vcRegValue AS INT)       
 BEGIN      
  SET @varMessage ='The Import Date for the BSwift Data (' + CAST(@BSwiftAgeInDays as varchar) + ' days) is greater than the allowed maximum (' + @vcRegValue + ' days)'       
  RAISERROR(@varMessage , 16, 1)        
 END      
 IF @BSwiftAgeInDays IS NULL      
 BEGIN      
  SET @varMessage ='There is no BSwift Data Found for this client'       
  RAISERROR(@varMessage , 16, 1)        
 END   
      
      
 END        
      
        
      
END TRY      
      
      
      
BEGIN CATCH        
        
 --Get the SP Name        
SELECT @varSPName = OBJECT_NAME(@@PROCID)      
SELECT @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()      
RAISERROR(@varMessage, 16, 1)        
        
END CATCH; 

go
dba.stagetodbo
go
