Create Procedure stage.sp_TCS_JobLogic_MergeFiles_Check (
	@intClientID as int,
	@intJobID as int,
---	@intJobRunLogID as int,
	@intJobsQueueID as int)	

As Begin

	/******************************************************************
	Purpose : This Proc will check to see if the current file is 
				in the Job Data Config table for job 7448.
				If the file is found there this proc will:
				1. Sync the JobDataConfig with carTCSMergeProcessTable
				2. update both tables with necessary information for the merger
				3. Determine if all files for the COnfigID are present,
					if so activate the ProcessOrder step to submit the merge job
				If the file is not there the ProcessOrder step to submit 7395 will
				be made active.
				Last it will 

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley	02/16/2021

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
	Declare @CustomerNumber as Varchar(9)
	Declare @intJobRunLogID as int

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MergeFiles_Check'

	Begin Try

	/*****************************************************************************
	Get Job Parameters
	*****************************************************************************/
	SET @varLogMsg = 'Get Job Parameters' 

	EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT 
	SET  @intJobRunLogID = @vcRegValue 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*****************************************************************************
	Declare all variables needed in the Proc
	*****************************************************************************/
	Set @varLogMsg = 'DECLARE Variables'

	DECLARE @strDisplayName VARCHAR(255)
	DECLARE @strTCSFileName VARCHAR(50)
	DECLARE @strMatchFnd varchar(1)
	DECLARE @intJobDataConFigID int
	DECLARE @strConfigID varchar(50)
	DECLARE @strMatchFileName varchar(50)
	DECLARE @intRunMergeJob int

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
    Get Current filename from JobsQueue Jay get @intJobsQueueID passed								
    *******************************************************************/
    SET @varLogMsg = 'Get Current filename from JobsQueue'

	SELECT @strTCSFileName = AutomateFileName FROM mapJobsQueue WHERE mapjobsqueueid=@intJobsQueueID 
					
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
    Update both process order steps to 0
	*******************************************************************/
	SET @varLogMsg = 'Update ProcessOrder steps to 0'

	Update mPO
		Set mPO.ActiveProcess = 0
	From mapProcessOrder mPO
		Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MergeProcessOrderStep'
	Where mPO.mapJobsID = @intJobID
		And mPO.ProcessOrder = mJR.Value

	Update mPO
		Set mPO.ActiveProcess = 0
	From mapProcessOrder mPO
		Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'PreEditProcessOrderStep'
	Where mPO.mapJobsID = @intJobID
		And mPO.ProcessOrder = mJR.Value

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Check Job Data Config table for a match on the current file name
    *******************************************************************/
    SET @varLogMsg = 'Check JDC table for a match on current file name'

	Select @strMatchFnd = 
		Case 
			When @strDisplayName LIKE '%Prod%' Then 
				Case
					When Exists (Select Field1 from mapJobDataConfig 
						Where mapJobDataConfigDetailID = @intJobDataConFigID
							And ActiveConfiguration = 1
							And Field7 = 'P'
							And @strTCSFileName like '%' + Field9 + '%') then 'Y'
					Else 'N'
				End
			Else 
				Case
					When Exists (Select Field1 from mapJobDataConfig 
						Where mapJobDataConfigDetailID = @intJobDataConFigID
							And ActiveConfiguration = 1
							And @strTCSFileName like '%' + Field9 + '%') then 'Y'
					Else 'N'
				End
		End

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/******************************************************************
    Setup to trigger pre-edit job
    *******************************************************************/
    If @strMatchFnd != 'Y'
	Begin
		
		SET @varLogMsg = 'Setup to trigger pre-edit job'

		Update mPO
			Set mPO.ActiveProcess = 1
		From mapProcessOrder mPO
		Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'PreEditProcessOrderStep'
		Where mPO.mapJobsID = @intJobID
			And mPO.ProcessOrder = mJR.Value
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End

    If @strMatchFnd != 'Y'
	Begin
		Goto FinishProc
	End

	/******************************************************************
    sync the JDC and car tables
    *******************************************************************/
	SET @varLogMsg = 'Sync mapJobDataConfig to carTCSMergeProcessTable'
	Update mJDC
		Set mJDC.Field11 = cTMPT.ReceivedFlag,
			mJDC.Field12 = cTMPT.LastRunDT
	From mapJobDataConfig mJDC
		Inner Join carTCSMergeProcessTable cTMPT
			On cTMPT.ConFigID = mJDC.Field1
				And cTMPT.MatchFileName = mJDC.Field9
	Where mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
		And mJDC.Field1 = cTMPT.ConFigID
		And mJDC.Field9 = cTMPT.MatchFileName
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Add new rows to carTCSMergeProcessTable from mapJobDataConfig'
	INSERT INTO carTCSMergeProcessTable (ConfigID, MatchFileName, Sequence)
	SELECT mJDCD.Field1, mJDCD.Field9, mJDCD.Field8
	FROM mapJobDataConfig mJDCD
		left Join carTCSMergeProcessTable cTMPT2
			on cTMPT2.ConfigID = mJDCD.Field1
				And cTMPT2.MatchFileName = mJDCD.Field9
	WHERE mJDCD.mapJobDataConfigDetailID = @intJobDataConFigID
		And mJDCD.ActiveConfiguration = 1
		And cTMPT2.MatchFileName is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Delete inactive or missing rows from car Table'
	DELETE cTMPT
	from carTCSMergeProcessTable cTMPT
		left Join mapJobDataConfig mJDCD
			on mJDCD.mapJobDataConfigDetailID = @intJobDataConFigID
				And mJDCD.Field1 = cTMPT.ConfigID
				And mJDCD.Field9 = cTMPT.MatchFileName
	WHERE mJDCD.ActiveConfiguration != 1 or 
				mJDCD.Field9 is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Update Sequence Number in carTCSMergeProcessTable from mapJobDataConfig'
	Update cTMPT
		Set cTMPT.Sequence = mJDCD.Field8
	From carTCSMergeProcessTable cTMPT
	Inner Join mapJobDataConfig mJDCD
		on mJDCD.mapJobDataConfigDetailID = @intJobDataConFigID
			And mJDCD.Field1 = cTMPT.ConfigID
			And mJDCD.Field9 = cTMPT.MatchFileName
	WHERE cTMPT.ConfigID = mJDCD.Field1
		And cTMPT.MatchFileName = mJDCD.Field9
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
	/******************************************************************
    Update JDC and car tables with this file
    *******************************************************************/
	SET @varLogMsg = 'Update JDC and car tables with this file'
	
	Select @strConFigID = Field1 from mapJobDataConfig
						Where mapJobDataConfigDetailID = @intJobDataConFigID
							And ActiveConfiguration = 1
							And @strTCSFileName like '%' + Field9 + '%'

	Select @strMatchFileName = Field9 from mapJobDataConfig
						Where mapJobDataConfigDetailID = @intJobDataConFigID
							And ActiveConfiguration = 1
							And @strTCSFileName like '%' + Field9 + '%'

	Update mJDC
		Set mJDC.Field11 = 'Y'
	From mapJobDataConfig mJDC
	WHERE mJDC.mapJobDataConfigDetailID = @intJobDataConFigID
		And mJDC.Field1 = @strConFigID
		And mJDC.Field9 = @strMatchFileName

	Update cTMPT
		Set cTMPT.ReceivedFlag = 'Y',
			cTMPT.ReceivedFileName = @strTCSFileName
	From carTCSMergeProcessTable cTMPT
	WHERE cTMPT.ConfigID = @strConFigID
		And cTMPT.MatchFileName = @strMatchFileName

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Job Registry with @strConFigID
    *******************************************************************/
	SET @varLogMsg = 'Check if all files for the ConfigID are in'

	Update mapJobsRegistry
		Set Value = @strConFigID
	Where mapJobsID = @intJobID
			And KeyValue = 'ConfigIDtoProcess'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Check to see if all files for the ConfigID are in
    *******************************************************************/
	SET @varLogMsg = 'Check if all files for the ConfigID are in'
	
	If @strDisplayName LIKE '%Prod%'
	Begin
		select @intRunMergeJob = count(*)
		from carTCSMergeProcessTable
		Inner Join mapJobDataConfig mJDCD
				on mJDCD.mapJobDataConfigDetailID = @intJobDataConFigID
				And mJDCD.Field1 = ConfigID
				And mJDCD.Field9 = MatchFileName
		where ConfigID = @strConfigID
			And mJDCD.Field7 = 'P'
			And mJDCD.ActiveConfiguration = 1
			And (ReceivedFlag = 'N' or ReceivedFlag is NULL)
		End
	Else
	Begin
		select @intRunMergeJob = count(*) 
		from carTCSMergeProcessTable
		Inner Join mapJobDataConfig mJDCD
			on mJDCD.mapJobDataConfigDetailID = @intJobDataConFigID
				And mJDCD.Field1 = ConfigID
				And mJDCD.Field9 = MatchFileName
		where ConfigID = @strConfigID
			And mJDCD.ActiveConfiguration = 1
			And (ReceivedFlag = 'N' or ReceivedFlag is NULL)
		End

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Setup to trigger Merge job
    *******************************************************************/
    If @intRunMergeJob = 0
	Begin
		
		SET @varLogMsg = 'Setup to trigger Merge job'

		Update mPO
			Set mPO.ActiveProcess = 1
		From mapProcessOrder mPO
		Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MergeProcessOrderStep'
		Where mPO.mapJobsID = @intJobID
			And mPO.ProcessOrder = mJR.Value
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End

	/******************************************************************
    Code jumps to here if there is no match found
    *******************************************************************/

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