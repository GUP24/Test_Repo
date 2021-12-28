Create Procedure stage.sp_TCS_JobLogic_Autozone_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Autozone


	Inputs : ClientID
	JobID:	7673
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/03/2020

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

	SET @intClientID = 22265
	SET @intJobID = 7673
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Autozone_T01'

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
			'AutoZone',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Prod'
		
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
		C.Field8,						-- EmployeeID
		Right('000' + C.Field5,4),				-- Product,
 		CASE C.Field5
 			WHEN '824' THEN '00956092'
 			WHEN '825' THEN '00956093'
 			ELSE Right('00000000' + C.Field71,8)
 		END,							-- Policy,
 		CASE C.Field5
 			WHEN '824' THEN Right('0000' + C.Field33,4)
 			WHEN '825' THEN Right('0000' + C.Field33,4)
 			ELSE Right('0000' + C.Field72,4)
 		END,							-- Division
 		CASE C.Field5
 			WHEN '824' THEN Right('000' + C.Field34,3)
 			WHEN '825' THEN Right('000' + C.Field34,3)
 			ELSE Right('000' + C.Field73,3)
 		END,							-- PolicyEligibilityGroupClass

 		CASE C.Field5
 			WHEN '824' THEN '01'
 			WHEN '825' THEN '01'
 			ELSE Right('0' + C.Field74,2)
 		END,							-- Choice
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field75) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field75) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field75) AS varchar(4)),4), -- EffectiveDateofEmployeeCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field76) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field76) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field76) AS varchar(4)),4), -- CoverageTerminationDate
		'00000000',						-- Earnings,
		'WK',							-- EarningsPeriod,
		'100000',						-- EmployeePostTaxContribution,
		Right('000000' + C.Field41 + '00',10),			-- EmployeeBenefitAmount,
		C.Field78,						-- SpouseIndicator,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field49) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field49) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field49) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field50) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field50) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field50) AS varchar(4)),4), -- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field56) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field56) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field56) AS varchar(4)),4), -- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field57) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field57) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field57) AS varchar(4)),4), -- ChildTerminationDate
		Right('0000' + C.Field59,4)				-- AlternateClaimsReportingDivision,
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field5 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	INSERT DEMO records from ADI file into TCS file
	******************************************************************************/
	Set @varLogMsg = 'INSERT DEMO records from ADI into TCS file'
	
		select DISTINCT g.mapClientID, Field7, Field8, Field10, Field11, Field12, Field13, Field14, Field18, Field19,
				Field21, Field22, Field23, Field24, Field25, Field26, Field27, Field28, Field29
			INTO #tmpADIDemo
		from DataIOGeneric_200 g  LEFT JOIN DataIOTCSDemo d ON g.mapJobID = d.mapJobID 
							AND g.Field8 = d.EmployeeID 
							AND d.mapDirectionFlag = 0
		where g.MapJobID = @intJobID   
		and g.Field7 <> 'EE_SSN'
		and d.EmployeeID IS NULL
--		and g.Field8 NOT IN (select employeeid  from DataIOTCSDemo d 
--				where d.mapjobid = @intJobID and d.mapDirectionFlag = 0)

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
			,C.Field8				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(Field10)				-- EmployeeFirstName
			,UPPER(Field11)				-- EmployeeMiddleName
			,Upper(Field12)				-- EmployeeLastName
			,C.Field21				-- StreetAddress1
			,C.Field22				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field23				-- City
			,C.Field24				-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field25) < 5 THEN RIGHT('00000' + C.Field25,5) ELSE C.Field25 END	-- PostalCode
			,CASE WHEN C.Field24 IN ('VI','PR') OR C.Field27 IN ('VI','PR') THEN 'FO' ELSE C.Field26 END
			-- ,C.Field26				-- CountryCode
			,C.Field27				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field13) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field13) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field13) AS varchar(4)),4)
								-- DateofBirth
			,C.Field14				-- Gender
			,C.Field18				-- MaritalStatus
			,C.Field19				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field28) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field28) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field28) AS varchar(4)),4)
								-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field29) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field29) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field29) AS varchar(4)),4)
								-- EmploymentTerminationDate
			,'ACT'					-- EmploymentStatus
			,'04000'				-- WeeklyScheduledWorkHours
			,NULL					-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,'000000' 				-- SickPayHours
			,Replace(Field7,'-','')			-- EmployeeTaxpayerID
			,NULL					-- OriginalHireDate
		From #tmpADIDemo C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		
	DROP TABLE #tmpADIDemo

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
