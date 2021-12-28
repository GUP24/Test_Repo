Create Procedure stage.sp_TCS_JobLogic_Sykes_T01 (	@intClientID as int,
													@intJobID as int,
													@intSystemID as int,
													@intJobRunLogID as int,
													@intTestMode as int,
													@intAuditMode as int,
													@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Sykes


	Inputs : ClientID
	JobID: 5552
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin 13-DEc-2019

	History :

	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varSPName varchar(50)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @CustomerNumber int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22014
	SET @intJobID = 7121
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varSPName = OBJECT_NAME(@@PROCID)
	Begin Try

		/*****************************************************************************
		Get Customer Number from Employer Table
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from mapEmployers'


		Select @CustomerNumber = SourceExternalID From mapEmployers Where mapEmployersID = @intClientID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*****************************************************************************
		Mapping: DataIOTCSHeader
		******************************************************************************/
		Set @varLogMsg = 'Mapping: DataIOTCSHeader'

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
		Select
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'01',
			Replace ((Convert (varchar(26), GetDate() , 121) + '000'),' ', '-'),
			@CustomerNumber,
			'Sykes Enterprises, Incorporated',
			'1'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/********************************************************************************************
		Mapping: DataIOTCSDemo
		********************************************************************************************/
		Set @varLogMsg = 'Mapping: DataIOTCSDemo'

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
			OriginalHireDate)
		Select Distinct
			getdate(),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'02',																																-- RecordType
			@CustomerNumber,																													-- CustomerNumber
			D.Field2,																															-- EmployeeID
			'EEID',																																-- EmployeeIDType
			Upper(D.Field4),																													-- EmployeeFirstName
			Upper(D.Field5),																													-- EmployeeMiddleName
			Upper(D.Field3),																													-- EmployeeLastName
			D.Field6,																															-- StreetAddress1
			D.Field7,																															-- StreetAddress2
			Null,																																-- StreetAddress3
			D.Field8,																															-- City
			Upper (D.Field9),																													-- ResidenceStateProvince
			Left (D.Field10,5),																													-- PostalCode
			Case D.Field11 When '001' Then 'US' End,																							-- CountryCode
			D.Field27,																															-- WorkStateProvince
			Convert (Varchar,Cast (Stuff (stuff(D.Field14,5,0,'/'),8,0,'/')As DateTime),101),													-- DateofBirth
			D.Field17,																															-- Gender
			Case D.Field16
				When 'D' Then 'DIV'
				When 'M' Then 'MAR'
				When 'I' Then 'SGL'
				When 'W' Then 'WID'
				Else 'UNK'
			End,																																-- MaritalStatus
			D.Field36,																															-- Occupation
			Convert (Varchar,Cast (Stuff (stuff(D.Field20,5,0,'/'),8,0,'/')As DateTime),101),													-- HireDate
			Case
				When D.Field18 = 'T' Then Convert (Varchar,Cast (Stuff (stuff(D.Field19,5,0,'/'),8,0,'/')As DateTime),101)
			End,																																-- EmploymentTerminationDate
			'ACT',																																-- EmploymentStatus
			Right ('00000' + IsNull (D.Field92,'00000'),5),																						-- WeeklyScheduledWorkHours
			Convert (Varchar,Cast (Stuff (stuff(D.Field24,5,0,'/'),8,0,'/')As DateTime),101),													-- DateofLastSalaryChange
			'N',																																-- AccommodatesRestrictions
			'000000',																															-- SickPayHours
			Field1,																																-- EmployeeTaxpayerID
			Convert (Varchar,Cast (Stuff (stuff(D.Field22,5,0,'/'),8,0,'/')As DateTime),101)													-- OriginalHireDate
		From DataIOGeneric_1 D
		Where	D.mapJobID = @intJobID
			And Not (	D.Field18 = 'T'
					And DateDiff (dd,Stuff (stuff(D.Field19,5,0,'/'),8,0,'/'), GetDATE()) > 60)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mapping: DataIOTCSCoverage
		******************************************************************/
		Set @varLogMsg = 'Mapping: DataIOTCSCoverage'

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
			EmployeePostTaxContribution)
		Select Distinct
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'03',
			@CustomerNumber,													-- CustomerNumber
			D.Field2,															-- EmployeeID
			Cov.Field2,															-- Product
			Cov.Field3,															-- Policy
			Coalesce (Div.Field4,DivGen.Field4,'0999'),							-- Division
			Cov.Field4,															-- PolicyEligibilityGroupClass
			Cov.Field5,															-- Choice
			Convert (Varchar,Cast (dbo.mapMaxDate('1/1/2020', DM.Field10) As DateTime),101),	-- EffectiveDateofEmployeeCoverage
			DM.Field11,															-- CoverageTerminationDate
			Format (Round (Case Cov.Field2
				When '0031' Then Cast (DM.Field12 As Money) / 52.0
				When '0469' Then Cast (DM.Field12 As Money) / 52.0
				When '0192' Then Cast (DM.Field13 As Money) / 52.0
				When '0038' Then Cast (DM.Field12 As Money) / 12.0
				When '0195' Then Cast (DM.Field13 As Money) / 12.0
				When '822' Then 0.0
				When '008' Then 0.0
			End,2)*100,'00000000'),												-- Earnings
			Case Cov.Field2
				When '0031' Then 'WK'
				When '0469' Then 'WK'
				When '0192' Then 'WK'
				When '0038' Then 'MO'
				When '0195' Then 'MO'
				When '822' Then 'WK'
				When '008' Then 'WK'
			End,																-- EarningsPeriod
			Cov.Field6
		From DataIOGeneric_1 D
		Inner Join DataIOGeneric DM
			On	DM.mapJobId = D.mapJobID
			And	DM.Field2 = D.Field2
		Inner Join mapJobDataConfig Cov
			On	Cov.mapJobId = D.mapJobId
			And	Cov.mapJobDataConfigDetailId = 306
			And Cov.Field1 = DM.Field8
		Left Join mapJobDataConfig Div
			On	Div.mapJobId = D.mapJobId
			And	Div.mapJobDataConfigDetailId = 307
			And Div.ActiveConfiguration = 1
			And Div.Field1 = D.Field44
			And Div.Field2 = D.Field79
		Left Join mapJobDataConfig DivGen
			On	DivGen.mapJobId = D.mapJobId
			And	DivGen.mapJobDataConfigDetailId = 307
			And DivGen.ActiveConfiguration = 1
			And DivGen.Field1 = D.Field44
			And DivGen.Field2 Is Null
			And Div.Field1 Is Null
		Where D.mapJobID = @intJobID
			And Not (	D.Field18 = 'T'
					And DateDiff (dd,Stuff (stuff(D.Field19,5,0,'/'),8,0,'/'), GetDATE()) > 60)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mapping: DataIOTCSCoverage NY DBL
		******************************************************************/
		Set @varLogMsg = 'Mapping: DataIOTCSCoverage NY DBL'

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
			EmployeePostTaxContribution)
		Select Distinct
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'03',
			@CustomerNumber,													-- CustomerNumber
			D.Field2,															-- EmployeeID
			'0008',																-- Product
			'00912800',															-- Policy
			'0001',																-- Division
			'001',																-- PolicyEligibilityGroupClass
			'01',																-- Choice
			Convert (Varchar,dbo.mapMaxDate ('2020/01/01',Cast (Stuff (stuff(D.Field20,5,0,'/'),8,0,'/')As DateTime)),101),		-- EffectiveDateofEmployeeCoverage
			Case
				When D.Field18 = 'T' Then Convert (Varchar,Cast (Stuff (stuff(D.Field19,5,0,'/'),8,0,'/')As DateTime),101)
			End,																-- CoverageTerminationDate
			Format (Cast (D.Field75 As Int),'00000000'),						-- Earnings
			'WK',																-- EarningsPeriod
			'000000'
		From DataIOGeneric_1 D
		Where D.mapJobID = @intJobID
			And D.Field27 = 'NY'
			And Not (	D.Field18 = 'T'
					And DateDiff (dd,Stuff (stuff(D.Field19,5,0,'/'),8,0,'/'), GetDATE()) > 60)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/********************************************************************************************
		Dynamic Mapping: DataIOTCSFMLA1
		********************************************************************************************/
		Set @varLogMsg = 'Dynamic Mapping: DataIOTCSFMLA1'

		Insert Into DataIOTCSFMLA1 (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			CustomerNumber,
			EmployeeID,
			EmployeeHomePhone,
			EmployeeHomeEmail,
			EmployeeWorkEmail)
		Select Distinct
			getdate(),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'05',																			-- RecordType
			@CustomerNumber,																-- CustomerNumber
			D.Field2,																		-- EmployeeID
			IsNull (D.Field15,'9999999999'),												-- EmployeeHomePhone
			D.Field60,																		-- EmployeeHomeEmail
			D.Field35																		-- EmployeeWorkEmail
		From DataIOGeneric_1 D
		Where D.mapJobID = @intJobID
			And Not (	D.Field18 = 'T'
					And DateDiff (dd,Stuff (stuff(D.Field19,5,0,'/'),8,0,'/'), GetDATE()) > 60)


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/********************************************************************************************
		Dynamic Mapping: DataIOTCSFMLA2
		********************************************************************************************/
		Set @varLogMsg = 'Create FMLA2 record'

		Insert Into DataIOTCSFMLA2 (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			CustomerNumber,
			EmployeeID,
			EmployeeWorkMailStreetAddress3,
			EmployeeWorkCity,
			EmployeeWorkPostalCode,
			ManagerFirstName,
			ManagerMiddleName,
			ManagerLastName,
			ManagerEmail,
			ManagerPhone,
			HoursWorkedInPast12Months,
			SalaryorHourlyWageIndicator,
			WorkOnSunday,
			WorkOnMonday,
			WorkOnTuesday,
			WorkOnWednesday,
			WorkOnThursday,
			WorkOnFriday,
			WorkOnSaturday,
			DoDaysOffChangeDuringLeave,
			EmployeeJobTitle,
			OfficeName,
			ReportingGroup,
			KeyEmployee)
		Select Distinct
			getdate(),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'06',													-- RecordTYpe
			@CustomerNumber,										-- CustomerNumber
			D.Field2,												-- EmployeeID
			Null,													-- EmployeeWorkMailStreetAddress3
			Null,													-- EmployeeWorkCity
			Null,													-- EmployeeWorkPostalCode
			D.Field49,												-- ManagerFirstName
			Null,													-- ManagerMiddleName
			D.Field48,												-- ManagerLastName
			D.Field50,												-- ManagerEmail
			Null,													-- ManagerPhone
			Right ('000000' + D.Field84,6),							-- HoursWorkedInPast12Months
			Case D.Field39
				When 'E' Then 'S'
				When 'N' Then 'H'
			End,													-- SalaryorHourlyWageIndicator
			'N',													-- WorkOnSunday
			'N',													-- WorkOnMonday
			'N',													-- WorkOnTuesday
			'N',													-- WorkOnWednesday
			'N',													-- WorkOnThursday
			'N',													-- WorkOnFriday
			'N',													-- WorkOnSaturday
			'Y',													-- DoDaysOffChangeDuringLeave
			D.Field36,												-- EmployeeJobTitle
			'Sykes',												-- OfficeName
			IsNull (C.Field3,'009999'),								-- ReportingGroup
			Null													-- KeyEmployee
		From DataIOGeneric_1 D
		Left Join mapJobDataConfig C
			On	C.mapJobId = D.mapJobId
			And	C.mapJobDataConfigDetailId = 307
			And C.ActiveConfiguration = 1
			And C.Field1 = D.Field44
			And IsNull (C.Field2,'') = IsNull (D.Field79,'')
		Where D.mapJobID = @intJobID
			And Not (	D.Field18 = 'T'
					And DateDiff (dd,Stuff (stuff(D.Field19,5,0,'/'),8,0,'/'), GetDATE()) > 60)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*****************************************************************************
		Mapping: DataIOTCSTrailer
		******************************************************************************/
		Set @varLogMsg = 'Mapping: DataIOTCSTrailer'

		Insert Into DataIOTCSTrailer (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			CustomerNumber)
		Select
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'99',
			@CustomerNumber

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)

		Exec sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch

		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varLogMsg =	Case @intError
								When 10 Then 'Error at ' + @varLogMsg
								Else 'General Error at #' + Cast(@intError as varchar)
							End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0, 0
		RaisError (@varLogMsg, 16, 1)

	End Catch

End
Go

Exec dba.stagetodbo
Go
