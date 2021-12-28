Create Procedure stage.sp_JobLogic_iMax_Queue_Check (
					@intClientID int,
					@intJobID int)

As Begin

	/******************************************************************
	Purpose : Verify iMax submit jobs are waiting on event
	Returns :

	Authors : Sean Macklin

	History:

	Notes:

	*******************************************************************/
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @varStoredProc varchar(200)
	Declare @varMessage varchar(200)
	Declare @iMaxOutboundJobs varchar(255)
	Declare @iMaxSubmitJobs varchar(255)
	Declare @intJobRunLogID int

	/*
	Declare @intJobID int
	Declare @intClientID int
	Declare @intJobRunLogID int

	Set @@intClientID = 30012
	Set @intJobID = 3852
	Set @intJobRunLogID = -1
	*/

	Begin Try

		Set @varStoredProc = 'sp_JobLogic_iMax_Queue_Check'

		/*************************************************************************                
		 Get Job Parameters               
		*************************************************************************/                
		Set @varLogMsg = 'Get Job Parameters'                
		                
		Exec sp_mapGetDBRegValue @intClientID,                 
			   @intJobID,                 
			   'CurrentJobRunLogID',                
			   @vcRegValue OUTPUT                
		                       
		Set @intJobRunLogID = @vcRegValue 

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/******************************************************************
		 Get iMax Submit Jobs
		*******************************************************************/	
		Set @varLogMsg = 'Get iMax Submit Jobs'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'iMaxSubmitJobs',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null)
		Begin
			Set @iMaxSubmitJobs = ''
		End
		Else
		Begin
			Set @iMaxSubmitJobs = ';' + @vcRegValue + ';'
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @iMaxSubmitJobs
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Get iMax Outbound Jobs
		*******************************************************************/	
		Set @varLogMsg = 'Get iMax Outbound Jobs'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'iMaxOutboundJobs',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null)
		Begin
			Set @iMaxOutboundJobs = ''
		End
		Else
		Begin
			Set @iMaxOutboundJobs = ';' + @vcRegValue + ';'
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @iMaxOutboundJobs
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Check to ensure Waiting on Event flag is set on Submit jobs
		*******************************************************************/	
		Set @varLogMsg = 'Check to ensure Waiting on Event flag is set on Submit jobs'	


		If Exists (Select *
		From mapjobs J
		Inner Join mapJobsQueue JQ
			On	JQ.mapJobsId = J.mapJobsId
			And	JQ.Status Like '1%'
		Where charindex (';' + Cast (J.mapJobsId As Varchar) + ';',@iMaxSubmitJobs) > 0
			And IsNull (JQ.WaitingOnEvent,0)  = 0)
		Begin
			Set @varLogMsg = 'Waiting on Event is not set for one or all of jobs ' + replace (@iMaxSubmitJobs,';',' ')
			RaisError (@varLogMsg, 16, 1)
		End

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Check to ensure no iMax Outbound jobs are pending
		*******************************************************************/	
		Set @varLogMsg = 'Check to ensure no iMax Outbound jobs are pending'

		If Exists (Select *
		From mapjobs J
		Inner Join mapJobsQueue JQ
			On	JQ.mapJobsId = J.mapJobsId
			And	JQ.Status Like '1%'
		Where charindex (';' + Cast (J.mapJobsId As Varchar) + ';',@iMaxOutboundJobs) > 0)
		Begin
			Set @varLogMsg = 'An iMax Outbound Job ( ' + replace (@iMaxOutboundJobs,';',' ') + ') is outstanding in the queue'
			RaisError (@varLogMsg, 16, 1)
		End

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	--Get the SP Name
	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RaisError (@varMessage, 16, 1)
	End Catch

End

go
dba.stagetodbo
go
