Create Procedure [dbo].[sp_TCS_JobLogic_DominionQuestar_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for DominionQuestar

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley March 25, 2015 QC#201528

	History : Jay Buckley June 23, 2016 QC#201528 cahnged to create 03 records from Mercer file
				even when there is no EE on ADP.
		Jay Buckley & Rachel Farris November 23, 2016 QC #206919 update to add Division from Config table and default repoting group to 000001.
			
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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_DominionQuestar_T01'

	Begin Try
	
	/******************************************************************          
	  Update Timestamp in Header          
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Error Non Dominion Header'
	UPDATE Header  
  	Set mapErrorCode = 99  
 		FROM DataIOTCSHeader Header  
 		WHERE Header.mapClientID = @intClientID
 			AND Header.mapJobID = @intJobID  
  			AND Header.mapDirectionFlag = 0  
  			AND Header.CustomerName <> 'Dominion Energy Services, Inc.'
  	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
         
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE Header1           
	SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'    
		FROM DataIOTCSHeader Header1          
		WHERE Header1.mapClientID = @intClientID          
	 		AND Header1.mapJobID = @intJobID          
	 		AND Header1.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
     
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	SET @varLogMsg = 'Update Trailer - Error Top Trailer'
	UPDATE TOP (1) Trailer  
		Set mapErrorCode = 99  
		FROM DataIOTCSTrailer Trailer  
	 	WHERE Trailer.mapClientID = @intClientID
	 		AND Trailer.mapJobID = @intJobID  
	  		AND Trailer.mapDirectionFlag = 0  
	  	 	                                                                        
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	                                                 
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              

	End Try
		
	Begin Catch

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
