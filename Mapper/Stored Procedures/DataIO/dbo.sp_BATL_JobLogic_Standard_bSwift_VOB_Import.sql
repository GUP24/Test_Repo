CREATE PROCEDURE stage.sp_BATL_JobLogic_Standard_bSwift_VOB_Import  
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
Purpose : This Proc will run logic for standard bSwift VOB files  
  
Inputs  :   ClientID  
   JobID  
   TestMode  
   AuditMode  
   TrackChanges  
  
Returns :   None  
  
Authors : Jeremy Gannaway  07/16/2012  
  
History : Seamus Cunningham 06/11/2014 - Copy of sp_BATL_JobLogic_Standard_BenefitFocus_VOB_Import
Notes :  
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(500)  
DECLARE @vcRegValue    varchar(255)  
DECLARE @varChangesOnly  varchar(255)  
DECLARE @VBUseChangeView  varchar(255)    
  
/*  
DECLARE @intClientID  int  
DECLARE @intJobID   int  
DECLARE @intJobRunLogID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
DECLARE @intSystemID  int  
  
SET  @intClientID  = 30007  
SET  @intJobID    = 3469  
SET  @intJobRunLogID  = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
SEt  @intSystemID  = 3  
  
exec sp_BATL_JobLogic_Standard_bSwift_VOB_Import  
       @intClientID    ,  
       @intJobID      ,  
       @intSystemID  ,  
       @intJobRunLogID  ,  
       @intTestMode    ,  
       @intAuditMode    ,  
       @intTrackChanges  
*/  
  
SET @varStoredProc = 'sp_BATL_JobLogic_Standard_bSwift_VOB_Import'  
  
/*************************************************************************  
  For full files, include terms by clearing the error code that is set in  
  sp_DataIO_Move_VolDM_to_DataIO_Policy_Change  
*************************************************************************/  
SET @varLogMsg = 'Include Terms for Full Files'  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBChangesOnly',  
       @varChangesOnly OUTPUT  
  
IF (@varChangesOnly = '0')  
BEGIN  
 UPDATE D  
 SET mapErrorCode = NULL  
 FROM DataIOCaseCustomizationChange D  
 WHERE D.mapJobID = @intJobID  
  AND D.mapErrorCode = 98  
  AND D.ChangeCode_PolicyLevel = 'D'  
END  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
IF @@ERROR != 0  
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
/*************************************************************************  
Get Use Change View Flag  
*************************************************************************/  
SET @varLogMsg = 'Get Use Change View Flag'  
  
EXEC sp_mapGetDBRegValue @intClientID,       
       @intJobID,       
       'VBUseChangeView',      
       @VBUseChangeView OUTPUT      
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
IF @@ERROR != 0  
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
--  
--  
  
/*************************************************************************        
 Dynamic Mapping        
*************************************************************************/        
SET @varLogMsg = 'Dynamic Mapping'        
        
if @VBUseChangeView = '1'  
Begin  
 EXEC sp_br_DataIO_DynamicMapping @intClientID,        
    @intJobID,        
    @intSystemID,        
    @intJobRunLogID,        
    2        
 SET @varLogMsg = 'Dynamic Mapping - Change File'        
End  
Else  
Begin  
 EXEC sp_br_DataIO_DynamicMapping @intClientID,        
    @intJobID,        
    @intSystemID,        
    @intJobRunLogID,        
    3       
 SET @varLogMsg = 'Dynamic Mapping - Current File'        
End  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
IF @@ERROR != 0  
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name from the SysObjects Table  
 SELECT @varSPName = Name  
 FROM SysObjects  
 WHERE ID = @@PROCID  
  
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
   