   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_ErrorReport_GetErrorDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_ErrorReport_GetErrorDetails]
GO
  
    
CREATE PROCEDURE [dbo].[sp_util_ErrorReport_GetErrorDetails]    
  (    
    @sql		 as varchar(1000)
  )    
    
    
AS    
    
    
/***************************************************************************************    
Purpose : This Proc will get additional info from the table name retrieved from 
          mapErrorReportPrefs to be used in creating error report for the job passed in    
    
Inputs  :   @sql	as varchar(1000)
      
Returns :   None    
    
Authors : Eric Vaughn   06/05/2008    
    
History: Eric Vaughn   06/05/2008  Created    
       
Notes:      
    

SAMPLE:

DECLARE @sql as varchar(1000)

SET @sql = 'SELECT ' + @EmpSSN + ' AS EmpSSN,' + @EmpName + ' AS EmpName,' + @ColumnName + ' AS FieldName,' + @CampusData + ' AS CampusData FROM ' + @JoinStatement + 'WHERE RecordID = ' + @RecordID
sp_util_ErrorReport_GetErrorDetails @sql
                
*******************************************************************/    


EXEC(@sql)