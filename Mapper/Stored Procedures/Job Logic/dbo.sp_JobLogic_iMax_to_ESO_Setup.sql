

Create Procedure [stage].[sp_JobLogic_iMax_to_ESO_Setup] (  
 @intJobID as int,  
 @intJobsQueueID as int)  
  
As Begin  
  
 /******************************************************************  
 Purpose : Setup up ESO Client Specific settings for iMax to ESO file conversions
           for job run based on parameter in mapJobsQueue  
 Returns :  
  
 Authors : Richard Collins Macklin 12-May-2015 QC#201803   
  
 History:  
  
 Notes:  
  
 *******************************************************************/  
  
 Declare @varLogMsg varchar(500)  
 Declare @vcRegValue varchar(255)  
 Declare @varSPName varchar(200)  
 Declare @varMessage varchar(200)  
 Declare @intJobRunLogID as Int  
 Declare @intGroupConfigId  Int  
 Declare @GroupId VarChar (255)  
 Declare @ClientName VarChar (255)  
 Declare @RestoreArchiveFromLoadLogID Int  
  
 /*  
 Declare @intJobID int  
 Declare @intJobRunLogID int  
 Declare @intJobsQueueID as int)  
  
 SET @intJobID = 3856  
 SET @intJobsQueueID = -1  
 */  
  
 Begin Try  
  Set @varSPName = 'sp_JobLogic_VBHosting_Setup'  
  
  /******************************************************************  
  Get CurrentJobRunLogID  
  *******************************************************************/  
  Set @varLogMsg = 'Get CurrentJobRunLogID'  
  
  Select @intJobRunLogID = Value  
  From mapJobsRegistry  
  Where mapJobsID = @intJobID  
   And KeyValue = 'CurrentJobRunLogID'  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar(10))  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
    
  /******************************************************************  
  Get Group Config ID  
  *******************************************************************/  
  Set @varLogMsg = 'Get Group Config ID'  
  
  Select @intGroupConfigId = JQ.mapQueueParameterID,  
    @GroupId = GC.GroupId,  
    @ClientName = RTrim (GC.ClientName),  
    @RestoreArchiveFromLoadLogID = GC.RestoreArchiveFromLoadLogID  
  From mapJobsQueue JQ  
  Inner Join mapBFVBHostingGroupConfig GC  
   On GC.GroupConfigId = JQ.mapQueueParameterID  
  Where mapJobsQueueId = @intJobsQueueID  
  
    If @intGroupConfigId Is Null  
  Begin    
   Set @varLogMsg = 'GroupConfigId (' + IsNull (Cast(@intGroupConfigId As VarChar),'') + ') is invalid.'    
   RaisError(@varLogMsg, 16, 1)    
  End    
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intGroupConfigId As VarChar(10))  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Update RestoreArchiveFromLoadLogID  
  *******************************************************************/  
  Set @varLogMsg = 'Update RestoreArchiveFromLoadLogID'  
  
  Update JR  
   Set Value = @RestoreArchiveFromLoadLogID  
  From mapJobsRegistry JR  
  Where JR.mapJobsID =  @intJobID  
   And JR.KeyValue = 'RestoreArchiveFromLoadLogID'  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RestoreArchiveFromLoadLogID As VarChar(10))  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Update Group ID  
  *******************************************************************/  
  Set @varLogMsg = 'Update Group ID'  
  
  Update VB  
   Set GroupId = @GroupId  
  From mapJobVBGroup VB  
  Where VB.mapJobID = @intJobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + @GroupId  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Update Filename  
  *******************************************************************/  
  Set @varLogMsg = 'Update Filename'  
  
  Update FC  
   Set FileNamePrefix = @ClientName + '_VBHost_'  
  From mapFileCreator FC  
  Where FC.mapjobsid = @intJobId  
  
  Set @varLogMsg = @varLogMsg + ' - ' + @ClientName + '_VBHost_'  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 End Try  
  
 Begin Catch  
  --Get the SP Name from the SysObjects Table  
  Select @varSPName = Name From SysObjects Where ID = @@PROCID  
  
  -- Store the Error Message in the var  
  Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)  
  
  --This will Raise the Error with the SP Name :: Error Message Set Above  
  Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
  
  /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
  *************************************************************************/  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  
  
  RaisError (@varMessage, 16, 1)  
 End Catch  
  
End  

      
 
 GO
 
 EXEC dba.StagetoDBO    
 GO
 
 