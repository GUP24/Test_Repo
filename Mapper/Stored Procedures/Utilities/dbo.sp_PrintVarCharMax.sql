CREATE PROCEDURE stage.sp_PrintVarCharMax  
(  
 @text varchar(MAX)  
)  
AS 

/******************************************************************
Purpose :	Print varchar(max) datatypes

Inputs  :   Text to print
		
Returns :   None

Authors	:	Jeremy Gannaway			05/05/2010

History:	

Notes:		

*******************************************************************/
 
BEGIN  
  
 DECLARE @intLoops int  
 SET @intLoops = LEN(@text)/8000  
  
 IF (@intLoops = 0)  
  PRINT @text  
 ELSE  
 BEGIN   
  WHILE @intLoops > -1  
  BEGIN  
     
   IF(@intLoops = 0)  
    PRINT @text  
   ELSE  
   BEGIN      
    PRINT SUBSTRING(@text, 1, 8000)  
    SET @text = SUBSTRING(@text, 8001, LEN(@text) - 8000)  
   END   
     
   SET @intLoops = @intLoops - 1  
  END  
 END  
  
END  

GO

EXEC	dba.StageToDBO