--exec dba.stagetodbo       
CREATE PROCEDURE [stage].[sp_getJobsRegistryAccess_Keys]    
(    
    @intJobID  as int    
)      
AS    
    
/******************************************************************    
Purpose : This Proc will get a list of Acccesible JobRegistry Keys for the current job  
    
Inputs :    
    
Returns :    
    
Authors : Sean Dwyer  3/28/2013  
    
History : Seamus Cunningham 16/Sept/2014   
    
Notes : QC:196539 - Change how Jobs Registry Access works in Mapper            
  Need to set Registry Access up so that is can be configured from within Mapper Developer Edition      
    
*******************************************************************/    
    
SELECT     
 JRA.mapInterfaceTypeID,    
 JRA.KeyValue,    
 J.*,    
 I.*         
FROM mapJobsRegistryAccess2 JRA             
 INNER JOIN mapJobs J ON J.mapJobsID = @intJobID        
 LEFT OUTER JOIN mapInterfaceTypes I ON I.mapInterfaceTypeID = J.mapInterfaceTypeID         
WHERE JRA.mapInterfaceTypeID = J.mapInterfaceTypeID       
AND  JRA.AccessFromBA = 1    
    
RETURN   
    