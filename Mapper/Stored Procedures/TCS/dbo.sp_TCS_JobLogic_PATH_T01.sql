Create Procedure stage.sp_TCS_JobLogic_PATH_T01 (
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

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
    Declare	@dteRunDate as datetime
	Declare @ConFigID as Varchar(50)
	Declare @CustomerNumber as Varchar(9)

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_PATH_T01'

	Begin Try
	/******************************************************************
    Get Customer Number for Employer if it is NULL from Config
    *******************************************************************/
    If @CustomerNumber is NULL
	Begin
		SET @varLogMsg = 'Get Customer Number from Employer if NULL from Config'
		Select @CustomerNumber = SourceExternalID
			from mapEmployers
			Where mapEmployersID = @intClientID
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	END

	/******************************************************************
    Error out Header record from Mercer
    *******************************************************************/
    SET @varLogMsg = 'Error out Header record from Mercer'

	Update H1
		Set H1.mapErrorCode = 99
	From DataIOTCSHeader H1
	Where H1.mapClientID = @intClientID
			And H1.mapJobID = @intJobID
			And H1.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Create Header record from DataIOGeneric_300
    *******************************************************************/
    SET @varLogMsg = 'Create Header record from DataIOGeneric_300'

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
		EnrollmentType,
		FileVersion)

	Select 
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'01',
		CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',
		Field3,
		Field4,
		Field5,
		'2020V0001-MAPPER'

	From DataIOGeneric_300
		Where mapJobID = @intJobID
			AND Field1 = '1'	

	/******************************************************************
    Create Demo records from DataIOGeneric_300
    *******************************************************************/
    SET @varLogMsg = 'Create Demo records from DataIOGeneric_300'

	Insert Into DataIOTCSDemo (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeIDType,
		EmployeeFirstName,
		EmployeeMiddleName,
		EmployeeLastName,
		StreetAddress1,	
		StreetAddress2,
		StreetAddress3,
		City,
		ResidenceStateProvince,
		PostalCode,
		CountryCode,
		WorkStateProvince,
		DateofBirth,
		Gender,
		MaritalStatus,
		Occupation,
		HireDate,	
		EmploymentTerminationDate,
		EmploymentStatus,
		WeeklyScheduledWorkHours,
		DateofLastSalaryChange,
		AccommodatesRestrictions,
		SickPayHours,
		EmployeeTaxpayerID,
		OriginalHireDate
		)

	Select 
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'02',
		Field2,
		Field3,
		Field4,
		UPPER(Field5),				-- EmployeeFirstName
		UPPER(Field6),				-- EmployeeMiddleName
		Upper(Field7),				-- EmployeeLastName
		Field8,
		Field9,
		Field10,
		Field11,
		Field12,
		RIGHT('00000'+Field13,5),
		Field14,
		Field15,
		CASE
			When (SUBSTRING(Field16,2,1) = '/' 
					and SUBSTRING(Field16,4,1) = '/') Then '0'+ SUBSTRING(Field16,1,2) + '0' + 
																SUBSTRING(Field16,3,6)
			When SUBSTRING(Field16,2,1) = '/' Then '0'+ SUBSTRING(Field16,1,9)
			When SUBSTRING(Field16,5,1) = '/' Then SUBSTRING(Field16,1,3) + '0' + SUBSTRING(Field16,4,6)
			Else Field16
		END,
		Field17,
		Field18,
		Field19,
		CASE
			When (SUBSTRING(Field20,2,1) = '/' 
					and SUBSTRING(Field20,4,1) = '/') Then '0'+ SUBSTRING(Field20,1,2) + '0' + 
																SUBSTRING(Field20,3,6)
			When SUBSTRING(Field20,2,1) = '/' Then '0'+ SUBSTRING(Field20,1,9)
			When SUBSTRING(Field20,5,1) = '/' Then SUBSTRING(Field20,1,3) + '0' + SUBSTRING(Field20,4,6)
			Else Field20
		END,
		CASE
			When (SUBSTRING(Field21,2,1) = '/' 
					and SUBSTRING(Field21,4,1) = '/') Then '0'+ SUBSTRING(Field21,1,2) + '0' + 
																SUBSTRING(Field21,3,6)
			When SUBSTRING(Field21,2,1) = '/' Then '0'+ SUBSTRING(Field21,1,9)
			When SUBSTRING(Field21,5,1) = '/' Then SUBSTRING(Field21,1,3) + '0' + SUBSTRING(Field21,4,6)
			Else Field21
		END,
		Field22,
		CASE
			When Field23 NOT LIKE '%.%' Then RIGHT('00000'+ Field23 + '00',5)
			When RIGHT(Field23,1) = '.' Then RIGHT('00000' + REPLACE(Field23,'.','') + '00',5)
			When RIGHT(Field23,2) BETWEEN '.0' and '.9' Then RIGHT('00000' + REPLACE(Field23,'.','') + '0',5)
			When RIGHT(Field23,3) BETWEEN '.00' and '.99' Then RIGHT('00000' + REPLACE(Field23,'.',''),5)
			ELSE Field23
		END,
		CASE
			When (SUBSTRING(Field24,2,1) = '/' 
					and SUBSTRING(Field24,4,1) = '/') Then '0'+ SUBSTRING(Field24,1,2) + '0' + 
																SUBSTRING(Field24,3,6)
			When SUBSTRING(Field24,2,1) = '/' Then '0'+ SUBSTRING(Field24,1,9)
			When SUBSTRING(Field24,5,1) = '/' Then SUBSTRING(Field24,1,3) + '0' + SUBSTRING(Field24,4,6)
			Else Field24
		END,
		Field25,
		Field26,
		RIGHT('000000000' + Field27,9),
		CASE
			When (SUBSTRING(Field28,2,1) = '/' 
					and SUBSTRING(Field28,4,1) = '/') Then '0'+ SUBSTRING(Field28,1,2) + '0' + 
																SUBSTRING(Field28,3,6)
			When SUBSTRING(Field28,2,1) = '/' Then '0'+ SUBSTRING(Field28,1,9)
			When SUBSTRING(Field28,5,1) = '/' Then SUBSTRING(Field28,1,3) + '0' + SUBSTRING(Field28,4,6)
			Else Field28
		END
	From DataIOGeneric_300
		Where mapJobID = @intJobID
			AND Field1 = '2'
			
	/******************************************************************
    Create Coverage records from DataIOGeneric_300
    *******************************************************************/
    SET @varLogMsg = 'Create Coverage records from DataIOGeneric_300'
		
	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution,
		Filler14,
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select
		GetDate ()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'03'									-- RecordType
		,Field2									-- CustomerNumber
		,Field3									-- EmployeeID
		,RIGHT('0000'+Field4,4)					-- Product
		,RIGHT('00000000'+Field5,8)				-- Policy
		,RIGHT('0000'+Field6,4)					-- Division
		,RIGHT('000'+Field7,3)					-- PolicyEligibilityGroupClass
		,RIGHT('00'+Field8,2)					-- Choice
		,CASE									-- EffectiveDateofEmployeeCoverage
			When (SUBSTRING(Field9,2,1) = '/' 
					and SUBSTRING(Field9,4,1) = '/') Then '0'+ SUBSTRING(Field9,1,2) + '0' + 
																SUBSTRING(Field9,3,6)
			When SUBSTRING(Field9,2,1) = '/' Then '0'+ SUBSTRING(Field9,1,9)
			When SUBSTRING(Field9,5,1) = '/' Then SUBSTRING(Field9,1,3) + '0' + SUBSTRING(Field9,4,6)
			Else Field9
		END
		,CASE									-- CoverageTerminationDate
			When (SUBSTRING(Field10,2,1) = '/' 
					and SUBSTRING(Field10,4,1) = '/') Then '0'+ SUBSTRING(Field10,1,2) + '0' + 
																SUBSTRING(Field10,3,6)
			When SUBSTRING(Field10,2,1) = '/' Then '0'+ SUBSTRING(Field10,1,9)
			When SUBSTRING(Field10,5,1) = '/' Then SUBSTRING(Field10,1,3) + '0' + SUBSTRING(Field10,4,6)
			Else Field10
		END
		,Case
			When Field11 = '0' then '00000000'
			When Field11 NOT LIKE '%.%' THEN RIGHT('00000000' + Field11 + '00',8)
			When RIGHT(Field11, 3) Between '.00' and '.99' Then RIGHT('00000000' + REPLACE(Field11, '.',''),8)
			When RIGHT(Field11, 2) Between '.0' and '.9' Then RIGHT('00000000' + REPLACE(Field11, '.','')+'0',8)
			When RIGHT(Field11, 1) = '.' Then RIGHT('00000000' + REPLACE(Field11, '.','')+'00',8)
			ELSE '00000000'
		END										-- Earnings
		,Field12								-- EarningsPeriod
		,Case
			When Field13 = '0' then '000000'
			When Field13 NOT LIKE '%.%' THEN RIGHT('000000' + Field13 + '000',6)
			When RIGHT(Field13, 4) Between '.000' and '.999' Then RIGHT('000000' + REPLACE(Field13, '.',''),6)
			When RIGHT(Field13, 3) Between '.00' and '.99' Then RIGHT('000000' + REPLACE(Field13, '.','')+'0',6)
			When RIGHT(Field13, 2) Between '.0' and '.9' Then RIGHT('000000' + REPLACE(Field13, '.','')+'00',6)
			When RIGHT(Field13, 1) = '.' Then RIGHT('000000' + REPLACE(Field13, '.','')+'000',6)
			ELSE '000000'
		END										-- EmployeePostTaxContribution
		,Field14								-- Filler14
		,Field15								-- EmployeeBenefitAmount
		,Field16								-- SpouseIndicator
		,Field17								-- SpouseEffectiveDateofCoverage
		,Field18								-- SpouseTerminationDate
		,Field19								-- ChildEffectiveDateofCoverage
		,Field20								-- ChildTerminationDate
		,Field21								-- AlternateClaimsReportingDivision
	From DataIOGeneric_300
	Where MapJobID = @intJobID
	And   Field1 in ('3','03')
	/******************************************************************
    Create FMLA1 records from DataIOGeneric_300
    *******************************************************************/
    SET @varLogMsg = 'Create FMLA1 records from DataIOGeneric_300'
	
	INSERT INTO DataIOTCSFMLA1 (
		mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeHomePhone
		,EmployeeWorkPhone
		,EmployeeWorkPhoneExtension
		,EmployeeHomeEmail
		,EmployeeWorkEmail
		,EmployeeWorkMailStreetAddress1
		,EmployeeWorkMailStreetAddress2	)

	SELECT
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'05'					-- RecordType
		,Field2					-- CustomerNumber
		,Field3					-- EmployeeID
		,Field4					-- EmployeeHomePhone
		,Field5					-- EmployeeWorkPhone
		,Field6					-- EmployeeWorkPhoneExtension
		,Field7					-- EmployeeHomeEmail
		,Field8					-- EmployeeWorkEmail
		,Field9					-- EmployeeWorkMailStreetAddress1
		,Field10				-- EmployeeWorkMailStreetAddress2
		From DataIOGeneric_300
		Where MapJobID = @intJobID
		And   Field1 in ('5','05')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
    Create FMLA2 records from DataIOGeneric_300
    *******************************************************************/
    SET @varLogMsg = 'Create FMLA2 records from DataIOGeneric_300'

	INSERT INTO DataIOTCSFMLA2 (
		mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeWorkMailStreetAddress3
		,EmployeeWorkCity
		,EmployeeWorkPostalCode
		,ManagerFirstName
		,ManagerMiddleName
		,ManagerLastName
		,ManagerEmail
		,ManagerPhone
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
		,KeyEmployee		)
		
	SELECT
		getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'06'						-- RecordType
		,Field2						-- CustomerNumber
		,Field3						-- EmployeeID
		,Field4						-- EmployeeWorkMailStreetAddress3
		,Field5						-- EmployeeWorkCity
		,Field6						-- EmployeeWorkPostalCode
		,Field7						-- ManagerFirstName
		,Field8						-- ManagerMiddleName
		,Field9						-- ManagerLastName
		,Field10					-- ManagerEmail
		,Field11					-- ManagerPhone
		,Case
			When Field12 = '0' then '000000'
			When Field12 NOT LIKE '%.%' THEN RIGHT('000000' + Field12 + '00',6)
			When RIGHT(Field12, 3) Between '.00' and '.99' Then RIGHT('000000' + REPLACE(Field12, '.',''),6)
			When RIGHT(Field12, 2) Between '.0' and '.9' Then RIGHT('000000' + REPLACE(Field12, '.','')+'0',6)
			When RIGHT(Field12, 1) = '.' Then RIGHT('000000' + REPLACE(Field12, '.','')+'00',6)
			ELSE '000000'
		END							-- HoursWorkedInPast12Months
		,Field13					-- SalaryorHourlyWageIndicator
		,Field14					-- WorkOnSunday
		,Field15					-- WorkOnMonday
		,Field16					-- WorkOnTuesday
		,Field17					-- WorkOnWednesday
		,Field18					-- WorkOnThursday
		,Field19					-- WorkOnFriday
		,Field20					-- WorkOnSaturday
		,Field21					-- DoDaysOffChangeDuringLeave
		,Field22					-- EmployeeJobTitle
		,Field23					-- OfficeName
		,RIGHT('000000'+Field24,6)	-- ReportingGroup
		,Field25					-- KeyEmployee
	From DataIOGeneric_300
	Where MapJobID = @intJobID
		And   Field1 in ('6','06')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
    Update EmployeeTobaccoUse and SpouseDOB when matching Demo
    *******************************************************************/
    SET @varLogMsg = 'Update EmployeeTobaccoUse and SpouseDOB'

	Update D1
		Set D1.EmployeeTobaccoUse = D5.EmployeeTobaccoUse,
			D1.SpouseDateofBirth = D5.SpouseDateofBirth
	From DataIOTCSDemo D1
		Inner Join DataIOTCSDemo D5
			On D5.mapClientID = @intClientID
				And D5.mapJobID = @intJobID
				And D5.mapDirectionFlag = 0
				And D5.EmployeeID = D5.EmployeeTaxpayerID
				And D1.EmployeeTaxpayerID = D5.EmployeeTaxpayerID
	Where D1.mapClientID = @intClientID
			And D1.mapJobID = @intJobID
			And D1.mapDirectionFlag = 0
			And D1.EmployeeID != D1.EmployeeTaxpayerID
			And Exists (Select D2.EmployeeID from DataIOTCSDemo D2
							Where D2.mapClientID = @intClientID
								And D2.mapJobID = @intJobID
								And D2.mapDirectionFlag = 0
								And D2.EmployeeID = D2.EmployeeTaxpayerID
								And D2.EmployeeTaxpayerID = D1.EmployeeTaxpayerID)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Error out duplciate Demo Matching on EmployeeTaxpayerID
    *******************************************************************/
    SET @varLogMsg = 'Error out duplciate Demo Matching on EmployeeTaxpayerID'

	Update D3
		Set D3.mapErrorCode = 99
	From DataIOTCSDemo D3
	Where D3.mapClientID = @intClientID
			And D3.mapJobID = @intJobID
			And D3.mapDirectionFlag = 0
			And D3.EmployeeID = D3.EmployeeTaxpayerID
			And Exists (Select D4.EmployeeID from DataIOTCSDemo D4
							Where D4.mapClientID = @intClientID
								And D4.mapJobID = @intJobID
								And D4.mapDirectionFlag = 0
								And D4.EmployeeID != D4.EmployeeTaxpayerID
								And D4.EmployeeTaxpayerID = D3.EmployeeTaxpayerID)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update EmployeeID in Coverage record
	*******************************************************************/
    SET @varLogMsg = 'Update EmployeeID in Coverage record'

	Update C1
		Set C1.EmployeeID = D5.EmployeeID
	From DataIOTCSCoverage C1
		Inner Join DataIOTCSDemo D5
			On D5.mapClientID = @intClientID
				And D5.mapJobID = @intJobID
				And D5.mapDirectionFlag = 0
				And C1.EmployeeID = D5.EmployeeTaxpayerID
				And D5.EmployeeID != D5.EmployeeTaxpayerID
	Where C1.mapClientID = @intClientID
			And C1.mapJobID = @intJobID
			And C1.mapDirectionFlag = 0
			And Exists (Select D6.EmployeeID from DataIOTCSDemo D6
							Where D6.mapClientID = @intClientID
								And D6.mapJobID = @intJobID
								And D6.mapDirectionFlag = 0
								And C1.EmployeeID = D6.EmployeeTaxpayerID
								And D6.EmployeeID != D6.EmployeeTaxpayerID)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
	Update Trailer record counts
    *******************************************************************/
	SET @varLogMsg = 'Update Trailer - Counts Update'

	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	/******************************************************************
	Update Customer number in all TCS record types
    *******************************************************************/
	SET @varLogMsg = 'Update Header record Customer Number'
	Update HDR
		Set HDR.CustomerNumber = @CustomerNumber
	From DataIOTCSHeader HDR
	Where HDR.mapClientID = @intClientID
		And HDR.mapJobID = @intJobID
		And HDR.mapDirectionFlag = 0
		And HDR.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update Demo record Customer Number'
	Update D
		Set D.CustomerNumber = @CustomerNumber
	From DataIOTCSDemo D
	Where D.mapClientID = @intClientID
		And D.mapJobID = @intJobID
		And D.mapDirectionFlag = 0
		And D.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update Coverage record Customer Number'
	Update COV
		Set COV.CustomerNumber = @CustomerNumber
	From DataIOTCSCoverage COV
	Where COV.mapClientID = @intClientID
		And COV.mapJobID = @intJobID
		And COV.mapDirectionFlag = 0
		And COV.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update Deduction record Customer Number'
	Update DED
		Set DED.CustomerNumber = @CustomerNumber
	From DataIOTCSDeduction DED
	Where DED.mapClientID = @intClientID
		And DED.mapJobID = @intJobID
		And DED.mapDirectionFlag = 0
		And DED.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update FMLA1 record Customer Number'
	Update F1
		Set F1.CustomerNumber = @CustomerNumber
	From DataIOTCSFMLA1 F1
	Where F1.mapClientID = @intClientID
		And F1.mapJobID = @intJobID
		And F1.mapDirectionFlag = 0
		And F1.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update FMLA2 record Customer Number'
	Update F2
		Set F2.CustomerNumber = @CustomerNumber
	From DataIOTCSFMLA2 F2
	Where F2.mapClientID = @intClientID
		And F2.mapJobID = @intJobID
		And F2.mapDirectionFlag = 0
		And F2.mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	SET @varLogMsg = 'Update Trailer record Customer Number'
	Update T
		Set T.CustomerNumber = @CustomerNumber
	From DataIOTCSTrailer T
	Where T.mapClientID = @intClientID
		And T.mapJobID = @intJobID
		And T.mapDirectionFlag = 0
		And T.mapErrorCode is NULL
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