Create Procedure stage.sp_TCS_JobLogic_NewYorkPresbyterianHosp_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for NewYorkPresbyterianHosp

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley December 21, 2017 TASK0207039

	History : Jay Buckley December 27,2018 TASK0305439
				Add additional TCS formatted file with LTD Coverage. Requiring error dup header, trailer and demo records
			
			  Rachel Farris  March 1, 2019  TASK0324171
			  ADD Additional FMLA2 logic for hoursworked inpast12 months for NYP file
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_NewYorkPresbyterianHosp_T01'

	Begin Try
	
	--- Added December 27, 2018 by Jay Buckley
	/******************************************************************
	Update Header to error out one and update timestamp on the other
	******************************************************************/
			
	Set @varLogMsg = 'Update Header records - error one and update timestamp on the other'
	
	UPDATE HDR
	SET HDR.mapErrorCode = 99
	From DataIOTCSHeader HDR
	WHERE HDR.mapJobID = @intJobID
		AND HDR.mapDirectionFlag = 0
		AND HDR.mapRecordID <> (select TOP 1 HDR2.mapRecordID 
								from DataIOTCSHeader HDR2 
								where HDR2.mapJobID = @intJobID
									AND HDR2.mapDirectionFlag = 0)
		AND HDR.mapDirectionFlag = 0

	UPDATE HDR3
	Set HDR3.ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'
	From DataIOTCSHeader HDR3
	WHERE HDR3.mapJobID = @intJobID
		AND HDR3.mapErrorCode is NULL
		AND HDR3.mapDirectionFlag = 0
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update Demo to error out dups
	******************************************************************/
			
	Set @varLogMsg = 'Update Demo records to error out dups'
	
	UPDATE DEMOA
	SET DEMOA.mapErrorCode = 99
	From DataIOTCSDemo DEMOA
	WHERE DEMOA.mapJobID = @intJobID
		AND DEMOA.mapDirectionFlag = 0
		AND DEMOA.mapRecordID <> (select TOP 1 DEMOB.mapRecordID 
									from DataIOTCSDemo DEMOB 
									where DEMOB.mapJobID = @intJobID
										AND DEMOB.EmployeeID = DEMOA.EmployeeID
										AND DEMOB.mapDirectionFlag = 0)
		AND DEMOA.mapDirectionFlag = 0
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	--- End Added December 27, 2018 by Jay Buckley
	
	/******************************************************************
	Update Demo records using EEID with sick pay hours from CSV files
	******************************************************************/
			
	Set @varLogMsg = 'Update Demo records using EEID - SickPayHours'
	
	UPDATE DEMO
	Set DEMO.SickPayHours = Right('000000'+ Convert(Varchar,GEN.Field6),6)
	From DataIOTCSDemo DEMO
		INNER JOIN DataIOGeneric GEN
			On DEMO.mapJobID = GEN.mapJobID
			And DEMO.EmployeeID = GEN.Field2
	WHERE DEMO.mapJobID = @intJobID
		AND DEMO.mapDirectionFlag = 0
		AND DEMO.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND GEN.Field1 NOT LIKE '%Customer%'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update Demo records using SSN with sick pay hours from CSV files
	******************************************************************/
			
	Set @varLogMsg = 'Update Demo records using SSN - SickPayHours'
	
	UPDATE DEMO
	Set DEMO.SickPayHours = Right('000000'+ Convert(Varchar,GEN.Field6),6)
	From DataIOTCSDemo DEMO
		INNER JOIN DataIOGeneric GEN
			On DEMO.mapJobID = GEN.mapJobID
			And DEMO.EmployeeTaxpayerID = GEN.Field2
	WHERE DEMO.mapJobID = @intJobID
		AND DEMO.MapDirectionFlag = 0
		AND DEMO.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND GEN.Field1 NOT LIKE '%Customer%'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage records using EEID with Earnings from CSV files
	******************************************************************/
			
	Set @varLogMsg = 'Update Coverage records using EEID - Earnings'
	
	UPDATE COV
	Set COV.Earnings = Right('00000000'+ Convert(Varchar,GEN.Field7),8)
	From DataIOTCSCoverage COV
		INNER JOIN DataIOGeneric GEN
			On COV.mapJobID = GEN.mapJobID
			And COV.EmployeeID = GEN.Field2
	WHERE COV.mapJobID = @intJobID
		AND COV.mapDirectionFlag = 0
		AND COV.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NOT NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update FMLA records using EEID with Hours Wrked Past 12 from CSV files
	******************************************************************/
			
	Set @varLogMsg = 'Update FMLA2 records using EEID - HrsWrkedPst12'
	
	UPDATE FMLA2
	Set FMLA2.HoursWorkedInPast12Months = Right('000000'+ Convert(Varchar,GEN.Field8),6)
	From DataIOTCSFMLA2 FMLA2
		INNER JOIN DataIOGeneric GEN
			On FMLA2.mapJobID = GEN.mapJobID
			And FMLA2.EmployeeID = GEN.Field2
	WHERE FMLA2.mapJobID = @intJobID
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NOT NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/*Begin TASK0324171 R.Farris - Correct hours worked in past 12 months for nyp*/
	/******************************************************************
	Update FMLA records using EEID with Hours Wrked Past 12 from CSV files - NYP
	******************************************************************/
			
	Set @varLogMsg = 'Update FMLA2 records using EEID - HrsWrkedPst12 (NYP FILE)'
	
	UPDATE FMLA2
	Set FMLA2.HoursWorkedInPast12Months = Right('000000'+ Convert(Varchar,GEN.Field7),6)
	From DataIOTCSFMLA2 FMLA2
		INNER JOIN DataIOGeneric GEN
			On FMLA2.mapJobID = GEN.mapJobID
			And FMLA2.EmployeeID = GEN.Field2
	WHERE FMLA2.mapJobID = @intJobID
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/*End TASK0324171 R.Farris - Correct hours worked in past 12 months for nyp*/

	/******************************************************************
	Update FMLA records using SSN with Hours Wrked Past 12 from CSV files
	******************************************************************/
			
	Set @varLogMsg = 'Update FMLA2 records using SSN - HrsWrkedPst12'
	
	UPDATE FMLA2
	Set FMLA2.HoursWorkedInPast12Months = Right('000000'+ Convert(Varchar,GEN.Field7),6)
	From DataIOTCSFMLA2 FMLA2
		INNER JOIN DataIOGeneric GEN
			On GEN.mapJobID = @intJobID
			AND GEN.Field1 NOT LIKE '%Customer%'
			AND GEN.Field7 is NOT NULL
			AND GEN.Field8 is NULL
		INNER JOIN DataIOTCSDemo Demo
			On Demo.mapJobID = @intJobID
			AND Demo.mapDirectionFlag = 1
			And Demo.EmployeeTaxPayerID = GEN.Field2
	WHERE FMLA2.mapJobID = @intJobID
		AND FMLA2.mapDirectionFlag = 0
		AND FMLA2.mapErrorCode is NULL		--- Added December 27. 2018 by Jay Buckley
		AND FMLA2.EmployeeID = Demo.EmployeeID
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	--- Added December 27, 2018 by Jay Buckley
	/******************************************************************
	Update Trailer to error out one and update counts on the other
	******************************************************************/
			
	Set @varLogMsg = 'Update Trailer records - error one and update counts on the other'
	
	UPDATE TRL
	SET TRL.mapErrorCode = 99
	From DataIOTCSTrailer TRL
	WHERE TRL.mapJobID = @intJobID
		AND TRL.mapDirectionFlag = 0
		AND TRL.mapRecordID <> (select TOP 1 TRL2.mapRecordID 
								from DataIOTCSTrailer TRL2 
								where TRL2.mapJobID = @intJobID
									AND TRL2.mapDirectionFlag = 0)
		AND TRL.mapDirectionFlag = 0
		
	UPDATE TRL3
	Set TRL3.TotalIndividualBasicDataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSDemo Where mapJobId = @intJobID and mapDirectionFlag = 0 and mapErrorCode is NULL),
		TRL3.TotalCoverageRecords = (Select REPLACE(STR(Count (*), 10), ' ', '0') From DataIOTCSCoverage Where mapJobId = @intJobID and mapDirectionFlag = 0 and mapErrorCode is NULL),
		TRL3.TotalPaymentDeductionRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSDeduction Where mapJobId = @intJobID and mapDirectionFlag = 0 and mapErrorCode is NULL),
		TRL3.TotalFMLA1DataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA1 Where mapJobId = @intJobID and mapDirectionFlag = 0 and mapErrorCode is NULL),
		TRL3.TotalFMLA2DataRecords = (Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA2 Where mapJobId = @intJobID and mapDirectionFlag = 0 and mapErrorCode is NULL)
	From DataIOTCSTrailer TRL3
	WHERE TRL3.mapJobID = @intJobID
		AND TRL3.mapErrorCode is NULL
		AND TRL3.mapDirectionFlag = 0
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	--- End Added December 27, 2018 by Jay Buckley

	End Try
	
	/*************************************************************************/	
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