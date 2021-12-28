Create Procedure [dbo].[sp_TCS_JobLogic_CascadeCorp_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for CascadeCorp

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley March 16, 2018 TASK0231802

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_CascadeCorp_T01'

	Begin Try
	
	/******************************************************************          
	  Update Timestamp in Header    
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE Header           
	SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'    
		FROM DataIOTCSHeader Header          
	WHERE Header.mapClientID = @intClientID          
		AND Header.mapJobID = @intJobID          
		AND Header.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	/******************************************************************          
	  Error out top Header    
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Error top row'
	UPDATE TOP (1) HEADER  
		Set mapErrorCode = 99  
		FROM DataIOTCSHeader Header  
	WHERE Header.mapClientID = @intClientID
	 	AND Header.mapJobID = @intJobID  
	  	AND Header.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

	/******************************************************************                                                                        
	  Update Trailer Counts
    *******************************************************************/    
	SET @varLogMsg = 'Update Trailer - update counts'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************          
	  Error out top Trailer    
	*******************************************************************/           
	SET @varLogMsg = 'Update Trailer - Error top row'
	UPDATE TOP (1) Trailer  
		Set mapErrorCode = 99
		FROM DataIOTCSTrailer Trailer 
	WHERE Trailer.mapClientID = @intClientID
	 	AND Trailer.mapJobID = @intJobID  
	  	AND Trailer.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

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
