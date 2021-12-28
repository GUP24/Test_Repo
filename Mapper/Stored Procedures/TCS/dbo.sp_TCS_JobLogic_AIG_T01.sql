Create Procedure stage.sp_TCS_JobLogic_AIG_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for AIG


	Inputs : ClientID
	JobID:	6434
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			3/5/2019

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_AIG_T01'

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
			'American International Group Inc',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
		Set @varLogMsg = 'Create Demographic record'

		 
		DELETE FROM DataIOGeneric_3
			WHERE MapJobID = @intJobID
		 AND Field1 = 'PARTNERCASE_ID'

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
			--,C.Field16				-- DateofBirth
			,C.Field17				-- Gender
			,C.Field18				-- MaritalStatus
			,C.Field19				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field20				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field22) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field22) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field22) AS varchar(4)),4)
			--,C.Field22				-- EmploymentTerminationDate
			,C.Field23				-- EmploymentStatus
			,Case
		When Field24 IS NULL THEN '00000'
		When Field24 not like '%.%' Then Right('00000' + Field24 + '00',5)
		Else Right(Replace('00000' + Field24,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field34) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field34) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field34) AS varchar(4)),4)
			--,C.Field34				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
/*		,CASE When Field25 IS NULL THEN '000000'
		When Field25 not like '%.%' Then Right('000000' + Field25 + '00',5)
		Else Right(Replace('000000' + Field25,'.',''),5)
		END						-- SickPayHours
*/
			,'000000' 				-- SickPayHours
			,Replace(Field3,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field21) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field21) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field21) AS varchar(4)),4)
			--,C.Field21				-- OriginalHireDate
		From DataIOGeneric_3 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		And   C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/*
	SELECT DISTINCT 
		 getdate()
		,'05'
		,me.SourceExternalID			-- CustomerNumber
		,C.Field4				-- EmployeeID
		,C.Field26				-- EmployeeHomePhone
		,C.Field29				-- EmployeeHomeEmail
		,C.Field31				-- EmployeeWorkEmail
		,S.Field4,c.*
	From DataIOGeneric C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		LEFT join DataIOGeneric S
			ON c.mapClientID = S.mapClientID
			and c.mapJobID = S.mapJobID
			and c.field29 = S.field4
	Where c.MapJobID = 6434
        and c.field4 = 0191052
*/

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
		,C.Field4				-- EmployeeID
		,Substring(C.Field26,1,15)		-- EmployeeHomePhone
		,Substring(S1.Field31,1,150)		-- EmployeeHomeEmail
		,Substring(C.Field31,1,150)		-- EmployeeWorkEmail
	From DataIOGeneric_3 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		LEFT join DataIOGeneric_3 S
			ON c.mapClientID = S.mapClientID
			and c.mapJobID = S.mapJobID
			and c.field29 = S.field4
		LEFT join DataIOGeneric_3 S1
			ON c.mapClientID = S1.mapClientID
			and c.mapJobID = S1.mapJobID
			and S.field29 = S1.field4
	Where C.mapJobID = @intJobID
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
			,C.Field4			--EmployeeID
			,S.Field6			--ManagerFirstName
			,S.Field8			--ManagerLastName
			,S.Field31			--ManagerEmail
			,Case
				When C.Field32 is NULL THEN '000000'
				When C.Field32 not like '%.%' Then left(Right('000000' + C.Field32 + '00',8),6)
				When Right(C.Field32,2)LIKE '%.%' Then left(Right(Replace('000000' + C.Field32 + '0','.',''),8),6)
				Else left(right(Replace('000000' + C.Field32,'.',''),8),6)
				END						-- HoursWorkedInPast12Months

			,C.Field35				--SalaryorHourlyWageIndicator
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'N'
			,'Y'
			,NULL
			,'American International Group, Inc.'
			,CASE WHEN C.Field33 is NULL THEN '099999' ELSE Right('000000' + C.Field33,6) END
		From DataIOGeneric_3 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		LEFT join DataIOGeneric_3 S
			ON c.mapClientID = S.mapClientID
			and c.mapJobID = S.mapJobID
			and c.field29 = S.field4
		Where C.mapJobID = @intJobID
		 And C.Field1 <> 'PARTNERCASE_ID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create  Coverage record 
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
		Generic.Field4,
		Right('000' + Generic.Field36,4),				-- Product,
 		RIGHT(REPLICATE('0', 2) + Generic.Field37,8),			-- Policy,
		Right('000' + Generic.Field38,4),				-- Division
		Right('00' + Generic.Field39,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field40,2),					-- Choice,
		Generic.Field41,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field42,						-- CoverageTerminationDate,
		Right(Replace('0000000' + (Field43),'.',''),8),		-- Earnings,
		Generic.Field44,						-- EarningsPeriod,
		ISNULL(left(CAST(Generic.Field45 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')	-- EmployeePostTaxContribution,
	From DataIOGeneric_3 Generic
 			INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID	   	
		WHERE Generic.mapJobID = @intJobID	
		And Generic.Field36 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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
		Generic.Field4,
		Right('000' + Generic.Field46,4),				-- Product,
 		RIGHT(REPLICATE('0', 2) + Generic.Field47,8),			-- Policy,
		Right('000' + Generic.Field48,4),				-- Division
		Right('00' + Generic.Field49,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field50,2),					-- Choice,
		Generic.Field51,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field52,						-- CoverageTerminationDate,
		Right(Replace('000000' + (Field53),'.',''),8),			-- Earnings,
		Generic.Field54,						-- EarningsPeriod,
		ISNULL(left(CAST(Generic.Field55 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')	-- EmployeePostTaxContribution,
	From DataIOGeneric_3 Generic
 			INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID	   	
		WHERE Generic.mapJobID = @intJobID	
		And Generic.Field46 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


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
		Generic.Field4,
		Right('000' + Generic.Field56,4),				-- Product,
 		RIGHT(REPLICATE('0', 2) + Generic.Field57,8),			-- Policy,
		Right('000' + Generic.Field58,4),				-- Division
		Right('00' + Generic.Field59,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field60,2),					-- Choice,
		Generic.Field61,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field62,						-- CoverageTerminationDate,
		Right(Replace('000000' + (Field63),'.',''),8),		-- Earnings,
		Generic.Field64,						-- EarningsPeriod,
		ISNULL(left(CAST(Generic.Field65 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')	-- EmployeePostTaxContribution,
	From DataIOGeneric_3 Generic
 			INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID	   	
		WHERE Generic.mapJobID = @intJobID	
		And Generic.Field56 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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
		Generic.Field4,
		Right('000' + Generic.Field66,4),				-- Product,
 		RIGHT(REPLICATE('0', 2) + Generic.Field67,8),			-- Policy,
		Right('000' + Generic.Field68,4),				-- Division
		Right('00' + Generic.Field69,3),				-- PolicyEligibilityGroupClass,
		Right('0' + Generic.Field70,2),					-- Choice,
		Generic.Field71,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field72,						-- CoverageTerminationDate,
		Right(Replace('000000' + (Field73),'.',''),8),		-- Earnings,
		Generic.Field74,						-- EarningsPeriod,
		ISNULL(left(CAST(Generic.Field75 AS VARCHAR(6)) + REPLICATE('0', 6),6),'000000')	-- EmployeePostTaxContribution,
	From DataIOGeneric_3 Generic
 			INNER JOIN mapEmployers me
			ON me.mapEmployersID = Generic.mapClientID	   	
		WHERE Generic.mapJobID = @intJobID	
		And Generic.Field66 IS NOT NULL
		And Generic.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage - Format EmployeePostTaxContribution 
	********************************************************************************************/
	Set @varLogMsg = 'Format EmployeePostTaxContribution '

	UPDATE C
	SET EmployeePostTaxContribution =  
		RIGHT(REPLICATE('0', CHARINDEX('.',EmployeePostTaxContribution)-2) + REPLACE(EmployeePostTaxContribution,'.',''),6)
	FROM DataIOTCSCoverage C
	WHERE C.mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND CHARINDEX('.',EmployeePostTaxContribution) > 0  
	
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
