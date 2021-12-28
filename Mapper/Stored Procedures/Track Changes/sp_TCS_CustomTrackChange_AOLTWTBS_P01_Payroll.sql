CREATE PROCEDURE [dbo].[sp_TCS_CustomTrackChange_AOLTWTBS_P01_Payroll]    
      (                      
       @intClientID    as int,                                
       @intJobID      as int,                                
       @intJobRunLogID  as int,                                
       @intTestMode    as int,                                
       @intAuditMode    as int,                                
       @intTrackChanges as int                        
      )                      
                    
                    
AS                    
                    
/******************************************************************                    
Purpose :       
This Proc will run post track change logic for the AOLTWTBS TBS P01 (Job Id 1467).       
It will create a scenario record 18 when a change to the end date has been identified.                   
                    

Returns :   None                    
                    
Authors : G Finn   01/12/2011                    
                    
History:                     
                    
Notes:                      
                  
Example: EXECUTE [sp_TCS_CustomTrackChange_AOLTWTBS_P01_Payroll]   22023 ,1467  ,3  ,-1  ,0  ,0  ,1                  
*******************************************************************/                    
                    
DECLARE @intError    int                    
DECLARE @varMessage    varchar(255)                    
DECLARE @varSPName    varchar(50)                    
                    
DECLARE @varStoredProc   varchar(200)                    
DECLARE @varLogMsg    varchar(500)                    
                    
                                 
DECLARE @vcRegValue VARCHAR(255)                          
                          
                      
                      
                      
/*                    
 DECLARE @intClientID  int                    
 DECLARE @intJobID   int                    
 DECLARE @intJobRunLogID  int                    
 DECLARE @intTestMode  int                    
 DECLARE @intAuditMode  int                    
 DECLARE @intTrackChanges int                    
                    
 SET  @intClientID  = 20023                    
 SET  @intJobID    = 1467          
 SET  @intJobRunLogID  = -1                    
 SET  @intTestMode   = 1                    
 SET  @intAuditMode  = 0                    
 SET  @intTrackChanges = 0                    
*/                    
                    
BEGIN TRY                    
                    
SET @varSPName = 'sp_TCS_CustomTrackChange_AOLTWTBS_P01_Payroll'                  
SET @varLogMsg = 'Create Scenario 18 record where another change scenario exists for this Claim  - DO NOT include if there is already another record for this claim'                
                  
      
                        
                          
INSERT INTO DataIOGeneric                            
 (      
	[mapJobID],                             
	[mapJobRunLogID],                             
	[mapDirectionFlag],                             
	[mapSystemID],                             
	[mapClientID],                             
	[mapRecordType],         
	[mapActionCode],                          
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
	[Field8],                             
	[Field9],                             
	[Field10]                           
)    
                      
                      
(      

SELECT DISTINCT                             
	@intJobID,                             
	@intJobRunLogID,                             
	'0',                             
	mapSystemID,                             
	mapClientID,                             
	'D',        
	'A',                           
	Gen.KeyField1,                          
	'18',                      
	Field5,                            
	Field1,                             
	Field2,                      
	Field3,                             
	Field5,      
	Field5 ,                     
	'CDAT',                   
	'CDA' ,                         
	Field8,                         
	Field9,      
	'18'      
                            
FROM                             
 DataIOGeneric GEN                        
WHERE       
 GEN.mapJobID = @intJobID                      
AND      
 GEN.mapActionCode='C'      
AND NOT EXISTS    
(SELECT     
 mapRecordId     
 FROM DataIOGeneric                         
 WHERE       
  mapJobID = @intJobID                      
 AND      
  mapActionCode='A'                 
 AND    
 KeyField1=Gen.KeyField1 )                    
                      
)           
      
                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                  
                    
                  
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

go
dba.stagetodbo
go
