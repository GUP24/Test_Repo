CREATE PROCEDURE [dbo].[sp_sync_JobVBiMaxOutbound]  
        (    
        @intJobsID  as int    
        )    
    
  
AS    
    
    
/******************************************************************    
Purpose : This Proc will populate Buiness Edition Mapper for iMax XML Outbound to Benefit Focus    
    
Inputs  : 30012 3953  
      
Returns : None    
    
Authors : Patrick Killalea  11/3/2015    
    
History:     
    
Notes:      
    
Sample:    
    
DECLARE @varValue varchar(255)    
    
exec  sp_$SPName 'sp_sync_JobVBiMaxOutbound', @varValue OUTPUT    
    
SELECT @varValue    
    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
    
SELECT *    
FROM mapJobVBiMaxOutbound    
WHERE mapJobID = @intJobsID    
    
    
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
