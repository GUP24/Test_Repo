create procedure [dbo].[sp_mapCheckForJobAutomationErrors]        
(        
 @intClientID as int,        
 @intJobID as int        
)        
As    
  
--exec dba.stagetodbo   
   
/******************************************************************          
Purpose : This Proc checks the mapBAJobAutomationErrorLog table for BAJobAutomation Service errors and configures the notification email      
          
Inputs  :   JobID          
            
Returns :   None          
          
Authors : Sean Dwyer  10/17/2012
          
History:         
   
Notes:            
          
Sample:   EXEC sp_mapCheckForJobAutomationErrors '2656', '99999'       
                       
*******************************************************************/    
    
DECLARE @varMessage varchar(2000)        
DECLARE @varSPName varchar(100)     
DECLARE @mapJobIDColumn varchar(100)    
DECLARE @mapJobFileName varchar(100)   
DECLARE @mapBAJobAutomationErrorDescription varchar(255)       
DECLARE @mapBAJobAutomationErrorlist varchar(8000)     
DECLARE @strRegValue varchar(255)                                               
    
SET @mapBAJobAutomationErrorlist = ''                                                         
     
BEGIN TRY        
 --ensure emailing is set to off      
 UPDATE mapJobsEmailTo        
 SET[Active]=0        
 FROM [mapJobsEmailTo]        
 WHERE mapJobsID=@intJobID AND [eeEmailTypesID]=1    
 --add errors to error list  
 DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR        
 SELECT  ErrLog.[mapJobsID],          
   ErrLog.[FileName],          
   ErrLog.[ErrorDescription]    
 FROM  [mapBAJobAutomationErrorLog] ErrLog       
 WHERE EMailNotificationSent = 0  
        
 OPEN business_rule_cursor1    --populate the cursor        
 FETCH NEXT FROM business_rule_cursor1 into @mapJobIDColumn,@mapJobFileName,@mapBAJobAutomationErrorDescription    --return row from result set    
 WHILE @@FETCH_STATUS=0        
 BEGIN        
  SELECT @mapBAJobAutomationErrorlist=@mapBAJobAutomationErrorlist + 'mapJobsID[' + @mapJobIDColumn + ']'    
  + ' File Name:[' + @mapJobFileName + ']'        
  + ' Error Description:[' + @mapBAJobAutomationErrorDescription + ']' +CHAR(13)+CHAR(10)     
  FETCH NEXT FROM business_rule_cursor1 into @mapJobIDColumn,@mapJobFileName,@mapBAJobAutomationErrorDescription  
 END        
 CLOSE  business_rule_cursor1        
 DEALLOCATE business_rule_cursor1        
   
              
 IF @mapBAJobAutomationErrorlist != ''    
 BEGIN    
  --set emailing to active     
  UPDATE mapJobsEmailTo        
  SET[Active] = 1        
  FROM [mapJobsEmailTo]        
  WHERE mapJobsID = @intJobID AND [eeEmailTypesID] = 1        
  --now create the content of the email     
  UPDATE [mapJobsEmailBody]        
  SET[Content] = 'The following errors have occurred in the BAJobAutomation Service:'+    
  CHAR(13)+CHAR(13)+@mapBAJobAutomationErrorlist    
  FROM [mapJobsEmailBody]        
  WHERE [emailBodyID] = 28        
 END     
   
  --update the errors as sent  
 UPDATE [mapBAJobAutomationErrorLog]  
 SET[EMailNotificationSent] = 1   
 FROM [mapBAJobAutomationErrorLog]  
 WHERE [EMailNotificationSent] = 0  
   
END TRY              
              
BEGIN CATCH        
 --Get the SP Name                  
 SELECT @varSPName = OBJECT_NAME(@@PROCID)                         
 -- Store the Error Message in the var                                                    
 SELECT @varMessage = 'Error Number is' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is ' +             
 ERROR_MESSAGE() + ';Error At Line' + Cast(ERROR_LINE()  as varchar)              
 --This will Raise the Error with the SP Name  Error Message Set Above              
 SET @varMessage = @varSPName + '  ' + ISNULL(@varMessage,'')              
 RAISERROR(@varMessage, 16, 1)              
END CATCH

go
dba.stagetodbo
go
