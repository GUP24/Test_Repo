CREATE PROCEDURE stage.sp_get_SecurityLevels

AS  
  
/******************************************************************  
Purpose	:	This Proc will return all the data in mapSecurityLevel

Inputs  :	
    
Returns :	
  
Authors :	Jeremy Gannaway		06/11/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

SELECT *
FROM mapSecurityLevel

GO

EXEC	dba.StageToDBO

GO