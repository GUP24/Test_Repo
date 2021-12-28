Create Procedure stage.sp_TCS_JobLogic_HomesiteGroup_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Homesite Group


	Inputs : ClientID
	JobID:	7653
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

	SET @intClientID = 22280
	SET @intJobID = 7653
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_HomesiteGroup_T01'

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
			'Homesite Group Incorporated',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
			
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
		C.Field4,						-- EmployeeID
		Right('000' + C.Field53,4),				-- Product,
 		Right('00' + C.Field54,8),				-- Policy,
		Right('000' + C.Field55,4),				-- Division
		Right('00' + C.Field56,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field57,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field58) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field58) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field58) AS varchar(4)),4), -- EffectiveDateofEmployeeCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field59) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field59) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field59) AS varchar(4)),4), -- CoverageTerminationDate
		'00000000',						-- Earnings,
		C.Field61,						-- EarningsPeriod,
		'100000',						-- EmployeePostTaxContribution,
		Right('000000' + C.Field63 + '00',10),				-- EmployeeBenefitAmount,
		C.Field64,						-- SpouseIndicator,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field65) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field65) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field65) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field66) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field66) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field66) AS varchar(4)),4), -- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field67) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field67) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field67) AS varchar(4)),4), -- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field68) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field68) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field68) AS varchar(4)),4), -- ChildTerminationDate
		Right('000000' + C.Field69,6)				-- AlternateClaimsReportingDivision,
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field53 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
			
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
		C.Field4,						-- EmployeeID
		Right('000' + C.Field70,4),				-- Product,
 		Right('00' + C.Field71,8),				-- Policy,
		Right('000' + C.Field72,4),				-- Division
		Right('00' + C.Field73,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field74,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field75) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field75) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field75) AS varchar(4)),4), -- EffectiveDateofEmployeeCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field76) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field76) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field76) AS varchar(4)),4), -- CoverageTerminationDate
		'00000000',						-- Earnings,
		C.Field78,						-- EarningsPeriod,
		'100000',						-- EmployeePostTaxContribution,
		Right('000000' + C.Field80 + '00',10),				-- EmployeeBenefitAmount,
		C.Field81,						-- SpouseIndicator,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field82) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field82) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field82) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field83) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field83) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field83) AS varchar(4)),4), -- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field84) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field84) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field84) AS varchar(4)),4), -- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field85) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field85) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field85) AS varchar(4)),4), -- ChildTerminationDate
		Right('000000' + C.Field86,6)				-- AlternateClaimsReportingDivision,
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field70 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
			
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
		C.Field4,						-- EmployeeID
		Right('000' + C.Field87,4),				-- Product,
 		Right('00' + C.Field88,8),				-- Policy,
		Right('000' + C.Field89,4),				-- Division
		Right('00' + C.Field90,3),				-- PolicyEligibilityGroupClass,
		Right('0' + C.Field91,2),				-- Choice,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field92) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field92) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field92) AS varchar(4)),4), -- EffectiveDateofEmployeeCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field93) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field93) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field93) AS varchar(4)),4), -- CoverageTerminationDate
		'00000000',						-- Earnings,
		C.Field95,						-- EarningsPeriod,
		'100000',						-- EmployeePostTaxContribution,
		Right('000000' + C.Field97 + '00',10),				-- EmployeeBenefitAmount,
		C.Field98,						-- SpouseIndicator,
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field99) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field99) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field99) AS varchar(4)),4), -- SpouseEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field100) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field100) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field100) AS varchar(4)),4), -- SpouseTerminationDate
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field101) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field101) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field101) AS varchar(4)),4), -- ChildEffectiveDateofCoverage
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field102) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field102) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field102) AS varchar(4)),4), -- ChildTerminationDate
		Right('000000' + C.Field103,6)				-- AlternateClaimsReportingDivision,
		From DataIOGeneric_200 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		 And C.Field87 IS NOT NULL
		 And C.Field1 <> 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/*****************************************************************************
	UPDATE Demo Records with Spouse DOB
	******************************************************************************/

	Set @varLogMsg = 'Update Demo - Spouse DOB'

	Update Demo
		Set SpouseDateofBirth = 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, G.Field17) AS varchar(2)),2) + '/' + 
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, G.Field17) AS varchar(2)),2) + '/' +
		RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, G.Field17) AS varchar(4)),4)
		From DataIOTCSDemo Demo
			INNER JOIN DataIOGeneric G
				ON G.mapJobID = Demo.mapJobID
				AND G.Field4 = Demo.EmployeeID
	Where Demo.mapJobID = @intJobID
		and Demo.mapDirectionFlag = 0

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
