create PROCEDURE [STAGE].[sp_CustomTrackChange_Unum_Weekly_Payroll]                                                  
      (                                                      
       @intClientID  as int,                                                       
       @intJobID  as int,                                                    
       @intJobRunLogID  as int,                                                    
       @intTestMode  as int,                                                      
       @intAuditMode    as int,                                                      
       @intTrackChanges as int                                                      
      )                                                      
                                               
AS                                                
                                                    
/******************************************************************                                                    
Purpose : This proc will run job-specific Track Change Logic for Costco Payroll files.  
                                                  
Returns :   None                                                    
                                                    
Authors :   Ray Shannon 03/15/2017 
                      
History :     
  
  
Notes :                      
                      
*******************************************************************/                                                    
                                                    
DECLARE @varStoredProc   varchar(200)                                                    
DECLARE @varLogMsg    varchar(500)                                                    
DECLARE @vcRegValue    varchar(255)                                                    
DECLARE @varSPName  varchar(200)                                                  
DECLARE @varMessage  varchar(200)                                                  
DECLARE @iRowCount INT                           
DECLARE @dteCurrentDate DATETIME                        
declare @dteCurrentDateString varchar(10)  
DECLARE @dteEndDate DATETIME             
declare @dteEndDateString varchar(10)         
          
                                      
                                         
/*                                                    
 DECLARE @intClientID  int                                                    
 DECLARE @intJobID   int                                                    
 DECLARE @intJobRunLogID  int                                                    
 DECLARE @intTestMode  int                                                    
 DECLARE @intAuditMode  int                                                    
 DECLARE @intTrackChanges int                                                    
                                                    
 SET  @intClientID  = 7003                                                    
 SET  @intJobID    = 1524                                                  
 SET  @intJobRunLogID  = -1                                                    
 SET  @intTestMode   = 0                                                 
 SET  @intAuditMode  = 0                                                    
 SET  @intTrackChanges = 0                                                    
*/                                                    
                                                    
BEGIN TRY                            
  
  
SET @varStoredProc = OBJECT_NAME(@@PROCID)      
  
  
  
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
 SET @dteCurrentDateString = CONVERT(varchar(10), GetDate(), 110)         
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)  
END                          
ELSE                          
BEGIN                          
 SET @dteCurrentDateString = CONVERT(varchar(10), @vcRegValue, 110)                           
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)  
END                          
  
set @varLogMsg = @varLogMsg + ' ' + @dteCurrentDateString  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
  
--SET @vcRegValue = NULL                          
                          
--SET @varLogMsg = 'Set Custom Job End Date'                           
  
                        
--EXEC sp_mapGetDBRegValue @intClientID,                     
--       @intJobID,                     
--       'CustomJobEndDate',                    
--       @vcRegValue OUTPUT                    
  
--IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                    
--BEGIN                    
-- SET @dteEndDate =   DATEADD(Day,-3,@dteCurrentDate)                        
-- set @dteEndDateString = convert(varchar(10),@dteEndDate,101)  
--END                    
--ELSE                    
--BEGIN                    
-- SET @dteEndDateString = CONVERT(varchar(10), @vcRegValue, 101)                     
-- set @dteEndDate = convert(datetime,@dteEndDateString,101)  
--END                    
                    
--SET @vcRegValue = NULL      
  
--set @varLogMsg = @varLogMsg + ' ' + @dteEndDateString  
  
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
                      
  
  
  
  /*************************************************************************  
  Error out claims where date of disability is greater than pay period end date.  
  *************************************************************************/   
  Set  @varLogMsg = 'Error out dubiousClaims - needs resolution.'  
  
Update DI  
   Set mapErrorCode = '99'  
  From DataIOGenericBAS DI  
  Where DI.mapJobID = 5039 
   AND Convert(char(8),DI.field7,112) > Convert(char(8),DI.Field8,112)        
   
     
  
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  
      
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
