Create Procedure stage.sp_TCS_JobLogic_ProspectWaterbury_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for ProspectWaterbury

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley December 27, 2017 TASK0204225

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_ProspectWaterbury_T01'

	Begin Try
	
	/******************************************************************          
	  Update Timestamp in Header          
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE Header1           
	SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'    
		FROM DataIOTCSHeader Header1          
	WHERE Header1.mapClientID = @intClientID          
		AND Header1.mapJobID = @intJobID          
		AND Header1.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	/******************************************************************          
	  Update Demo record with Work State          
	*******************************************************************/           
	SET @varLogMsg = 'Update Demo - Work State'
	UPDATE Demo           
	SET Demo.WorkStateProvince = 'CT'
		FROM DataIOTCSDemo Demo
	WHERE Demo.mapClientID = @intClientID          
		AND Demo.mapJobID = @intJobID          
		AND Demo.mapDirectionFlag = 0
		AND Demo.WorkStateProvince is NULL
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          

	/******************************************************************          
	  Update Demo record with Marital Status, Accomodates Restrictions          
	*******************************************************************/           
	SET @varLogMsg = 'Update Demo - Maritial Status & Accomodates Restrictions'
	UPDATE Demo           
	SET Demo.MaritalStatus = 'UNK',
		Demo.AccommodatesRestrictions = 'Y'
		FROM DataIOTCSDemo Demo
	WHERE Demo.mapClientID = @intClientID          
		AND Demo.mapJobID = @intJobID          
		AND Demo.mapDirectionFlag = 0
		AND Demo.MaritalStatus is NULL
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          

	/******************************************************************          
	  Update Choice in Coverage record          
	*******************************************************************/           
	SET @varLogMsg = 'Update Coverage - Choice Update'
	UPDATE COV           
	SET COV.Choice = '01'
		FROM DataIOTCSCoverage COV
	WHERE COV.mapClientID = @intClientID          
		AND COV.mapJobID = @intJobID          
		AND COV.mapDirectionFlag = 0
		AND COV.Choice is NULL
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	

	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	SET @varLogMsg = 'Update Trailer - Error Trailer'
	  	 	                                                                        
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	                                                 
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
	End Try
	
	Begin Catch
	
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
