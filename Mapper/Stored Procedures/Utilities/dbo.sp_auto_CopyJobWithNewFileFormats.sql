CREATE PROCEDURE [stage].[sp_auto_CopyJobWithNewFileFormats]      
(      
 @intSrcEmployersID as int,     
 @intJobsID  as int,    
 @intEmployersID as int,    
 @CreateNewFieldFormats as bit,
 @intNewJobID int = null output    
)      
    
AS      
    
/******************************************************************      
Purpose : This Procedure will copy an entire job from an existing job.    
   This requires the Source mapJobID and the destination mapEmployersID.    
    
      
Inputs  :   EmployersID  - Destination employer for New Job copied    
      SrcEmployersID  - Source employer for New Job copied from    
   JobID  - Source mapJobID to copy from    
    
Returns : None      
      
Authors : Richard W Collins 7/09/2004    
    
History : Richard W Collins 08/11/2004    
   Added code to copy mapJobFileCompressionErrorReport    
    
   Richard W Collins 10/18/04    
   Added code to trim JobName to 50 char prior to Inserting a new job    
    
   Richard W Collins 11/02/2004    
   Updated Where clauses for mapErrorReports and mapFileCreator    
   to prevent multiple entries from being added.    
    
   Changed Business Rule name to use only leftmost 50 char of name    
    
   Updated FileDirectory and FTP copying to copy exactly    
       
       
   Richard W Collins 08/07/2006    
   Added mapJobsTypeID to Copy on mapJobs Table    
   Added ActiveFileCreatorStep to Copy on mapFileCreator table.    
       
   Richard W Collins 5/21/2008    
   Added columns for SSIS     
   Added ESO Field Config tables    
    
    
   Gaye Fin    02/12/2010    
   Added mapJobsTrackChanges table    
       
   Jeremy Gannaway  04/21/2011    
   Added mapJobBASDataLoaderConfig    
   Added mapJobSSISPackageConfig    
       
   Jeremy Gannaway  08/13/2011    
   Added mapX12LoadLocations     
       
   Gaye Finn 09/01/2011 - Added mapJobETSPolicy,mapJobFMLDataLoaderConfig     
       
   Patrick Killalea 13/Jan/2012 - Added mapJobsEmailBodySubjectToMappings      
       
   Jeremy Gannaway  02/05/2012    
   Added mapJobVBGroup    
   Added mapJobVBProduct    
       
   Gaye Finn 11/13/2012 - Added mapInterfaceTypeID to mapJobs table copy    
       
   Bobby Viall 11/28/2012 - Changed new FTP insert values to static test values    
         to prevent files from going to the wrong client when testing jobs     
             
   Jeremy Gannaway  03/04/2013    
   Added mapJobSSRSReportConfig and mapJobSSRSReportParameter    
       
   Jeremy Gannaway  04/29/2013    
   Added new output parameter to return the new job id    
       
   Jeremy Gannaway  08/02/2013    
   Added mapJobFileCleanupConfig    
       
   Jeremy Gannaway  09/16/2013    
   Added missing columns for mapFileCreator and mapJobSSISPackageConfig tables    
       
   Richard W Collins 02/21/2014    
   Added mapJobDataConfig    
       
   Jeremy Gannaway  06/28/2014    
   Added mapJobsSyncTableRecordCount    
       
   Richard W Collins   08/14/2014    
   Added mapJobGenericConfig    
     
   Rebecca Curran 2/24/2015   
   Altered mapJobDataConfig    
   Added mapJobDataConfigDetail  
   
   Richard W Collins 3/2/2015   QC #201205
   Fixed issue with mapJobDataConfigDetail inserting on identity column

   Jeremy Gannaway	06/16/2015	QC #203178
   Added code to keep mapJobDataConfigDetailID column in sync between mapJobDataConfig and mapJobDataConfigDetail tables
      
	Larry Huse 8/11/16 - QC #206413 - Added Fields 11-30 to mapJobDataconfig and mapJobDataConfigDetail tables.
	
	Sean Macklin 28-Apr-2017
	Remove 'COPY OF' from Business Rules
	
	Sean Macklin 06-Nov-2017
	Added BurstSP to mapFileCreator
*******************************************************************/     
    
    
    
-- Example, this will copy the ask jeeves C03 job into a new Job    
-- for Activision    
    
/*    
DECLARE   @intEmployersID  int    
DECLARE   @intJobsID       int     
DECLARE   @intSrcEmployersID  int    
    
Set   @intSrcEmployersID  = 954  -- Ask Jeeves Source Employer    
Set   @intEmployersID  = 957   -- Activision mapEmployerID    
Set   @intJobsID   = 502  -- Ask Jeeves C03 - Metlife job    
*/    
    
DECLARE     @varMessage varchar(255)    
DECLARE     @varSPName  varchar(50)    
    
SET NOCOUNT ON    
    
--DECLARE @intNewJobID int    
DECLARE @intMapBusinessRulesID int    
DECLARE @intNewMapBusinessRulesID int    
DECLARE @intMapJobsFTPID int    
DECLARE @intNewMapJobsFTPID int    
DECLARE @intMapErrorReportID int    
DECLARE @intNewMapErrorReportID int    
DECLARE @intMapJobFileCompressionID int    
DECLARE @intNewMapJobFileCompressionID int    
DECLARE @intMapFileCreatorID int    
DECLARE @intNewMapFileCreatorID int    
DECLARE @strEmployerName varchar(5000)    
DECLARE @strJobDir varchar(10)    
    
DECLARE @strSQL varchar(5000)    
    
BEGIN TRANSACTION    
BEGIN TRY    
-- Save new Job ID to be used for all tables associated with this new job    
    
Select @intNewJobID = (Select max(mapJobsID)+ 1 from mapJobs)    
Select @strEmployerName = (Select EmployerName From mapEmployers Where mapEmployersID = @intEmployersID)    
Select @strJobDir = (Select Direction From mapJobs Where mapJobsID = @intJobsID)    
    
------------------------------------------------------------------------------------------------    
-- mapJobs - Jobs    
------------------------------------------------------------------------------------------------    
Insert Into mapJobs (mapJobsID,mapEmployersID, JobName, Direction, FileLoaderServerID,    
       FileLoaderArchiveServerID, SourceServerAddressID,DestServerAddressID,    
       ActiveJob,mapBAFFStandardID,mapJobsTypeID, SSISServerAddressID,mapInterfaceTypeID)    
Select @intNewJobID as mapJobsID, @intEmployersID as mapEmployersID,    
       Left('COPY OF ' + LTrim(RTrim(JobName)),50) as JobName, Direction, FileLoaderServerID,    
       FileLoaderArchiveServerID, SourceServerAddressID,DestServerAddressID,    
       ActiveJob,mapBAFFStandardID,mapJobsTypeID, SSISServerAddressID,mapInterfaceTypeID    
From     
  mapJobs    
Where    
  mapJobsID = @intJobsID    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobsPrefs - Job Preferences    
------------------------------------------------------------------------------------------------    
    
    
Insert Into mapJobsPrefs (mapJobsID,mapConfigID,TestMode,NextYearMode,OutBoundChangesOnly,    
     AuditMode,OutboundFilterPersons,OutboundFilterPersonCoverage,    
     OutboundFilterDependents,OutboundFilterDependentCoverage,    
     OutboundFilterBeneficiaryCoveragePercents)    
    
  Select @intNewJobID as mapJobsID, mapConfigID,TestMode,NextYearMode,OutBoundChangesOnly,    
     AuditMode,OutboundFilterPersons,OutboundFilterPersonCoverage,    
     OutboundFilterDependents,OutboundFilterDependentCoverage,    
     OutboundFilterBeneficiaryCoveragePercents    
  From     
    mapJobsPrefs    
  Where    
    mapJobsID = @intJobsID    
    


------------------------------------------------------------------------------------------------    
-- mapJobsFileFormats, mapFileFormats, mapFieldFormats - File Formats    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current mapFileFormats    
-- which correspond to the new mapFileFormatsID added to mapFileFormats    
-- This will allow other tables such as ProcessOrder which have the old mapFileFormatsID    
-- mapped to the New mapFileFormatsID when they are populated.    
    
CREATE TABLE #FFMap    
(    
 OldFileFormatID int NOT NULL ,    
 NewFileFormatID int NOT NULL     
)    
    
declare @intMapFileFormatsID int
declare @intNewMapFileFormatsID int
    
--Loop Through all of the Business Rules    
-- and add each one to the new job    
    
DECLARE FFCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapFileFormatsID    
FROM  mapJobsFileFormats 
Where mapJobsID = @intJobsID    
    
      
OPEN FFCSR    
 FETCH NEXT FROM FFCSR INTO @intMapFileFormatsID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      
    
    Select @intNewMapFileFormatsID = (Select max(mapFileFormatsID)+1 from mapFileFormats)    
    
    Insert Into mapFileFormats (mapFileFormatsID, FormatName, FormatDesc, Locked)    
    Select  @intNewMapFileFormatsID, left(FormatName + ' Copy',50), left(FormatDesc + ' Copy',2000),
			0 as Locked        
    From mapFileFormats    
    Where mapFileFormatsID = @intMapFileFormatsID    

	if @CreateNewFieldFormats = 1
	begin
		insert into mapFieldFormats (mapFileformatsID, mapTablesID, FieldName, FieldOrder,
										[Length], PositionStart, Justification, FileActive,
										TableFieldLength, TableActive, ZeroPad, CompareChanges,
										HeaderName, MinLength, mapRequiredID, mapFieldTypeID,
										mapDataElementID, mapPrimaryKey, mapValidationSeverity,
										mapValidationErrorMessage)
	
		select @intNewMapFileFormatsID, mapTablesID, FieldName, FieldOrder,
										[Length], PositionStart, Justification, FileActive,
										TableFieldLength, TableActive, ZeroPad, CompareChanges,
										HeaderName, MinLength, mapRequiredID, mapFieldTypeID,
										mapDataElementID, mapPrimaryKey, mapValidationSeverity,
										mapValidationErrorMessage
		from mapFieldFormats
		where mapFileFormatsID = @intMapFileFormatsID
	end

	insert into mapJobsFileFormats (mapJobsID, mapFileFormatsID, Active)
	select @intNewJobID, @intNewMapFileFormatsID, Active
	from mapJobsFileFormats
	where mapjobsid = @intJobsID
	and mapFileFormatsID = @intMapFileFormatsID
               
 -- Add Both Old and New FileFormatsID rules to the Temp table for later use    
 Set @strSQL = 'Insert Into #FFMap (OldFileFormatID, NewFileFormatID) Values ('     
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapFileFormatsID as Varchar)))) + ', '    
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapFileFormatsID as Varchar)))) + ') '    
-- Print (@strSQL)    
 Exec (@strSQL)    
    
    FETCH NEXT FROM FFCSR INTO @intMapFileFormatsID    
   END      
      
CLOSE FFCSR    
DEALLOCATE FFCSR    

   
    
------------------------------------------------------------------------------------------------    
-- mapBusinessRules - Business Rules    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current BusinessRuleIDs    
-- which correspond to the new BusinessRuleIDs added to mapBusinessRules    
-- This will allow other tables such as ProcessOrder which have the old BusinessRuleID    
-- mapped to the New BusinessRuleID when they are populated.    
    
CREATE TABLE #BRMap    
(    
 OldBRID int NOT NULL ,    
 NewBRID int NOT NULL     
)    
    
    
--Loop Through all of the Business Rules    
-- and add each one to the new job    
    
DECLARE BRCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapBusinessRulesID    
FROM  mapBusinessRules    
Where mapJobsID = @intJobsID    
    
      
OPEN BRCSR    
 FETCH NEXT FROM BRCSR INTO @intMapBusinessRulesID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      
    
    Select @intNewMapBusinessRulesID = (Select max(mapBusinessRulesID)+1 from mapBusinessRules)    
    
    Insert Into mapBusinessRules (mapBusinessRulesID, mapEmployersID,mapJobsID,RuleName,    
        mapSysProcessTypesID,SQLorSP,SystemRule,Active)    
    Select  @intNewmapBusinessRulesID, @intEmployersID, @intNewJobID, LEFT(RuleName,50) as RuleName,    
            mapSysProcessTypesID,SQLorSP,SystemRule,Active        
    From mapBusinessRules    
    Where mapBusinessRulesID = @intMapBusinessRulesID    
               
 -- Add Both Old and New Business rules to the Temp table for later use    
 Set @strSQL = 'Insert Into #BRMap (OldBRID, NewBRID) Values ('     
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapBusinessRulesID as Varchar)))) + ', '    
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapBusinessRulesID as Varchar)))) + ') '    
-- Print (@strSQL)    
 Exec (@strSQL)    
    
    FETCH NEXT FROM BRCSR INTO @intMapBusinessRulesID    
   END      
      
CLOSE BRCSR    
DEALLOCATE BRCSR    
    
------------------------------------------------------------------------------------------------    
-- Conversion - Conversion.  Table has identity column ConversionID    
------------------------------------------------------------------------------------------------    
    
  Insert Into Conversion (MapEmployersID, MapJobsID, TableName, ColumnName, MethodType,     
   CodeValue, DecodeValue, AdditionalClause)    
    
  Select @intEmployersID, @intNewJobID, TableName, ColumnName, MethodType,    
  CodeValue, DecodeValue, AdditionalClause    
  From Conversion    
  Where mapJobsID = @intJobsID    
    
    
------------------------------------------------------------------------------------------------    
-- mapjobsFTP - FTP    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current FTPIDs    
-- which correspond to the new FTPIDs added to mapJobsFTP    
-- This will allow other tables using old FTPIDs to be     
-- mapped to the New FTPIDs when they are populated.    
    
CREATE TABLE #FTPMap    
(    
 OldFTPID int NOT NULL ,    
 NewFTPID int NOT NULL     
)    
-- Loop Through all of the FTP Steps    
-- and add each one to the new job    
    
DECLARE FTPCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapJobsFTPID    
FROM    mapJobsFTP    
Where   mapJobsID = @intJobsID    
    
      
OPEN FTPCSR    
 FETCH NEXT FROM FTPCSR INTO @intMapJobsFTPID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      
    
    Select @intNewMapJobsFTPID = (Select max(mapJobsFTPID)+1 from mapJobsFTP)    
    
    Insert Into mapJobsFTP (mapJobsFTPID, mapJobsID, URL, Description,UserID,    
           Password,Path,GetFileName,DeleteFile)     
 Select  @intNewMapJobsFTPID, @intNewJobID, 'ftp.unum.com', 'Unum FTP Server', 'UP\P#MAPFTP',    
   'Q2r6m1g2', '/mappertest/out', NULL, 0    
       
-- Select  @intNewMapJobsFTPID, @intNewJobID,'ftp.unum.com','Unum FTP Server', 'mapper',    
--   'mapp3r1', '/mappertest', GetFileName,DeleteFile    
    
-- Select  @intNewMapJobsFTPID, @intNewJobID,URL,Description,UserID,    
--   Password,Path,GetFileName,DeleteFile     
-- From mapJobsFTP    
-- Where mapJobsFTPID = @intMapJobsFTPID    
    
  -- Add Both Old and New FTPIDs to the Temp table for later use    
 Set @strSQL = 'Insert Into #FTPMap (OldFTPID, NewFTPID) Values ('     
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapJobsFTPID as Varchar)))) + ', '    
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapJobsFTPID as Varchar)))) + ') '    
-- Print (@strSQL)    
 Exec (@strSQL)    
    
    FETCH NEXT FROM FTPCSR INTO @intMapJobsFTPID    
   END      
    
CLOSE FTPCSR    
DEALLOCATE FTPCSR    
    
------------------------------------------------------------------------------------------------    
-- mapjobsRegistry - Job Registry    
------------------------------------------------------------------------------------------------    
    
Insert into mapJobsRegistry (mapEmployersID, mapJobsID, KeyValue, Value)    
  Select @intEmployersID, @intNewJobID, KeyValue, Value    
  From   mapJobsRegistry    
  Where  mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapsProcessOrder - Process Order Table has identity column mapProcessOrderID    
------------------------------------------------------------------------------------------------    
    
Insert Into mapProcessOrder (mapEmployersID,mapJobsID,ProcessOrder,mapFunctionsID,    
        UsesMapFileLoadLogID,TableName,TableFieldName,    
        Value,ProcessDescription,ActiveProcess,WebActive)    
    
Select @intEmployersID, @intNewJobID, ProcessOrder,mapFunctionsID,    
 UsesMapFileLoadLogID,TableName,TableFieldName,    
 Value,ProcessDescription,ActiveProcess,WebActive    
    
From mapProcessOrder    
    
Where   mapJobsID = @intJobsID    
    
-- Update Old Business Rule IDs added to table from Old job to the new ones     
Update mapProcessOrder    
Set Value = #BRMap.NewBRID    
From #BRMap      
Inner Join mapProcessOrder On #BRMap.OldBRID = mapProcessOrder.Value    
Where mapJobsID = @intNewJobID    
And IsNull(Value,'') <> ''    
    
------------------------------------------------------------------------------------------------    
-- mapsFileLoadLocations - File Load Locations, Identity column mapFileLoadLocationsID    
------------------------------------------------------------------------------------------------    
    
Insert Into mapFileLoadLocations (mapEmployersID,mapJobsID,FileDirectory,FileArchiveDirectory,    
      FileName,ProcessAllFilesInDir,mapFileFormatsID,mapFileTypesID,    
      mapJobsFTPID)    
  Select @intEmployersID, @intNewJobID, FileDirectory,FileArchiveDirectory,    
      FileName,ProcessAllFilesInDir,#FFMap.NewFileFormatID,mapFileTypesID,    
      mapJobsFTPID    
  From   mapFileLoadLocations   
	inner join #FFMap
		on mapFileLoadLocations.mapFileFormatsID = #FFMap.OldFileFormatID 
  Where  mapJobsID = @intJobsID    
    
--  Update Old FTPIDs added to table from Old job to the new one    
  Update mapFileLoadLocations    
  Set mapJobsFTPID = #FTPMap.NewFTPID    
  From #FTPMap      
  Inner Join mapFileLoadLocations On #FTPMap.OldFTPID = mapFileLoadLocations.mapJobsFTPID    
  Where mapFileLoadLocations.mapJobsID = @intNewJobID    
  And IsNull(mapJobsFTPID,'') <> ''    
    
    
------------------------------------------------------------------------------------------------    
-- mapsJobsDecryption - Jobs Decrpytion (mapJobsID / KeyName Composite Key)    
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsDecryption (mapJobsID, KeyName, Password, FileName, Active)    
Select @intNewJobID, KeyName, Password, FileName, Active    
From mapJobsDecryption    
Where mapJobsID = @intJobsID    
    
    
------------------------------------------------------------------------------------------------    
-- mapsJobsEmailTo - Jobs Email To (mapJobsID / eeEmailTypesID /  EmailAddress Composite Key)    
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsEmailTo (mapJobsID,eeEmailTypesID,EmailAddress,Active)    
Select @intNewJobID,eeEmailTypesID,EmailAddress,Active    
From mapJobsEmailTo    
Where mapJobsID = @intJobsID    
    
    
------------------------------------------------------------------------------------------------    
-- mapsEmployersRegistry - EmployersRegistry (mapEmployersID /KeyValue Composite Key)    
------------------------------------------------------------------------------------------------    
Insert into mapEmployersRegistry (mapEmployersID, KeyValue, Value)    
Select @intEmployersID, KeyValue, Value    
From mapEmployersRegistry    
Where mapEmployersID = @intSrcEmployersID    
    
    
    
------------------------------------------------------------------------------------------------    
-- mapErrorReport - ErrorReport (mapErrorReportID - Identity, mapJobsID composite Key)    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current ErrorReportIDs    
-- which correspond to the new ErrorReportIDs added to mapErrorReport    -- This will allow other tables such as mapErrorReportGroupings which have the old ErrorReportIDs    
-- mapped to the New ErrorReportIDs when they are populated.    
    
CREATE TABLE #ERMap    
(    
 OldERID int NOT NULL ,    
 NewERID int NOT NULL     
)    
    
    
--Loop Through all of the Business Rules    
-- and add each one to the new job    
    
DECLARE ERCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapErrorReportID    
FROM  mapErrorReport    
Where mapJobsID = @intJobsID    
    
      
OPEN ERCSR    
 FETCH NEXT FROM ERCSR INTO @intMapErrorReportID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      
    
    Insert Into mapErrorReport (mapEmployersID,mapJobsID,ClientName,InterfaceName,    
         FileDirectory,FileNamePrefix, FileName, FileNameSuffix,    
         EncryptFile, mapJobsFTPID)    
    Select  @intEmployersID,@intNewJobID,ClientName,InterfaceName,    
-- 'D:\Interface\' + @strJobDir + '\' + @strEmployerName as FileDirectory,    
        FileDirectory,    
 FileNamePrefix, FileName, FileNameSuffix,EncryptFile, mapJobsFTPID      
    From mapErrorReport    
    Where mapJobsID = @intJobsID    
    And   mapErrorReportID = @intMapErrorReportID    
     
    Select @intNewMapErrorReportID = (Select max(mapErrorReportID) from mapErrorReport)    
     
  -- Add Both Old and New ErrorReportIDs to the Temp table for later use    
 Set @strSQL = 'Insert Into #ERMap (OldERID, NewERID) Values ('     
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapErrorReportID as Varchar)))) + ', '    
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapErrorReportID as Varchar)))) + ') '    
-- Print (@strSQL)    
 Exec (@strSQL)    
    
    FETCH NEXT FROM ERCSR INTO @intMapErrorReportID    
   END      
    
CLOSE ERCSR    
DEALLOCATE ERCSR    
    
------------------------------------------------------------------------------------------------    
-- mapFieldRelations - FieldRelations (mapEmployersID,mapJobsID,SourceTableName,FieldName Composite Key)    
------------------------------------------------------------------------------------------------    
    
Insert into mapFieldRelations (mapEmployersID,mapJobsID,SourceTableName,DestTableName, FieldName,    
            DestFieldName, UpdateFlag, TriggerUpdateFlag)    
Select @intEmployersID, @intNewJobID, SourceTableName,DestTableName, FieldName,    
            DestFieldName, UpdateFlag, TriggerUpdateFlag    
From mapFieldRelations    
Where mapJobsID = @intJobsID    
    
    
------------------------------------------------------------------------------------------------    
-- mapFileCreator - File Creator (mapFileCreatorID is Identity, mapJobsID Composite Key)    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current FileCreatorIDs    
-- which correspond to the new FileCreatorIDs added to mapFileCreator    
-- This will allow other tables such as mapJobFileCompressionFileCreator which have the old FileCreatorIDs    
-- mapped to the New FileCreatorIDs when they are populated.    
    
CREATE TABLE #FCMap    
(    
 OldFCID int NOT NULL ,    
 NewFCID int NOT NULL     
)    
    
    
--Loop Through all of the File Creator Steps    
-- and add each one to the new job    
    
DECLARE FCCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapFileCreatorID    
FROM  mapFileCreator    
Where mapJobsID = @intJobsID    
    
      
OPEN FCCSR    
 FETCH NEXT FROM FCCSR INTO @intMapFileCreatorID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      

   Insert into mapFileCreator  (mapEmployersID,mapJobsID,mapFileFormatsID,ProcessOrder,    
       FileDirectory,    
       FileNamePrefix, FileName,FileNameSuffix,SQLStatement,UseSQL,    
       ParentFileFormatsID, ChapterNames, mapFileTypesID, ArchiveFile,    
          EncryptFile,mapJobsEncryptionTypeID,mapJobsFTPID,mapDelimTypesID,    
       PrintHeader,mapFileCreatorStandardID,EOLDelimTypesID,ActiveFileCreatorStep,    
       SortFile,ExcelSheetName,SourceServerID,BurstSP)    
    
   Select @intEmployersID,@intNewJobID,#FFMap.NewFileFormatID,ProcessOrder,    
-- 'D:\Interface\' + @strJobDir + '\' + @strEmployerName as FileDirectory,    
       FileDirectory,    
       FileNamePrefix, FileName,FileNameSuffix,SQLStatement,UseSQL,    
       ParentFileFormatsID, ChapterNames, mapFileTypesID, ArchiveFile,    
          EncryptFile,mapJobsEncryptionTypeID,mapJobsFTPID,mapDelimTypesID,    
       PrintHeader,mapFileCreatorStandardID,EOLDelimTypesID,ActiveFileCreatorStep,    
       SortFile,ExcelSheetName,SourceServerID,BurstSP
   From mapFileCreator    
	inner join #FFMap
		on mapFileCreator.mapFileFormatsID = #FFMap.OldFileFormatID 
   Where mapJobsID = @intJobsID    
   And   mapFileCreatorID = @intMapFileCreatorID    
    
   Select @intNewMapFileCreatorID = (Select max(mapFileCreatorID) from mapFileCreator)    
    
    
  -- Add Both Old and New ErrorReportIDs to the Temp table for later use    
   Set @strSQL = 'Insert Into #FCMap (OldFCID, NewFCID) Values ('     
   set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapFileCreatorID as Varchar)))) + ', '    
   set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapFileCreatorID as Varchar)))) + ') '    
-- Print (@strSQL)    
   Exec (@strSQL)    
    
   FETCH NEXT FROM FCCSR INTO @intMapFileCreatorID    
 END      
      
CLOSE FCCSR    
DEALLOCATE FCCSR    
    
    
--Update FTPIDs from Old Values in previous job to new values for new job    
   Update mapFileCreator    
   Set mapJobsFTPID = #FTPMap.NewFTPID    
   From #FTPMap      
     Inner Join mapFileCreator On #FTPMap.OldFTPID = mapFileCreator.mapJobsFTPID    
   Where mapJobsID = @intNewJobID    
   And IsNull(mapJobsFTPID,'') <> ''    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobFileCompression - JobFileCompression (No Identity Columns)    
------------------------------------------------------------------------------------------------    
    
-- Create a temporary table to hold the value of the current MapJobFileCompressionID (MJCID)    
-- which correspond to the new MJCIDs added to mapJobFileCompressionID    
    
CREATE TABLE #MJCMap    
(    
 OldMJCID int NOT NULL ,    
 NewMJCID int NOT NULL     
)    
    
    
-- Loop Through all of the JobFileCompression Steps    
-- and add each one to the new job    
    
DECLARE MJCCSR CURSOR FAST_FORWARD FOR      
      
SELECT  mapJobFileCompressionID    
FROM  mapJobFileCompression    
Where mapJobsID = @intJobsID    
    
      
OPEN MJCCSR    
 FETCH NEXT FROM MJCCSR INTO @intMapJobFileCompressionID    
      
 WHILE @@FETCH_STATUS = 0      
   BEGIN      
    
    Select @intNewMapJobFileCompressionID = (Select max(mapJobFileCompressionID)+ 1 from mapJobFileCompression)    
    
    Insert Into mapJobFileCompression (mapJobFileCompressionID,mapJobsID,mapJobsEncryptionTypeID)    
    Select  @intNewMapJobFileCompressionID,@intNewJobID,mapJobsEncryptionTypeID    
    From mapJobFileCompression    
    Where mapJobsID = @intJobsID    
      
  -- Add Both Old and New ErrorReportIDs to the Temp table for later use    
 Set @strSQL = 'Insert Into #MJCMap (OldMJCID, NewMJCID) Values ('     
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intMapJobFileCompressionID as Varchar)))) + ', '    
 set @strSQL = @strSQL + LTrim(RTrim((cast(@intNewMapJobFileCompressionID as Varchar)))) + ') '    
-- Print (@strSQL)    
 Exec (@strSQL)    
    
    FETCH NEXT FROM MJCCSR INTO @intMapJobFileCompressionID    
   END      
      
CLOSE MJCCSR    
DEALLOCATE MJCCSR    
    
------------------------------------------------------------------------------------------------    
-- mapJobEncryption - JobEncryption   No Identity Columns    
------------------------------------------------------------------------------------------------    
    
Insert into mapJobEncryption (mapJobFileCompressionID,mapJobsID,KeyName,KeyDescription,Active)    
Select #MJCMap.NewMJCID,@intNewJobID,KeyName,KeyDescription,Active    
From mapJobEncryption, #MJCMap    
Where mapJobsID = @intJobsID    
And   mapJobEncryption.mapJobFileCompressionID =  #MJCMap.OldMJCID    
    
------------------------------------------------------------------------------------------------    
-- mapJobZip - Job Zip   No Identity Columns    
------------------------------------------------------------------------------------------------    
Insert into mapJobZip (mapJobFileCompressionID,mapJobsID,Password,Description,ConsolidatedFileName,Active)    
Select #MJCMap.NewMJCID,@intNewJobID,Password,Description,ConsolidatedFileName,Active    
From mapJobZip, #MJCMap    
Where mapJobsID = @intJobsID    
AND   mapJobZip.mapJobFileCompressionID =  #MJCMap.OldMJCID    
    
------------------------------------------------------------------------------------------------    
-- mapJobFileCompressionFileCreator - JobFileCompressionFile     
------------------------------------------------------------------------------------------------    
    
Insert into mapJobFileCompressionFileCreator (mapFileCreatorID,mapJobsID,mapJobFileCompressionID)    
Select #FCMap.NewFCID,@intNewJobID,#MJCMap.NewMJCID    
From mapJobFileCompressionFileCreator, #FCMap, #MJCMap    
Where mapJobsID = @intJobsID    
AND   mapJobFileCompressionFileCreator.mapFileCreatorID =  #FCMap.OldFCID    
AND   mapJobFileCompressionFileCreator.mapJobFileCompressionID = #MJCMap.OldMJCID    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobFileCompressionErrorReport - JobFileCompressionErrorReport    
------------------------------------------------------------------------------------------------    
    
Insert into mapJobFileCompressionErrorReport (mapErrorReportID,mapJobsID,mapJobFileCompressionID)    
Select #ERMap.NewERID,@intNewJobID,#MJCMap.NewMJCID    
From mapJobFileCompressionErrorReport, #ERMap, #MJCMap    
Where mapJobsID = @intJobsID    
AND   mapJobFileCompressionErrorReport.mapErrorReportID =  #ERMap.OldERID    
AND   mapJobFileCompressionErrorReport.mapJobFileCompressionID = #MJCMap.OldMJCID    
    
------------------------------------------------------------------------------------------------    
-- mapJobLoop - 834 Job Loop    
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsLoop (mapJobsID,mapLoopID,ActiveLoop)    
Select @intNewJobID, mapLoopID, ActiveLoop    
From mapJobsLoop    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobSegment - 834 Job Segment    
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsSegment (mapJobsID,mapSegmentID,ActiveSegment)    
Select @intNewJobID, mapSegmentID, ActiveSegment    
From mapJobsSegment    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- map834Conversion - 834 Conversions for Job    
------------------------------------------------------------------------------------------------    
    
Insert Into map834Conversion (mapJobsID,mapSegmentID,OverrideDefault,TableName,ColumnName,MethodType,    
         CodeValue,DecodeValue,AdditionalClause)    
Select @intNewJobID, mapSegmentID, OverrideDefault, TableName,ColumnName,MethodType,    
       CodeValue,DecodeValue,AdditionalClause     
From map834Conversion    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapDMTableClause - DM Table Clause for Job    
------------------------------------------------------------------------------------------------    
    
Insert Into mapDMTableClause (mapJobsID,mapDMTableID, mapDMFromClauseID,mapDMWhereClauseID,DataChangeDate)    
Select @intNewJobID,mapDMTableID, mapDMFromClauseID,mapDMWhereClauseID,DataChangeDate    
From mapDMTableClause    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobsDMTable - DM Job Table Relation    
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsDMTable (mapJobsID,mapDMTableID, ProcessOrder, ProcessGroupID)    
Select @intNewJobID, mapDMTableID, ProcessOrder, ProcessGroupID    
From mapJobsDMTable    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapDMField - DM Fields For Job     
------------------------------------------------------------------------------------------------    
Insert Into mapDMField (mapJobsID,mapDMTableID,InsertFieldName,ColumnOrder,mapDMMapTypeID,    
     SelectTableName,SelectTableAlias,SelectFieldName,SelectConstant,    
     SelectSpecialFieldData,DataChangeDate)    
Select @intNewJobID,mapDMTableID,InsertFieldName,ColumnOrder,mapDMMapTypeID,    
     SelectTableName,SelectTableAlias,SelectFieldName,SelectConstant,    
     SelectSpecialFieldData,DataChangeDate    
From mapDMField    
Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobsESOFieldConfig - ESO field config for Job     
------------------------------------------------------------------------------------------------    
    
Insert Into mapJobsESOFieldConfig (mapJobsID, mapESOMasterFieldID, ExcelPosition, FieldOrder)    
Select @intNewJobID, mapESOMasterFieldID, ExcelPosition, FieldOrder    
FROM mapJobsESOFieldConfig    
WHERE mapJobsID = @intJobsID    
    
    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobsTrackChanges      
------------------------------------------------------------------------------------------------    
    
    
INSERT INTO mapJobsTrackChanges     
           ([mapJobsID]    
           ,[mapTablesID]    
           ,[mapFileFormatID]    
           ,[mapRecordType]    
           ,[NewFlag]    
           ,[ChangedFlag]    
           ,[TermedFlag]    
           ,[TermedChangedFlag]    
           ,[AddBackTerm]    
           ,[AddBackTermChange]    
           ,[ExcludeNewRecords]    
           ,[ExcludeNewTermedRecords]    
           ,[IncludeNDaysTermed]    
           ,[ExcludeFutureTerms]    
           ,[ArchiveJoinClause]    
           ,[UpdateTermDate]    
           ,[TermDateFieldName]    
           ,[TermDateSourceName]    
           ,[TermDateSourceFieldName]    
           ,[TermDateSourceJoinClause]    
           ,[TermDateAddDays]    
           ,[TermDateForNulls]    
           ,[TermDateFormat])    
SELECT @intNewJobID    
      ,[mapTablesID]    
      ,#FFMap.NewFileFormatID
      ,[mapRecordType]    
      ,[NewFlag]    
      ,[ChangedFlag]    
      ,[TermedFlag]    
      ,[TermedChangedFlag]    
      ,[AddBackTerm]    
      ,[AddBackTermChange]    
      ,[ExcludeNewRecords]    
      ,[ExcludeNewTermedRecords]    
      ,[IncludeNDaysTermed]    
      ,[ExcludeFutureTerms]    
      ,[ArchiveJoinClause]    
      ,[UpdateTermDate]    
      ,[TermDateFieldName]    
      ,[TermDateSourceName]    
      ,[TermDateSourceFieldName]    
      ,[TermDateSourceJoinClause]    
      ,[TermDateAddDays]    
      ,[TermDateForNulls]    
      ,[TermDateFormat]    
From mapJobsTrackChanges  
  	inner join #FFMap
		on mapJobsTrackChanges.mapFileFormatID = #FFMap.OldFileFormatID 

Where mapJobsID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobsBASDataLoaderConfig     
------------------------------------------------------------------------------------------------    
    
INSERT INTO mapJobBASDataLoaderConfig (      
 mapJobID,     
 mapTableName,     
 BASIncludeHistory,     
 BASPeriodEndOffset,     
 BASPeriodLength )    
SELECT  @intNewJobID,     
 mapTableName,     
 BASIncludeHistory,     
 BASPeriodEndOffset,     
 BASPeriodLength    
FROM    mapJobBASDataLoaderConfig     
WHERE mapJobID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobSSISPackageConfig     
------------------------------------------------------------------------------------------------    
    
INSERT INTO mapJobSSISPackageConfig (     
 mapJobID,     
 ssisPackageName,     
 ssisPackageConfigFile,    
 ProcessOrder )    
SELECT @intNewJobID,     
 ssisPackageName,     
 ssisPackageConfigFile,    
 ProcessOrder    
FROM   mapJobSSISPackageConfig     
WHERE  mapJobID = @intJobsID    
    
------------------------------------------------------------------------------------------------    
-- mapJobSSISPackageConfig     
------------------------------------------------------------------------------------------------    
    
INSERT INTO mapX12LoadLocations (     
 [mapJobsID],     
 [mapJobsFTPID],     
 [FileDirectory],     
 [FileArchiveDirectory],     
 [FileName],     
 [x12TransactionID],     
 [Validate],     
 [ValidatorGuideline],     
 [999FileName],     
 [999TA1Segment],     
 [997FileName],     
 [997TA1Segment] )    
SELECT @intNewJobID,     
 [mapJobsFTPID],     
 [FileDirectory],     
 [FileArchiveDirectory],     
 [FileName],     
 [x12TransactionID],     
 [Validate],     
 [ValidatorGuideline],     
 [999FileName],     
 [999TA1Segment],     
 [997FileName],     
 [997TA1Segment]    
FROM   mapX12LoadLocations     
WHERE  mapJobsID = @intJobsID    
    
--  Update Old FTPIDs added to table from Old job to the new one    
  Update mapX12LoadLocations    
  Set mapJobsFTPID = #FTPMap.NewFTPID    
  From #FTPMap      
  Inner Join mapX12LoadLocations On #FTPMap.OldFTPID = mapX12LoadLocations.mapJobsFTPID    
  Where mapX12LoadLocations.mapJobsID = @intNewJobID    
  And IsNull(mapJobsFTPID,'') <> ''    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobETSPolicy     
------------------------------------------------------------------------------------------------    
    
INSERT INTO [mapJobETSPolicy]    
   ([mapJobID]    
   ,[PolicyNumber]    
   ,[ReportingPeriodFrequency]    
   ,[ReportingPeriodLength]    
   ,[ReportingPeriodEndOffSetFromRunDate]    
   ,[ReportingPeriodEnd]    
   ,[ReportingPeriodStart]    
   ,[Active]    
   )    
SELECT     
 @intNewJobID ,    
  [PolicyNumber]    
 ,[ReportingPeriodFrequency]    
 ,[ReportingPeriodLength]    
 ,[ReportingPeriodEndOffSetFromRunDate]    
 ,[ReportingPeriodEnd]    
 ,[ReportingPeriodStart]    
 ,[Active]    
FROM [mapJobETSPolicy]    
WHERE  mapJobID = @intJobsID    
    
    
    
    
------------------------------------------------------------------------------------------------    
-- mapJobFMLDataLoaderConfig     
------------------------------------------------------------------------------------------------    
    
INSERT INTO mapJobFMLDataLoaderConfig    
(    
  [mapJobID]    
 ,[EmployerPartyID]    
 ,[IncludeLeaveProtectionEligibility]    
 ,[IncludeLeavePeriod]    
 ,[IncludeLeavePeriodProtectionStatus]    
 ,[IncludeEmployee]    
 ,[ExcludeHistoricLeaves]    
 ,[IncludeActionHistory]    
)    
SELECT     
  @intNewJobID     
    ,[EmployerPartyID]    
 ,[IncludeLeaveProtectionEligibility]    
 ,[IncludeLeavePeriod]    
 ,[IncludeLeavePeriodProtectionStatus]    
 ,[IncludeEmployee]    
 ,[ExcludeHistoricLeaves]    
 ,[IncludeActionHistory]    
FROM mapJobFMLDataLoaderConfig    
WHERE  mapJobID = @intJobsID    
        
        
        
------------------------------------------------------------------------------------------------        
-- mapJobsEmailBodySubjectToMappings      
------------------------------------------------------------------------------------------------        
      
INSERT INTO mapJobsEmailBodySubjectToMappings       
(      
mapJobsID,      
eeEmailTypesID,      
emailSubjectID,      
emailBodyID,      
emailFromID      
)        
SELECT       
@intNewJobID,      
[eeEmailTypesID],      
[emailSubjectID],      
[emailBodyID],      
[emailFromID]       
FROM mapJobsEmailBodySubjectToMappings        
WHERE mapJobsID = @intJobsID          
    
------------------------------------------------------------------------------------------------        
-- mapJobVBGroup      
------------------------------------------------------------------------------------------------        
      
INSERT INTO mapJobVBGroup       
(      
  mapJobID    
 ,GroupID    
 ,GroupDescription    
 ,ConversionValue    
 ,Active    
 ,DataChangeDate    
 ,AuditLogonID    
)        
SELECT       
  @intNewJobID     
 ,GroupID    
 ,GroupDescription    
 ,ConversionValue    
 ,Active    
 ,DataChangeDate    
 ,AuditLogonID      
FROM mapJobVBGroup        
WHERE mapJobID = @intJobsID           
        
------------------------------------------------------------------------------------------------        
-- mapJobVBProduct      
------------------------------------------------------------------------------------------------        
      
INSERT INTO mapJobVBProduct       
(      
  mapJobID    
 ,ProductID    
 ,ProductDescription    
 ,ConversionValue    
 ,Active    
 ,DataChangeDate    
 ,AuditLogonID    
)        
SELECT       
  @intNewJobID     
 ,ProductID    
 ,ProductDescription    
 ,ConversionValue    
 ,Active    
 ,DataChangeDate    
 ,AuditLogonID     
FROM mapJobVBProduct        
WHERE mapJobID = @intJobsID      
    
------------------------------------------------------------------------------------------------        
-- mapJobSSRSReportConfig      
------------------------------------------------------------------------------------------------        

	declare @intNewSSRSReportConfigID int = (Select max(ID)+1 from mapJobSSRSReportConfig)    

      
INSERT INTO mapJobSSRSReportConfig (    
	ID   
	,mapJobID    
   ,mapSSRSReportID    
   ,ProcessOrder    
   ,ExportPathPrefix    
   ,ExportPath    
   ,IsExportPathSql    
   ,mapSSRSRenderFormatID    
   ,mapSSRSServerID    
   ,LogFullExportPathSql    
   ,DataChangeDate    
   ,AuditLogonID)    
SELECT    
	ROW_NUMBER() over (partition by mapJobID order by ID) -1 + @intNewSSRSReportConfigID 
	,@intNewJobID    
   ,mapSSRSReportID    
   ,ProcessOrder    
   ,ExportPathPrefix    
   ,ExportPath    
   ,IsExportPathSql    
   ,mapSSRSRenderFormatID    
   ,mapSSRSServerID    
   ,LogFullExportPathSql    
   ,DataChangeDate    
   ,AuditLogonID    
FROM mapJobSSRSReportConfig    
WHERE mapJobID = @intJobsID    
    
------------------------------------------------------------------------------------------------        
-- mapJobSSRSReportParameter      
------------------------------------------------------------------------------------------------        
      
INSERT INTO mapJobSSRSReportParameter (    
 mapJobID    
   ,mapSSRSReportID    
   ,ParameterName    
   ,ParameterValue    
   ,IsParameterValueSql    
   ,IsMultiValued    
   ,DataChangeDate    
   ,AuditLogonID)    
SELECT    
 @intNewJobID    
   ,mapSSRSReportID    
   ,ParameterName    
   ,ParameterValue    
   ,IsParameterValueSql    
   ,IsMultiValued    
   ,DataChangeDate    
   ,AuditLogonID    
FROM mapJobSSRSReportParameter    
WHERE mapJobID = @intJobsID    
    
------------------------------------------------------------------------------------------------        
-- mapJobFileCleanupConfig      
------------------------------------------------------------------------------------------------       
    
INSERT INTO mapJobFileCleanupConfig (    
  mapJobID    
 ,CleanupInboundFiles    
 ,CleanupOutboundFiles    
 ,CleanDataFolder    
 ,FileNamePattern    
 ,KeepLastXFiles    
 ,DataChangeDate    
 ,AuditLogonID    
)    
SELECT    
  @intNewJobID    
 ,CleanupInboundFiles    
 ,CleanupOutboundFiles    
 ,CleanDataFolder    
 ,FileNamePattern    
 ,KeepLastXFiles    
 ,DataChangeDate    
 ,AuditLogonID    
FROM mapJobFileCleanupConfig    
WHERE mapJobID = @intJobsID    
    
------------------------------------------------------------------------------------------------        
-- mapJobsSyncTableRecordCount      
------------------------------------------------------------------------------------------------     
    
INSERT INTO mapJobsSyncTableRecordCount     
(    
  mapJobsID    
 ,TableName    
 ,RecordCount    
)    
SELECT     
  @intNewJobID    
 ,TableName    
 ,RecordCount    
FROM mapJobsSyncTableRecordCount    
WHERE mapJobsID = @intJobsID    
 AND TableName <> 'mapJobsQueue'    
     
    
------------------------------------------------------------------------------------------------        
-- mapJobGenericConfig       
------------------------------------------------------------------------------------------------       
    
INSERT INTO mapJobGenericConfig      
(    
 mapClientID    
 ,mapJobID    
 ,ConfigField    
 ,ConfigValue    
 ,ConfigExcludeFlag    
 ,ActiveConfiguration    
 ,DataChangeDate    
 ,AuditLogonID    
)    
SELECT    
 @intEmployersID    
 ,@intNewJobID    
    ,ConfigField    
 ,ConfigValue    
 ,ConfigExcludeFlag    
 ,ActiveConfiguration    
 ,DataChangeDate    
 ,AuditLogonID    
FROM mapJobGenericConfig    
WHERE mapJobID = @intJobsID    

------------------------------------------------------------------------------------------------
-- mapJobDataConfig & mapJobDataConfigDetail
------------------------------------------------------------------------------------------------   
DECLARE @JDCDMapId INT = 1
DECLARE @JDCDMap TABLE
(
	id int identity(1,1),
	mapJobDataConfigDetailID int	
)

INSERT INTO @JDCDMap (mapJobDataConfigDetailID)
SELECT DISTINCT mapJobDataConfigDetailID
FROM mapJobDataConfigDetail D
WHERE mapJobID = @intJobsID  

WHILE EXISTS (SELECT 1 FROM @JDCDMap WHERE id = @JDCDMapId)
BEGIN
	DECLARE @currentMapJobDataConfigDetailID INT
	DECLARE @newMapJobDataConfigDetailID TABLE
	(
		newMapJobDataConfigDetailID INT
	)

	SELECT @currentMapJobDataConfigDetailID = mapJobDataConfigDetailID
	FROM @JDCDMap
	WHERE id = @JDCDMapId
	
	------------------------------------------------------------------------------------------------        
	-- mapJobDataConfigDetail      
	------------------------------------------------------------------------------------------------       
	INSERT INTO [mapJobDataConfigDetail]    
	(  
		 [mapJobID]
		,[Field1]  
		,[Field2]  
		,[Field3]  
		,[Field4]  
		,[Field5]  
		,[Field6]  
		,[Field7]  
		,[Field8]  
		,[Field9]  
		,[Field10]  
		,[Field11]
		,[Field12]
		,[Field13]
		,[Field14]
		,[Field15]
		,[Field16]
		,[Field17]
		,[Field18]
		,[Field19]
		,[Field20]
		,[Field21]
		,[Field22]
		,[Field23]
		,[Field24]
		,[Field25]
		,[Field26]
		,[Field27]
		,[Field28]
		,[Field29]
		,[Field30]
		,[DisplayName]  
		,[bSwiftConfiguration]  
		,[GenericConfiguration]  
		,[DataChangeDate]      
		,[AuditLogonID]
	)
	OUTPUT INSERTED.mapJobDataConfigDetailID INTO @newMapJobDataConfigDetailID
	SELECT    
		 @intNewJobID
		,Field1  
		,Field2  
		,Field3  
		,Field4  
		,Field5  
		,Field6  
		,Field7  
		,Field8  
		,Field9  
		,Field10  
		,[Field11]
		,[Field12]
		,[Field13]
		,[Field14]
		,[Field15]
		,[Field16]
		,[Field17]
		,[Field18]
		,[Field19]
		,[Field20]
		,[Field21]
		,[Field22]
		,[Field23]
		,[Field24]
		,[Field25]
		,[Field26]
		,[Field27]
		,[Field28]
		,[Field29]
		,[Field30]
		,DisplayName  
		,bSwiftConfiguration  
		,GenericConfiguration  
		,DataChangeDate    
		,AuditLogonID    
	FROM mapJobDataConfigDetail D
	WHERE mapJobID = @intJobsID
		AND mapJobDataConfigDetailID = @currentMapJobDataConfigDetailID

	------------------------------------------------------------------------------------------------        
	-- mapJobDataConfig      
	------------------------------------------------------------------------------------------------       
    
	INSERT INTO [mapJobDataConfig]
	(
		 [mapClientID]      
		,[mapJobID]   
		,[mapJobDataConfigDetailID]     
		,[ActiveConfiguration]     
		,[Field1]  
		,[Field2]  
		,[Field3]  
		,[Field4]  
		,[Field5]  
		,[Field6]  
		,[Field7]  
		,[Field8]  
		,[Field9]  
		,[Field10]  
		,[Field11]
		,[Field12]
		,[Field13]
		,[Field14]
		,[Field15]
		,[Field16]
		,[Field17]
		,[Field18]
		,[Field19]
		,[Field20]
		,[Field21]
		,[Field22]
		,[Field23]
		,[Field24]
		,[Field25]
		,[Field26]
		,[Field27]
		,[Field28]
		,[Field29]
		,[Field30]
		,[BenefitID]      
		,[PlanID]      
		,[TierID]      
		,[CoverageBeginDate]      
		,[CoverageEndDate]  
		,[DataChangeDate]      
		,[AuditLogonID]
	)     
	SELECT    
		 @intEmployersID    
		,@intNewJobID    
		,(SELECT TOP 1 newMapJobDataConfigDetailID FROM @newMapJobDataConfigDetailID)
		,ActiveConfiguration    
		,Field1  
		,Field2  
		,Field3  
		,Field4  
		,Field5  
		,Field6  
		,Field7  
		,Field8  
		,Field9  
		,Field10  
		,[Field11]
		,[Field12]
		,[Field13]
		,[Field14]
		,[Field15]
		,[Field16]
		,[Field17]
		,[Field18]
		,[Field19]
		,[Field20]
		,[Field21]
		,[Field22]
		,[Field23]
		,[Field24]
		,[Field25]
		,[Field26]
		,[Field27]
		,[Field28]
		,[Field29]
		,[Field30]
		,BenefitID    
		,PlanID    
		,TierID    
		,CoverageBeginDate    
		,CoverageEndDate    
		,DataChangeDate    
		,AuditLogonID    
	FROM mapJobDataConfig    
	WHERE mapJobID = @intJobsID
		AND mapJobDataConfigDetailID = @currentMapJobDataConfigDetailID

	DELETE @newMapJobDataConfigDetailID

	SET @JDCDMapId = @JDCDMapId + 1
END

------------------------------------------------------------------------------------------------
-- mapJobDataConfig (records with no matching mapJobDataConfigDetailID in mapJobDataConfigDetail)
------------------------------------------------------------------------------------------------
INSERT INTO [mapJobDataConfig]
(
	 [mapClientID]      
	,[mapJobID]   
	,[mapJobDataConfigDetailID]     
	,[ActiveConfiguration]     
	,[Field1]  
	,[Field2]  
	,[Field3]  
	,[Field4]  
	,[Field5]  
	,[Field6]  
	,[Field7]  
	,[Field8]  
	,[Field9]  
	,[Field10]  
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29]
	,[Field30]
	,[BenefitID]      
	,[PlanID]      
	,[TierID]      
	,[CoverageBeginDate]      
	,[CoverageEndDate]  
	,[DataChangeDate]      
	,[AuditLogonID]
)     
SELECT    
	 @intEmployersID    
	,@intNewJobID    
	,mapJobDataConfigDetailID
	,ActiveConfiguration    
	,Field1  
	,Field2  
	,Field3  
	,Field4  
	,Field5  
	,Field6  
	,Field7  
	,Field8  
	,Field9  
	,Field10  
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29]
	,[Field30]
	,BenefitID    
	,PlanID    
	,TierID    
	,CoverageBeginDate    
	,CoverageEndDate    
	,DataChangeDate    
	,AuditLogonID    
FROM mapJobDataConfig    
WHERE mapJobID = @intJobsID
	AND 
	(
		mapJobDataConfigDetailID IS NULL 
			OR 
		mapJobDataConfigDetailID NOT IN (SELECT mapJobDataConfigDetailID FROM @JDCDMap)
	)

-- Clean Up Routine    
-- Drop All Temporary Tables    
    
Drop Table #BRMap      
Drop Table #FTPMap    
Drop Table #ERMap    
Drop Table #MJCMap    
Drop Table #FCMap    
    
END TRY    
BEGIN CATCH    
 --Get the SP Name
 Select @varSPName = OBJECT_NAME(@@PROCID)
     
 -- Store the Error Message in the var    
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
     
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 IF @@TRANCOUNT > 0    
  ROLLBACK TRANSACTION    
    
 RAISERROR(@varMessage, 16, 1)    
    
END CATCH    
    
IF @@TRANCOUNT > 0    
 COMMIT TRANSACTION;    
 
GO

EXEC dba.StageToDBO
GO