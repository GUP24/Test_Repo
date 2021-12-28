   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_VerifyLoginID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_VerifyLoginID]
GO



CREATE PROCEDURE [dbo].[sp_mcc_VerifyLoginID]
	(
			@vcWindowsID  	as 	varchar(50),  
        	@intLoginID 	as	int    		OUTPUT  
       )  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will return the mccLoginID from mccLogon table
  
  
Inputs  :   vcWindowsID  
    
Returns :   @intmccLoginID  
 
  
Authors :  Richard W Collins	12/10/2007
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_mcc_VerifyLoginID 'DOMAIN\username'  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intDeskTop  int      
  
/*  
DECLARE @vcWindowsID  as varchar(50)  
DECLARE @intDeskTopLevel int      
  
SET  @vcWindowsID  =  'DOMAIN\username'  
SET  @intDeskTopLevel = 0  
*/  
  
SET NOCOUNT ON

/*************************************************  
Return LoginID from mccLogin table in the Mapper Database  
*************************************************/  
SELECT 	@intLoginID   =  mccLoginID
FROM 	mccLogin  
WHERE 	WindowsID  =  @vcWindowsID  

		

SET NOCOUNT OFF





GO

