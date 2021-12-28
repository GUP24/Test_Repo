CREATE PROCEDURE stage.sp_util_ErrorReport_IgnoreTables      
      
AS      
      
      
/***********************************************************************************      
Purpose : This Proc will get a list of tables that should not be included on the
		  error report because they are not supported yet (i.e. EA, DA, etc.)
      
Inputs  :   None
        
Returns :   None      
      
Authors : Eric Vaughn   07/01/2008      
      
History: Eric Vaughn   07/01/2008  Created      
         
Notes:        
      
Sample:      
      
      
EXEC  [dbo].[sp_util_ErrorReport_IgnoreTables]
                  
                  
*******************************************************************/      
    
SELECT DISTINCT(me.[TableName]) 
FROM mapErrors me 
LEFT JOIN mapErrorReportPrefs merp ON merp.[TableName]=me.[TableName] 
WHERE merp.[TableName] IS NULL
  
  


--EXEC sp_util_ErrorReport_IgnoreTables

go
dba.stagetodbo
go
