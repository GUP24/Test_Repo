CREATE PROCEDURE stage.sp_get_iMax_Products @intJobID int

AS  
  
/******************************************************************  
Purpose	:	This Proc will return products for iMax outbound files
Inputs  :
Returns :
Authors :	Jeremy Gannaway		04/21/2014
History	: 
Notes	:
*******************************************************************/  

SELECT * 
FROM cariMaxProducts
Where mapJobId = @intJobID

GO

EXEC	dba.StageToDBO

GO