CREATE PROCEDURE [stage].[sp_CustomTrackChange_Standard_InfinityHR_SyncPartner_V0B_Import]            
(            
 @intClientID  as int,            
 @intJobID   as int,            
 @intJobRunLogID  as int,            
 @intTestMode  as int,            
 @intAuditMode  as int,            
 @intTrackChanges as int            
)            
            
AS            
            
/******************************************************************            
Purpose : This proc will perform standard track changes logic for            
          for standard InfinityHR Sync Partner V01s            
Returns :             
            
Authors : Richard W. Collins   QC #206420 8/25/2016            
            
History:      
 Ray Shannon - 10/03/2016      
  Updated  'Benefit Option - Field 4 - Active send Elect/Terming Send Waive' to display 'Waive'      
  Added  'Update and Report Dependent-Termed Records' to allow termed dependents records to be reported            
            
Notes:            
            
            
0 - no chg            
A - Add            
D - delete?            
L - lapse?            
P -             
T - term            
V - Event            
            
            
*******************************************************************/            
            
DECLARE @varLogMsg   varchar(500)            
DECLARE @vcRegValue   varchar(255)            
DECLARE @varSPName   varchar(200)            
DECLARE @varMessage   varchar(200)      
DECLARE @intError    int             
            
DECLARE @intDirectionFlag int = 0            
DECLARE @runDate     datetime      
Declare @intArchiveId Int      
DECLARE @RestoreArchiveFromLoadLogID  varchar(255)      
      
      
Set @intArchiveId =  @RestoreArchiveFromLoadLogID      
      
      
/*************************************************************************            
Get RestoreArchiveFromLoadLogID Flag            
*************************************************************************/            
SET @varLogMsg = 'Get RestoreArchiveFromLoadLogID Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID,                 
       @intJobID,                 
       'RestoreArchiveFromLoadLogID',                
       @intArchiveId OUTPUT                
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
                
      
DELETE      
FROM ArchiveDataIOGenericInfinityHR      
WHERE mapJobId = @intJobID       
AND mapDirectionFlag=0      
      
INSERT INTO ArchiveDataIOGenericInfinityHR      
SELECT *      
FROM ArchiveDataIOGenericInfinityHRHistory      
WHERE mapArchiveBeginLogID<=@intArchiveId      
 AND mapArchiveEndLogID>=@intArchiveId      
 AND mapDirectionFlag=0      
 AND mapJobId = @intJobID             
            
/*            
 DECLARE @intClientID  int            
 DECLARE @intJobID   int            
 DECLARE @intJobRunLogID int            
 DECLARE @intTestMode  int            
 DECLARE @intAuditMode  int            
 DECLARE @intTrackChanges int            
            
 SET  @intClientID  = 30000            
 SET  @intJobID   = 2310            
 SET  @intJobRunLogID = -1            
 SET  @intTestMode  = 0            
 SET  @intAuditMode  = 0            
 SET  @intTrackChanges = 1            
*/            
            
BEGIN TRY            
SET @varSPName = 'sp_CustomTrackChange_Standard_InfinityHR_SyncPartner_V0B_Import'            
            
            
            
/******************************************************************            
  Set Run Date            
*******************************************************************/            
SET @varLogMsg = 'Set Run Date'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
    @intJobID,            
    'JobRunDate',            
    @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @runDate = GetDate()            
END            
ELSE            
BEGIN     
 SET @runDate = CONVERT(datetime, @vcRegValue)            
END            
            
SET @vcRegValue = NULL            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
/******************************************************        
Update Dependents Table for Test Purpose      
Notes: This manually updates a spouse record as termed       
 to test the newly added logic. Should be commented out       
 and will be removied when testing is finished.      
******************************************************/         
        
--UPDATE DI            
--SET CoverageTerminationDate = '20161007'            
--FROM DataIOPolicyCurrentDependents DI            
--WHERE DI.mapJobID = 4688        
--and DI.TaxPayerID = 479118593        
--and DI.SourcePolicyID = 1045339300         
--and DependentTypeCode like 'S'              
        
           
            
/******************************************************************            
  Benefit Option - Field 4 - Active send Elect/Terming Send Waive            
*******************************************************************/            
SET @varLogMsg = 'Benefit Option - Field 4 - Active send Elect/Terming Send Waive'            
            
            
UPDATE DI            
SET Field4 = CASE WHEN ISNULL(PolicyChangeCode,'') = 'T' THEN 'Waive' ELSE 'Enroll' END            
FROM DataIOGenericInfinityHR DI            
WHERE DI.mapJobID = @intJobID            
            
            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
            
-- Commented out 16/06/2017 as per QC 207487 - Ray Shannon            
--/******************************************************************            
--  Effective Date - Field 6 - Send same as package date if no change            
--*******************************************************************/            
--SET @varLogMsg = ' Effective Date - Field 6 - Send same as package date (Field5) if no change'            
            
            
--UPDATE DI            
--SET Field6 = Field5            
--FROM DataIOGenericInfinityHR DI            
--WHERE DI.mapJobID = @intJobID            
--AND ISNULL(PolicyChangeCode,'0') = '0'            
            
            
            
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
            
            
            
            
--/******************************************************************            
--  Expiration Date - Field 7 - Send Coverage End date on Terms            
--*******************************************************************/            
--SET @varLogMsg = ' Effective Date - Field 7 - Send termination date (run date)  if termed'            
            
            
--UPDATE DI            
--SET Field7 = Convert(varchar,@runDate,101)            
--FROM DataIOGenericInfinityHR DI            
--WHERE DI.mapJobID = @intJobID            
--AND ISNULL(PolicyChangeCode,'0') = 'T'            
            
            
            
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
            
            
/******************************************************************              
   Error Out Terms That Have Been Reported            
*******************************************************************/              
SET @varLogMsg = 'Error Out Terms That Have Been Reported'            
            
UPDATE D            
SET mapErrorCode = 98            
FROM DataIOGenericInfinityHR D            
 INNER JOIN DataIOGenericInfinityHR AD            
  ON D.mapJobID = AD.mapJobID            
  AND D.KeyField1 = AD.KeyField1            
WHERE D.mapJobID = @intJobID            
 AND ISNULL(D.PolicyChangeCode,'') = 'T'            
 AND ISNULL(AD.PolicyChangeCode,'') = 'T'            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
        
        
        
/******************************************************************              
   Update and Report Dependent-Termed Records      
   Notes: This code reports any cancelled dependents coverage as termed and also       
   shows the policyholders change record updated details in the file.      
*******************************************************************/              
SET @varLogMsg = 'Update and Report Dependent-Termed Records'            
            
INSERT INTO DataIOGenericInfinityHR        
 SELECT DISTINCT AD.[mapDataChangeDate]        
      ,AD.[mapJobID]        
      ,AD.[mapJobRunLogID]        
      ,AD.[mapDirectionFlag]        
      ,AD.[mapSystemID]        
      ,AD.[mapClientID]        
      ,AD.[mapRecordType]        
      ,'N'        
      ,AD.[mapErrorCode]        
      ,AD.[KeyField1]        
      ,AD.[KeyField2]        
      ,AD.[KeyField3] + 'TERMED'        
      ,AD.[Field1]        
      ,AD.[Field2]        
      ,AD.[Field3]        
      ,'Waive'      
      ,AD.[Field5]        
      ,LEFT(Convert(varchar,GETDATE(),101),10)        
      ,LEFT(Convert(varchar,GETDATE(),101),10)        
      ,AD.[Field8]        
      ,AD.[Field9]        
      ,AD.[Field10]        
      ,AD.[Field11]        
      ,AD.[Field12]        
      ,AD.[Field13]        
      ,AD.[Field14]        
      ,AD.[Field15]        
      ,AD.[Field16]        
      ,AD.[Field17]        
      ,AD.[Field18]        
      ,AD.[Field19]        
      ,AD.[Field20]        
      ,AD.[Field21]        
      ,AD.[Field22]        
      ,AD.[Field23]        
      ,AD.[Field24]        
      ,AD.[Field25]        
      ,AD.[Field26]        
      ,AD.[Field27]        
      ,AD.[Field28]        
      ,AD.[Field29]        
      ,AD.[Field30]        
      ,AD.[Field31]        
      ,AD.[Field32]        
      ,AD.[Field33]        
      ,AD.[Field34]        
      ,AD.[Field35]        
      ,AD.[Field36]        
      ,AD.[Field37]        
      ,AD.[Field38]        
      ,AD.[Field39]        
      ,AD.[Field40]        
      ,AD.[Field41]        
      ,AD.[Field42]        
      ,AD.[Field43]        
      ,AD.[Field44]        
      ,AD.[Field45]        
      ,AD.[Field46]        
      ,AD.[Field47]        
      ,AD.[Field48]        
      ,AD.[Field49]        
      ,AD.[Field50]        
      ,AD.[Field51]        
      ,AD.[Field52]        
      ,AD.[Field53]        
      ,AD.[Field54]        
      ,AD.[Field55]        
      ,AD.[Field56]        
      ,AD.[Field57]        
      ,AD.[Field58]        
      ,AD.[Field59]        
      ,AD.[Field60]        
      ,AD.[Field61]        
      ,AD.[Field62]        
      ,AD.[Field63]        
      ,AD.[Field64]        
      ,AD.[Field65]        
      ,AD.[Field66]        
      ,AD.[Field67]        
      ,AD.[Field68]        
      ,AD.[Field69]        
      ,AD.[Field70]        
      ,AD.[TaxPayerID]        
      ,AD.[SourceGroupID]        
      ,AD.[SourceDivisionID]        
      ,AD.[SourceProductID]        
      ,AD.[ChangeTypeCode]        
      ,AD.[PolicyChangeCode]        
      ,AD.[PolicyRelationshipCode]        
      ,AD.[OriginalPolicyEffectiveDate]         
 FROM DataIOGenericInfinityHR D        
  INNER JOIN ArchiveDataIOGenericInfinityHR AD        
  ON D.mapJobID = AD.mapJobID        
   AND D.KeyField1 = AD.KeyField1        
   AND D.KeyField2 = AD.KeyField2   
   AND D.KeyField3 = AD.KeyField3        
  INNER JOIN DataIOPolicyCurrentDependents DEP        
   ON D.MapJobID = DEP.MapJobID        
   AND D.KeyField3 = DEP.SourcePolicyID         
  WHERE D.mapJobID = @intJobID         
   AND DEP.CoverageTerminationDate is not null        
          
SET @varLogMsg = @varLogMsg + '- ' + CAST(@@ROWCOUNT as VarChar)        
         
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
            
            
END TRY            
BEGIN CATCH            
   --Get the SP Name          
   SELECT @varSPName = OBJECT_NAME(@@PROCID)           
            
   -- Store the Error Message in the var            
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)            
            
   --This will Raise the Error with the SP Name :: Error Message Set Above            
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')            
            
   /*************************************************************************            
    Log Error and Conclude Job Logging to mapDataProcessorMonitor            
    *************************************************************************/            
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0            
            
   RAISERROR(@varMessage, 16, 1)            
END CATCH;    
  
GO

EXEC dba.StageToDBO

GO

