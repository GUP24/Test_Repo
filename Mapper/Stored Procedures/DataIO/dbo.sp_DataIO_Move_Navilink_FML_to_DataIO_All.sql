CREATE PROCEDURE stage.sp_DataIO_Move_Navilink_FML_to_DataIO_All  
       (                                                                
        @intClientID  int,                                                                
        @intJobID    int,                                                                
        @intSystemID  int,                                                                
        @intDirectionFlag int                                                                
       )                                                                
                                                                
                                                                
AS                                                                
                                                                
                                                                
/******************************************************************                                                                
Purpose : This Proc will call all population SP for the DataIOFML tables with Navilink Leave data                                                      
          into the DataIO FML tables - this process replaces the LAD to DataIO FML table move
          
          Tables:
          
            *DataIOFMLActionHistory*                  -- CODED / TODO Items still open 
	   **DataIOFMLEmployee**                      -- TESTING
	   **DataIOFMLEmployeeAddress**               -- TESTING
	   **DataIOFMLEvent**                         -- TESTING
	   **DataIOFMLEventProtectionEligibility**    -- TESTING
	   **DataIOFMLEventSTDClaim**                 -- TESTING
	   **DataIOFMLEventWorkSchedule**             -- TESTING
	   **DataIOFMLLeave**                         -- TESTING
	   **DataIOFMLLeaveIntermittentAbsence**      -- TESTING
	   **DataIOFMLLeaveProtectionStatus**         -- TESTING
	   **DataIOFMLPolicyHolderReportGroup**       -- TESTING
	   **DataIOFMLRefLeaveClassification**        -- TESTING
	   **DataIOFMLRefLeaveProtectionType**        -- TESTING
	   **DataIOFMLRefProtectionStatusReason**     -- TESTING
	   **DataIOFMLRefReasonForLeave**             -- TESTING
	   **DataIOFMLRefReasonForLeaveDetailed**     -- TESTING
                                                                     
Inputs  :  mapClientID                                                                
   	   mapJobID                                                                
   	   mapSystemID                                                                
           mapDirectionFlag                                                                
                                                                  
Returns :  None                                                                
                                                                
Authors :  Richard W Collins		7/22/2014      
           QC #189937 - Initial Version
                                                                
History:                                           
                                                                
Notes:                   

                                                                
*******************************************************************/                                                                
                                                                
                                                   
DECLARE @varMessage   varchar(2000)                                                                
DECLARE @varSPName   varchar(100)                                                                
DECLARE @varLogMsg   varchar(255)                       
DECLARE @intJobRunLogID  int                                                                
DECLARE @vcRegValue   			varchar(255)                                                                
DECLARE @dteRunDate    			datetime



/*        

 DECLARE @intJobID   		int              
 DECLARE @intClientID  		int              
 DECLARE @intSystemID  		int              
 DECLARE @intDirectionFlag 	int
 
 SET  @intJobID   		= 1450              
 SET  @intClientID  		= 7001              
 SET  @intSystemID   		= 7    
 SET  @intDirectionFlag 	= 0
 
*/ 


Set @varSPName = OBJECT_NAME(@@PROCID)          
                                                    
                                        
                                     
BEGIN TRY                                                         
                                                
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
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                       
END                                                        
ELSE                                                  
BEGIN                                                        
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
END                                           
                                                        
SET @vcRegValue = NULL                                          
                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                         
                                                        
                                                  
              
/******************************************************************                                                                
  Get JobRunLogID                                                                
*******************************************************************/                                                                
SET @varLogMsg = 'Get JobRunLogID'                                                                
                                                              
EXEC sp_mapGetDBRegValue @intClientID,                                                                 
       @intJobID,                                                                 
       'CurrentJobRunLogID',                                                                
       @vcRegValue OUTPUT                                                                
                                                                       
SET  @intJobRunLogID = @vcRegValue                                                                
                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                                 



/******************************************************************     
	EXCLUDE HISTORIAL LEAVES

Check to see if we are using historial leaves and remove these 
records from the NL tables if they are not used in the interface

If any rows have a Historial Leave exclusion flag then the 
stored procedure sp_DataIO_Move_Navilink_FML_Remove_HistorialLeaves
will loop through all EmployerPartyIDs to find and remove those 
historial leaves.

*******************************************************************/    

DECLARE @bitExcludeHistoricalLeaves as bit

IF(EXISTS(SELECT 1 FROM mapJobFMLDataLoaderConfig WHERE mapJobid = @intJobID AND ExcludeHistoricLeaves = 1))
BEGIN

  SET  @varLogMsg = 'Delete Historical Leaves from NL Tables in Mapper'  

  EXEC sp_DataIO_Move_Navilink_FML_Remove_HistorialLeaves @intClientID, 
       						          @intJobID, 
						          @intSystemID, 
						          @intDirectionFlag, 
						          @intJobRunLogID,
						          @dteRunDate

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               

END
                                     

/******************************************************************                                                                
  Populate DataIOFMLEvent Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEvent @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate


/******************************************************************                                                                
  Populate DataIOFMLLeave Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLLeave @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate


/******************************************************************                                                                
  Populate DataIOFMLEventWorkSchedule Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEventWorkSchedule @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate


/******************************************************************                                                                
  Populate DataIOFMLEmployee Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEmployee @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate                                                   


/******************************************************************                                                                
  Populate DataIOFMLEmployeeAddress Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEmployeeAddress @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate   


/******************************************************************                                                                
  Populate DataIOFMLLeaveProtectionStatus Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLLeaveProtectionStatus @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate   


/******************************************************************                                                                
  Populate DataIOFMLEventProtectionEligibility Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEventProtectionEligibility @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate   
                                                   

/******************************************************************                                                                
  Populate DataIOFMLActionHistory Table                                                                
*******************************************************************/    

EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLActionHistory @intClientID, 
                                                   @intJobID, 
                                                   @intSystemID, 
                                                   @intDirectionFlag, 
                                                   @intJobRunLogID,
                                                   @dteRunDate   
 
 
 /******************************************************************                                                                
   Populate DataIOFMLLeaveIntermittentAbsence Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLLeaveIntermittentAbsence @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                            @dteRunDate   
                                                   
                                                   
 /******************************************************************                                                                
   Populate DataIOFMLEventSTDClaim Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLEventSTDClaim @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate   
                                                   
 /******************************************************************                                                                
   Populate DataIOFMLPolicyHolderReportGroup Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLPolicyHolderReportGroup @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate   
                                                    
 /******************************************************************                                                                
   Populate DataIOFMLRefLeaveClassification Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLRefLeaveClassification @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate   
                                                    
       
 /******************************************************************                                                                
   Populate DataIOFMLRefLeaveProtectionType Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLRefLeaveProtectionType @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate          
       
 /******************************************************************                                                                
   Populate DataIOFMLRefProtectionStatusReason Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLRefProtectionStatusReason @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                    @intJobRunLogID,
                                                    @dteRunDate    

 /******************************************************************                                                                
   Populate DataIOFMLRefReasonForLeave Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLRefReasonForLeave @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate    

 /******************************************************************                                                                
   Populate DataIOFMLRefReasonForLeaveDetailed Table                                                                
 *******************************************************************/    
 
 EXEC sp_DataIO_Move_Navilink_FML_to_DataIOFMLRefReasonForLeaveDetailed @intClientID, 
                                                    @intJobID, 
                                                    @intSystemID, 
                                                    @intDirectionFlag, 
                                                    @intJobRunLogID,
                                                    @dteRunDate   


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
