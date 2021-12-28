Create Procedure stage.sp_TCS_JobLogic_WinnGroup_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Winn Group

	Inputs : ClientID
	JobID:	7137
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/16/2019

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_WinnGroup_T01'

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
			'Winn Management Group',
			'1')
		
	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
	/******************************************************************
	Delete all existing Coverage record 
	******************************************************************/
			
	Set @varLogMsg = 'Delete Coverage records from TCS file'

        delete from dataiotcsdemo   --BSG
	Where mapJobID = 7137
	and mapdirectionflag = 0
	and isdate(hiredate) = 0    --BSG
		
	DELETE c
	FROM DataIOTCSCoverage c
	WHERE c.mapJobID = @intJobID
	AND c.mapClientID = @intClientID
	AND c.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Create STD & LTD Coverage record 
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Winn Group'
		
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
		@CustomerNumber,						-- CustomerNumber
		Generic.Field2,							-- EmployeeID
		Generic.Field7,							-- Product,
 		NULL,								-- Policy,
		'0001',								-- Division
		'002',								-- PolicyEligibilityGroupClass,
		NULL,								-- Choice,
		Generic.Field11,						-- EffectiveDateofEmployeeCoverage,
		Generic.Field13,						-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		CASE Generic.Field7
			WHEN 'STD' THEN 'WK '
			WHEN 'LTD' THEN 'MO '
			ELSE 'WK '
		END,								-- EarningsPeriod,
		'000000',							-- EmployeePostTaxContribution,
		CASE WHEN Generic.Field7 like '%CRITILL' THEN
		'000' + REPLACE(REPLACE(Field8,'$',''),',','') + '00'
--		RIGHT('0000000000' + LTRIM(STR((CAST(REPLACE(Generic.Field10,',','') AS DECIMAL(9,2)))*100)),10)
		ELSE NULL END, 							-- EmployeeBenefitAmount,
		NULL,								-- SpouseIndicator,
		Generic.Field18,						-- SpouseEffectiveDateofCoverage,
		Generic.Field19,						-- SpouseTerminationDate,
		Generic.Field20,						-- ChildEffectiveDateofCoverage,
		Generic.Field21,						-- ChildTerminationDate,
		NULL								-- AlternateClaimsReportingDivision
	
	From DataIOGeneric Generic
	   	WHERE Generic.mapJobID = @intJobID	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage record 
	******************************************************************/
	Set @varLogMsg = 'Update Coverage Record for Product, Policy etc.'

	Update COV
		SET 	Product = j.Field4,
			Policy = j.Field5,
			PolicyEligibilityGroupClass = j.Field6,
			Choice = j.Field7,
			EmployeePostTaxContribution = j.Field8,
			SpouseIndicator = CASE Generic.Field7 
							WHEN 'SPCRITILL' THEN 'Y'
							WHEN 'CRITILL' THEN 'N'
							ELSE NULL
					  END,
			SpouseEffectiveDateofCoverage = CASE  WHEN j.Field10 like '%S%' THEN Generic.Field11 ELSE NULL END,
			SpouseTerminationDate = CASE WHEN j.Field10 like '%S%' THEN Generic.Field13 ELSE NULL END,
			ChildEffectiveDateofCoverage = CASE WHEN j.Field10 like '%C%' THEN Generic.Field11 ELSE NULL END,
			ChildTerminationDate = CASE WHEN j.Field10 like '%C%' THEN Generic.Field13 ELSE NULL END	
			From DataIOTCSCoverage COV
			Inner Join DataIOGeneric Generic
				On Cov.mapJobID = Generic.mapJobID
				AND Cov.EmployeeID = Generic.Field2
				AND Cov.Product = Generic.Field7
			 INNER JOIN mapJobDataConfig j
				ON	j.mapJobID = Generic.mapJobID
				AND j.mapJobDataConfigDetailID = 312
				AND j.Field1 = Generic.Field7
				AND	j.Field2 = Generic.Field8
				AND	j.Field3 = Generic.Field9
				AND j.Field9 = CASE 
						WHEN Generic.Field7 = 'LTD' AND CAST(Generic.Field14 as money) > 99999 THEN '100000'
						WHEN Generic.Field7 = 'LTD' AND CAST(Generic.Field14 as money) < 100000 THEN '99999'
						WHEN Generic.Field7 = 'SPCRITILL' THEN 'Y'
						WHEN Generic.Field7 = 'CRITILL' THEN 'N'
					ELSE '100000' END	
	Where COV.mapJobID = @intJobID
	and COV.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage record for Division and Earnings
	******************************************************************/
	Set @varLogMsg = 'Update Coverage record for Division'

	Update Cov
		SET 	Division = Right(FMLA2.ReportingGroup,4),
			Earnings = 
				CASE Cov.Product
				WHEN '0031' THEN RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Generic.Field14,',','') AS DECIMAL(9,2))/52)*100)),8)
				WHEN '0038' THEN RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Generic.Field14,',','') AS DECIMAL(9,2))/12)*100)),8)
				ELSE NULL
			END								-- Earnings,
			From DataIOTCSCoverage Cov
		Inner Join DataIOTCSFMLA2 FMLA2
			On Cov.mapJobID = FMLA2.mapJobID
			AND Cov.EmployeeID = FMLA2.EmployeeID
		Inner Join DataIOGeneric Generic
			On Cov.mapJobID = Generic.mapJobID
			AND Cov.EmployeeID = Generic.Field2
	Where Cov.mapJobID = @intJobID
	and Cov.mapDirectionFlag = 0
	and Cov.Product IN ('0031','0038')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update STD coverage record for PEG
	******************************************************************/
	Set @varLogMsg = 'Update STD overage record for PEG'

	update cov SET PolicyEligibilityGroupClass = j.Field13
			From DataIOTCSCoverage Cov
			Inner Join DataIOTCSDemo Demo
				On Cov.mapJobID = Demo.mapJobID
				AND Cov.EmployeeID = Demo.EmployeeID
				and Demo.mapDirectionFlag = 0
				and isdate(Demo.HireDate) = 1
			 INNER JOIN mapJobDataConfig j
				ON	j.mapJobID = Cov.mapJobID
				AND j.mapJobDataConfigDetailID = 312
				AND j.Field4 = Cov.Product
				AND	j.Field5 = Cov.Policy
				and j.Field6 = Cov.PolicyEligibilityGroupClass
				AND	j.Field12 IS NOT NULL
				AND j.Field13 IS NOT NULL
	Where Cov.mapJobID = @intJobID
	and Cov.mapDirectionFlag = 0
	and Cov.Product = '0031'
	and cast(demo.hiredate as date) < cast(j.field12 as date)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create Coverage records for HI TDI and NY DBL
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - HI TDI and NY DBL'
		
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
		@CustomerNumber,						-- CustomerNumber
		Demo.EmployeeID,						-- EmployeeID
		CASE
			WHEN Demo.WorkStateProvince = 'HI' THEN '0045'
			WHEN Demo.WorkStateProvince = 'NY' THEN '0008'
		END,								-- Product,
		CASE
			WHEN Demo.WorkStateProvince = 'HI' THEN '00135448'
			WHEN Demo.WorkStateProvince = 'NY' THEN '00472642'
		END,								-- Policy,
		'0001',								-- Division
		'001',								-- PolicyEligibilityGroupClass,
		'01',								-- Choice,
		case
			when cast(Demo.HireDate as date) > cast('01/01/2019' as date)
			then Demo.HireDate else '01/01/2019'
		end,								-- EffectiveDateofEmployeeCoverage,
		NULL,								-- CoverageTerminationDate,
		'00000100',							-- Earnings,
		'WK',								-- EarningsPeriod,
		'000000',							-- EmployeePostTaxContribution,
		NULL,								-- EmployeeBenefitAmount,
		NULL,								-- SpouseIndicator,
		NULL,								-- SpouseEffectiveDateofCoverage,
		NULL,								-- SpouseTerminationDate,
		NULL,								-- ChildEffectiveDateofCoverage,
		NULL,								-- ChildTerminationDate,
		NULL								-- AlternateClaimsReportingDivision
	
	From DataIOTCSDemo Demo
	   	WHERE Demo.mapJobID = @intJobID	
		AND Demo.WorkStateProvince IN ('HI','NY')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Demo Record Tobacco and Spouse DOB
	******************************************************************/
	Set @varLogMsg = 'Update Demo Record Tobacco and Spouse DOB'

	Update Demo
		SET 	EmployeeTobaccoUse = CASE Generic.Field16 WHEN 'Yes' THEN 'Y' ELSE 'N' END,
			SpouseDateofBirth = CASE Generic.Field7 WHEN 'SPACCI' THEN Generic.Field17 END	
		From DataIOTCSDemo Demo
		LEFT Join DataIOGeneric Generic
			On Demo.mapJobID = Generic.mapJobID
			AND Demo.EmployeeID = Generic.Field2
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
