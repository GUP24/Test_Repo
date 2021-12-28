 /****** Object:  Stored Procedure dbo.sp_get_FieldFormats_For_Inbound_Job_Only    Script Date: 2002-05-13 3:23:37 PM ******/                      
 --EXEC DBA.StageToDbo          
CREATE procedure [STAGE].sp_get_ValidationFieldFormatsForJob                      
 (                       
   @mapJobID as int                  
 )                      
                      
AS                      
                      
BEGIN                      
                      
/*                      
                  
** HISTORY:                      
** 05/31/2012 G Finn - Created.                  
 
   03/12 GFINN - Mofidied Table Name (QC#171922)                 
This SP will return a list of Field Formats associated with a Job                  
*/                      
                     
SELECT                   
 F.*,V.mapValidationType,V.mapRegExORSQLStatement,V.mapMinRange,V.mapMaxRange, FT.FieldTypeName                  
FROM                   
mapFieldFormats AS F                  
INNER JOIN mapTCSValidationConfig FV ON F.mapFileFormatsID = FV.mapFileFormatsID              
LEFT JOIN mapValidations V ON F.mapValidationID = V.mapValidationID               
LEFT JOIN mapFieldType FT ON F.mapFieldTypeID = FT.mapFieldTypeID           
WHERE                  
F.FileActive  =  1                
ORDER BY                      
F.mapFileFormatsID,F.FieldOrder                      
                  
                  
END 