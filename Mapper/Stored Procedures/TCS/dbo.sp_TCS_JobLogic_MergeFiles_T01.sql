Create Procedure stage.sp_TCS_JobLogic_MergeFiles_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for merging TCS files

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley	10/13/2020

	History : 2/26/2021 modified allowing elimination of other records based on values entered
				into the Job Data Config table.
			  4/26/2021 added logic to retain both the employement termination date and 
				original hire date when they are present on a demo record and another demo is
				not NULL
			  9/23/2021 updated removal of duplicate records to use mapRecordType rather than mapRecordID
				a new BusnessRule was added to update the records in DataIOTCS* to store mapRecordID on 
				the direction 1 records in mapRecordType
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
    Declare	@dteRunDate as datetime
	Declare @strJobDataConfigDetailID int
	Declare @strConfigID as Varchar(50)
	Declare @strCustomerNumber as Varchar(9)
	Declare @strUseConfigforName varchar(1)
	Declare @strElimDupCov varchar(1)
	Declare @strElimDupDeduct varchar(1)
	Declare @strElimDupFMLA varchar(1)
	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 60000
	SET @intJobID = 
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MergeFiles_T01'

	Begin Try
	/******************************************************************
    Set Run Date
    *******************************************************************/
    SET @varLogMsg = 'Set Run Date'

    EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT                                                          

    IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
		BEGIN
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
		END
	ELSE
		BEGIN
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)
		END

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Get mapJobDataConfigDetailID from the Job registry
    *******************************************************************/
    SET @varLogMsg = 'Get mapJobDataConfigID from JobRegistry'

	Select @strJobDataConfigDetailID = Value 
		from mapJobsRegistry 
		Where mapEmployersID = @intClientID
			And mapJobsID = @intJobID
			And KeyValue = 'mapJobDataConfigDetailID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Get Customer Number for Current Config ID
    *******************************************************************/
    SET @varLogMsg = 'Get Customer Number for Current Config ID'

	Select @strConfigID = Value 
		from mapJobsRegistry 
		Where mapEmployersID = @intClientID
			And mapJobsID = @intJobID
			And KeyValue = 'ConfigIDToProcess'

	Select TOP(1) @strCustomerNumber = Field2
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @strJobDataConfigDetailID
			And ActiveConfiguration = 1
			And Field1 = @strConfigID


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Get Switches for processing
    *******************************************************************/
    SET @varLogMsg = 'Get Switches for processing'

	Select @strUseConfigforName = Field3 
		FROM mapJobDataConfig 
		Where mapJobDataConfigDetailID = @strJobDataConfigDetailID
			And ActiveConfiguration = 1
			And Field1 = @strConfigID
			And Field3 = 'Y'

	Select @strElimDupCov = Field4
		FROM mapJobDataConfig 
		Where mapJobDataConfigDetailID = @strJobDataConfigDetailID
			And ActiveConfiguration = 1
			And Field1 = @strConfigID
			And Field4 = 'Y'

	Select @strElimDupDeduct = Field5
		FROM mapJobDataConfig 
		Where mapJobDataConfigDetailID = @strJobDataConfigDetailID
			And ActiveConfiguration = 1
			And Field1 = @strConfigID
			And Field5 = 'Y'

	Select @strElimDupFMLA = Field6
		FROM mapJobDataConfig 
		Where mapJobDataConfigDetailID = @strJobDataConfigDetailID
			And ActiveConfiguration = 1
			And Field1 = @strConfigID
			And Field6 = 'Y'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Get Customer Number for Employer if it is NULL from Config
    *******************************************************************/
    If @strCustomerNumber is NULL
	Begin
		SET @varLogMsg = 'Get Customer Number from Employer if NULL from Config'
		Select @strCustomerNumber = SourceExternalID
			from mapEmployers
			Where mapEmployersID = @intClientID
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END
	
	/******************************************************************
    Update Customer Number in TCS Header table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS Header table'

	Update DataIOTCSHeader
		Set CustomerNumber = @strCustomerNumber,
			FileVersion = '2020V0001-MAPPER'
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update ProcessDateTime in TCS Header table with the Maximum 
    *******************************************************************/
    SET @varLogMsg = 'Update ProcessDateTime in TCS Header table'

	Update DITH
		Set DITH.ProcessDateTime = (Select MAX(ProcessDateTime) 
									from DataIOTCSHeader
									Where mapJobID = @intJobID
										And mapDirectionFlag = 0) 
	From DataIOTCSHeader DITH
	Where mapJobID = @intJobID
		And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Name when @strUseConfigforName = Y
    *******************************************************************/
    If @strUseConfigforName = 'Y'
	Begin
		SET @varLogMsg = 'Update Customer Name in TCS Header table'
		Update DataIOTCSHeader
			Set CustomerName = @strConfigID
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Update Customer Number in TCS Demo table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS Header table'

	Update DataIOTCSDemo
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Number in TCS Coverage table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS Coverage table'

	Update DataIOTCSCoverage
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Number in TCS Deduction table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS Deduction table'

	Update DataIOTCSDeduction
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Number in TCS FMLA1 table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS FMLA1 table'

	Update DataIOTCSFMLA1
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Number in TCS FMLA2 table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS FMLA2 table'

	Update DataIOTCSFMLA2
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Customer Number in TCS Trailer table
    *******************************************************************/
    SET @varLogMsg = 'Update Customer Number in TCS Trailer table'

	Update DataIOTCSTrailer
		Set CustomerNumber = @strCustomerNumber
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Error Out duplicate Header records
    *******************************************************************/
    SET @varLogMsg = 'Error Out duplicate Header records'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSHeader A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			---And Exists (Select B.mapRecordID from DataIOTCSHeader B
			And Exists (Select B.mapRecordType from DataIOTCSHeader B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								---And B.mapRecordID < A.mapRecordID
								And B.mapRecordType < A.mapRecordType
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber)
			And A.mapErrorCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Retain Employee Tobacco Use
	*******************************************************************/
    SET @varLogMsg = 'Retain Employee Tobacco Use'

	Update A
		Set A.EmployeeTobaccoUse = (Select TOP(1) B.EmployeeTobaccoUse from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID
								And B.EmployeeTobaccoUse is NOT NULL)
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And A.EmployeeTobaccoUse is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Retain Spouse DOB
	*******************************************************************/
    SET @varLogMsg = 'Retain Spouse DOB'

	Update A
		Set A.SpouseDateofBirth = (Select TOP(1) B.SpouseDateofBirth from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID
								And B.SpouseDateofBirth is NOT NULL)
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And A.SpouseDateofBirth is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Retain EmploymentTerminationDate		added 4/26/2021 by Jay
	*******************************************************************/
    SET @varLogMsg = 'Retain Employment Term Date'

	Update A
		Set A.EmploymentTerminationDate = (Select TOP(1) B.EmploymentTerminationDate from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID
								And B.EmploymentTerminationDate is NOT NULL)
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And A.EmploymentTerminationDate is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Retain OriginalHireDate					added 4/26/2021 by Jay
	*******************************************************************/
    SET @varLogMsg = 'Retain Original Hire Date'

	Update A
		Set A.OriginalHireDate = (Select TOP(1) B.OriginalHireDate from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID
								And B.OriginalHireDate is NOT NULL)
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And A.EmploymentTerminationDate is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Error Out duplicate Demo records
    *******************************************************************/
    SET @varLogMsg = 'Error Out duplicate Demo records'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			---And Exists (Select B.mapRecordID from DataIOTCSDemo B
			And Exists (Select B.mapRecordType from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								---And B.mapRecordID < A.mapRecordID
								And B.mapRecordType < A.mapRecordType
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID)
			And A.mapErrorCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Error Out duplicate Coverage records when @strElimDupCov = Y
    *******************************************************************/
	If @strElimDupCov = 'Y'
	Begin
		SET @varLogMsg = 'Error Out duplicate Coverage records'
		Update A
			Set mapErrorCode = '99'
			From DataIOTCSCoverage A
			Where A.mapClientID = @intClientID
				And A.mapJobID = @intJobID
				And A.mapDirectionFlag = 0
				---And Exists (Select B.mapRecordID from DataIOTCSCoverage B
				And Exists (Select B.mapRecordType from DataIOTCSCoverage B
								Where B.mapClientID = @intClientID
									And B.mapJobID = @intJobID
									And B.mapDirectionFlag = 0
									---And B.mapRecordID < A.mapRecordID
									And B.mapRecordType < A.mapRecordType
									And B.mapErrorCode is NULL
									And B.CustomerNumber = A.CustomerNumber
									And B.EmployeeID = A.EmployeeID
									And B.Product = A.Product)
				And A.mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Error Out duplicate Deduction records when @strElimDupDeduct = Y
    *******************************************************************/
	If @strElimDupDeduct = 'Y'
	Begin
		SET @varLogMsg = 'Error Out duplicate Deduction records'
		Update A
			Set mapErrorCode = '99'
			From DataIOTCSDeduction A
			Where A.mapClientID = @intClientID
				And A.mapJobID = @intJobID
				And A.mapDirectionFlag = 0
				---And Exists (Select B.mapRecordID from DataIOTCSDeduction B
				And Exists (Select B.mapRecordType from DataIOTCSDeduction B
								Where B.mapClientID = @intClientID
									And B.mapJobID = @intJobID
									And B.mapDirectionFlag = 0
									---And B.mapRecordID < A.mapRecordID
									And B.mapRecordType < A.mapRecordType
									And B.mapErrorCode is NULL
									And B.CustomerNumber = A.CustomerNumber
									And B.EmployeeID = A.EmployeeID)									
				And A.mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Error Out duplicate FMLA1 records when @strElimDupFMLA = Y
    *******************************************************************/
	If @strElimDupFMLA = 'Y'
	Begin
		SET @varLogMsg = 'Error Out duplicate FMLA1 records'
		Update A
			Set mapErrorCode = '99'
			From DataIOTCSFMLA1 A
			Where A.mapClientID = @intClientID
				And A.mapJobID = @intJobID
				And A.mapDirectionFlag = 0
				---And Exists (Select B.mapRecordID from DataIOTCSFMLA1 B
				And Exists (Select B.mapRecordType from DataIOTCSFMLA1 B
								Where B.mapClientID = @intClientID
									And B.mapJobID = @intJobID
									And B.mapDirectionFlag = 0
									---And B.mapRecordID < A.mapRecordID
									And B.mapRecordType < A.mapRecordType
									And B.mapErrorCode is NULL
									And B.CustomerNumber = A.CustomerNumber
									And B.EmployeeID = A.EmployeeID)									
				And A.mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Error Out duplicate FMLA2 records when @strElimDupFMLA = Y
    *******************************************************************/
	If @strElimDupFMLA = 'Y'
	Begin
		SET @varLogMsg = 'Error Out duplicate FMLA2 records'
		Update A
			Set mapErrorCode = '99'
			From DataIOTCSFMLA2 A
			Where A.mapClientID = @intClientID
				And A.mapJobID = @intJobID
				And A.mapDirectionFlag = 0
				---And Exists (Select B.mapRecordID from DataIOTCSFMLA2 B
				And Exists (Select B.mapRecordType from DataIOTCSFMLA2 B
								Where B.mapClientID = @intClientID
									And B.mapJobID = @intJobID
									And B.mapDirectionFlag = 0
									---And B.mapRecordID < A.mapRecordID
									And B.mapRecordType < A.mapRecordType
									And B.mapErrorCode is NULL
									And B.CustomerNumber = A.CustomerNumber
									And B.EmployeeID = A.EmployeeID)									
				And A.mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Error Out duplicate Trailer records
    *******************************************************************/
    SET @varLogMsg = 'Error Out duplicate Trailer records'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSTrailer A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			---And Exists (Select B.mapRecordID from DataIOTCSTrailer B
			And Exists (Select B.mapRecordType from DataIOTCSTrailer B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								---And B.mapRecordID < A.mapRecordID
								And B.mapRecordType < A.mapRecordType
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber)
			And A.mapErrorCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Need word from Shawna on how to handle Trailer counts
	Current is to update the counts using the Proc which counts the records
	from each DataIOTCS* table
    *******************************************************************/
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	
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