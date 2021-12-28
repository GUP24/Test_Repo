Create Procedure stage.sp_TCS_JobLogic_NemeraBuffaloGrove_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for NemeraBuffaloGrove

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley March 16, 2020 TASK0420197

	History : 
				
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22074
	SET @intJobID = 4110
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_NemeraBuffaloGrove_T01'

	Begin Try
	
	/******************************************************************          
	  Update Header to remove one
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - to remove one'
	update DataIOTCSHeader 
		SET mapErrorCode = 99 
	WHERE mapClientID = @intClientID
		AND mapJobID=@intJobID
		AND mapDirectionFlag=0 
		and mapRecordID not in (select max(mapRecordID) 
								from DataIOTCSHeader 
								where mapDirectionFlag=0 
									and mapJobID=@intJobID)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/******************************************************************          
	  Update Timestamp in Header          
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE DataIOTCSHeader          
		SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'    
	WHERE mapClientID = @intClientID
		AND mapJobID=@intJobID
		AND mapDirectionFlag=0 
		AND mapErrorCode IS NULL
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

	/******************************************************************          
	  Update Demo to remove duplciates
	*******************************************************************/           
	SET @varLogMsg = 'Update Demo - Error Out duplicates'
	Update DEMO
	Set DEMO.mapErrorCode = 99
	From DataIOTCSDemo DEMO
		Where DEMO.mapJobID = @intJobID 
		AND DEMO.mapDirectionFlag = 0
		AND Exists (Select DEMO1.CustomerNumber, DEMO1.EmployeeID
						From DataIOTCSDemo DEMO1
						Where DEMO1.mapJobID = @intJobID
							AND DEMO1.mapDirectionFlag = 0
							AND DEMO1.CustomerNumber = DEMO.CustomerNumber
							AND DEMO1.EmployeeID = DEMO.EmployeeID
							AND DEMO1.mapRecordID < DEMO.mapRecordID)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************          
	  Update Trailer to remove one
	*******************************************************************/           
	SET @varLogMsg = 'Update Trailer - to remove one'
	update DataIOTCSTrailer 
		SET mapErrorCode = 99
	WHERE mapClientID = @intClientID
		AND mapJobID=@intJobID
		AND mapDirectionFlag=0 
		AND mapRecordID not in (select max(mapRecordID) 
								from DataIOTCSTrailer 
								where mapDirectionFlag=0 
									and mapJobID=@intJobID)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
	
	End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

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
Go

Exec dba.stagetodbo
Go