create procedure [dbo].[sp_CustomTrackChange_Avery_FMLA_LSF]          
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
Purpose : This Proc will run job-specific Track Change Logic for Avery FMLA LSF    
          
Returns :   None            
            
Authors : Séamus Cunningham 25/Feb/2015          
            
History:             
            
Notes:              
            
*******************************************************************/            
     
DECLARE @varStoredProc   varchar(200)            
DECLARE @varLogMsg    varchar(500)            
DECLARE @vcRegValue    varchar(255)            
DECLARE @varSPName  varchar(200)          
DECLARE @varMessage  varchar(200)          
DECLARE @intUpdateCount as INT      
      
/*            
 DECLARE @intClientID  int            
 DECLARE @intJobID   int            
 DECLARE @intJobRunLogID  int            
 DECLARE @intTestMode  int            
 DECLARE @intAuditMode  int            
 DECLARE @intTrackChanges int            
            
 SET  @intClientID  = 22068      
 SET  @intJobID    = 3834          
 SET  @intJobRunLogID  = -1            
 SET  @intTestMode   = 0         
 SET  @intAuditMode  = 0            
 SET  @intTrackChanges = 1            
*/            
            
BEGIN TRY       
      
/******************************************************************    
Note: Change Indicator     
  - New is the 1st time the action reason code for the claim or leave is on the feed.                 - EX:  Initial STD with effective date of 1/1/2014    
  - new as it’s the 1st time the code was on the feed.      
  - If the STD moved to RFL the RFL would be new.    
  - Changed is when the effective date changed for the same action reason.       
  - EX: STD sent with effective date of 1/5/2014 then it was changed to be 1/10/2014    
  - but the leave is still in STD status this would be a change.       
  - A change is only when there Action reason has not changed to another     
  - action reason and the effective date is the only change.      
*******************************************************************/      
            
 SET @varStoredProc = 'sp_CustomTrackChange_Avery_FMLA_LSF'            
             
 IF (@intTrackChanges=1)        
  BEGIN             
      
  SET @varLogMsg = 'Update DataIOGenericFMLA - Change Indicator - Field7 '             
    
  UPDATE DataIOGenericFMLA      
  SET  Field7=mapActionCode    
  WHERE   mapJobID = @intJobID        
       And mapActionCode in ('N','C')    
    And Field1 = 'D'    
      
  SET @intUpdateCount=@@RowCount      
  SET @varLogMsg=  @varLogMsg + 'Numbe of Rows Updated: ' + CAST(@intUpdateCount AS VARCHAR)      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
    
/******************************************************************    
Update Detail Record Mapping - STD Closed     
-- Effective Date will go back to the prior action date.  
*******************************************************************/    
   
 -----------------------------------  
 -- Get Prior Action Effective Date  
 -----------------------------------  
 Select mapJobID, KeyField1, Field4   
 into #TempPriorAction  
 From ArchiveDataIOGenericFMLA  
 Where   
 KeyField1 in (Select KeyField1   
  From DataIOGenericFMLA   
  Where KeyField2 = 'LOA' and Field6 = 'RDN'   
  and mapJobID = @intJobID)  
 and mapJobID = @intJobID   
 and KeyField2 = 'LOA'   
 and Field6 <> 'RDN'   
   
 -------------------------------------------  
 -- UPDATE Effective Date, From Prior Action  
 -------------------------------------------  
 UPDATE DataIOGenericFMLA   
 SET  Field4= TPA.Field4  
 From DataIOGenericFMLA FMLA  
 Inner Join #TempPriorAction TPA on   
  FMLA.mapJobID = TPA.mapJobID  
  and FMLA.KeyField1 = TPA.KeyField1  
 Where   
   FMLA.KeyField2 = 'LOA'   
   and FMLA.Field6 = 'RDN'   
   and FMLA.mapJobID = @intJobID  
   
 -------------------------------------------------  
 -- Error out where no Prior Action Effective Date  
 -------------------------------------------------  
 UPDATE DataIOGenericFMLA  
 SET mapErrorCode = 111  
 WHERE   
  Field4 is null  
  and KeyField2 = 'LOA'   
  and Field6 = 'RDN'   
  and mapJobID = @intJobID  
   
 END          
END TRY          
          
BEGIN CATCH          
               
   --Get the SP Name          
   SELECT @varSPName = OBJECT_NAME(@@PROCID)          
          
   -- Store the Error Message in the var          
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: '     
   + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)          
             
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
