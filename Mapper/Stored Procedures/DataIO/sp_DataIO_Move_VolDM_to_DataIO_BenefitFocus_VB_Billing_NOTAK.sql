CREATE PROCEDURE [STAGE].sp_DataIO_Move_VolDM_to_DataIO_BenefitFocus_VB_Billing_NOTAK    
(    
 @intClientID  int,    
 @intJobID    int,    
 @intSystemID  int,    
 @intDirectionFlag int    
)    
    
AS Begin    
    
/******************************************************************    
Purpose : This Proc will call the appropriate procedures to move    
   data from the voldmxxx tables to the DataIO tables for    
   VB Billing jobs    
Table(s):    
    
Inputs  :   mapClientID    
   mapJobID    
   mapSystemID    
   mapDirectionFlag    
    
Returns : None    
    
Authors : Sean Macklin  03/04/2013    
    
History:    
    
Notes:    
    
DECLARE @intClientID  int    
DECLARE @intJobID   int    
DECLARE @intSystemID  int    
DECLARE @intDirectionFlag int    
    
SET @intClientID  = 30002    
SET @intJobID   = 1614    
SET @intSystemID  = 3    
SET @intDirectionFlag = 1    
    
EXEC sp_DataIO_Move_VolDM_to_DataIO_Standard_VB_Billing @intClientID,    
              @intJobID,    
              @intSystemID,    
              @intDirectionFlag    
    
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)    
DECLARE @varChangeCodes  varchar(255)    
DECLARE @intJobRunLogID  int    
DECLARE @vcRegValue   varchar(255)    
    
/******************************************************************    
   Move Data    
*******************************************************************/    
SET @varMessage = 'Move Data'    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'VBUseChangeView',    
       @vcRegValue OUTPUT    
    
IF (@vcRegValue = '1')    
BEGIN    
 EXEC sp_DataIO_Move_VolDM_to_DataIO_Policy_Change_NOTAK @intClientID, @intJobID, @intSystemID, @intDirectionFlag    
END    
ELSE    
BEGIN    
 EXEC sp_DataIO_Move_VolDM_to_DataIO_Policy_Current_BF_NOTAK @intClientID, @intJobID, @intSystemID, @intDirectionFlag    
END    
    
IF @@ERROR != 0    
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
    
RETURN    
    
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
End 

go
dba.stagetodbo
go
