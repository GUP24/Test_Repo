/******************************************************************************************  
PROCEDURE NAME: stp_S_eeWebPagesByWebPageType  
AUTHOR:  Leland Von Hollen  
DATE CREATED: 4/16/2008  
MODIFICATION HISTORY:  
DATE  MODIFIED BY MODIFICATION  
----------   -----------    ------------------------------------------------------------  
********************************************************************************************/  
CREATE PROCEDURE STAGE.stp_S_eeWebPagesByWebPageType  
 @WebPageType int  
  
AS  
  
SELECT *  
FROM eeWebPage  
WHERE WebPageType = @WebPageType  
ORDER BY eeWebPageID