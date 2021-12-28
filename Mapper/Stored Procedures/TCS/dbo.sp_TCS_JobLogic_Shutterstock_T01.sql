Create Procedure stage.sp_TCS_JobLogic_Shutterstock_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Shutterstock


	Inputs : ClientID
	JobID:	6735
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/01/2017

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

	SET @intClientID = 22230
	SET @intJobID = 6735
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Shutterstock_T01'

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
			'Shutterstock',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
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
			,'02'					-- RecordType
			,me.SourceExternalID			-- CustomerNumber
			,C.Field3				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(Field5)				-- EmployeeFirstName
			,UPPER(Field6)				-- EmployeeMiddleName
			,Upper(Field7)				-- EmployeeLastName
			,C.Field8				-- StreetAddress1
			,C.Field9				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field10				-- City
			,C.Field11				-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field12) < 5 THEN RIGHT('00000' + C.Field12,5) ELSE C.Field12 END	-- PostalCode
			,'US'					-- CountryCode
			,C.Field13				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field14) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field14) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field14) AS varchar(4)),4)
			--,C.Field15				-- DateofBirth
			,C.Field15				-- Gender
			,'UNK'					-- MaritalStatus
			,C.Field16				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field17) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field17) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field17) AS varchar(4)),4)
			--,C.Field18				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field19) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field19) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field19) AS varchar(4)),4)
			--,C.Field19				-- EmploymentTerminationDate
			,C.Field20				-- EmploymentStatus
			,Case
		When Field21 IS NULL THEN '00000'
		When Field21 not like '%.%' Then Right('00000' + Field21 + '00',5)
		Else Right(Replace('00000' + Field21,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field31) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field31) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field31) AS varchar(4)),4)
			--,C.Field31				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' 				-- SickPayHours
			,Replace(Field2,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field18) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field18) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field18) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		And   C.Field1 <> 'UNUM Customer Number'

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
		,EmployeeHomeEmail
		,EmployeeWorkEmail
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
		,C.Field22				-- EmployeeHomePhone
		,C.Field27				-- EmployeeHomeEmail
		,C.Field26				-- EmployeeWorkEmail
	From DataIOGeneric C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
	Where MapJobID = @intJobID
		And   C.Field1 <> 'UNUM Customer Number'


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
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'06'
			,me.SourceExternalID
			,C.Field3		-- EmployeeID
			,C.Field23		-- ManagerFirstName
			,C.Field24		-- ManagerLastName
			,C.Field25		-- ManagerEmail
			,Right(Replace('000000' + (C.Field28),'.',''),6)		-- HoursWorkedInPast12Months
			,C.Field32		-- SalaryorHourlyWageIndicator
			,'N'			-- WorkOnSunday
			,'N'			-- WorkOnMonday
			,'N'			-- WorkOnTuesday
			,'N'			-- WorkOnWednesday
			,'N'			-- WorkOnThursday
			,'N'			-- WorkOnFriday
			,'N'			-- WorkOnSaturday
			,'Y'			-- DoDaysOffChangeDuringLeave
			,C.Field16		-- EmployeeJobTitle
			,C.Field29		-- OfficeName
			,C.Field30 		-- ReportingGroup
		From DataIOGeneric C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID

		Where MapJobID = @intJobID
		And   C.Field1 <> 'UNUM Customer Number'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create DBL Coverage record
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - Product 008 DBL'
		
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
		me.SourceExternalID,
		C.Field3,							-- EmployeeID
		Right('000' + C.Field33,4),					-- Product,
 		Right('000' + C.Field34,8),					-- Policy,
		Right('000' + C.Field35,4),					-- Division
		Right('00' + C.Field36,3),					-- PolicyEligibilityGroupClass,
		'01',								-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field37) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field37) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field37) AS varchar(4)),4),
										-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field38) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field38) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field38) AS varchar(4)),4),
										-- CoverageTerminationDate,
		Right(Replace('000000' + (Field39) + '00','.',''),8),		-- Earnings,
		C.Field40,							-- EarningsPeriod,
		Right(Replace('000000' + (Field41) + '0','.',''),6)		-- EmployeePostTaxContribution,

	From DataIOGeneric C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
	Where MapJobID = @intJobID
		And C.Field1 <> 'UNUM Customer Number'
	   	AND C.Field33 IS NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD LTD Coverage record
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - Product STD LTD'
		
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
		me.SourceExternalID,
		C.Field3,							-- EmployeeID
		CASE
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '$10,000 per Month (Employer Paid Core)'  	THEN '0038'
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '0038'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '$2,000 per Week (Employer Paid Core)'  	THEN '0031'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '0031'
		END,		-- Product
		CASE
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '$10,000 per Month (Employer Paid Core)'  	THEN '00850035'
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '00850035'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '$2,000 per Week (Employer Paid Core)'  	THEN '00850035'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '00850035'
		END,		-- Policy
		CASE
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '$10,000 per Month (Employer Paid Core)'  	THEN '0001'
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '0001'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '$2,000 per Week (Employer Paid Core)'  	THEN '0001'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '0001'
		END,		-- Division
		CASE
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '$10,000 per Month (Employer Paid Core)'  	THEN '001'
			WHEN C1.Field10 = 'LTD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '002'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '$2,000 per Week (Employer Paid Core)'  	THEN '001'
			WHEN C1.Field10 = 'STD' AND C1.Field11 = '60% of Pay (Employer Paid Core)'  		THEN '002'
		END,		-- PolicyEligibilityGroupClass
/*
		Right('000' + C.Field33,4),					-- Product,
 		Right('000' + C.Field34,8),					-- Policy,
		Right('000' + C.Field35,4),					-- Division
		Right('00' + C.Field36,3),					-- PolicyEligibilityGroupClass,
*/
		'01',								-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C1.Field13) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C1.Field13) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C1.Field13) AS varchar(4)),4),
										-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C1.Field14) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C1.Field14) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C1.Field14) AS varchar(4)),4),
										-- CoverageTerminationDate,
		CASE
			WHEN C1.Field10 = 'LTD' AND len(C1.Field15) > 3 THEN Right('000000' + (cast(C1.Field15/12 as varchar)),8)
			WHEN C1.Field10 = 'STD' AND len(C1.Field15) > 3 THEN Right('000000' + (cast(C1.Field15/52 as varchar)),8)
			ELSE Right('000000' + (cast(C1.Field15 as varchar)),8)
		END,		-- Earnings
		CASE
			WHEN C1.Field10 = 'LTD' THEN 'MO'
			WHEN C1.Field10 = 'STD' THEN 'WK'
		END,		-- EarningsPeriod
		'000000'					-- EmployeePostTaxContribution,

	From DataIOGeneric C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric_1 C1
		ON C.mapClientID = C1.mapClientID	
		AND C.mapJobID = C1.mapJobID
		AND C.Field3 = C1.Field2
		Where C.MapJobID = @intJobID
		And C.Field1 <> 'UNUM Customer Number'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	********************************************************************************************/
	Set @varLogMsg = 'Update Coverage record - Effective Date'

	UPDATE c
	SET EffectiveDateofEmployeeCoverage = 
			CASE 
				WHEN CAST(c.EffectiveDateofEmployeeCoverage as DATE) < '01/01/2019' THEN '01/01/2019' 
				ELSE c.EffectiveDateofEmployeeCoverage 
			END
	FROM DataIOTCSCoverage c
	where c.mapJobID = @intJobID
	AND c.mapErrorCode IS NULL
	AND c.Product IN ('0031','0038')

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
