-- exec dba.stagetodbo    
  
CREATE PROCEDURE [STAGE].[sp_Sync_Delete_Job]              
        (              
        @intEmployersID as int,               
        @intJobsID  as int              
        )              
              
              
AS              
              
              
/******************************************************************              
Purpose : This Proc will               
              
Inputs  :   EmployersID              
   JobID              
                
Returns :   None              
              
Authors : Christopher Richards  $Date              
              
History: Thuy Bui   Modified 09/20/2004  Added code for mapExecuteStatements              
               
  Richard W Collins   Modified 11/02/2004  Added code for mapFieldRules              
               
  Richard W Collins   Modified 01/26/2009  Added code for several tables              
          
  Gaye Finn   Mofified 12/02/2010  Added code for mapjobsTrackChanges table              
               
  Jeremy Gannaway  Modified 03/18/2011  Added code for mapJobSSISPackageConfig and mapJobBASPolicy              
               
  Jeremy Gannaway  Modified 04/21/2011  Added code for mapJobBASDataLoaderConfig              
          
  Gaye Finn   Modified 05/09/2011  Added mapFileSorter (QC# 120737)            
            
  Jeremy Gannaway  Modified 08/13/2011  Added mapX12LoadLocations          
            
  Gaye Finn   Modified 09/01/2011  Added mapJobETSPolicy,mapJobFMLDataLoaderConfig           
            
  Gaye Finn   Modified 11/02/2011  Added mapDWProducts          
          
  Jeremy Gannaway Modified 02/05/2012 Added mapJobVBGroup, mapJobVBProduct, and mapJobsEmailBodySubjectToMappings        
          
  Jeremy Gannaway Modified 02/27/2013 Added mapJobSSRSReportConfig and mapJobSSRSReportParameter        
          
  Jeremy Gannaway Modified 06/10/2013 Added logging        
          
  Jeremy Gannaway Modified 08/02/2013 Added mapJobFileCleanupConfig        
          
  Jeremy Gannaway Modified 10/06/2013 Added mapAutoLoadConfig        
        
  Rebecca Curran Modified 03/07/2014 Added mapJobDataConfig      
      
  Richard Collins Modified 08/14/2014 Added mapJobGenericConfig     
    
  Rebecca Curran Modified 02/24/2015 Added mapJobDataConfigDetail      
  
  Sean Macklin Modified 03/11/2015 Added mapJobVBGroupProduct

  Scott Powell Modified 09/14/2016 Added mapJobContactDetails

      
Notes:                
              
Sample:              
              
exec  sp_Sync_Delete_Job xxx, xxx              
*******************************************************************/              
              
DECLARE @intError  int              
DECLARE @varMessage  varchar(255)              
DECLARE @varSPName  varchar(50)              
        
SET @varMessage = SUSER_SNAME()        
EXEC sp_dp_LogDataProcessorState   @intJobsID, -1, 0, 'sp_Sync_Delete_Job', @varMessage        
              
/*              
DECLARE @intEmployersID as int,               
  @intJobsID   as int              
SELECT @intEmployersID = xxx,               
  @intJobsID   = xxx              
*/              
    
delete
from mapFileLoadLog
where mapJobsID = @intJobsID

delete
from mapjobslog
where mapJobsID = @intJobsID	

delete
from mapJobsQueue
where mapJobsID = @intJobsID
	          
--Delete the Conversion Table              
DELETE              
FROM Conversion              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the 834 Conversion Table              
DELETE              
FROM map834Conversion              
WHERE mapJobsID = @intJobsID              
              
              
--Delete Error Report Groupings              
DELETE ERG              
FROM mapErrorReportGroupings ERG              
  INNER JOIN mapErrorReport ER              
   ON ERG.mapErrorReportID = ER.mapErrorReportID              
WHERE ER.mapJobsID = @intJobsID              
              
              
--Delete DM Fields              
DELETE              
FROM mapDMField              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the Job Clause Relation              
DELETE              
FROM mapDMTableClause              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the DM Table              
DELETE           
FROM mapJobsDMTable              
WHERE mapJobsID = @intJobsID              
              
              
--Delete 834 Conversions              
DELETE               
FROM map834Conversion              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the Loop and Segments              
DELETE              
FROM mapJobsSegment              
WHERE mapJobsID = @intJobsID              
              
              
DELETE              
FROM mapJobsLoop              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the Job Reg              
DELETE              
FROM mapJobsRegistry              
WHERE mapJobsID = @intJobsID              
              
         
--Job Decryption              
DELETE              
FROM mapJobsDecryption              
WHERE mapJobsID = @intJobsID              
              
              
--Email              
DELETE              
FROM mapJobsEmailTo              
WHERE mapJobsID = @intJobsID              
              
              
--FileLoadLocations              
DELETE              
FROM mapFileLoadLocations              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the Process Order              
DELETE              
FROM mapProcessOrder              
WHERE mapJobsID=  @intJobsID              
              
              
--Delete the mapBusiness Rules              
DELETE              
FROM mapBusinessRules              
WHERE mapJobsID=  @intJobsID              
              
              
--Delete the mapErrors              
DELETE              
FROM mapErrors              
WHERE mapJobsID=  @intJobsID              
              
              
--Delete Compression / Error              
DELETE              
FROM mapJobFileCompressionErrorReport              
WHERE mapJobsID = @intJobsID              
              
              
--Delete FileCompresssion / FileCreator              
DELETE              
FROM mapJobFileCompressionFileCreator              
WHERE mapJobsID = @intJobsID              
              
              
--Delete Job Zip              
DELETE              
FROM mapJobZip              
WHERE mapJobsID = @intJobsID              
              
              
--Delete Job Enryption              
DELETE              
FROM mapJobsEncryption              
WHERE mapJobsID = @intJobsID              
              
              
--Delete Job Enryption              
DELETE              
FROM mapJobEncryption              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the File Compression              
DELETE              
FROM  mapJobFileCompression              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the mapFileCreator              
DELETE              
FROM mapFileCreator              
WHERE mapJobsID=  @intJobsID              
              
              
--ErrorReport              
DELETE              
FROM mapErrorReport              
WHERE mapJobsID = @intJobsID              
              
              
--FTP Infop              
DELETE              
FROM mapJobsFTP              
WHERE mapJobsID = @intJobsID              
              
              
--Delete the mapJobsFileFormats              
DELETE              
FROM mapJobsFileFormats              
WHERE mapJobsID=  @intJobsID              
              
              
--Delete the mapJobsPrefs              
DELETE              
FROM mapJobsPrefs              
WHERE mapJobsID=  @intJobsID              
              
              
--Delete the mapExecuteStatements              
DELETE              
FROM mapExecuteStatements              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapFieldRelations              
DELETE              
FROM mapFieldRelations              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapFieldRules              
DELETE              
FROM mapFieldRules              
WHERE mapJobsID=  @intJobsID              
              
--Delete the carVWBCCP              
DELETE               FROM carVWBCCP              
WHERE mapJobsID=  @intJobsID              
              
--Delete the carJSLPayCycle              
DELETE              
FROM carJSLPayCycle              
WHERE mapJobsID=  @intJobsID              
              
--Delete the carGLTC              
DELETE              
FROM carGLTC              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapJobsESOFieldConfig              
DELETE              
FROM mapJobsESOFieldConfig              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapJobsESOConfig              
DELETE              
FROM mapJobsESOConfig              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapJobsTrackChanges              
DELETE              
FROM mapJobsTrackChanges              
WHERE mapJobsID=  @intJobsID              
              
--Delete the mapJobBASPolicy               
DELETE              
FROM mapJobBASPolicy              
WHERE mapJobID = @intJobsID              
              
--Delete the mapJobSSISPackageConfig              
DELETE              
FROM mapJobSSISPackageConfig              
WHERE mapJobID = @intJobsID              
              
--Delete the mapJobBASDataLoaderConfig              
DELETE              
FROM mapJobBASDataLoaderConfig              
WHERE mapJobID = @intJobsID              
              
--Delete the mapFileSorter              
DELETE              
FROM mapFileSorter             
WHERE mapJobID=  @intJobsID              
          
--Delete the mapX12LoadLocations              
DELETE              
FROM mapX12LoadLocations             
WHERE mapJobsID=  @intJobsID             
            
            
--Delete the mapJobETSPolicy              
DELETE              
FROM mapJobETSPolicy             
WHERE mapJobID=  @intJobsID           
          
--Delete the mapJobFMLDataLoaderConfig              
DELETE              
FROM mapJobFMLDataLoaderConfig             
WHERE mapJobID=  @intJobsID           
           
--Delete the mapDWProducts              
DELETE              
FROM mapDWProducts            
WHERE mapJobID=  @intJobsID           
        
--Delete the mapJobVBGroup              
DELETE              
FROM mapJobVBGroup            
WHERE mapJobID=  @intJobsID         
        
--Delete the mapJobVBGroup              
DELETE              
FROM mapJobVBProduct            
WHERE mapJobID=  @intJobsID         
        
-- Delete the mapJobsEmailBodySubjectToMappings        
DELETE        
FROM mapJobsEmailBodySubjectToMappings        
WHERE mapJobsID= @intJobsID        
              
--Delete the mapJobSSRSReportConfig        
DELETE        
FROM mapJobSSRSReportConfig        
WHERE mapJobID = @intJobsID        
        
--Delete the mapJobSSRSReportParameter        
DELETE        
FROM mapJobSSRSReportParameter        
WHERE mapJobID = @intJobsID        
              
--Delete the mapJobFileCleanupConfig        
DELETE        
FROM mapJobFileCleanupConfig        
WHERE mapJobID = @intJobsID        
        
--Delete the mapAutoLoadConfig        
DELETE         
FROM mapAutoLoadConfig        
WHERE mapJobsID = @intJobsID        
           
--Delete the mapJobDataConfig      
DELETE         
FROM mapJobDataConfig        
WHERE mapJobID = @intJobsID        
    
--Delete the mapJobGenericConfig      
DELETE         
FROM mapJobGenericConfig        
WHERE mapJobID = @intJobsID        
         
--Delete the mapJobs              
DELETE              
FROM mapJobs              
WHERE mapJobsID=  @intJobsID              
   
--Delete the mapJobDataConfigDetail  
DELETE         
FROM mapJobDataConfigDetail  
WHERE mapJobID = @intJobsID     

--Delete the mapJobVBGroupProduct
Delete
From mapJobVBGroupProduct
Where mapJobID = @intJobsID  

--Delete the mapJobContactDetails
Delete
From mapJobContactDetails
Where mapJobsID = @intJobsID      
           
              
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
              
  GOTO ERRORHANDLER              
 END              
              
              
RETURN              
              
              
ERRORHANDLER:              
 --Get the SP Name from the SysObjects Table              
 SELECT @varSPName = Name              
 FROM SysObjects              
 WHERE ID = @@PROCID              
           
 -- Store the Error Message in the var              
 SELECT @varMessage =               
  CASE @intError              
   WHEN 1 THEN 'Error! There was a Problem Deleting job!'              
  END              
              
 --This will Raise the Error with the SP Name :: Error Message Set Above              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')              
 RAISERROR(@varMessage, 16, 1)              
              
 RETURN 

 go
 dba.stagetodbo
 go
