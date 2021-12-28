CREATE PROCEDURE [stage].[sp_JobLogic_United_Refrigeration_P02_Payroll]                                                                                                              
      (                                                                                                                
       @intClientID    as int,                                                                                                                 
       @intJobID      as int,                                                                                                              
       @intSystemID  as int,                                                                                                              
       @intJobRunLogID  as int,                                                                                                              
       @intTestMode    as int,                                                                                                                
       @intAuditMode    as int,                                                                                                                
       @intTrackChanges as int                                                                                                                
      )                                                                                                                
                                                               
                                                                                                                                     
AS                                                                
                       
                            
                            
/******************************************************************                                                                  
Purpose : This Proc will run job-specific  Logic for Bswift United Refrigeration P02 Payroll  (Job 2700)                                   
                                                                           
Returns : None                                                                  
                                                                  
Authors : Sean Dwyer 11/22/2012                                                                 
                                                                  
History:  Richard W Collins  12/23/2015 
	  QC # 204645 - Added to TFS.  Added coding to first total section to include records with NULLs in Tier Code (HCFSA/DCFSA)
	  
                            
                                                                  
Notes:                                               
                                                                
                                                                  
*******************************************************************/                            
                            
DECLARE @varStoredProc   varchar(200)                                                                  
DECLARE @varLogMsg    varchar(500)                                                                  
DECLARE @vcRegValue    varchar(255)                                                                  
DECLARE @varSPName  varchar(200)                                                                  
DECLARE @varMessage  varchar(200)                                                                  
DECLARE @iRowCount INT                                                                  
/*                                                                  
 DECLARE @intClientID  int                                           
 DECLARE @intJobID   int                                                                  
 DECLARE @intJobRunLogID  int                                                                  
 DECLARE @intTestMode  int                                                   
 DECLARE @intAuditMode  int                                                                  
 DECLARE @intTrackChanges int                                                    
             
 SET  @intClientID  = 7037                                                                 
 SET  @intJobID    = 2535                                                                  
 SET  @intJobRunLogID  = -1                                                                  
 SET  @intTestMode   = 0                                                         
 SET  @intAuditMode  = 0                                                                  
 SET  @intTrackChanges = 1                                                                  
*/                                                               
                            
BEGIN TRY                                                                  
SET @varStoredProc = '[sp_JobLogic_United_Refrigeration_P02_Payroll]'                            
                                                                  
                                              
                       
--Add the Final Record Set                       
INSERT INTO DataIOGenericBSWIFT                
([mapDataChangeDate],                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 [mapRecordType],                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField3],                 
 [Field1],                 
 [Field2],                 
 [Field3],                 
 [Field4],                 
 [Field5],                 
 [Field6],                 
 [Field7],                 
 [Field8]                  
)              
(SELECT DISTINCT                 
 GETDATE(),                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 'Total',                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField2],                
 [Field1],                 
 [Field2],                 
 [Field3],                 
 [Field4],                 
 [Field5],              
 [Field6],            
 [Field7],                 
 [Field8]        
              
 FROM  DataIOGenericBSWIFT       
 --WHERE MAPJOBID = @intJobID AND  KeyField2 NOT IN ('52','53')     
 --QC # 204645 (Added ISNULL Qualifier_
 WHERE MAPJOBID = @intJobID AND  ISNULL(KeyField2,'') NOT IN ('52','53')     
 --END QC # 204645 (Added ISNULL Qualifier
 AND mapRecordType = 'Detail'                         
)             
-- Add combined totals record set 1             
INSERT INTO DataIOGenericBSWIFT                
([mapDataChangeDate],                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 [mapRecordType],                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField3],                 
 [Field1],                 
 [Field2],                 
 [Field3],                 
 [Field4],                 
 [Field5],                 
 [Field6],                 
 [Field7],                 
 [Field8]                 
)              
(SELECT DISTINCT                 
 GETDATE(),                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 'Total',                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField2],                
 [Field1],                 
 [Field2],                 
 '52',                 
 [Field4],                         
 ROUND(SUM (((CAST([Field5] AS DECIMAL(12,2)) * 12)/24)), 2),      
 [Field6],              
 [Field7],                 
 'Term Life Ins'              
              
 FROM  DataIOGenericBSWIFT                
 WHERE MAPJOBID = @intJobID AND  KeyField2 IN('52')     
 AND mapRecordType = 'Detail'                                      
 GROUP BY                    
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 [mapRecordType],                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField2],                
 [Field1],                 
 [Field2],                 
 [Field3],        
 [Field4],                 
 [Field6],                   
 [Field7],                 
 [Field8]               
)      
-- Add combined totals record set 2       
INSERT INTO DataIOGenericBSWIFT                
([mapDataChangeDate],                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 [mapRecordType],                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField3],                 
 [Field1],                 
 [Field2],                 
 [Field3],                 
 [Field4],                 
 [Field5],                 
 [Field6],                 
 [Field7],                 
 [Field8]                
)              
(SELECT DISTINCT                 
 GETDATE(),                 
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 'Total',                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField2],                
 [Field1],                 
 [Field2],                 
 '53',                 
 [Field4],                         
 ROUND(SUM (((CAST([Field5] AS DECIMAL(12,2)) * 12)/24)), 2),      
 [Field6],              
 [Field7],                 
 'Whole Life Ins'            
              
 FROM  DataIOGenericBSWIFT                
 WHERE MAPJOBID = @intJobID AND  KeyField2 IN('53')     
 AND mapRecordType = 'Detail'                                      
 GROUP BY                    
 [mapJobID],                 
 [mapJobRunLogID],                 
 [mapDirectionFlag],                 
 [mapSystemID],                 
 [mapClientID],                 
 [mapRecordType],                 
 [KeyField1],                 
 [KeyField2],                 
 [KeyField2],                
 [Field1],                 
 [Field2],                 
 [Field3],                 
 [Field4],                 
 [Field6],                   
 [Field7],                 
 [Field8]               
)                      
             
            
                                                                                         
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