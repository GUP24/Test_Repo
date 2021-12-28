   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_ServerAndDBName]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_ServerAndDBName]
GO

CREATE PROCEDURE [dbo].[sp_get_ServerAndDBName]  
	(  
 			@varServerName 	as varchar(50) OUTPUT,
 			@varDBName 		as varchar(50) OUTPUT
	)  
  
AS  
  
/******************************************************************  
Purpose : 	This Proc will return the Mapper Server and Database names
  			(called from MCC to determine current connection's Server & Database
 
  
Inputs  :    (none)
 
    
Returns :   @varServerName  
			@varDBName
  
Authors : 	Richard W Collins 	12/31/2007	TD #2272 (BAEDI) and ITG #69392
  
History:  
  
Notes:    
  
Sample:  

   
DECLARE   @varServerName      	as  varchar(25)  
DECLARE   @varDBName      		as  varchar(25)  

EXEC  sp_get_ServerAndDBName 	@varServerName OUTPUT,
								@varDBName OUTPUT
								
PRINT @varServerName
PRINT @varDBName
  

*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @dtTemp   datetime  
  
/*  
  
DECLARE   @varServerName      	as  varchar(25)  
DECLARE   @varDBName      		as  varchar(25)  
 
  
*/  


SELECT	@varServerName 	= ISNULL([ServerName],''),
		@varDBName		= ISNULL([DatabaseName],'')
FROM 	mapServerAddresses
WHERE	[mapServerAddressesID] = 1