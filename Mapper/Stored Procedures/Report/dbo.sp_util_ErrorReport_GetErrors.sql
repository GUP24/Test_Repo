   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_ErrorReport_GetErrors]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_ErrorReport_GetErrors]
GO
  
    
CREATE PROCEDURE [dbo].[sp_util_ErrorReport_GetErrors]    
  (    
    @intJobsID    as int    
  )    
    
    
AS    
    
    
/*********************************************************************************    
Purpose : This Proc will get errors from mapErrors and error details from 
          mapErrorCodes to be used in creating error report for the job passed in    
    
Inputs  :   JobID    
      
Returns :   None    
    
Authors : Eric Vaughn   06/05/2008    
    
History: Eric Vaughn   06/05/2008  Created    
       
Notes:      
    
Sample:    
    
DECLARE @intEmployersID  int    
DECLARE @intJobsID   int    
    
SET  @intJobsID    = 1198    
    
EXEC  [dbo].[sp_util_ErrorReport_GetErrors]   @intJobsID    
                
                
*******************************************************************/    
  
SELECT me.[RecordID],me.[ColumnName] AS FieldName,me.[TableName],me.[CampusData],me.[ErrorType],me.[mapErrorCodesID],
mec.[ErrorName],mec.[ErrorDescription],mec.[RecordType],mec.[EmpSSN],mec.[EmpName],mec.[EntityAffected],
mec.[ColumnName],mec.[ErrorData],mec.[FileData],mec.[CampusData]
FROM mapErrors me 
INNER JOIN mapErrorCodes mec on mec.[mapErrorCodesID]=me.[mapErrorCodesID]
WHERE me.[mapJobsID] = @intJobsID
ORDER BY me.[ErrorType], me.[mapErrorCodesID]