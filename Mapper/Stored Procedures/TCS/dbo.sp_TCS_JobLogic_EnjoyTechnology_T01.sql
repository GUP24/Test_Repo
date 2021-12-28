Create Procedure stage.sp_TCS_JobLogic_EnjoyTechnology_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Enjoy Technology


	Inputs : ClientID
	JobID:	6851
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			8/16/2019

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

	SET @intClientID = 22237
	SET @intJobID = 6851
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_EnjoyTechnology_T01'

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
	Delete Header Row from Generic table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'
	
	DELETE from DataIOGeneric 
	WHERE mapjobid = @intJobID and field1 = 'EE_ID'

	DELETE from DataIOGeneric_1 
	WHERE mapjobid = @intJobID and field1 = 'PARTNERCASE_ID'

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
			'Enjoy Technology',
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
			,D.Field4				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(C.Field6)				-- EmployeeFirstName
			,UPPER(C.Field7)				-- EmployeeMiddleName
			,Upper(C.Field8)				-- EmployeeLastName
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
			--,C.Field15				-- DateofBirth
			,C.Field17				-- Gender
			,'UNK'					-- MaritalStatus
			,C.Field19				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field18				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field22) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field22) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field22) AS varchar(4)),4)
			--,C.Field20				-- EmploymentTerminationDate
			,C.Field23				-- EmploymentStatus
			,Case
		When C.Field24 IS NULL THEN '00000'
		When C.Field24 not like '%.%' Then Right('00000' + C.Field24 + '00',5)
		Else Right(Replace('00000' + C.Field24,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,substring(c.field49,1,2) + '/' + substring(c.field49,3,2) + '/' + substring(c.field49,5,4)
			--,C.Field26				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' --C.Field26 				-- SickPayHours
			,Replace(C.Field3,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, D.Field5) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, D.Field5) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, D.Field5) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1

		Where C.MapJobID = @intJobID
		And   C.Field29 IS NULL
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
		,d.Field4				-- EmployeeID
		,'9999999999'				-- EmployeeHomePhone
	From DataIOGeneric_1 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1
	Where C.MapJobID = @intJobID
		 AND C.Field29 IS NULL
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
			,D.Field4				-- EmployeeID
			,D.Field6				-- ManagerFirstName
			,D.Field7				-- ManagerLastName
			,D.Field8				-- ManagerEmail
			,'125000'				-- HoursWorkedInPast12Months
			,'H'					-- SalaryorHourlyWageIndicator
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'Y'					-- DoDaysOffChangeDuringLeave
			,C.Field19					-- EmployeeJobTitle
			,D.Field10				-- OfficeName
			,CASE WHEN D.Field9 is NULL THEN '099999' ELSE Right('000000' + D.Field9,6) END  -- ReportingGroup
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1
		Where C.MapJobID = @intJobID
		 AND C.Field29 IS NULL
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
		D.Field4,						-- EmployeeID
		Right('000' + C.Field51,4),				-- Product,
 		Right('000' + C.Field52,8),				-- Policy,
		Right('000' + D.Field9,4),				-- Division
		Right('00' + C.Field54,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field55,2),				-- Choice,
		C.Field56,						-- EffectiveDateofEmployeeCoverage,
		C.Field57,						-- CoverageTerminationDate,
		Right(Replace('000000' + (C.Field58),'.',''),8),	-- Earnings,
		C.Field59,						-- EarningsPeriod,
		Right('000000' + C.Field60,6)				-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1
	   	WHERE C.mapJobID = @intJobID	
	   	AND C.Field51 IS NOT NULL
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
		D.Field4,						-- EmployeeID
		Right('000' + C.Field61,4),				-- Product,
 		Right('000' + C.Field62,8),				-- Policy,
		Right('000' + D.Field9,4),				-- Division
		Right('00' + C.Field64,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field65,2),				-- Choice,
		C.Field66,						-- EffectiveDateofEmployeeCoverage,
		C.Field67,						-- CoverageTerminationDate,
		Right(Replace('000000' + (C.Field68),'.',''),8),	-- Earnings,
		C.Field69,						-- EarningsPeriod,
		Right('000000' + C.Field70,6)				-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1
	   	WHERE C.mapJobID = @intJobID	
	   	AND C.Field61 IS NOT NULL
		And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 3
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod3'
		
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
		D.Field4,						-- EmployeeID
		Right('000' + C.Field71,4),				-- Product,
 		Right('000' + C.Field72,8),				-- Policy,
		Right('000' + D.Field9,4),				-- Division
		Right('00' + C.Field74,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field75,2),				-- Choice,
		C.Field76,						-- EffectiveDateofEmployeeCoverage,
		C.Field77,						-- CoverageTerminationDate,
		Right(Replace('000000' + (C.Field78),'.',''),8),	-- Earnings,
		C.Field79,						-- EarningsPeriod,
		Right('000000' + C.Field80,6)				-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
			INNER JOIN DataIOGeneric d on c.MapJobID = d.MapJobID
					         and c.Field4 = d.Field1
	   	WHERE C.mapJobID = @intJobID	
	   	AND C.Field71 IS NOT NULL
		And C.Field1 <> 'PARTNERCASE_ID'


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
