Create Procedure stage.sp_TCS_JobLogic_Tyson_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Tyson Foods


	Inputs : ClientID
	JobID:	7504
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			9/01/2020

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

	SET @intClientID = 22233
	SET @intJobID = 7504
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Tyson_T01'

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
			'Tyson Foods, Inc',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
/*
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
			,C.Field13				-- CountryCode
			,C.Field14				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field15) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field15) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field15) AS varchar(4)),4)
			--,C.Field15				-- DateofBirth
			,C.Field16				-- Gender
			,'UNK'					-- MaritalStatus
			,C.Field17				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field18) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field18) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field18) AS varchar(4)),4)
			--,C.Field18				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field20				-- EmploymentTerminationDate
			,C.Field21				-- EmploymentStatus
			,Case
		When Field22 IS NULL THEN '00000'
		When Field22 not like '%.%' Then Right('00000' + Field22 + '00',5)
		Else Right(Replace('00000' + Field22,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field26) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field26) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field26) AS varchar(4)),4)
			--,C.Field26				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' 				-- SickPayHours
			,Replace(Field2,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field19) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field19) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field19) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		And   C.Field29 IS NULL
		And   C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
*/
	/******************************************************************
	Create Coverage record - Product 1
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
		AlternateClaimsReportingDivision		
		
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
 		'00'+ Generic.Field23,						-- Policy,
		Right('000' + Generic.Field24,4),				-- Division
		Right('00' + Generic.Field25,3),				-- PolicyEligibilityGroupClass,
		CASE Generic.Field26
			WHEN '$10,000' THEN '01'
			WHEN '$20,000' THEN '02'
			WHEN '$30,000' THEN '03'
			ELSE '01'
		END,								-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field27) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field27) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field27) AS varchar(4)),4),
										-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field28) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field28) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field28) AS varchar(4)),4),
										-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'WK',								-- EarningsPeriod,
		Generic.Field29+'000',						-- EmployeePostTaxContribution,
		REPLACE('000' + REPLACE(Generic.Field30,',','')+'00','$',''),	-- EmployeeBenefitAmount
		CASE Generic.Field31 WHEN 'No' THEN 'N' WHEN 'Yes' THEN 'Y' END,-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field32) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field32) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field32) AS varchar(4)),4),
										-- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field33) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field33) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field33) AS varchar(4)),4),
										-- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field34) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field34) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field34) AS varchar(4)),4),

								-- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field35) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field35) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field35) AS varchar(4)),4),

										-- ChildTerminationDate
		Right('000' + Generic.Field36,4)				-- AlternateClaimsReportingDivision

	From DataIOGeneric_1 Generic INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID
/*
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field4 = Demo.EmployeeID
*/
	   	WHERE Generic.mapJobID = @intJobID	
	   	AND Generic.Field22 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/******************************************************************
	Create Coverage record - Product 2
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
		AlternateClaimsReportingDivision		
		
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
		Right('000' + Generic.Field37,4),				-- Product,
 		'00'+ Generic.Field38,						-- Policy,
		Right('000' + Generic.Field39,4),				-- Division
		Right('00' + Generic.Field40,3),				-- PolicyEligibilityGroupClass,
		CASE Generic.Field41
			WHEN '$10,000' THEN '01'
			WHEN '$20,000' THEN '02'
			WHEN '$30,000' THEN '03'
			ELSE '01'
		END,								-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field42) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field42) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field42) AS varchar(4)),4),
										-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field43) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field43) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field43) AS varchar(4)),4),
										-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'WK',								-- EarningsPeriod,
		Generic.Field44+'000',						-- EmployeePostTaxContribution,
		REPLACE('000' + REPLACE(Generic.Field45,',','')+'00','$',''),	-- EmployeeBenefitAmount
		CASE Generic.Field46 WHEN 'No' THEN 'N' WHEN 'Yes' THEN 'Y' END,-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field47) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field47) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field47) AS varchar(4)),4),
										-- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field48) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field48) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field48) AS varchar(4)),4),
										-- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field49) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field49) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field49) AS varchar(4)),4),

								-- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field50) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field50) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field50) AS varchar(4)),4),

										-- ChildTerminationDate
		Right('000' + Generic.Field51,4)				-- AlternateClaimsReportingDivision

	From DataIOGeneric_1 Generic INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID
/*
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field4 = Demo.EmployeeID
*/
	   	WHERE Generic.mapJobID = @intJobID	
	   	AND Generic.Field37 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	/******************************************************************
	Create Coverage record - Product 3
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
		AlternateClaimsReportingDivision		
		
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
		Right('000' + Generic.Field52,4),				-- Product,
 		'00'+ Generic.Field53,						-- Policy,
		Right('000' + Generic.Field54,4),				-- Division
		Right('00' + Generic.Field55,3),				-- PolicyEligibilityGroupClass,
		CASE Generic.Field56
			WHEN '$10,000' THEN '01'
			WHEN '$20,000' THEN '02'
			WHEN '$30,000' THEN '03'
			ELSE '01'
		END,								-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field57) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field57) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field57) AS varchar(4)),4),
										-- EffectiveDateofEmployeeCoverage,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field58) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field58) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field58) AS varchar(4)),4),
										-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'WK',								-- EarningsPeriod,
		Generic.Field59+'000',						-- EmployeePostTaxContribution,
		REPLACE('000' + REPLACE(Generic.Field60,',','')+'00','$',''),	-- EmployeeBenefitAmount
		CASE Generic.Field61 WHEN 'No' THEN 'N' WHEN 'Yes' THEN 'Y' END,-- SpouseIndicator
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field62) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field62) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field62) AS varchar(4)),4),
										-- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field63) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field63) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field63) AS varchar(4)),4),
										-- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field64) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field64) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field64) AS varchar(4)),4),

								-- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, Generic.Field65) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, Generic.Field65) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, Generic.Field65) AS varchar(4)),4),

										-- ChildTerminationDate
		Right('000' + Generic.Field66,4)				-- AlternateClaimsReportingDivision

	From DataIOGeneric_1 Generic INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID
/*
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field4 = Demo.EmployeeID
*/
	   	WHERE Generic.mapJobID = @intJobID	
	   	AND Generic.Field52 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update SP DOB and Tobacco Indicator from Generic table into TCS Demo
	******************************************************************************/
	Set @varLogMsg = 'Update SP DOB and Tobacco Indicator'
	
		UPDATE Demo 
		SET 	Demo.EmployeeTobaccoUse = g1.Field18,
			SpouseDateofBirth = 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, g1.Field16) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, g1.Field16) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, g1.Field16) AS varchar(4)),4)
		From DataIOTCSDemo  Demo 
				INNER JOIN dataiogeneric_1 g1 
						ON Demo.mapJobID = g1.mapJobID
						AND Demo.mapClientID = g1.mapClientID
						AND Demo.EmployeeID = g1.Field4
			WHERE	Demo.mapJobID = @intJobID
		AND	Demo.mapClientID = @intClientID
		AND 	Demo.mapDirectionFlag = 0
		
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
