/******************************************************************************************  
PROCEDURE NAME: stp_I_WebPagePerformance  
AUTHOR:  Leland Von Hollen  
DATE CREATED: 4/21/2009  
MODIFICATION HISTORY:  
DATE  MODIFIED BY MODIFICATION  
----------   -----------    ------------------------------------------------------------  
********************************************************************************************/  
CREATE PROCEDURE STAGE.stp_I_WebPagePerformance  
 @eeWebPageID int,  
 @LogonID int,  
 @LoadTime decimal(12,6),  
 @WebServer varchar(30)
  
AS  
  
SET NOCOUNT ON  
  

INSERT INTO WebPagePerformance (eeWebPageID, LogonID, LoadTime, WebServer)  
 VALUES (@eeWebPageID, @LogonID, @LoadTime, @WebServer)  
  
  