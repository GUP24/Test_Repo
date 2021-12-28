Create Procedure stage.sp_TCS_JobLogic_ToshibaIntl_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for ToshibaIntl

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley April 11, 2021 TASK0538677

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_ToshibaIntl_T01'

	Begin Try
	
		/******************************************************************                                                                    
	
		  Set Run Date                                                                    
	
		*******************************************************************/                                                                     
		SET @varLogMsg = 'Set Run Date'                                                            

		EXEC sp_mapGetDBRegValue @intClientID,                                                           
			@intJobID,                                                           
			'JobRunDate',                           
			@vcRegValue OUTPUT                                                          
	
		IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
		BEGIN                                                          
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
		END                                                
		ELSE                                                          
		BEGIN                                                       
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
		END
	
	/*****************************************************************************
	Update DataIOGeneric_300 with NULL Field2 EEID
	******************************************************************************/
	Set @varLogMsg = 'Update DataIOGeneric_300 with NUL Field2 EEID'
	
	Update A
		Set A.Field2 = NULL
	From DataIOGeneric_300 A
	WHERE A.mapClientID = @intClientID
		And A.mapJobID = @intJobID
		And A.mapDirectionFlag = 1
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update DataIOGeneric_300 with EmployeeID from DataIOTCSDemo
	******************************************************************************/
	Set @varLogMsg = 'Update DataIOGeneric_300 with NUL Field2 EEID'
	
	Update A
		Set A.Field2 = B.EmployeeID
	From DataIOGeneric_300 A
		Inner join DataIOTCSDemo B
			on B.mapDirectionFlag = 1
				And B.mapClientID = @intClientID
				And B.mapJobID = @intJobID
				And B.EmployeeTaxPayerID = A.Field1
	WHERE A.mapClientID = @intClientID
		And A.mapJobID = @intJobID
		And A.mapDirectionFlag = 1
		And A.Field1 = B.EmployeeTaxPayerID
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Hours Worked from the client file when match is found Counts
	*******************************************************************/
	Set @varLogMsg = 'Update HoursWorkedInPast12Months'

	UPDATE A
		SET HoursWorkedInPast12Months = (Select B.Field5 from DataIOGeneric_300 B
											Where B.mapClientID = @intClientID
												And B.mapJobID = @intJobID
												And B.Field2 = A.EmployeeID)
		From DataIOTCSFMLA2 A
		WHERE A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
---			And A.EmployeeID = B.Field2		
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Set Hours Worked in Last 12 to 0 when it is NULL
	******************************************************************************/
	Set @varLogMsg = 'Set Hours Worked in the Last 12 to 0 when NULL'
	
	UPDATE DataIOTCSFMLA2
		SET HoursWorkedInPast12Months = '000000'
		WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		And HoursWorkedInPast12Months is NULL
				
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