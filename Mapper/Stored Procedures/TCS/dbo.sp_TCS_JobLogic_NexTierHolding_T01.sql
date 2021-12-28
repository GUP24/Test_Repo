Create Procedure stage.sp_TCS_JobLogic_NexTierHolding_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Nextier Holding


	Inputs : ClientID
	JobID:	7663
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/06/2020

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

	SET @intClientID = 22249
	SET @intJobID = 7663
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_NexTierHolding_T01'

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
			'NexTier Holding Co.',
			'1')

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
			,EmployeeTobaccoUse
			,SpouseDateofBirth
		)
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'02'					-- RecordType
			,me.SourceExternalID			-- CustomerNumber
			,C.Field3				-- EmployeeID
			,'SSN  '				-- EmployeeIDType
			,UPPER(Field6)				-- EmployeeFirstName
			,UPPER(Field7)				-- EmployeeMiddleName
			,Upper(Field8)				-- EmployeeLastName
			,C.Field9				-- StreetAddress1
			,C.Field10				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field11				-- City
			,C.Field12				-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field13) < 5 THEN RIGHT('00000' + C.Field13,5) ELSE C.Field13 END	-- PostalCode
			,C.Field14				-- CountryCode
			,C.Field15				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field16) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field16) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field16) AS varchar(4)),4)
			  					-- DateofBirth
			,C.Field18				-- Gender
			, 'UNK' --C.Field24				-- MaritalStatus
			,C.Field20				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field21) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field21) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field21) AS varchar(4)),4)
			--,C.Field20				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field23) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field23) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field23) AS varchar(4)),4)
			--,C.Field22				-- EmploymentTerminationDate
			,C.Field24				-- EmploymentStatus
			,Case
		When Field25 IS NULL THEN '00000'
		When Field25 not like '%.%' Then Right('00000' + Field25 + '00',5)
		Else Right(Replace('00000' + Field25,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field47) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field47) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field47) AS varchar(4)),4)
			--,C.Field49				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' 				-- SickPayHours
			,Replace(Field3,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field22) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field22) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field22) AS varchar(4)),4)
			--,C.Field21				-- OriginalHireDate
			, C.Field19				-- EmployeeTobaccoUse
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field17) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field17) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field17) AS varchar(4)),4)
			--				-- SpouseDateofBirth
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		And   C.Field1 <> 'PARTNERCASE_ID'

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
	)
	 
	SELECT DISTINCT 
		 getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'05'
		,me.SourceExternalID			-- CustomerNumber
		,C.Field3				-- EmployeeID
		,C.Field26				-- EmployeeHomePhone
		
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
	Where MapJobID = @intJobID
		 And C.Field1 <> 'PARTNERCASE_ID'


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
--			,ManagerFirstName
--			,ManagerLastName
--			,ManagerEmail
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
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'06'
			,me.SourceExternalID
			,C.Field4
--			,C.Field28
--			,C.Field29
--			,C.Field30
			,NULL
			,'H'
			,C.Field32
			,C.Field33
			,C.Field34
			,C.Field35
			,C.Field36
			,C.Field37
			,C.Field38
			,'Y'
			,C.Field20
			,C.Field39
			,CASE WHEN C.Field45 is NULL THEN NULL ELSE Right('000000' + C.Field45,6) END
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field1 <> 'PARTNERCASE_ID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 1
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 1'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field49,4),				-- Product,
 		Right('00' + C.Field50,8),				-- Policy,
		Right('000' + C.Field51,4),				-- Division
		Right('00' + C.Field52,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field53,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field54) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field54) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field54) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field55) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field55) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field55) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field56 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field57,						-- EarningsPeriod,
		Left(C.Field58 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field60 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field61) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field61) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field61) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field62) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field62) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field62) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field63) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field63) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field63) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field64) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field64) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field64) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field49 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 2
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 2'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field65,4),				-- Product,
 		Right('00' + C.Field66,8),				-- Policy,
		Right('000' + C.Field67,4),				-- Division
		Right('00' + C.Field68,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field69,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field70) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field70) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field70) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field71) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field71) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field71) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field72 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field73,						-- EarningsPeriod,
		Left(C.Field74 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field76 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field77) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field77) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field77) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field78) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field78) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field78) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field79) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field79) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field79) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field80) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field80) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field80) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field65 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 3
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 3'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field81,4),				-- Product,
 		Right('00' + C.Field82,8),				-- Policy,
		Right('000' + C.Field83,4),				-- Division
		Right('00' + C.Field84,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field85,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field86) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field86) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field86) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field87) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field87) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field87) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field88 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field89,						-- EarningsPeriod,
		Left(C.Field90 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field92 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field93) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field93) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field93) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field94) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field94) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field94) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field95) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field95) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field95) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field96) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field96) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field96) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field81 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 4
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 4'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field97,4),				-- Product,
 		Right('00' + C.Field98,8),				-- Policy,
		Right('000' + C.Field99,4),				-- Division
		Right('00' + C.Field100,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field101,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field102) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field102) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field102) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field103) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field103) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field103) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field104 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field105,						-- EarningsPeriod,
		Left(C.Field106 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field108 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field109) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field109) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field109) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field110) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field110) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field110) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field111) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field111) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field111) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field112) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field112) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field112) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field97 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 5
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 5'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field113,4),				-- Product,
 		Right('00' + C.Field114,8),				-- Policy,
		Right('000' + C.Field115,4),				-- Division
		Right('00' + C.Field116,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field117,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field118) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field118) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field118) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field119) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field119) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field119) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field120 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field121,						-- EarningsPeriod,
		Left(C.Field122 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field124 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field125) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field125) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field125) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field126) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field126) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field126) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field127) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field127) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field127) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field128) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field128) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field128) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field113 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 6
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 6'
		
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
		EmployeeBenefitAmount,
		SpouseIndicator,
		SpouseEffectiveDateofCoverage,
		SpouseTerminationDate,
		ChildEffectiveDateofCoverage,
		ChildTerminationDate,
		AlternateClaimsReportingDivision)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field3,						-- EmployeeID
		Right('000' + C.Field129,4),				-- Product,
 		Right('00' + C.Field130,8),				-- Policy,
		Right('000' + C.Field131,4),				-- Division
		Right('00' + C.Field132,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field133,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field134) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field134) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field134) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field135) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field135) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field135) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field136 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field137,						-- EarningsPeriod,
		Left(C.Field138 + '000000',6),				-- EmployeePostTaxContribution,
		NULL,							-- EmployeeBenefitAmount,
		CASE C.Field140 WHEN 'Y' THEN 'Y' ELSE 'N' END,		-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field141) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field141) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field141) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field142) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field142) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field142) AS varchar(4)),4), -- SpouseTerminationDate

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field143) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field143) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field143) AS varchar(4)),4),	-- ChildEffectiveDateofCoverage

		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field144) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field144) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field144) AS varchar(4)),4), --ChildTerminationDate
		NULL
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field129 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	UPDATE Coverage Records for Benefit Amount and Effective Date of Employee Coverage
	******************************************************************************/

	Set @varLogMsg = 'Update Coverage - Benefit Amount'

	Update COV
		Set EmployeeBenefitAmount = 
			CASE Choice 
				WHEN '01' THEN '0001000000'
				WHEN '02' THEN '0002000000'
				WHEN '03' THEN '0003000000'
			END
		From DataIOTCSCoverage COV
	Where COV.mapJobID = @intJobID
		and COV.Product IN ('0822')
		and COV.mapDirectionFlag = 0

	Update COV
		Set EffectiveDateofEmployeeCoverage = '01/01/2021'
		From DataIOTCSCoverage COV
	Where COV.mapJobID = @intJobID
		and COV.mapDirectionFlag = 0
		and CAST(EffectiveDateofEmployeeCoverage as date) < CAST('01/01/2021' as date)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/*****************************************************************************
	UPDATE FMLA2 Records for Hours worked
	******************************************************************************/

	Set @varLogMsg = 'Update FMLA2 - Hrs worked'

	Update FMLA2
		Set HoursWorkedInPast12Months = G.Field6
		From DataIOTCSFMLA2 FMLA2
			INNER JOIN DataIOGeneric G
				ON G.mapJobID = FMLA2.mapJobID
				AND G.Field1 = FMLA2.EmployeeID
	Where FMLA2.mapJobID = @intJobID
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
