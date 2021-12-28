
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_Execute_Statements_Get_Server]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_Execute_Statements_Get_Server]
GO
  
  
  
CREATE PROCEDURE [dbo].[sp_util_Execute_Statements_Get_Server]  
  (  
    @intServerAddressesID  as int  
  )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will get server details for the ID passed in  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Eric Vaughn   05/13/2008  
  
History: Eric Vaughn   05/13/2008  Created  
     
Notes:    
  
Sample:  
  
DECLARE @intServerAddressesID  int  
  
SET  @intServerAddressesID  = 98  
  
  
EXEC  [dbo].[sp_util_Execute_Statements_Get_Server]   @intServerAddressesID  
              
              
*******************************************************************/  
  
SELECT msa.[ServerName], msa.[DatabaseName], msa.[UserName], msa.[Password]  
FROM mapServerAddresses msa  
WHERE msa.[mapServerAddressesID] = @intServerAddressesID  