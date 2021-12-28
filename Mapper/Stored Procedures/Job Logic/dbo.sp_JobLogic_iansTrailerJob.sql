--exec dba.stagetodbo                                                                                                
CREATE PROCEDURE [stage].[sp_JobLogic_iansTrailerJob]                                                                                                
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
Purpose :   To add a simple trailer    
                                                                                               
Returns :   None                                                                                      
Authors : Ian Kenna   15/06/2012                                                                                                
History:                                                                                               
Notes:                                                                                                                                                                                             
Example:                                                                                              
*******************************************************************/                                                                                                
                                                                                                
                                                                                            
DECLARE @varMessage    varchar(255)                  
DECLARE @varSPName varchar(50)                                                                   
                                                                                                                  
                                                                                       
BEGIN TRY                                                                                                                                                                                            
 Set @varSPName = 'sp_TCS_JobLogic_Saks_Payroll'                                                                                              
      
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
 [Field2]      
)(SELECT DISTINCT     
 GetDate(),     
 @intJobID,     
 @intJobRunLogID,     
 '0',     
 @intSystemID,     
 @intClientID)   
                                                                                            
END TRY                                                                                     
                       
BEGIN CATCH                                                                                                
 --Get the SP Name from the SysObjects Table                                                                                              
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                                                                              
                                                                                     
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