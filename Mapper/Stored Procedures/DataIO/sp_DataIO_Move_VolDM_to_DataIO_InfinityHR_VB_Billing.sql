  
Create Procedure stage.sp_DataIO_Move_VolDM_to_DataIO_InfinityHR_VB_Billing (  
 @intClientID int,  
 @intJobID int,  
 @intSystemID int,  
 @intDirectionFlag int)  
  
As  
Begin  
  
/******************************************************************  
Purpose : This Proc will move the data from volDM tables to DataIO tables  
          according to the registry key VBUseChangeView for the Sync Partner  
          InfinityHR  
            
Table(s):  
  
Inputs : mapClientID  
mapJobID  
mapSystemID  
mapDirectionFlag  
  
Returns : None  
  
Authors : Richard W Collins   08/30/2016   QC #206420  
  
History:  
  
Notes:  
  
Declare @intClientID int  
Declare @intJobID int  
Declare @intSystemID int  
Declare @intDirectionFlag int  
  
Set @intClientID = 55011  
Set @intJobID = 3150  
Set @intSystemID = 3  
Set @intDirectionFlag = 1  
  
Exec sp_DataIO_Move_VolDM_to_DataIO_InfinityHR_VB_Billing @intClientID,  
              @intJobID,  
              @intSystemID,  
              @intDirectionFlag  
  
*******************************************************************/  
  
Declare @intError int  
Declare @varMessage varchar(2000)  
Declare @varSPName varchar(100)  
Declare @varLogMsg varchar(255)  
Declare @varChangeCodes varchar(255)  
Declare @intJobRunLogID int  
Declare @vcRegValue varchar(255)  
  
Set @varSPName = 'sp_DataIO_Move_VolDM_to_DataIO_InfinityHR_VB_Billing'  
Begin Try  
  
 /******************************************************************  
 Get JobRunLogID  
 *******************************************************************/  
 Set @varLogMsg = 'Get JobRunLogID'  
  
 Exec sp_mapGetDBRegValue @intClientID,  
    @intJobID,  
    'CurrentJobRunLogID',  
    @vcRegValue OUTPUT  
  
 Set @intJobRunLogID = @vcRegValue  
 Set @vcRegValue = NULL  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 /******************************************************************  
 Move Data  
 *******************************************************************/  
 Set @varLogMsg = 'Move Data'  
  
 Exec sp_mapGetDBRegValue @intClientID,  
    @intJobID,  
    'VBUseChangeView',  
    @vcRegValue Output  
  
 If @vcRegValue = '1'  
 Begin  
  Set @varMessage = 'Exec sp_DataIO_Move_VolDM_to_DataIO_Policy_Change ' + Cast (@intClientID As Varchar) + ', ' + Cast (@intJobID As Varchar) + ', ' + Cast (@intSystemID As Varchar) + ', ' + Cast (@intDirectionFlag As Varchar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage  
  Exec sp_DataIO_Move_VolDM_to_DataIO_Policy_Change @intClientID, @intJobID, @intSystemID, @intDirectionFlag  
 End  
 Else  
 Begin  
  Set @varMessage = 'Exec sp_DataIO_Move_VolDM_to_DataIO_Policy_Current ' + Cast (@intClientID As Varchar) + ', ' + Cast (@intJobID As Varchar) + ', ' + Cast (@intSystemID As Varchar) + ', ' + Cast (@intDirectionFlag As Varchar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage  
  Exec sp_DataIO_Move_VolDM_to_DataIO_Policy_Current @intClientID, @intJobID, @intSystemID, @intDirectionFlag  
 End  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 /******************************************************************  
 Move Dependent Data  
 *******************************************************************/  
 Set @varLogMsg = 'Move Dependent Data'  
  
 Exec sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB @intClientID, @intJobID, @intSystemID, @intDirectionFlag  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
End Try   
  
Begin Catch  
  
  -- Store the Error Message in the var   
  Select @varLogMsg = @varSPName + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar)   
  
 /*************************************************************************   
 Log Error And Conclude Job Logging to mapDataProcessorMonitor   
 *************************************************************************/   
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 RaisError (@varLogMsg, 16, 1)   
  
End Catch  
  
Return  
End  

