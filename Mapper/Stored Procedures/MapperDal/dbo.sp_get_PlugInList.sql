--exec dba.StageToDbo  
  
CREATE procedure [stage].[sp_get_PlugInList]            
(    
 @bActivePlugInsOnly bit = 1    
)    
AS          
          
/******************************************************************          
Purpose : This Proc will return all Mapper UI PlugIns     
       
Authors : Gaye Finn 01/24/2013    
    
History :           
    
exec [sp_get_PlugInList]     
*******************************************************************/          
    
    
BEGIN    
    
SELECT   
p.mapPlugInName,  
p.[Active],  
p.[DataChangeDate],  
CAST(s.items AS Int) AS mapBusinessAreaID   
FROM [mapPluginVisibility] p  
OUTER APPLY dbo.SplitWithNulls(p.mapBusinessAreaIDList, ';') s     
WHERE     
 (p.Active=1 AND @bActivePlugInsOnly= 1) OR (@bActivePlugInsOnly= 0)    
     
END    
    
RETURN      
      