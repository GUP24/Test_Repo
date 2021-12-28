CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDWEmployers      
        (      
        @mapClientID INT,  
        @dwSrcGroupID VARCHAR(20),  
        @ClientGroupID VARCHAR(50),  
        @EmployerName VARCHAR(50),  
        @Active BIT  
        )      
      
      
AS      
      
      
/******************************************************************      
  
        
Returns :   None      
      
Authors : G Finn 11/02/2011  
      
  
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
IF EXISTS(SELECT mapClientID FROM mapDWEmployers WHERE mapClientID = @mapClientID AND dwSrcGroupID=@dwSrcGroupID)      
 BEGIN      
  --Update      
  UPDATE  mapDWEmployers      
  SET    
  ClientGroupID =@ClientGroupID,  
     EmployerName=@EmployerName,  
     Active =@Active  
  WHERE   
 mapClientID = @mapClientID    
  AND  
 dwSrcGroupID =@dwSrcGroupID  
         
    
    
        
 END      
ELSE      
 BEGIN      
  --Insert      
INSERT INTO mapDWEmployers  
(  
 mapClientID,  
 dwSrcGroupID,  
 ClientGroupID ,  
 EmployerName,  
 Active  
)  
VALUES  
(  
 @mapClientID ,  
 @dwSrcGroupID,  
 @ClientGroupID ,  
 @EmployerName ,  
 @Active   
)  
   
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
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'      
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
