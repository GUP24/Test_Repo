Create Procedure [dbo].[sp_TCS_JobLogic_BlueCrossBSA_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for BlueCrossBSA

	Inputs : ClientID
	JobID:	5250
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley July 21, 2017 QC#207575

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_BlueCrossBSA_T01'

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

		
	/*****************************************************************************
	Error out Headers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Headers and Create new'

	Update HDR	
		Set HDR.mapErrorCode = 99
	From DataIOTCSHeader HDR
	Where HDR.mapJobID = @intjobID
		and HDR.mapDirectionFlag = 0
		
	Insert Into DataIOTCSHeader (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		ProcessDateTime,
		CustomerNumber,
		CustomerName,
		EnrollmentType)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'01',
		REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-'),
		@CustomerNumber,
		'BCBSA Merge',
		'1')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/*****************************************************************************
	Update Demo records with new Customer Number and change EEID to SSN
	******************************************************************************/
	Set @varLogMsg = 'Update Demo Records CustomerNumber, EEID and EEIDType'

	Update DEMO
		Set DEMO.CustomerNumber = @CustomerNumber,
			DEMO.EmployeeID = DEMO.EmployeeTaxpayerID,
			DEMO.EmployeeIDType = 'EEID '
	From DataIOTCSDemo DEMO
	Where DEMO.mapJobID = @intjobID
		and DEMO.mapDirectionFlag = 0
			 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	
	/*****************************************************************************
	Update Coverage records with new Customer Number and change EEID to SSN
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records CustomerNumber and EEID'
	
	Update COV
		Set COV.CustomerNumber = @CustomerNumber,
			COV.EmployeeID = DEMO1.EmployeeTaxpayerID
	From DataIOTCSCoverage COV
		Inner Join DataIOTCSDemo DEMO1
			On DEMO1.mapJobID = @intJobID
				AND DEMO1.CustomerNumber = COV.CustomerNumber
				AND DEMO1.EmployeeID = COV.EmployeeID
				AND DEMO1.mapDirectionFlag = 1
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
			 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/*****************************************************************************
	Update FMLA1 records with new CustomerNumber and EEID
	******************************************************************************/
	Set @varLogMsg = 'Update FMLA1 Records CustomerNumber and EEID'

	Update FMLA1
		Set FMLA1.CustomerNumber = @CustomerNumber,
			FMLA1.EmployeeID = DEMO2.EmployeeTaxpayerID
	From DataIOTCSFMLA1 FMLA1
		Inner Join DataIOTCSDemo DEMO2
			On DEMO2.mapJobID = @intJobID
				AND DEMO2.CustomerNumber = FMLA1.CustomerNumber
				AND DEMO2.EmployeeID = FMLA1.EmployeeID
				AND DEMO2.mapDirectionFlag = 1
	Where FMLA1.mapJobID = @intjobID
		and FMLA1.mapDirectionFlag = 0
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	
	/*****************************************************************************
	Update FMLA2 records with new CustomerNumber and EEID
	******************************************************************************/
	Set @varLogMsg = 'Update FMLA2 Records CustomerNumber and EEID'
	
	Update FMLA2
		Set FMLA2.CustomerNumber = @CustomerNumber,
			FMLA2.EmployeeID = DEMO3.EmployeeTaxpayerID
	From DataIOTCSFMLA2 FMLA2
		Inner Join DataIOTCSDemo DEMO3
			On DEMO3.mapJobID = @intJobID
				AND DEMO3.CustomerNumber = FMLA2.CustomerNumber
				AND DEMO3.EmployeeID = FMLA2.EmployeeID
				AND DEMO3.mapDirectionFlag = 1
	Where FMLA2.mapJobID = @intjobID
		and FMLA2.mapDirectionFlag = 0
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update remaining records with new CustomerNumber
	******************************************************************************/
	Set @varLogMsg = 'Update Remaining Records CustomerNumber'
	
	Update DEMO
		Set DEMO.CustomerNumber = @CustomerNumber
	From DataIOTCSDemo DEMO
	Where DEMO.mapJobID = @intjobID
		and DEMO.CustomerNumber <> @CustomerNumber
		and DEMO.mapDirectionFlag = 0

	Update COV
		Set COV.CustomerNumber = @CustomerNumber
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.CustomerNumber <> @CustomerNumber
		and COV.mapDirectionFlag = 0

	Update FMLA1
		Set FMLA1.CustomerNumber = @CustomerNumber
	From DataIOTCSFMLA1 FMLA1
	Where FMLA1.mapJobID = @intjobID
		and FMLA1.CustomerNumber <> @CustomerNumber
		and FMLA1.mapDirectionFlag = 0

	Update FMLA2
		Set FMLA2.CustomerNumber = @CustomerNumber
	From DataIOTCSFMLA2 FMLA2
	Where FMLA2.mapJobID = @intjobID
		and FMLA2.CustomerNumber <> @CustomerNumber
		and FMLA2.mapDirectionFlag = 0
				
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
