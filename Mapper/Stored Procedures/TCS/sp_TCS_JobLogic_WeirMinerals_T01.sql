CREATE PROCEDURE stage.sp_TCS_JobLogic_WeirMinerals_T01  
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
Purpose : Perform custom job logic for the WeirMinerals T01                  
                    
Inputs  :                     
                  
Returns :   None                    
                    
Authors : Jay Buckley 	06/23/2014   	QC# 193337    
                    
History:  Gopala	06/15/2016	QC# 204693 	Any coverage record for Product 469 please default the PEG to 002 
							no matter what ADP sends on the coverage record		
							
							
	 Gopala		12/21/2020     TASK0454199	Removed logic to update FMLA2 Manager Information
                   
Notes:                    
                   
*******************************************************************/                    
                  
/*                  
 DECLARE @intClientID  int                  
 DECLARE @intJobID   int                  
 DECLARE @intSystemID  int                  
 DECLARE @intJobRunLogID  int                  
 DECLARE @intTestMode  int                  
 DECLARE @intAuditMode  int                  
 DECLARE @intTrackChanges int                  
                  
 SET  @intClientID  = 22034                
 SET  @intJobID    = 2992                
 SET  @intSystemID  = 1                  
 SET  @intJobRunLogID  = -1                  
 SET  @intTestMode   = 1                  
 SET  @intAuditMode  = 0                  
 SET  @intTrackChanges = 0                  
                   
 EXEC sp_TCS_JobLogic_WeirMinerals_T01 @intClientID,                  
         @intJobID,                  
         @intSystemID,                  
         @intJobRunLogID,                  
         @intTestMode,                  
         @intAuditMode,                  
         @intTrackChanges                  
*/                  
                  
                    
DECLARE @intError   int                    
DECLARE @varMessage   varchar(2000)                    
DECLARE @varSPName   varchar(100)                    
DECLARE @varLogMsg   varchar(255)                  
                  
DECLARE @vcRegValue   varchar(255)                  
                  
SET  @varSPName = 'sp_TCS_JobLogic_WeirMinerals_T01'                   
                  
/******************************************************************                    
  First error Out All of the Header Records
  Then restore earliest one
  and finalize the data within it
*******************************************************************/                     
SET @varLogMsg = 'Update Header Records'                     
                    
UPDATE H            
SET mapErrorCode = '99'            
FROM DataIOTCSHeader H            
WHERE mapClientID = @intClientID            
	and mapJobID = @intJobID            
  	and mapDirectionFlag = 0


UPDATE H            
SET mapErrorCode = NULL,
	ProcessDateTime = REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-'),     
/*	CustomerNumber = '330949910', */
	CustomerName = 'Weir Group, Inc.'
FROM DataIOTCSHeader H            
WHERE H.mapClientID = @intClientID            
 	and H.mapJobID = @intJobID            
 	and H.mapDirectionFlag = 0
	and mapRecordID = (select min(mapRecordID) from DataIOTCSHeader     
 		WHERE mapClientID = @intClientID            
			AND mapJobID = @intJobID    
 			AND mapDirectionFlag = 0)    
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END   
 
 
 /******************************************************************                    
   Update PEG on Coverage Records for Product 469. QC# 204693 
 *******************************************************************/   
 
SET @varLogMsg = 'Update PEG on Coverage Records for Product 469'                    
                 
UPDATE C
SET PolicyEligibilityGroupClass = '002'
FROM DataIOTCSCoverage C
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0     
 AND Product = '0469'
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      


 
/******************************************************************                    
  Update customer number on all Demo records
*******************************************************************/   
/*
SET @varLogMsg = 'Update CustomerNumber on Demo Records'                     
                 
UPDATE D                  
SET CustomerNumber = '330949910'
FROM DataIOTCSDemo D
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0     
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      
*/
/******************************************************************                    
  Update customer number on all Coverage records
*******************************************************************/   
/*
SET @varLogMsg = 'Update CustomerNumber on Coverage Records'                     
                 
UPDATE C
SET CustomerNumber = '330949910'
FROM DataIOTCSCoverage C
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0     
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      
*/
/******************************************************************                    
  Update customer number on all FMLA1 records
*******************************************************************/   
/*
SET @varLogMsg = 'Update CustomerNumber on FMLA1 Records'                     
                 
UPDATE F1
SET CustomerNumber = '330949910'
FROM DataIOTCSFMLA1 F1
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0     
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      
*/
/******************************************************************                    
  Update Manager information for report groups 2, 7, 9 & 10 
*******************************************************************/   
/*
SET @varLogMsg = 'Update CustomerNumber on FMLA2 Records'                     
                 
UPDATE F2
SET F2.ManagerFirstName = car.MGRFirstName,
    F2.ManagerMiddleName = car.MGRMidName,
    F2.ManagerLastName = car.MGRLastName,
    F2.ManagerPhone = car.MGRPhone,
    F2.ManagerEmail = car.MGREmail 
FROM DataIOTCSFMLA2 F2
	Inner Join carWeirGroupTCSMapping car
 	on (F2.ReportingGroup = car.ReportGroup)
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0
                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      
*/
/******************************************************************                    
  Update customer number on all FMLA2 records
*******************************************************************/   
/*
SET @varLogMsg = 'Update CustomerNumber on FMLA2 Records'                     
                 
UPDATE F2
SET CustomerNumber = '330949910'
FROM DataIOTCSFMLA2 F2
WHERE mapClientID = @intClientID
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0     
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      
*/
/******************************************************************                    
  Error Out All Trailer Records then restore earliest one
*******************************************************************/                     
SET @varLogMsg = 'Error Out One of the Trailer Records'                     
                 
UPDATE T                  
SET mapErrorCode = '99'                  
FROM DataIOTCSTrailer T                  
WHERE mapClientID = @intClientID              
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0    

UPDATE T                  
SET mapErrorCode = NULL
/*	CustomerNumber = '330949910' */
FROM DataIOTCSTrailer T                  
WHERE T.mapClientID = @intClientID              
 AND T.mapJobID = @intJobID            
 AND T.mapDirectionFlag = 0     
  and mapRecordID =(select    
 min(mapRecordID) from DataIOTCSTrailer     
 WHERE mapClientID = @intClientID            
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0)    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                 
                 
/******************************************************************                                                                      
  Update Trailer Counts                                                                      
*******************************************************************/                                                                       
SET @varLogMsg = 'Update Trailer Counts'                                                                       
                                                                      
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
                                               
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                                                       
RETURN                                                                      
            
/******************************************************************                                                                      
  Error Handler                                                                      
*******************************************************************/                               
ERRORHANDLER:                    
  --Get the SP Name                  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


           
 -- Store the Error Message in the var                  
 SELECT @varMessage =                   
  CASE @intError                  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                  
   ELSE 'General Error at ' + Cast(@intError as varchar)                  
  END                  
                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                   
 /*************************************************************************                  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
 *************************************************************************/                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                
                   
 RAISERROR(@varMessage, 16, 1)                
                  
 RETURN


go
dba.stagetodbo
go
