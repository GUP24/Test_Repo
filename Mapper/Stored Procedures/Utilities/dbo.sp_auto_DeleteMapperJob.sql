create procedure stage.sp_auto_DeleteMapperJob      
(      
 @intJobsID  as int    
)    
    
AS    
    
/******************************************************************      
Purpose :  This Proc will delete all table entries for a particular job in Mapper     
      
Inputs  :  intJobsID - Job ID to be deleted      
        
Returns :  None      
      
Authors :  Richard W Collins Created  7/19/2004    
      
History:   Richard W Collins Modified 8/11/2004    
   Removed the @intEmployers parameter for this sp since    
   we do not want to delete from the job registry per Thuy.    
      
   Also added code to delete the mapJobFileCompressionErrorReport    
   before the mapErrorReport per Thuy.      
    
  Richard W Collins Modified 9/20/2004    
   Added Deletion for mapExecuteStatements per Thuy    
    
  Richard W Collins Modified 11/02/2004    
   Added Deletion for mapFieldRules       
       
  Gopala    Modified 07/07/2009    
   Added Deletion for mapJobsESOConfig and mapJobsESOFieldConfig    
       
  Jeremy Gannaway  Modified 04/21/2011    
   Added Deletion for mapJobBASDataLoaderConfig    
   Added Deletion for mapJobSSISPackageConfig    
   Added Deletion for mapJobBASPolicy    
   Added Deletion for mapJobsTrackChanges    
      
  Jeremy Gananway  Modified 08/13/2011    
   Added Deletion for mapX12LoadLocations    
       
  Jeremy Gannaway  Modified 02/05/2012    
   Added Deletion for mapJobVBGroup    
   Added Deletion for mapJobVBProduct    
   Added Deletion for mapJobsEmailBodySubjectToMappings    
       
  Jeremy Gannaway  Modified 02/27/2013    
   Added Deletion for mapJobSSRSReportConfig    
   Added Deletion for mapJobSSRSReportParameter    
       
  Jeremy Gannaway  Modified 06/10/2013    
   Added logging    
       
  Jeremy Gannaway  Modified 08/02/2013    
   Added Deletion for mapJobFileCleanupConfig    
       
  Jeremy Gannaway  Modified 10/06/2013    
   Added mapAutoLoadConfig    
       
  Richard Collins  Modified 02/17/2014    
   Added mapJobETSPolicy    
       
  Richard Collins  Modified 02/21/2014    
   Added mapJobDataConfig    
       
        Richard Collins     Modified    08/14/2014    
            Added mapJobGenericConfig       

  Sean Macklin Modified 03/11/2015 Added mapJobVBGroupProduct
    
Notes:        
      
Sample:      
      
DECLARE  @intJobsID     
SET   @intJobsID = (JobID to be deleted)    
    
exec  sp_sp_auto_DeleteMapperJob @intJobsID      
      
      
*******************************************************************/      
      
SET NOCOUNT OFF    
    
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
DECLARE @varEmp    varchar(255)      
DECLARE @intCurrentServer int      
DECLARE @varTemp   varchar(50)      
DECLARE @intFTPID   int      
    
SET @varMessage = SUSER_SNAME()    
EXEC sp_dp_LogDataProcessorState   @intJobsID, -1, 0, 'sp_auto_DeleteMapperJob', @varMessage    
    
--Delete the Job DM Field    
DELETE     
FROM mapDMField    
WHERE mapJobsID =  @intJobsID      
    
--Delete the Job Clause Relation      
DELETE      
FROM mapDMTableClause      
WHERE mapJobsID = @intJobsID      
      
--Delete the DM Table      
DELETE      
FROM mapJobsDMTable      
WHERE mapJobsID = @intJobsID      
      
--Delete the Segments      
DELETE      
FROM mapJobsSegment      
WHERE mapJobsID = @intJobsID      
    
--Delete the Loop    
DELETE      
FROM mapJobsLoop      
WHERE mapJobsID =  @intJobsID      
    
/*    
    
 Richard W Collins 08/11/2004    
 Removed per Thuy    
    
--Delete mapEmployersRegistry    
DELETE      
FROM mapEmployersRegistry      
WHERE mapEmployersID=  @intEmployersID    
*/    
    
--Delete the Job Reg      
DELETE      
FROM mapJobsRegistry      
WHERE mapJobsID=  @intJobsID      
      
/*    
--Delete the Conversion Table    
*/    
DELETE      
FROM Conversion      
WHERE mapJobsID=  @intJobsID      
    
-- Delete 834 Conversions for Job    
DELETE    
FROM map834Conversion    
WHERE mapJobsID=  @intJobsID      
    
/*    
 Richard W. Collins 08/11/2004    
 Delete mapJobFileCompressionErrorReport before deleting    
 the mapErrorReports per Thuy.    
     
*/    
--Delete the mapJobFileCompressionErrorReport    
DELETE    
FROM mapJobFileCompressionErrorReport      
Where mapJobsID = @intJobsID    
    
--Delete the mapErrorReports    
DELETE    
FROM mapErrorReport    
Where mapJobsID = @intJobsID    
    
--Delete the Process Order      
DELETE      
FROM mapProcessOrder      
WHERE mapJobsID=  @intJobsID      
      
--Delete the mapBusiness Rules      
DELETE      
FROM mapBusinessRules      
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapJobFileCompressionFileCreator    
DELETE    
FROM mapJobFileCompressionFileCreator    
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapJobsEmailTo Rules      
DELETE    
FROM mapJobsEmailTo    
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapJobsDecryption      
DELETE      
FROM mapJobsDecryption      
WHERE mapJobsID=  @intJobsID      
    
--Delete mapJobEncryption    
DELETE    
FROM mapJobEncryption    
Where mapJobsID = @intJobsID    
    
--Delete mapJobZip    
DELETE    
FROM mapJobZip    
Where mapJobsID = @intJobsID    
    
--Delete mapJobFileCompression    
DELETE    
FROM mapJobFileCompression    
Where mapJobsID = @intJobsID    
    
--Delete the mapErrors      
DELETE      
FROM mapErrors      
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapFileLoadLocations    
DELETE      
FROM mapFileLoadLocations      
WHERE mapJobsID=  @intJobsID      
    
/*    
--Delete the mapFieldRelations    
*/    
DELETE      
FROM mapFieldRelations      
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapFileCreator      
DELETE      
FROM mapFileCreator      
WHERE mapJobsID=  @intJobsID      
    
/*    
--Delete the mapJobsFTP    
*/    
DELETE    
FROM mapJobsFTP    
WHERE mapJobsID=  @intJobsID      
      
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
WHERE mapJobsID = @intJobsID    
    
-- Delete the mapFieldRules    
DELETE    
FROM mapFieldRules    
WHERE mapJobsID =  @intJobsID    
    
-- Delete the mapJobsESOFieldConfig    
DELETE    
FROM mapJobsESOFieldConfig    
WHERE mapJobsID =  @intJobsID    
    
-- Delete the mapJobsESOConfig    
DELETE    
FROM mapJobsESOConfig    
WHERE mapJobsID =  @intJobsID    
    
-- Delete the mapJobsEmailBodySubjectToMappings    
DELETE    
FROM mapJobsEmailBodySubjectToMappings    
WHERE mapJobsID =  @intJobsID    
    
--Delete the mapJobs      
DELETE      
FROM mapJobs      
WHERE mapJobsID=  @intJobsID      
    
--Delete the mapJobBASDataLoaderConfig    
DELETE    
FROM mapJobBASDataLoaderConfig    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobSSISPackageConfig    
DELETE    
FROM mapJobSSISPackageConfig    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobBASPolicy    
DELETE    
FROM mapJobBASPolicy    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobsTrackChanges    
DELETE    
FROM mapJobsTrackChanges    
WHERE mapJobsID = @intJobsID    
    
--Delete the mapX12LoadLocations    
DELETE    
FROM mapX12LoadLocations    
WHERE mapJobsID = @intJobsID    
    
--Delete the mapJobVBGroup    
DELETE    
FROM mapJobVBGroup    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobVBProduct    
DELETE    
FROM mapJobVBProduct    
WHERE mapJobID = @intJobsID    
    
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
    
--Delete the mapJobETSPolicy    
DELETE    
FROM mapJobETSPolicy    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobDataConfig    
DELETE    
FROM mapJobDataConfig    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobGenericConfig    
DELETE    
FROM mapJobGenericConfig    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobDataConfigDetail   
DELETE    
FROM mapJobDataConfigDetail    
WHERE mapJobID = @intJobsID    
    
--Delete the mapJobVBGroupProduct
Delete
From mapJobVBGroupProduct
Where mapJobID = @intJobsID     
           
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
      
  GOTO ERRORHANDLER      
 END      
      
RETURN      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'      
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
