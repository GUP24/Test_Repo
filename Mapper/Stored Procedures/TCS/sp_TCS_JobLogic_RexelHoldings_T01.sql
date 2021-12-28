Create Procedure [dbo].[sp_TCS_JobLogic_RexelHoldings_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Rexel Holdings

	Inputs : ClientID	22150
	JobID:			5448
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley December 19, 2017 TASK0202824

	History : Jay Buckley January 15, 2018 TASK0216032 change order of assigning MGR infor to FMLA2 record.
			Jay Buckley March 5, 2018 changed code to use APPR 1 to file the employee email address
			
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_RexelHoldings_T01'

	Begin Try
	
	/******************************************************************                                                                        
	  Update FMLA1 record to Employee Home Email USING APPROVER 1 Code
	*******************************************************************/    
	SET @varLogMsg = 'Update FMLA1 - add MGR Info using APPROVER 1'
	
	UPDATE FMLA1	
		Set FMLA1.EmployeeHomeEmail = GEN2.Field100
		FROM DataIOTCSFMLA1 FMLA1
		
		INNER JOIN DataIOGeneric_300 GEN
			On GEN.mapClientID = FMLA1.mapClientID 
			And GEN.mapJobID = FMLA1.mapJobID
			And GEN.Field4 = FMLA1.EmployeeID
			
		INNER JOIN DataIOGeneric_300 GEN2
			On GEN2.mapClientID = FMLA1.mapClientID 
			And GEN2.mapJobID = FMLA1.mapJobID
			And GEN2.Field4 = GEN.Field131
			
	
		WHERE FMLA1.mapClientID = @intClientID
			AND FMLA1.mapJobID = @intJobID  
			AND FMLA1.mapDirectionFlag = 0
			AND FMLA1.mapErrorCode IS NULL
			AND GEN.Field133 is NOT NULL
						
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	
	/***************************/

	/******************************************************************                                                                        
	  Update FMLA2 record to add Mgr First Name, Last Name and Email
	  USING APPROVER 2 Code
	*******************************************************************/    
	SET @varLogMsg = 'Update FMLA2 - add MGR Info using APPROVER 2'
		
	UPDATE FMLA2	
	Set FMLA2.ManagerFirstName = GEN2.Field7,
		FMLA2.ManagerLastName = GEN2.Field6,
		FMLA2.ManagerEmail = GEN2.Field100		
	FROM DataIOTCSFMLA2 FMLA2
	
	INNER JOIN DataIOGeneric_300 GEN
		On GEN.mapClientID = FMLA2.mapClientID 
		And GEN.mapJobID = FMLA2.mapJobID
		And GEN.Field4 = FMLA2.EmployeeID
		
	INNER JOIN DataIOGeneric_300 GEN2
		On GEN2.mapClientID = FMLA2.mapClientID 
		And GEN2.mapJobID = FMLA2.mapJobID
		And GEN2.Field4 = RIGHT(GEN.Field136,6)
		--- Note: this is using the last 6 poisitions as there are 2 fields from the ADP file that have merged togehter
			
	
	WHERE FMLA2.mapClientID = @intClientID
		AND FMLA2.mapJobID = @intJobID  
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.mapErrorCode IS NULL
		AND GEN.Field137 is NOT NULL
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************                                                                        
	  Update FMLA2 record to add Mgr First Name, Last Name and Email
	  USING APPROVER 1 Code
	*******************************************************************/    
	SET @varLogMsg = 'Update FMLA2 - add MGR Info using APPROVER 1'
	
	UPDATE FMLA2	
	Set FMLA2.ManagerFirstName = GEN2.Field7,
		FMLA2.ManagerLastName = GEN2.Field6,
		FMLA2.ManagerEmail = GEN2.Field100		
	FROM DataIOTCSFMLA2 FMLA2
	
	INNER JOIN DataIOGeneric_300 GEN
		On GEN.mapClientID = FMLA2.mapClientID 
		And GEN.mapJobID = FMLA2.mapJobID
		And GEN.Field4 = FMLA2.EmployeeID
		
	INNER JOIN DataIOGeneric_300 GEN2
		On GEN2.mapClientID = FMLA2.mapClientID 
		And GEN2.mapJobID = FMLA2.mapJobID
		And GEN2.Field4 = GEN.Field131
		

	WHERE FMLA2.mapClientID = @intClientID
		AND FMLA2.mapJobID = @intJobID  
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.mapErrorCode IS NULL
		AND GEN.Field133 is NOT NULL
		AND (GEN.Field137 is NULL
			or FMLA2.ManagerFirstName is NULL)
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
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
