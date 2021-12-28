Create Procedure stage.sp_TCS_JobLogic_IndianaFarmBureau_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Indiana Farm Bureau


	Inputs : ClientID
	JobID:	7863
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			4/15/2021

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

	SET @intClientID = 22289
	SET @intJobID = 7863
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_IndianaFarmBureau_T01'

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
			'Indiana Farm Bureau Insurance',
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
			,C.Field4				-- EmployeeID
			,'EEID '				-- EmployeeIDType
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
			,C.Field17				-- Gender
			, 'UNK' --C.Field24				-- MaritalStatus
			,C.Field18				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field19) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field19) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field19) AS varchar(4)),4)
			--,C.Field20				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field21) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field21) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field21) AS varchar(4)),4)
			--,C.Field22				-- EmploymentTerminationDate
			,C.Field22				-- EmploymentStatus
			,Case
		When Field23 IS NULL THEN '00000'
		When Field23 not like '%.%' Then Right('00000' + Field23 + '00',5)
		Else Right(Replace('00000' + Field23,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field40) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field40) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field40) AS varchar(4)),4)
			--,C.Field49				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' 				-- SickPayHours
			,Replace(Field3,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field21				-- OriginalHireDate
			, NULL				-- EmployeeTobaccoUse
			, NULL				-- SpouseDateofBirth
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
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
		,C.Field4				-- EmployeeID
		,C.Field25				-- EmployeeHomePhone
		
	From DataIOGeneric_1 C INNER JOIN mapEmployers me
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
			,'000000'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'Y'
			,C.Field18
			,'Indiana Farm Bureau Insurance'
			,CASE WHEN C.Field38 is NULL THEN NULL ELSE Right('000000' + C.Field38,6) END
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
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
		EmployeePostTaxContribution
		)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field4,						-- EmployeeID
		Right('000' + C.Field42,4),				-- Product,
 		Right('00' + C.Field43,8),				-- Policy,
		Right('000' + C.Field44,4),				-- Division
		Right('00' + C.Field45,3),				-- PolicyEligibilityGroupClass,
		'01',							-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field46) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field46) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field46) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field47) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field47) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field47) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field48 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field49,						-- EarningsPeriod,
		Left(C.Field50 + '000000',6)				-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field42 IS NOT NULL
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
		EmployeePostTaxContribution
		)

	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		me.SourceExternalID,
		C.Field4,						-- EmployeeID
		Right('000' + C.Field51,4),				-- Product,
 		Right('00' + C.Field52,8),				-- Policy,
		Right('000' + C.Field53,4),				-- Division
		Right('00' + C.Field54,3),				-- PolicyEligibilityGroupClass,
		'01',				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field55) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field55) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field55) AS varchar(4)),4),
							-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field56) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field56) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field56) AS varchar(4)),4),
							-- CoverageTerminationDate,
		Right(Replace('000000' + (cast(cast(Field57 as decimal(8,2)) as varchar(10))),'.',''),8),	-- Earnings,
		C.Field58,						-- EarningsPeriod,
		Left(C.Field59 + '000000',6)				-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field51 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	UPDATE FMLA2 Records for Hours worked
	******************************************************************************/

	Set @varLogMsg = 'Update FMLA2 - Hrs worked'

	Update FMLA2
		Set 
			ManagerFirstName = G.Field4,
			ManagerLastName = G.Field5,
			ManagerEmail = G.Field6,
			HoursWorkedInPast12Months = G.Field7
		
		From DataIOTCSFMLA2 FMLA2
			INNER JOIN DataIOTCSDemo demo
				ON demo.mapJobID = FMLA2.mapJobID
				AND demo.EmployeeID = FMLA2.EmployeeID
			INNER JOIN DataIOGeneric G
				ON G.mapJobID = FMLA2.mapJobID
				AND G.Field1 = demo.EmployeeTaxpayerID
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
