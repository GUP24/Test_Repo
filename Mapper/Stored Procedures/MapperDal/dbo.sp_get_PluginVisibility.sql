CREATE PROCEDURE stage.sp_get_PluginVisibility    
     
AS      
      
/******************************************************************      
Purpose : This Proc will return the Plugin Visibilty for all UI Plugins  
        
Authors : Sean Dwyer  03/01/2013    
      
History :        
     
exec [sp_get_PluginVisibility]     
    
*******************************************************************/      
BEGIN      
    
SELECT *    
FROM mappluginvisibility    
  
END      
      
RETURN 

GO

EXEC DBA.StageToDbo
