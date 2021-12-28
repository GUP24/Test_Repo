create procedure [dbo].[sp_DataIO_Move_bSwift_to_DataIO_All_QA]  
       (  
        @intClientID  int,  
        @intJobID    int,  
        @intSystemID  int,  
        @intDirectionFlag int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will call the other sp_DataIO_Move_bSwift_to_DataIO_ stored procedures.  
  
Inputs  :   mapClientID  
   mapJobID  
   mapSystemID  
   mapDirectionFlag     
    
Returns :   None  
  
Authors : Ray Shannon 11/04/2017  
  
History:   
  
Notes:  
  
*******************************************************************/  
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(2000)  
DECLARE @varSPName   varchar(100)  
DECLARE @varLogMsg   varchar(255)  
  
DECLARE @intJobRunLogID  int  
DECLARE @vcRegValue   varchar(255)  
  
  
SET  @varSPName = 'sp_DataIO_Move_bSwift_to_DataIO_All'  
  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
         
SET  @intJobRunLogID = @vcRegValue  
  
  
  
SET  @varLogMsg = 'Move bSwift client config data to DataIO tables'  
  
EXEC sp_DataIO_Move_bSwift_to_DataIO_ClientConfig @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intDirectionFlag  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
  
SET  @varLogMsg = 'Move bSwift member demo data to DataIO tables'  
  
EXEC sp_DataIO_Move_bSwift_to_DataIO_Member   @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intDirectionFlag  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 2  
  GOTO ERRORHANDLER  
 END   
  
  
  
SET  @varLogMsg = 'Move bSwift member coverage data to DataIO tables'  
  
EXEC sp_DataIO_Move_bSwift_to_DataIO_Coverage  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intDirectionFlag  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 3  
  GOTO ERRORHANDLER  
 END  
 
 
 
 SET  @varLogMsg = 'Move bSwift PlanQuestionAnswer data to DataIO tables'  
  
EXEC sp_DataIO_Move_bSwift_to_DataIO_PlanQuestionAnswer  @intClientID, @intJobID,  @intJobRunLogID 
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 4  
  GOTO ERRORHANDLER  
 END    
   
   
   
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error - There was a problem with sp_DataIO_Move_bSwift_to_DataIO_ClientConfig. '  
   WHEN 2 THEN 'Error - There was a problem with sp_DataIO_Move_bSwift_to_DataIO_Member. '  
   WHEN 3 THEN 'Error - There was a problem with sp_DataIO_Move_bSwift_to_DataIO_Coverage. '  
   WHEN 4 THEN 'Error - There was a problem with sp_DataIO_Move_bSwift_to_DataIO_PlanQuestionAnswer. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
