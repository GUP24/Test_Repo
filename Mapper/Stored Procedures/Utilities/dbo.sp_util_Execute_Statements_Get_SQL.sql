  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_Execute_Statements_Get_SQL]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_Execute_Statements_Get_SQL]
GO

  
CREATE PROCEDURE [dbo].[sp_util_Execute_Statements_Get_SQL]  
  (  
    @intEmployersID  as int,     
    @intJobsID    as int  
  )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will get SQL statements that need to be run   
   for the employer/job passed in  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Eric Vaughn   05/13/2008  
  
History: Eric Vaughn   05/13/2008  Created  
     
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
  
SET  @intEmployersID  = 50  
SET  @intJobsID    = 486  
  
EXEC  [dbo].[sp_util_Execute_Statements_Get_SQL]   @intEmployersID,   
              @intJobsID  
              
              
*******************************************************************/  
  
SELECT mes.[mapExecuteStatementsID], mes.[mapServerAddressesID], mes.[SQL]  
FROM mapExecuteStatements mes  
WHERE mes.[mapEmployersID] = @intEmployersID  
AND mes.[mapJobsID] = @intJobsID  
AND mes.[Completed] = 0  
ORDER BY mes.[ProcessOrder], mes.[mapServerAddressesID]