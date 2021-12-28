Create Procedure stage.sp_TCS_JobLogic_CSVConversion (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for TKC Holdings


	Inputs : ClientID
	JobID:	5552
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			5/25/2019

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_CSVConversion'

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
		Set @varLogMsg = 'Create TCS Header Record'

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
		SELECT  DISTINCT 
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5
		From DataIOGeneric_300
		Where MapJobID = @intJobID
		And   Field1 in ('1','01')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
		Set @varLogMsg = 'Create Demographic record'

		 
		INSERT INTO DataIOTCSDemo
		(
			 mapDataChangeDate
			,mapJobID
			,mapJobRunLogID
			,mapDirectionFlag
			,mapSystemID
			,mapClientID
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
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1					-- RecordType
			,Field2					-- CustomerNumber
			,Field3					-- EmployeeID
			,Field4					-- EmployeeIDType
			,UPPER(Field5)				-- EmployeeFirstName
			,UPPER(Field6)				-- EmployeeMiddleName
			,Upper(Field7)				-- EmployeeLastName
			,Field8					-- StreetAddress1
			,Field9					-- StreetAddress2
			,Field10				-- StreetAddress3
			,Field11				-- City
			,Field12				-- ResidenceStateProvince
			,Field13				-- PostalCode
			,Field14				-- CountryCode
			,Field15				-- WorkStateProvince
			,Field16				-- DateofBirth
			,Field17				-- Gender
			,Field18				-- MaritalStatus
			,Field19				-- Occupation
			,Field20				-- HireDate
			,Field21				-- EmploymentTerminationDate
			,Field22				-- EmploymentStatus
			,Field23				-- WeeklyScheduledWorkHours
			,Field24				-- DateofLastSalaryChange
			,Field25				-- AccommodatesRestrictions
			,Field26				-- SickPayHours
			,Field27				-- EmployeeTaxpayerID
			,Field28				-- OriginalHireDate
		From DataIOGeneric_300
		Where MapJobID = @intJobID
		And   Field1 in ('2','02')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage Records'
		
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

		Select Distinct
			GetDate ()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1									-- RecordType
			,Field2									-- CustomerNumber
			,Field3									-- EmployeeID
			,RIGHT('0000'+Field4,4)					-- Product
			,RIGHT('00000000'+Field5,8)				-- Policy
			,RIGHT('0000'+Field6,4)					-- Division
			,RIGHT('000'+Field7,3)					-- PolicyEligibilityGroupClass
			,RIGHT('00'+Field8,2)					-- Choice
			,Field9									-- EffectiveDateofEmployeeCoverage
			,Field10								-- CoverageTerminationDate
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

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Dynamic Mapping: DataOutTCSDeduction
	******************************************************************/
			
	Set @varLogMsg = 'Create Deduction Records'
		
		Insert Into DataIOTCSDeduction (
			 mapDataChangeDate
			,mapJobID
			,mapJobRunLogID
			,mapDirectionFlag
			,mapSystemID
			,mapClientID
			,RecordType
			,CustomerNumber
			,EmployeeID
			,DeductionType1
			,DeductionAmount1
			,DeductionPeriod1
			,DeductionType2
			,DeductionAmount2
			,DeductionPeriod2
			,DeductionType3
			,DeductionAmount3
			,DeductionPeriod3
			,DeductionType4
			,DeductionAmount4
			,DeductionPeriod4
			,DeductionType5
			,DeductionAmount5
			,DeductionPeriod5
			,DeductionType6
			,DeductionAmount6
			,DeductionPeriod6
			,DeductionType7
			,DeductionAmount7
			,DeductionPeriod7
			,DeductionType8
			,DeductionAmount8
			,DeductionPeriod8
			,Filler28)
		Select Distinct
			GetDate ()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1				-- RecordType		
			,Field2				-- CustomerNumber		
			,Field3				-- EmployeeID		
			,Field4				-- DeductionType1		
			,Field5				-- DeductionAmount1		
			,Field6				-- DeductionPeriod1		
			,Field7				-- DeductionType2		
			,Field8				-- DeductionAmount2		
			,Field9				-- DeductionPeriod2		
			,Field10			-- DeductionType3		
			,Field11			-- DeductionAmount3		
			,Field12			-- DeductionPeriod3		
			,Field13			-- DeductionType4		
			,Field14			-- DeductionAmount4		
			,Field15			-- DeductionPeriod4		
			,Field16			-- DeductionType5		
			,Field17			-- DeductionAmount5		
			,Field18			-- DeductionPeriod5		
			,Field19			-- DeductionType6		
			,Field20			-- DeductionAmount6		
			,Field21			-- DeductionPeriod6		
			,Field22			-- DeductionType7		
			,Field23			-- DeductionAmount7		
			,Field24			-- DeductionPeriod7		
			,Field25			-- DeductionType8		
			,Field26			-- DeductionAmount8		
			,Field27			-- DeductionPeriod8		
			,Field28			-- Filler28		
		From DataIOGeneric_300
		Where MapJobID = @intJobID
		And   Field1 in ('4','04')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA1
	********************************************************************************************/
		Set @varLogMsg = 'Create FMLA1 record'
	 
		INSERT INTO DataIOTCSFMLA1
		(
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

		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1					-- RecordType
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

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
		Set @varLogMsg = 'Create FMLA2 record'

		INSERT INTO DataIOTCSFMLA2
		(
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
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1						-- RecordType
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

	/*****************************************************************************
	Dynamic Mapping: DataOutTCSTrailer
	******************************************************************************/
		Set @varLogMsg = 'Create Trailer record'


		Insert Into DataIOTCSTrailer (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			CustomerNumber,
			TotalIndividualBasicDataRecords,
			TotalCoverageRecords,
			TotalPaymentDeductionRecords,
			TotalFMLA1DataRecords,
			TotalFMLA2DataRecords,
			Filler8)

		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,Field1					-- RecordType
			,Field2					-- CustomerNumber
			,Field3					-- TotalIndividualBasicDataRecords
			,Field4					-- TotalCoverageRecords
			,Field5					-- TotalPaymentDeductionRecords
			,Field6					-- TotalFMLA1DataRecords
			,Field7					-- TotalFMLA2DataRecords
			,Field8					-- Filler8
		From DataIOGeneric_300
		Where MapJobID = @intJobID
		And   Field1 in ('99')
			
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
