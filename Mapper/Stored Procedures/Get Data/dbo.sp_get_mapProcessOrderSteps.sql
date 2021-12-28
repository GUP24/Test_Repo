CREATE procedure [STAGE].[sp_get_mapProcessOrderSteps]          
  (  
   @intJobsID int,  
   @intEmployersID int,  
   @intActiveProcess int = 1  
  )  
AS        
        
/******************************************************************        
Purpose : This Proc will return active process order steps for a job  
         
Returns :   None        
        
Authors : Jeremy Gannaway  Created   07/04/2011        
        
History:         
        
Notes:          
        
Sample:        
        
EXEC  sp_get_mapProcessOrderSteps 99999, 1446  
*******************************************************************/        
              
SELECT *   
FROM MapProcessOrder mpo   
 INNER JOIN MapFunctions mf   
  ON mpo.mapFunctionsID = mf.mapFunctionsID   
WHERE mapEmployersId = @intEmployersID  
 AND mpo.mapJobsID = @intJobsID  
 --AND mpo.ActiveProcess = @intActiveProcess   
ORDER BY mpo.ProcessOrder   

GO

EXEC DBA.StageToDBO

GO