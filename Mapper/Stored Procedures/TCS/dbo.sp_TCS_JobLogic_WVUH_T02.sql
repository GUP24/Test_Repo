Create Procedure stage.sp_TCS_JobLogic_WVUH_T02 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for WVUH - Allied_T02
	
	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley January 21, 2020

	History : 
						
			
	Notes : I am replacing Busness Rules with SP due to the request from Sean
			to use SPs for auditting purposes
			
	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime
	Declare @intCustomerNumber INTEGER
	Declare @chrCustomerName CHAR(50)
	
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_WVUH-Allied_T02'

	Begin Try
	
	/******************************************************************          
	  Get Customer Number an name from Job Registry Key 
	  then Update the header record 
	*******************************************************************/           
	SET @varLogMsg = 'Get Customer Number and Name from Job Registry'
	Set @intCustomerNumber = (Select Value from mapJobsRegistry
								Where mapJobsID = @intJobID
									and KeyValue = 'TCSCustomerNumber')
	Set @chrCustomerName = (Select Value from mapJobsRegistry
								Where mapJobsID = @intJobID
									and KeyValue = 'TCSCustomerName')

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	SET @varLogMsg = 'Uodate Header with Number and Name'
	
	Update DataIOTCSHeader
		Set CustomerNumber = @intCustomerNumber,
			CustomerName = @chrCustomerName
	Where mapJobID = @intJobID
		AND mapDirectionFlag = 0
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
	/******************************************************************                                                                        
	  Update Demo record to remove EEs not in Rpt Grp 12, then update
		the customer number for the remianing records
	*******************************************************************/
	SET @varLogMsg = 'Update Demo - Error EEs not in Rpt Grp 12'
	Update Demo
		Set Demo.mapErrorCode = 99
	From DataIOTCSDemo Demo
		Inner Join DataIOTCSFMLA2 FMLA2
			On FMLA2.mapJobID = @intJobID
				AND FMLA2.mapClientID = @intClientID
				AND FMLA2.mapDirectionFlag = 1
				AND FMLA2.EmployeeID = Demo.EmployeeID
				AND FMLA2.ReportingGroup <> '000012'
	Where Demo.mapJobID = @intJobID
		AND Demo.mapClientID = @intClientID
		AND Demo.mapDirectionFlag = 0
		AND Demo.EmployeeID = FMLA2.EmployeeID
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	SET @varLogMsg = 'Update Demo - Customer Number'
	Update D2
		Set D2.CustomerNumber = @intCustomerNumber
	From DataIOTCSDemo D2
	Where D2.mapJobID = @intJobID
		AND D2.mapClientID = @intClientID
		AND D2.mapDirectionFlag = 0
		AND D2.mapErrorCode is NULL	
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************                                                                        
	   Update Coverage record to remove EEs not in Rpt Grp 12, then update
		the customer number for the remianing records
	*******************************************************************/
	SET @varLogMsg = 'Update Coverage - Error EEs not in Rpt Grp 12'
	Update COV
		Set COV.mapErrorCode = 99
	From DataIOTCSCoverage COV
		Inner Join DataIOTCSFMLA2 FMLA2
			On FMLA2.mapJobID = @intJobID
				AND FMLA2.mapClientID = @intClientID
				AND FMLA2.mapDirectionFlag = 1
				AND FMLA2.EmployeeID = COV.EmployeeID
				AND FMLA2.ReportingGroup <>'000012'
	Where COV.mapJobID = @intJobID
		AND COV.mapClientID = @intClientID
		AND COV.mapDirectionFlag = 0
		AND COV.EmployeeID = FMLA2.EmployeeID
	
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Coverage - Customer Number'
	Update C2
		Set C2.CustomerNumber = @intCustomerNumber
	From DataIOTCSCoverage C2
	Where C2.mapJobID = @intJobID
		AND C2.mapClientID = @intClientID
		AND C2.mapDirectionFlag = 0
		AND C2.mapErrorCode is NULL
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	/******************************************************************                                                                        
	   Update Deduction record to remove EEs not in Rpt Grp 12, then update
		the customer number for the remianing records
	*******************************************************************/
	SET @varLogMsg = 'Update Deduction - Error EEs not in Rpt Grp 12'
	Update DED
		Set DED.mapErrorCode = 99
	From DataIOTCSDeduction DED
		Inner Join DataIOTCSFMLA2 FMLA2
			On FMLA2.mapJobID = @intJobID
				AND FMLA2.mapClientID = @intClientID
				AND FMLA2.mapDirectionFlag = 1
				AND FMLA2.EmployeeID = DED.EmployeeID
				AND FMLA2.ReportingGroup <> '000012'
	Where DED.mapJobID = @intJobID
		AND DED.mapClientID = @intClientID
		AND DED.mapDirectionFlag = 0
		AND DED.EmployeeID = FMLA2.EmployeeID
	
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Deduction - Customer Number'
	Update D2
		Set D2.CustomerNumber = @intCustomerNumber
	From DataIOTCSDeduction D2
	Where D2.mapJobID = @intJobID
		AND D2.mapClientID = @intClientID
		AND D2.mapDirectionFlag = 0
		AND D2.mapErrorCode is NULL
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	/******************************************************************                                                                        
	   Update FMLA1 record to remove EEs not in Rpt Grp 12, then update
		the customer number for the remianing records
	*******************************************************************/
	SET @varLogMsg = 'Update FMLA1 - Error EEs not in Rpt Grp 12'
	Update FMLA1
		Set FMLA1.mapErrorCode = 99
	From DataIOTCSFMLA1 FMLA1
		Inner Join DataIOTCSFMLA2 FMLA2
			On FMLA2.mapJobID = @intJobID
				AND FMLA2.mapClientID = @intClientID
				AND FMLA2.mapDirectionFlag = 1
				AND FMLA2.EmployeeID = FMLA1.EmployeeID
				AND FMLA2.ReportingGroup <> '000012'
	Where FMLA1.mapJobID = @intJobID
		AND FMLA1.mapClientID = @intClientID
		AND FMLA1.mapDirectionFlag = 0
		AND FMLA1.EmployeeID = FMLA2.EmployeeID
	
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update FMLA1 - Customer Number'
	Update F12
		Set F12.CustomerNumber = @intCustomerNumber
	From DataIOTCSFMLA1 F12
	Where F12.mapJobID = @intJobID
		AND F12.mapClientID = @intClientID
		AND F12.mapDirectionFlag = 0
		AND F12.mapErrorCode is NULL
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	/******************************************************************                                                                        
	   Update FMLA2 record to remove EEs not in Rpt Grp 12, then update
		the customer number for the remianing records
	*******************************************************************/
	SET @varLogMsg = 'Update FMLA2 - Error EEs not in Rpt Grp 12'
	Update FMLA2
		Set FMLA2.mapErrorCode = 99
	From DataIOTCSFMLA2 FMLA2
	Where FMLA2.mapJobID = @intJobID
		AND FMLA2.mapClientID = @intClientID
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.ReportingGroup <> '000012'	
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update FMLA2 - Customer Number'
	Update F12
		Set F12.CustomerNumber = @intCustomerNumber
	From DataIOTCSFMLA2 F12
	Where F12.mapJobID = @intJobID
		AND F12.mapClientID = @intClientID
		AND F12.mapDirectionFlag = 0
		AND F12.mapErrorCode is NULL		
		
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/
	SET @varLogMsg = 'Update Trailer - Counts Update'

	Update DataIOTCSTrailer
		Set CustomerNumber = @intCustomerNumber,
			TotalIndividualBasicDataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSDemo
				Where mapJobId = @intJobID and mapErrorCode is NULL and mapDirectionFlag = 0),
			TotalCoverageRecords = (Select REPLACE(STR(Count (*),10), ' ', '0') From DataIOTCSCoverage 
				Where mapJobId = @intJobID and mapErrorCode is NULL and mapDirectionFlag = 0),
			TotalPaymentDeductionRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSDeduction 
				Where mapJobId = @intJobID and mapErrorCode is NULL and mapDirectionFlag = 0),
			TotalFMLA1DataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA1
				Where mapJobId = @intJobID and mapErrorCode is NULL and mapDirectionFlag = 0),
			TotalFMLA2DataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA2 
				Where mapJobId = @intJobID and mapErrorCode is NULL and mapDirectionFlag = 0)
	Where mapJobID = @intJobID
		AND mapDirectionFlag = 0                                             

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