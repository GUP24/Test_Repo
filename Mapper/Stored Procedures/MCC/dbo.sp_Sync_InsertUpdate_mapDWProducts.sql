CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDWProducts  
      (        
       @mapDWProductsID INT  
      ,@mapClientID INT  
      ,@mapJobID INT  
      ,@dwBusinessLineCode VARCHAR(40)  
      ,@dwProductID VARCHAR (12)  
      ,@BenefitID VARCHAR(50)  
   
      )        
        
        
AS        
        
        
/******************************************************************        
    
          
Returns :   None        
        
Authors : G Finn 11/02/2011    
        
    
        
*******************************************************************/        
        
DECLARE @intError  int        
DECLARE @varMessage  varchar(255)        
DECLARE @varSPName  varchar(50)        
        
IF EXISTS(SELECT mapDWProductsID FROM mapDWProducts WHERE dwProductID = @dwProductID AND mapJobId = @mapJobID )        
 BEGIN        
 --Update        
 UPDATE    
  mapDWProducts        
 SET      
  
   mapClientID =@mapClientID  
  ,dwBusinessLineCode =@dwBusinessLineCode  
  ,dwProductID =@dwProductID  
  ,BenefitID =@BenefitID  
 WHERE     
  dwProductID = @dwProductID  
 AND    
  mapJobId =@mapJobID    
  
        
 END        
ELSE        
 BEGIN        
  --Insert        
INSERT INTO mapDWProducts    
(    
     mapJobId  
 ,mapClientID  
 ,dwBusinessLineCode  
 ,dwProductID   
 ,BenefitID  
)    
VALUES    
(    
  @mapJobID   
 ,@mapClientID  
 ,@dwBusinessLineCode  
 ,@dwProductID  
 ,@BenefitID   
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
