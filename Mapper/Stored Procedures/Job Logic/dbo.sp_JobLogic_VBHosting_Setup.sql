Create Procedure [stage].[sp_JobLogic_VBHosting_Setup] (
	@intJobID as int,
	@intJobsQueueID as int)

As Begin

	/******************************************************************
	Purpose : Setups up Group Number and Filename for job run based on parameter in mapJobsQueue
	Returns :

	Authors : Sean Macklin 9-May-2015 QC#201185 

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
	Declare @FTPPath varchar (255)
	Declare @FileName varchar (255)
	Declare @RestoreArchiveFromLoadLogID Int
	Declare @SubmitmapJobsID Int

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
				@RestoreArchiveFromLoadLogID = GC.RestoreArchiveFromLoadLogID,
				@FTPPath = FTPPath,
				@FileName = FileName,
				@SubmitmapJobsID = GC.mapJobId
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
		Update Submit mapJobsId
		*******************************************************************/
		Set @varLogMsg = 'Update Submit mapJobsId'

		Update JR
			Set Value = @SubmitmapJobsID
		From mapJobsRegistry JR
		Where JR.mapJobsID =  @intJobID
			And JR.KeyValue = 'SubmitmapJobsID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@SubmitmapJobsID As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Group ID
		*******************************************************************/
		Set @varLogMsg = 'Update Group ID'

		Delete
		From mapJobVBGroup
		Where mapJobID = @intJobID

		Insert Into mapJobVBGroup (
			mapJobID,
			GroupID,
			GroupDescription,
			Active)
		Select
			@intJobID,
			@GroupId,
			@GroupId,
			1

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

		/******************************************************************
		Update Filename
		*******************************************************************/
		Set @varLogMsg = 'Update Filename'

		Update FC
			Set FileNamePrefix = @FileName
		From mapFileCreator FC
		Where FC.mapjobsid = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + @FileName
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update FTP Location
		*******************************************************************/
		Set @varLogMsg = 'Update FTP Location'

		Update FTP
			Set URL = @FTPPath
		From mapJobsFTP FTP
		Where FTP.mapjobsid = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + @FTPPath
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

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