CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapEmployers    
        (    
        @mapEmployersID int,     
        @EmployerName varchar(50),  
        @SourceExternalID INT   
        )    
    
    
AS    
    
    
/******************************************************************    
Purpose : This Proc will     
    
Inputs  :   EmployersID    
   JobID    
      
Returns :   None    
    
Authors : Christopher Richards  $Date    
    
History:    
  
G Finn 11/02/2011 New Column (QC# 140322)  
    
Notes:      
    
Sample:    
    
DECLARE @varValue varchar(255)    
    
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT    
    
SELECT @varValue    
    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
IF EXISTS(SELECT mapEmployersID FROM mapEmployers WHERE mapEmployersID = @mapEmployersID)    
 BEGIN    
  --Update    
  UPDATE  [mapEmployers]    
  SET  [EmployerName] = @EmployerName    
   ,[SourceExternalID] = @SourceExternalID  
  WHERE [mapEmployersID] = @mapEmployersID    
  
  
      
 END    
ELSE    
 BEGIN    
  --Insert    
  INSERT INTO [mapEmployers]([mapEmployersID], [EmployerName],[SourceExternalID])    
  VALUES(@mapEmployersID, @EmployerName,@SourceExternalID)    
     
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
