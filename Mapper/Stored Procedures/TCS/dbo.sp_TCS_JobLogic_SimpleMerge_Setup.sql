Create Procedure stage.sp_TCS_JobLogic_SimpleMerge_Setup (
	@intClientID as int,
	@intJobID as int,
	@intJobsQueueID as int)

As Begin

	/******************************************************************
	Purpose:  This proc will setup the TCS Simple Merge Job
	          1.  Update FileCreator with File Name and Suffix
			  2.  Update carTCSMergeProcessTable with mapjobsFTPID's 
			      based on environment (production or lower regions)
			  3.  Update mapJobsFTP FileNames from ID's populated in 
			      prior step on carTCSMergeProcessTable
			  4.  Update mapFileLoadLocations FileName from CarTable 	  
			  5.  Remove Unused mapjobsftp rows - update to an inactive 
			      mapper job (will be updated back after job completes)  
			  6.  Remove Unused FileLoadLocations rows - 
			      update to an inactive mapper job (will be updated back
				  after job completes)
	
	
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
	Declare @CustomerNumber as Varchar(9)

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
	Set @varLogMsg = 'Declare Variables'

	DECLARE @strDisplayName VARCHAR(255)
	DECLARE @intJobDataConFigID int
	DECLARE @strConfigID varchar(50)
	Declare @intJobRunLogID int
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*****************************************************************************
	Get Job Parameters
	*****************************************************************************/
	SET @varLogMsg = 'Get Job Parameters' 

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
    set ConfigID in Job Registry If Automate file Name is populated	on jobs queue							
    *******************************************************************/
    SET @varLogMsg = 'Set Config ID in Job Registry'

	      update mJR
		  set mJR.Value = mJQ.AutomateFileName
		  from mapJobsRegistry mJR
		  Inner Join mapJobsQueue mJQ
		     on mapjobsqueueid=@intJobsQueueID
		  where mJR.mapJobsID = @intjobid 
		    and mJR.KeyValue = 'ConfigIDToProcess'
		    and mJQ.AutomateFileName is Not Null

						
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
    Update File Creator File name, Suffix with Customer number from Job Data Config
    *******************************************************************/
	SET @varLogMsg = 'Update File Creator with CustNum from JobDataConfig'

    Update mFC 
	set mFC.Filename = mJDC2.Field2,
	    mFC.FileNameSuffix = '.txt'
	from mapFileCreator mFC
    Inner Join 
	(select top 1 mJDC.Field2 from  mapJobDataConfig mJDC
	 where mjdc.mapJobDataConfigDetailID = @intjobdataConFigID
	 and mJDC.field1 = @strConfigID) MJDC2 
	   on 1=1
    where mapJobsID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Car Table with FTPID 
    *******************************************************************/

    SET @varLogMsg = 'Update Car Table with FTPIDs for each file'
	
	--Set the beginning number of the mapjobsftpID from mapjobregistry value
    
	DECLARE @counter int
    set @counter = (Select Left(mJR.Value,4) - 1 from mapJobsRegistry mJR
                    where mJR.mapjobsid = @intJobID
                      and mJR.KeyValue = 'MapJobsFTPIDRange' )


    --Update the MapJobsftpid on the car table incrementally starting with mapjobsftpid 
     If @strDisplayName LIKE '%Prod%'
         Begin
	     	update cTMPT
		  	set cTMPT.MapJobsFTPID = @counter,
				@counter = @counter + 1
			from carTCSMergeProcessTable cTMPT
	    	Inner Join mapJobDataConfig mJDC
		       on  mJDC.mapJobDataConfigDetailID = @intJobDataConFigID 
			  and mJDC.Field1 = cTMPT.ConfigID 
			  and mJDC.Field9 = cTMPT.MatchFileName
		    WHERE ConfigID = @strConfigID
		      and cTMPT.MapJobsFTPID is NULL
			  and mJDC.Field7 = 'P'
			  and mJDC.Field11 = 'Y'
			  and mJDC.ActiveConfiguration = '1'
	     End
      Else
	     Begin
		     update cTMPT
			 set cTMPT.MapJobsFTPID = @counter,
			     @counter = @counter + 1
			 from carTCSMergeProcessTable cTMPT
		     Inner Join mapJobDataConfig mJDC
		        on  mJDC.mapJobDataConfigDetailID = @intJobDataConFigID 
			   and mJDC.Field1 = cTMPT.ConfigID 
			   and mJDC.Field9 = cTMPT.MatchFileName
		     WHERE ConfigID = @strConfigID
		       and cTMPT.MapJobsFTPID is NULL
			   and mJDC.Field11 = 'Y'
			   and mJDC.ActiveConfiguration = '1'
	     End
	
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update mapJobsFTP Filenames from Car Table 
    *******************************************************************/

    SET @varLogMsg = 'Update mapJobsFTP with FileNames from Car Table'
	
	 --Update the MapJobsftpid on MapJobsFTP 
	 
     Update mJFTP
	 set mJFTP.GetFileName = cTMPT.ReceivedFileName
	 from mapJobsFTP mJFTP
	 inner join carTCSMergeProcessTable cTMPT
	    on cTMPT.ConfigID = @strConfigID
	 Where mJFTP.mapjobsid = @intjobid
	   and cTMPT.MapJobsFTPID = mJFTP.mapJobsFTPID
	  
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update mapFileLoadLocations FileName from CarTable  
    *******************************************************************/
	
	SET @varLogMsg = 'Update FileLoadLocations from Car Table'
		  
     Update mFLL
	 set mFLL.Filename = mFLL.FileName + '_' + cTMPT.ReceivedFileName
	 from mapFileLoadLocations mFLL
	 inner join carTCSMergeProcessTable cTMPT
	    on cTMPT.ConfigID = @strConfigID
	 Where mFLL.mapjobsid = @intjobid
	   and cTMPT.MapJobsFTPID = mFLL.mapJobsFTPID
	  
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/******************************************************************
    Remove Unused mapjobsftp rows - update to an inactive mapper job
	until after jobs completes, then update back
    *******************************************************************/

    SET @varLogMsg = 'Remove Unused MapJobsFTP rows'
	
     Update mJFTP
	 set mJFTP.mapjobsid = mJR.value
	 from mapJobsFTP mJFTP
	 Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MapJobsFTPFlipJobID'
	 Inner Join mapJobsRegistry mJR2
			on mJR2.mapJobsID = @intJobID
				And mJR2.KeyValue = 'MapJobsFTPIDRange'
	 	 Where mJFTP.mapjobsid = @intjobid
	   and mJFTP.GetFileName is null
	   and mJFTP.mapJobsFTPID between (Left(mJR2.Value,4)) and (Right(mJR2.Value,4))

	      
	  
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Remove Unused FileLoadLocations rows - update to an inactive mapper job
	until after jobs completes, then update back
    *******************************************************************/

    SET @varLogMsg = 'Remove Unused File Load Locations rows'
	
     Update mFLL
	 set mFLL.mapjobsid = mJR.value
	 from mapFileLoadLocations mFLL
	 Inner Join mapJobsRegistry mJR
			on mJR.mapJobsID = @intJobID
				And mJR.KeyValue = 'MapJobsFTPFlipJobID'
	  Where mFLL.mapjobsid = @intjobid
	        and LEn(mFLL.FileName) = 6 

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