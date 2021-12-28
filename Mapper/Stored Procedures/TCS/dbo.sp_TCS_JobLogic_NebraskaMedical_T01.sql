Create Procedure stage.sp_TCS_JobLogic_NebraskaMedical_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Nebraska Medical


	Inputs : ClientID
	JobID:	6512
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			5/01/2020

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_NebraskaMedical_T01'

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
			'The Nebraska Medical Center',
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
			,C.Field12				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field15) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field15) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field15) AS varchar(4)),4)
			--,C.Field15				-- DateofBirth
			,C.Field17				-- Gender
			,'UNK'					-- MaritalStatus
			,'N/A'					-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field19) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field19) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field19) AS varchar(4)),4)
			--,C.Field18				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field20				-- EmploymentTerminationDate
			,'ACT'					-- EmploymentStatus
		,'00000'					-- WeeklyScheduledWorkHours
		,C.Field21					-- DateofLastSalaryChange
		,'Y'						-- AccommodatesRestrictions
		,'000000' 					-- SickPayHours
		,Replace(Field3,'-','')				-- EmployeeTaxpayerID
		,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field19) AS varchar(2)),2) + '/' + 
			RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field19) AS varchar(2)),2) + '/' +
			RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field19) AS varchar(4)),4)
		--,C.Field19				-- OriginalHireDate
		,C.Field18				-- EmployeeTobaccoUse
		,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field16) AS varchar(2)),2) + '/' + 
			RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field16) AS varchar(2)),2) + '/' +
			RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field16) AS varchar(4)),4)  --SpouseDateofBirth
		From DataIOGeneric C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		And   C.Field1 <> 'PARTNERCASE_ID'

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
		SpouseTerminationDate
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
		Generic.Field4,							-- EmployeeID
		Right('000' + Generic.Field22,4),				-- Product,
 		Right('000' + Generic.Field23,8),				-- Policy,
		Right('000' + Generic.Field24,4),				-- Division
		Right('00' + Generic.Field25,3),				-- PolicyEligibilityGroupClass,
		
		CASE Generic.Field29 
			WHEN  '10000' THEN '01'
			WHEN  '20000' THEN '02'
			WHEN  '30000' THEN '03'
		END,								-- Choice
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field27) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field27) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field27) AS varchar(4)),4)
		,								-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field28) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field28) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field28) AS varchar(4)),4)
		,								-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'WK',								-- EarningsPeriod,
		'100000',							-- EmployeePostTaxContribution,
		'000'+ Generic.Field29 + '00', 					-- EmployeeBenefitAmount
		Generic.Field30,						-- Spouse Indicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field31) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field31) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field31) AS varchar(4)),4)
		,								-- SSpouseEffectiveDateofCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field32) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field32) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field32) AS varchar(4)),4)
										-- SpouseTerminationDate,
	From DataIOGeneric Generic
			INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID	   	
		WHERE Generic.mapJobID = @intJobID	
		And Generic.Field1 <> 'PARTNERCASE_ID'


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
