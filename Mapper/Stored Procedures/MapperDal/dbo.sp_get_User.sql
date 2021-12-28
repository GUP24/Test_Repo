CREATE PROCEDURE stage.sp_get_User
(
	@varUserID varchar(50) = NULL
)
AS  
  
/******************************************************************  
Purpose	:	This Proc will get all mapUsers or a specific mapUser

Inputs  :	@varUserID - pass in a userid to only return that user's
						 info
    
Returns :	mapUser record
  
Authors :	Jeremy Gannaway		11/22/2011  
  
History	:    
 
Notes	:  

*******************************************************************/  
SELECT *
FROM mapUser U
WHERE UserID = @varUserID OR @varUserID IS NULL

GO

EXEC	dba.StageToDBO

GO