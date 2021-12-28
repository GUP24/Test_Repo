   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_ErrorReport_GetPrefs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_ErrorReport_GetPrefs]
GO
  
              
CREATE PROCEDURE [dbo].[sp_util_ErrorReport_GetPrefs]      
  (      
    @ErrTableName	as varchar(255)
  )      
      
      
AS      
      
      
/***********************************************************************************      
Purpose : This Proc will get additional info from mapErrorReportPrefs if the table  
          is listed there to be used in creating error report for the job passed in      
      
Inputs  :   JobID      
        
Returns :   None      
      
Authors : Eric Vaughn   06/05/2008      
      
History: Eric Vaughn   06/05/2008  Created      
         
Notes:        
      
Sample:      
      
DECLARE @ErrTableName  varchar      
      
      
SET  @ErrTableName    = 'BAFFInEmployees'     
      
EXEC  [dbo].[sp_util_ErrorReport_GetPrefs]   @intJobsID      
                  
                  
*******************************************************************/      
    
SELECT merp.[TableName],merp.[ErrorTableName],merp.[GroupProcessOrder],merp.[RecordType],
merp.[EmpSSN],merp.[EmpName],merp.[EntityAffected],merp.[JoinStatement]
FROM mapErrorReportPrefs merp
WHERE merp.[TableName] = @ErrTableName
  
  