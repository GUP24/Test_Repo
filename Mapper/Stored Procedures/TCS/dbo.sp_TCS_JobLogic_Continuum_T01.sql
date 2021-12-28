Create Procedure stage.sp_TCS_JobLogic_Continuum_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Continuum


	Inputs : ClientID
	JobID:	7969
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay 08/20/2021 TASK0562032

	History : Jay 2021-08-17 Updated the logic when updating the EEID on the Coverage record
				to select the TOP demo record from the client file.
			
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

	SET @intClientID = 22265
	SET @intJobID = 7673
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Continuum_T01'

	Begin Try
	
	/*****************************************************************************
	Get Customer Number and Name from Employer Table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number and Name from mapEmployers'

	Declare @CustomerNumber int
	Declare @CustomerName VARCHAR(60)
	
	Set @CustomerNumber = 
	(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	Set	@CustomerName = 
	(Select EmployerName From mapEmployers Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Error out Headers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Headers and create a new one'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSHeader A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0

	INSERT INTO DataIOTCSHeader
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapActionCode
		,RecordType
		,ProcessDateTime
		,CustomerNumber
		,CustomerName
		,EnrollmentType
		,FileVersion)

	SELECT 
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'Continuum'
		,'01'
		,CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'
		,@CustomerNumber
		,@CustomerName
		,'1'
		,'2021V001-MAPPER'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Create Demo records from Client ADI file
    *******************************************************************/
    SET @varLogMsg = 'Create Demo records from Client ADI file'

	INSERT INTO DataIOTCSDemo
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapActionCode
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeIDType
		,EmployeeFirstName
		,EmployeeMiddleName
		,EmployeeLastName
		,StreetAddress1
		,StreetAddress2
		,StreetAddress3
		,City
		,ResidenceStateProvince
		,PostalCode
		,CountryCode
		,WorkStateProvince
		,DateofBirth
		,Gender
		,MaritalStatus
		,Occupation
		,HireDate
		,EmploymentTerminationDate
		,EmploymentStatus
		,WeeklyScheduledWorkHours
		,DateofLastSalaryChange
		,AccommodatesRestrictions
		,SickPayHours
		,EmployeeTaxpayerID
		,OriginalHireDate
	)
  
	SELECT 
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'Continuum'
		,'02'
		,@CustomerNumber
		,D.Field4
		,'EEID'
		,UPPER(D.Field6)
		,UPPER(D.Field7)
		,UPPER(D.Field8)
		,D.Field9
		,D.Field10
		,NULL
		,D.Field11
		,D.Field12
		,D.Field13
		,D.Field14
		,D.Field15
		,CONVERT(varchar, CAST(LEFT(D.Field16,10) as datetime),101)
		,LEFT(D.Field17,1)
		,D.Field18
		,D.Field19
		,CASE
			When D.Field20 is not NULL then CONVERT(varchar, CAST(LEFT(D.Field20,10) as datetime),101)
			Else NULL
		End
		,CASE
			When D.Field22 is not NULL then CONVERT(varchar, CAST(LEFT(D.Field22,10) as datetime),101)
			Else NULL
		End
		,'ACT'
		,CASE
			WHEN D.Field24 is NULL then '00000'
			WHEN D.Field24 NOT like '%.%' Then RIGHT('00000' + D.Field24 + '00',5)
			WHEN RIGHT(D.Field24,1) = '.' THEN RIGHT('00000' + REPLACE(D.Field24,'.','') + '00',5)
			WHEN RIGHT(D.Field24,2) between '.0' and '.9' THEN RIGHT('000000' + REPLACE(D.Field24,'.','') + '0',5)
			WHEN RIGHT(D.Field24,3) between '.00' and '.99' THEN RIGHT('00000' + REPLACE(D.Field24,'.',''),8)
			WHEN RIGHT(D.Field24,4) between '.000' and '.999' THEN RIGHT('00000' + REPLACE(LEFT(D.Field24, LEN(D.Field24) - 1),'.',''),5)
		END
		,CASE
			When D.Field42 is not NULL then CONVERT(varchar, CAST(LEFT(D.Field42,10) as datetime),101)
			Else NULL
		End
		,D.Field25
		,'000000'
		,REPLACE(D.Field3,'-','')
		,CASE
			When D.Field21 is not NULL then CONVERT(varchar, CAST(LEFT(D.Field21,10) as datetime),101)
			Else NULL
		End
	From DataIOGeneric_300 D
	Where D.MapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Create Coverage records from Client ADI file
    *******************************************************************/
    SET @varLogMsg = 'Create Coverage records from Client ADI file'

	INSERT INTO DataIOTCSCoverage
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapActionCode
		,mapErrorCode
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
		,Policy
		,Division
		,PolicyEligibilityGroupClass
		,Choice
		,EffectiveDateofEmployeeCoverage
		,CoverageTerminationDate
		,Earnings
		,EarningsPeriod
		,EmployeePostTaxContribution
	)
 
	SELECT 
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'Continuum'
		,NULL
		,'03'
		,@CustomerNumber
		,D.Field4
		,RIGHT('0000'+ D.Field44,4)
		,RIGHT('00000000'+ D.Field45,8)
		,RIGHT('0000'+ D.Field46,4)
		,RIGHT('000'+ D.Field47,3)
		,RIGHT('00'+ D.Field48,2)
		,CONVERT(varchar, CAST(LEFT(D.Field49,10) as datetime),101)
		,Case
			When D.Field50 is not NULL then
				CONVERT(varchar, CAST(LEFT(D.Field50,10) as datetime),101)
			Else NULL
		End
		,RIGHT('00000000'+ Replace(D.Field51,'.',''),8)
		,D.Field52
		,RIGHT('000000'+ D.Field53,6)
	From DataIOGeneric_300 D 
	Where D.MapJobID = @intJobID
			And D.Field44 is not NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Create FMLA1
    *******************************************************************/
    SET @varLogMsg = 'Create FMLA1e records from Client ADI file'

	INSERT INTO DataIOTCSFMLA1
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapActionCode
		,mapErrorCode
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeHomePhone
		,EmployeeHomeEmail
		,EmployeeWorkEmail
	)

	SELECT
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'Continuum'
		,NULL
		,'05'
		,@CustomerNumber
		,D.Field4
		,ISNULL(REPLACE(REPLACE(D.Field27,'-',''),' ',''),'999999999')
		,NULL
		,NULL
	From DataIOGeneric_300 D 
	Where D.MapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Create FMLA2
    *******************************************************************/
    SET @varLogMsg = 'Create FMLA2 records from Client ADI file'

	INSERT INTO DataIOTCSFMLA2
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapActionCode
		,mapErrorCode
		,RecordType
		,CustomerNumber
		,EmployeeID
		,ManagerFirstName
		,ManagerLastName
		,ManagerEmail
		,HoursWorkedInPast12Months
		,SalaryorHourlyWageIndicator
		,WorkOnSunday
		,WorkOnMonday
		,WorkOnTuesday
		,WorkOnWednesday
		,WorkOnThursday
		,WorkOnFriday
		,WorkOnSaturday
		,DoDaysOffChangeDuringLeave
		,EmployeeJobTitle
		,OfficeName
		,ReportingGroup
	)

	SELECT
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'Continuum'
		,NULL
		,'06'
		,@CustomerNumber
		,D.Field4
		,D.Field28
		,D.Field29
		,D.Field30
		,RIGHT('000000'+REPLACE(D.Field33,'.',''),6)
		,D.Field43
		,'N'
		,'N'
		,'N'
		,'N'
		,'N'
		,'N'
		,'N'
		,'Y'
		,D.Field19
		,'Continuum Global Solutions'
		,RIGHT('000000'+ D.Field40,6)
	From DataIOGeneric_300 D 
	Where D.MapJobID = @intJobID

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
			And A.OriginalHireDate is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/******************************************************************
    Error Out duplicate Demo records between the 2 Businessolver files
    *******************************************************************/
    SET @varLogMsg = 'Error Out duplicate Demo records on Businessolver files'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And Exists (Select B.mapRecordID from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapRecordID < A.mapRecordID
								And B.mapErrorCode is NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeID = A.EmployeeID
								And B.mapActionCode is NULL)
			And A.mapErrorCode is NULL
			And A.mapActionCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Error Out duplicate Demo records between the Client and Businessolver
    *******************************************************************/
    SET @varLogMsg = 'Error Out duplicate Demo records on CLient and Businessolver files'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSDemo A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And Exists (Select B.mapRecordID from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.mapActionCode is not NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeTaxpayerID = A.EmployeeID
								)
			And A.mapErrorCode is NULL
			And A.mapActionCode is NULL
			And A.EmployeeID = A.EmployeeTaxpayerID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    epdate Coverage EmployeeID to match Demo
    *******************************************************************/
    SET @varLogMsg = 'Update Coverage EmployeeID to match Demo'

	Update A
		Set A.EmployeeID = (Select TOP(1) C.EmployeeID from DataIOTCSDemo C
							Where C.mapClientID = @intClientID
								And C.mapJobID = @intJobID
								And C.mapDirectionFlag = 0
								And C.mapActionCode is NOT NULL
								And C.mapErrorCode is NULL
								And C.CustomerNumber = A.CustomerNumber
								And C.EmployeeTaxpayerID = A.EmployeeID
								)
		From DataIOTCSCoverage A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0
			And Exists (Select TOP(1) B.mapRecordID from DataIOTCSDemo B
							Where B.mapClientID = @intClientID
								And B.mapJobID = @intJobID
								And B.mapDirectionFlag = 0
								And B.mapErrorCode is NULL
								And B.mapActionCode is not NULL
								And B.CustomerNumber = A.CustomerNumber
								And B.EmployeeTaxpayerID = A.EmployeeID
								)
			And A.mapActionCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Error out Trailers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Trailers and create a new one'

	Update A
		Set mapErrorCode = '99'
		From DataIOTCSTrailer A
		Where A.mapClientID = @intClientID
			And A.mapJobID = @intJobID
			And A.mapDirectionFlag = 0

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