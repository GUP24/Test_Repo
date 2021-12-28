Create Procedure stage.sp_TCS_JobLogic_SimpleMerge_Cleanup (
	@intClientID as int,
	@intJobID as int)

As Begin

	/******************************************************************
	Purpose:  This proc will Cleanup at the end of the TCS Simple Merge Job
	          1.  Reset File Name, File Name Suffix on FileCreator
			  2.  Reset mapjobsftp rows 
			  3.  Reset FileLoadLocations rows
			  4.  Update FileName on FileLoadLocations rows
			  5.  Update carTCSMergeProcessTable RecFlag, 
			      Received FileName, LastRunDate, FTPID
			  6.  Update Job Data Config RecFlag, FileName, LastRunDate
			  7.  Reset MapJobsRegistry Congig ID
	
	Inputs : ConfigID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Rachel Farris	02/19/2021

	History : 
			
	Notes :

	*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
    Declare	@dteRunDate as datetime
	Declare @ConFigID as Varchar(50)
  	Declare @intJobRunLogID int


	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 60000
	SET @intJobID = 
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_SimpleMerge_Setup'

	Begin Try

	/*****************************************************************************
	Declare all variables needed in the Proc
	*****************************************************************************/
	Set @varLogMsg = 'Get Current Environment'

	DECLARE @strDisplayName VARCHAR(255)
	DECLARE @intJobDataConFigID int
	DECLARE @strConfigID varchar(50)
	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*****************************************************************************
	Get Job Parameters
	*****************************************************************************/
	SET @varLogMsg = 'Get Job Parameters' --

	EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT 
	SET  @intJobRunLogID = @vcRegValue 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*****************************************************************************
	Get the environemt the job is running in
	******************************************************************************/
	Set @varLogMsg = 'Get Current Environment'

	SELECT  @strDisplayName = msa.DisplayName
		FROM mapJobs mj
		INNER JOIN mapServerAddresses msa
			ON msa.mapServerAddressesID = mj.SourceServerAddressID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/******************************************************************
    Get Current ConfigID from Job Registry
    *******************************************************************/
    SET @varLogMsg = 'Get Current ConfigID'

	SELECT @strConfigID = 
		 Value FROM mapJobsRegistry
		WHERE mapJobsID  = @intJobID
			And KeyValue = 'ConfigIDToProcess' 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Get mapJobDataConfigDetailID from JobRegistry
	*******************************************************************/
	SET @varLogMsg = 'Get mapJobDataConfigDetailID from JobRegistry'
	Select @intJobDataConFigID = Value FROM mapJobsRegistry
		WHERE mapJobsID  = @intJobID
			And KeyValue = 'mapJobDataConfigDetailID'
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Reset File Creator File name, File Name Suffix 
    *******************************************************************/
	SET @varLogMsg = 'Reset File Creator FileNamePrefix, FileName, FileNameSuffix'

    Update mFC 
	set mFC.FilenamePrefix = Null,
		mFC.Filename = Null,
	    mFC.FileNameSuffix = Null
	from mapFileCreator mFC
    where mapJobsID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/******************************************************************
    Re-add Unused mapjobsftp rows 
    *******************************************************************/

    SET @varLogMsg = 'Re-add Unused MapJobsFTP rows'
	
     Update mJFTP
	 set mJFTP.mapjobsid = @intjobid	  
	 from mapJobsFTP mJFTP
	 Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MapJobsFTPFlipJobID'
	 Inner Join mapJobsRegistry mJR2
	        on  mJR2.mapJobsID = @intJobID
			and mJR2.KeyValue = 'MapJobsFTPIDRange'
	 	 Where mJFTP.mapjobsid = mJR.value
	        and mJFTP.mapJobsFTPID between (Left(mJR2.Value,4)) and (Right(mJR2.Value,4))
	  
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Reset GetfileName on mapjobsftp rows 
    *******************************************************************/

    SET @varLogMsg = 'Reset GetFileName on MapJobsFTP'
	
     Update mJFTP
	 set mJFTP.GetFileName = Null
	 from mapJobsFTP mJFTP
	 Inner Join mapJobsRegistry mJR2
	        on  mJR2.mapJobsID = @intJobID
			and mJR2.KeyValue = 'MapJobsFTPIDRange'
	 	 Where mJFTP.mapjobsid = @intJobID
	        and mJFTP.mapJobsFTPID between (Left(mJR2.Value,4)) and (Right(mJR2.Value,4))
	  
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Re-add Unused FileLoadLocations rows
    *******************************************************************/

    SET @varLogMsg = 'Re-add File Load Locations Rows'
	
     Update mFLL
	 set mFLL.mapjobsid = @intJobID
	 from mapFileLoadLocations mFLL
	 Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MapJobsFTPFlipJobID'
	  Where mFLL.mapjobsid = mJR.value
	    and mFLL.FileName like 'File%'

	   
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
	/******************************************************************
    Update FileName on FileLoadLocations rows
    *******************************************************************/

    SET @varLogMsg = 'Update FileName on FileLoadLocations'
	 
     Update mFLL
	 set mFLL.FileName = 'File' + Right(mFLL.mapjobsftpid,2)
	 from mapFileLoadLocations mFLL
	  Where mFLL.mapjobsid = @IntJobID
	  
	   
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
	
	
	
	/*******************************************************************************
    Update carTCSMergeProcessTable RecFlag, Received FileName, LastRunDate, FTPID
    *******************************************************************************/
	
	SET @varLogMsg = 'Reset carTCSMergeProcessTable'
	

	If @strDisplayName LIKE '%Prod%'
         Begin	
			Update cTMPT
				Set cTMPT.ReceivedFlag = Null,
					cTMPT.ReceivedFileName = Null,
					cTMPT.MapJobsFTPID = Null,
					cTMPT.LastRunDT = (Select CONVERT(varchar(10), GetDate(), 101))
				From carTCSMergeProcessTable cTMPT
				Inner join mapJobDataConfig mJDC
				   on mJDC.Field1 = @strConfigID
				  and mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
				  and mJDC.Field9 = cTMPT.MatchFileName 
				Where mJDC.Field7 = 'P'
				  and mJDC.ActiveConfiguration = '1'
		End
	Else
		Begin	
			Update cTMPT
				Set cTMPT.ReceivedFlag = Null,
					cTMPT.ReceivedFileName = Null,
					cTMPT.MapJobsFTPID = Null,
					cTMPT.LastRunDT = (Select CONVERT(varchar(10), GetDate(), 101))
				From carTCSMergeProcessTable cTMPT
				Inner join mapJobDataConfig mJDC
				   on mJDC.Field1 = @strConfigID
				  and mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
				  and mJDC.Field9 = cTMPT.MatchFileName 
				Where mJDC.ActiveConfiguration = '1'
		End

					
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/******************************************************************
    Update Job Data Config RecFlag, FileName, LastRunDate
    *******************************************************************/
	
	SET @varLogMsg = 'Reset Job Data Config'
	
		
	If @strDisplayName LIKE '%Prod%'
         Begin	
			Update mJDC
				Set mJDC.Field11 = Null,
					mJDC.Field12 = (Select CONVERT(varchar(10), GetDate(), 101))
				From mapJobDataConfig mJDC
				Where mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
				  and mJDC.Field1 = @strConfigID
			      and mJDC.Field7 = 'P'
				  and mJDC.Field11 = 'Y'
				  and mJDC.ActiveConfiguration = '1'
		End
	Else
		Begin	
			Update mJDC
				Set mJDC.Field11 = Null,
					mJDC.Field12 = (Select CONVERT(varchar(10), GetDate(), 101))
				From mapJobDataConfig mJDC
				Where mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
				  and mJDC.Field1 = @strConfigID
			   	  and mJDC.Field11 = 'Y'
				  and mJDC.ActiveConfiguration = '1'
		End

					
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
	/******************************************************************
    Reset Map Job Registry Config ID
    *******************************************************************/
	
	SET @varLogMsg = 'Reset Job Registry Config ID'
	
		
	   update mJR
		  set mJR.Value = Null
		  from mapJobsRegistry mJR
		  where mapJobsID = @intjobid 
		    and mJR.KeyValue = 'ConfigIDToProcess'
	

					
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
				
	FinishProc:
	End Try
	
	Begin Catch
	
	--Get the SP name
	Select @varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End

go
dba.stagetodbo
go