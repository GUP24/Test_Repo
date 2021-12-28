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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_NewYorkPresbyterianHosp_T01'

	Begin Try
	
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
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NOT NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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
		AND FMLA2.EmployeeID = Demo.EmployeeID
		AND GEN.Field1 NOT LIKE '%Customer%'
		AND GEN.Field7 is NOT NULL
		AND GEN.Field8 is NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	End Try
	
	/*************************************************************************/	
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
