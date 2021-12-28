Create Procedure [dbo].[sp_get_ExcelFileFormats]      
 (      
 @iEmpID int,    
 @iJobID int    
 )      
    
As Begin    
/******************************************************************    
Purpose : This Proc will get a list of Excel File Formats from the mapFieldFormats Table for the JobID entered    
    
Inputs  : ClientID    
    JobID    
    
Returns : List of Excel File Formats   
    
Authors : Séamus Cunningham Jan/2015   
    
History:     
    
Notes:      
-- EXEC DBA.StageToDBO  
    
Example: EXECUTE [sp_get_ExcelFileFormats]   22067 , 3801    
*******************************************************************/   
  
SET NOCOUNT ON  
  
Select Distinct   
 FF.HeaderName,   
 FF.Length,   
 Case   
  When FF.Justification = 'L' Then 1   
  When FF.Justification = 'R' Then 3  
  Else 2   
 END as Justification  
From   
 mapFieldFormats FF   
 join mapFileCreator FC   
  On FC.mapFileFormatsID = FF.mapFileFormatsID  
Where FC.mapJobsId = @iJobID  
  
RETURN    
END 

go
dba.stagetodbo
go
