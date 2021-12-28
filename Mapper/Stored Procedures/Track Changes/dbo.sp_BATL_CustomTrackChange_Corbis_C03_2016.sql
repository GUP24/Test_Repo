create procedure stage.sp_BATL_CustomTrackChange_Corbis_C03_2016    
(    
 @intClientID  as int,        
 @intJobID   as int,        
 @intJobRunLogID  as int,        
 @intTestMode  as int,        
 @intAuditMode  as int,        
 @intTrackChanges as int     
)    
    
AS    
  
BEGIN  
/******************************************************************      
Purpose :  This SP will perform custom track change logic for Corbis C03 FSA files (2016 Plan Year)  
      
Returns : None      
      
Authors : Tanner Kibler 2/11/2016  
      
History :      
      
Notes :  QC #205082   
      
*******************************************************************/        
  
DECLARE @varStoredProc varchar(200)      
DECLARE @varLogMsg  varchar(500)   
DECLARE @varSPName  varchar(200)      
DECLARE @varMessage  varchar(200)      
  
SET @varStoredProc = 'sp_BATL_CustomTrackChange_Corbis_C03_2016'   
  
BEGIN TRY  
  
IF (@intTrackChanges=1)      
BEGIN    
  
-- Set log message  
SET @varLogMsg = 'Corbis 2016 C03 Track Changes Code'  
  
-- Add to log  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
  
  
/*   
 Replace Term date for HCFSA/DCFSA plans based on value from XML file  
 instead of using archived term date  
*/  
  
-- Set log message  
SET @varLogMsg = 'Correct Term Dates for Termed DCFSA 2016 records (field25)'  
  
-- Updates Field25 in DataIOGenericBSWIFT with correct term data taken from DataIOMemberCoverage  
update A   
set Field25 = CONVERT(VARCHAR, MC.coverageEndDate, 101)  
from DataIOMemberCoverage as MC  
  Inner Join DataIOMember as DM  
    on DM.MemberID        =    MC.MemberID  
    and DM.mapJobID       =    MC.mapJobID  
  Inner Join DataIOGenericBSWIFT as A  
    on A.KeyField1        =    MC.MemberID  
    and A.KeyField2       =    MC.PlanID  
  Inner Join ArchiveDataIOGenericbSwift as B   
    on A.KeyField1        =    B.KeyField1   
    and A.KeyField2       =    B.KeyField2   
    and A.KeyField3       =    B.KeyField3  
    and A.mapJobID        =    B.mapJobID  
    and A.mapActionCode = 'T'  
    and B.mapActionCode = 'N'  
    and A.mapRecordType = B.mapRecordType  
where MC.planID = 174170  
and MC.mapJobID = @intJobID  
and A.Field25 is not null  
  
-- Add to log  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
  
-- Set log message  
SET @varLogMsg = 'Correct Term Dates for Termed HCFSA 2016 records (field19)'  
  
-- Updates Field19 in DataIOGenericBSWIFT with correct term data taken from DataIOMemberCoverage  
update A  
set Field19 = CONVERT(VARCHAR, MC.coverageEndDate, 101)  
from DataIOMemberCoverage as MC  
 Inner Join DataIOMember as DM  
 on DM.MemberID=MC.MemberID  
 and DM.mapJobID = MC.mapJobID  
 Inner Join DataIOGenericBSWIFT as A  
 on A.KeyField1 = MC.MemberID  
 and A.KeyField2 = MC.PlanID  
 Inner Join ArchiveDataIOGenericbSwift as B   
 on A.KeyField1=B.KeyField1   
 and A.KeyField2 = B.KeyField2   
 and A.KeyField3 = B.KeyField3  
 and A.mapJobID = B.mapJobID  
 and A.mapActionCode = 'T'  
 and B.mapActionCode = 'N'  
 and A.mapRecordType = B.mapRecordType  
where MC.planID = 173881  
and MC.mapJobID = @intJobID  
and A.Field19 is not null  
   
-- Add to log  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
END     
  
  
      
END TRY      
BEGIN CATCH      
  
   -- Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)      
      
   -- Store the Error Message in the var      
   SELECT @varMessage = ERROR_MESSAGE()      
      
   --This will Raise the Error with the SP Name :: Error Message Set Above      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 -- Add to log     
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
      
   RAISERROR(@varMessage, 16, 1)      
END CATCH;      
  
  
END  




go
dba.stagetodbo
go
