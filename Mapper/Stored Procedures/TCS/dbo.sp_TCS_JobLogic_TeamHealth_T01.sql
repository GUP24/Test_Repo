Create Procedure stage.sp_TCS_JobLogic_TeamHealth_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Team Health


	Inputs : ClientID
	JobID:	6151
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/18/2018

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

	SET @intClientID = 22129
	SET @intJobID = 5250
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_TeamHealth_T01'

	Begin Try
	
	/*****************************************************************************
	Get Customer Number from Employer Table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'

	Declare @CustomerNumber int
	
	Set @CustomerNumber = 
	(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage replacing EEID with SSN
	********************************************************************************************/
		Set @varLogMsg = 'Update Coverage Record'
	 
	UPDATE Cov 
	SET Cov.EmployeeID = Demo.EmployeeID,
	Cov.EarningsPeriod = 'WK'
	From DataIOTCSCoverage  Cov 
			INNER JOIN DataIOTCSDemo Demo 
					ON Cov.mapJobID = Demo.mapJobID
					AND Cov.mapClientID = Demo.mapClientID
					AND Cov.EmployeeID = Demo.EmployeeTaxpayerID
	WHERE	Cov.mapJobID = @intJobID
	AND	Cov.mapClientID = @intClientID
	AND 	Cov.mapDirectionFlag = 0
--	AND Cov.SpouseIndicator is NULL

	UPDATE Cov 
	SET Cov.EarningsPeriod = 'WK',
	Cov.EffectiveDateofEmployeeCoverage = convert(varchar(50), cast(EffectiveDateofEmployeeCoverage as date), 101)
	From DataIOTCSCoverage  Cov 
	WHERE	Cov.mapJobID = @intJobID
	AND	Cov.mapClientID = @intClientID
	AND 	Cov.mapDirectionFlag = 0
	AND Cov.SpouseIndicator is NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA1
	********************************************************************************************/
		Set @varLogMsg = 'Update Coverage Record'
	UPDATE FMLA1 
	SET FMLA1.EmployeeID = Demo.EmployeeID
	From DataIOTCSFMLA1  FMLA1 
			INNER JOIN DataIOTCSDemo Demo 
					ON FMLA1.mapJobID = Demo.mapJobID
					AND FMLA1.mapClientID = Demo.mapClientID
					AND FMLA1.EmployeeID = Demo.EmployeeTaxpayerID
	WHERE	FMLA1.mapJobID = @intJobID
	AND	FMLA1.mapClientID = @intClientID
	AND 	FMLA1.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
		Set @varLogMsg = 'Update Coverage Record'
	UPDATE FMLA2 
	SET FMLA2.EmployeeID = Demo.EmployeeID
	From DataIOTCSFMLA2  FMLA2 
			INNER JOIN DataIOTCSDemo Demo 
					ON FMLA2.mapJobID = Demo.mapJobID
					AND FMLA2.mapClientID = Demo.mapClientID
					AND FMLA2.EmployeeID = Demo.EmployeeTaxpayerID
	WHERE	FMLA2.mapJobID = @intJobID
	AND	FMLA2.mapClientID = @intClientID
	AND 	FMLA2.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
		Set @varLogMsg = 'Update Coverage Record'
	UPDATE Demo 
	SET Demo.EmployeeID = Demo.EmployeeID
	From DataIOTCSDemo  Demo 
	WHERE	Demo.mapJobID = @intJobID
	AND	Demo.mapClientID = @intClientID
	AND 	Demo.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Error out Trailers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Trailers and Create new'
	
	Update TRL	
		Set TRL.mapErrorCode = 99
	From DataIOTCSTrailer TRL
	Where TRL.mapJobID = @intjobID
		and TRL.mapDirectionFlag = 0
		
	Insert Into DataIOTCSTrailer (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber		)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
			@intSystemID,
		@intClientID,
		'99',
		@CustomerNumber)
			
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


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


go
dba.stagetodbo
go
