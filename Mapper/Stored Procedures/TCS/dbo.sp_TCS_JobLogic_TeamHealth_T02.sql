Create Procedure stage.sp_TCS_JobLogic_TeamHealth_T02 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Team Health


	Inputs : ClientID
	JobID:	6151
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			5/5/2020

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_TeamHealth_T02'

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
		'AmeriTeam Services LLC DBA TeamHealth',
		'1')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
	Set @varLogMsg = 'Create Demographic record - From FMLA'

		 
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
			,C.Field2				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(C.Field4)				-- EmployeeFirstName
			,UPPER(C.Field5)				-- EmployeeMiddleName
			,Upper(C.Field6)				-- EmployeeLastName
			,C.Field7				-- StreetAddress1
			,C.Field8				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field9				-- City
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN C.Field10 ELSE 'FO' END		-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field11) < 5 THEN RIGHT('00000' + C.Field11,5) ELSE C.Field11 END	-- PostalCode
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN 'US' ELSE 'FO' END		-- CountryCode
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN C.Field13 ELSE 'FO' END		-- WorkStateProvince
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
			--,C.Field20				-- EmploymentTerminationDate
			,C.Field20				-- EmploymentStatus
			,Case
		When C.Field21 IS NULL THEN '00000'
		ELSE Right(Replace('00000' + cast(cast(C.Field21 as money) as varchar(6)),'.',''),5)
--		When C.Field21 not like '%.%' Then Right('00000' + C.Field21 + '00',5)
--		Else Right(Replace('00000' + C.Field21,'.','') + '0',5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field31) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field31) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field31) AS varchar(4)),4)
			--,C.Field26				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,Right(Replace('000000' + (cast(cast(C.Field22 as decimal(6,2)) as varchar(10))),'.',''),6) 				-- SickPayHours
			,Replace(C.Field1,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field18) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field18) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field18) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric C 	INNER JOIN mapEmployers me
						ON me.mapEmployersID = C.mapClientID
					LEFT JOIN DataIOGeneric_1 Cov
						On C.mapJobID = Cov.mapJobID
						AND C.Field2 = Cov.Field2
		Where C.MapJobID = @intJobID
		And   C.Field1 <> 'EE SSN'
--		AND  Cov.Field1 IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Set @varLogMsg = 'Create Demographic record - From Cov'

		 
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
			,C.Field2				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(C.Field4)				-- EmployeeFirstName
			,UPPER(C.Field5)				-- EmployeeMiddleName
			,Upper(C.Field6)				-- EmployeeLastName
			,C.Field7				-- StreetAddress1
			,C.Field8				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field9				-- City
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN C.Field10 ELSE 'FO' END		-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field11) < 5 THEN RIGHT('00000' + C.Field11,5) ELSE C.Field11 END	-- PostalCode
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN 'US' ELSE 'FO' END		-- CountryCode
			,CASE WHEN C.Field12 = 'US' AND C.Field10 NOT IN ('PR','AP') THEN C.Field13 ELSE 'FO' END		-- WorkStateProvince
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
			--,C.Field20				-- EmploymentTerminationDate
			,C.Field20				-- EmploymentStatus
			,Case
		When C.Field21 IS NULL THEN '00000'
		ELSE Right(Replace('00000' + cast(cast(C.Field21 as money) as varchar(6)),'.',''),5)
--		When C.Field21 not like '%.%' Then Right('00000' + C.Field21 + '00',5)
--		Else Right(Replace('00000' + C.Field21,'.','') + '0',5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field23) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field23) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field23) AS varchar(4)),4)
			--,C.Field26				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,Right(Replace('000000' + (cast(cast(C.Field22 as decimal(6,2)) as varchar(10))),'.',''),6) 				-- SickPayHours
			,Replace(C.Field1,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field18) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field18) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field18) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric_1 C 	INNER JOIN mapEmployers me
						ON me.mapEmployersID = C.mapClientID
					LEFT JOIN DataIOGeneric FMLA
						On C.mapJobID = FMLA.mapJobID
						AND C.Field2 = FMLA.Field2
		Where C.MapJobID = @intJobID
		And   C.Field1 <> 'EE SSN'
		AND  FMLA.Field1 IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Create STD & LTD Coverage record - Product 0031
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 0031'
		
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
		Generic.Field2,							-- EmployeeID
		Right('000' + Generic.Field24,4),				-- Product,
 		Generic.Field25,						-- Policy,
		Right('000' + Generic.Field26,4),				-- Division
		Right('00' + Generic.Field27,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field28,2),					-- Choice,
		Generic.Field29,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field30,						-- CoverageTerminationDate,
--		Right(Replace('00000000' + (Generic.Field31),'.',''),8),		-- Earnings,
--		Right(Replace('00000000' + (CASE CHARINDEX('.', Field31) WHEN 0 THEN (Field31 + '.00') ELSE Field31 END),'.',''),8),
-- 		CASE When RIGHT(Field31,3) LIKE '%.%' THEN Right(Replace('000000' + Field31 ,'.',''),8)
--		ELSE Right(Replace('000000' + Field31 + '00','.',''),8) END,
		Right(Replace('000000' + cast(cast(isnull(Field31,0.00) as money) as varchar(9)),'.',''),8),
		CASE Generic.Field32 
			WHEN '52' THEN 'WK'
			WHEN '12' THEN 'MO'
			ELSE Generic.Field32
		END,								-- EarningsPeriod,
		Generic.Field33							-- EmployeePostTaxContribution,
	From DataIOGeneric_1 Generic
	 	INNER JOIN mapEmployers me
						ON me.mapEmployersID = Generic.mapClientID
--		Inner Join DataIOTCSDemo Demo
--			On Generic.mapJobID = Demo.mapJobID
--			AND Generic.Field3 = Demo.EmployeeID
	   	WHERE Generic.mapJobID = @intJobID	
		And Generic.Field1 <> 'EE SSN'
		AND Generic.Field24 IS NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - Product 0015
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod 0015'
		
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
		Generic.Field2,							-- EmployeeID
		Right('000' + Generic.Field34,4),				-- Product,
 		Generic.Field35,						-- Policy,
		Right('000' + Generic.Field36,4),				-- Division
		Right('00' + Generic.Field37,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field38,2),					-- Choice,
		Generic.Field39,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field40,						-- CoverageTerminationDate,
--		Right(Replace('00000000' + (Generic.Field41),'.',''),8),		-- Earnings,
--		Right(Replace('00000000' + (CASE CHARINDEX('.', Field41) WHEN 0 THEN (Field41 + '.00') ELSE Field41 END),'.',''),8),
-- 		CASE When RIGHT(Field41,3) LIKE '%.%' THEN Right(Replace('000000' + Field41 ,'.',''),8)
--		ELSE Right(Replace('000000' + Field41 + '00','.',''),8) END,
		Right(Replace('000000' + cast(cast(isnull(Field41,0.00) as money) as varchar(9)),'.',''),8),
		CASE Generic.Field42 
			WHEN '52' THEN 'WK'
			WHEN '12' THEN 'MO'
			ELSE Generic.Field42
		END,								-- EarningsPeriod,
		Generic.Field43							-- EmployeePostTaxContribution,
	From DataIOGeneric_1 Generic
	 	INNER JOIN mapEmployers me
						ON me.mapEmployersID = Generic.mapClientID
--		Inner Join DataIOTCSDemo Demo
--			On Generic.mapJobID = Demo.mapJobID
--			AND Generic.Field3 = Demo.EmployeeID
	   	WHERE Generic.mapJobID = @intJobID	
		And Generic.Field1 <> 'EE SSN'
		AND Generic.Field34 IS NOT NULL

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
		,C.Field2				-- EmployeeID
		,C.Field23				-- EmployeeHomePhone
		,C.Field28				-- EmployeeHomeEmail

	From DataIOGeneric C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
	Where MapJobID = @intJobID
	 And C.Field1 <> 'EE SSN'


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
			,C.Field2
			,C.Field25
			,C.Field26
			,C.Field27
			,Case
		When Field29 is NULL THEN '000000'
		When Field29 not like '%.%' Then Right('000000' + Field29 + '00',6)
		When Right(Field29,2)LIKE '%.%' Then Right(Replace('000000' + Field29 + '0','.',''),6)
		Else Right(Replace('000000' + Field29,'.',''),6)
		END
			,C.Field32
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'Y'
			,C.Field16
			,'TeamHealth'
			,Right('000000' + C.Field30,6)
		From DataIOGeneric C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID

		Where MapJobID = @intJobID
		 And C.Field1 <> 'EE SSN'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/*****************************************************************************
	Update Coverage AAN with EmployeeID
	******************************************************************************/
		Set @varLogMsg = 'Update Cov with EmployeeID - 1'

		UPDATE Cov 
		SET Cov.EmployeeID = g1.Field2
		From DataIOTCSCoverage  Cov 
				INNER JOIN dataiogeneric_1 g1 
						ON Cov.mapJobID = g1.mapJobID
						AND Cov.mapClientID = g1.mapClientID
						AND Cov.EmployeeID = g1.Field1
			WHERE	Cov.mapJobID = @intJobID
		AND	Cov.mapClientID = @intClientID
		AND 	Cov.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 		Set @varLogMsg = 'Update Cov with EmployeeID - 2'

		UPDATE Cov 
		SET Cov.EmployeeID = g.Field2
		From DataIOTCSCoverage  Cov 
				INNER JOIN dataiogeneric g
						ON Cov.mapJobID = g.mapJobID
						AND Cov.mapClientID = g.mapClientID
						AND Cov.EmployeeID = g.Field1
			WHERE	Cov.mapJobID = @intJobID
		AND	Cov.mapClientID = @intClientID
		AND 	Cov.mapDirectionFlag = 0
 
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
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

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
