Create Procedure stage.sp_TCS_JobLogic_Equinor_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Equinor/Statoil

	Inputs : ClientID
	JobID:	7123
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/11/2019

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Equinor_T01'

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
			'Equinor',
			'1')
		
	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
	/******************************************************************
	Delete all existing Coverage record 
	******************************************************************/
			
	Set @varLogMsg = 'Delete Coverage records from TCS file'
		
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
			
	Set @varLogMsg = 'Create Coverage - for EEs on Equinor'
		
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
		Generic.Field1,							-- CustomerNumber
		'00' + Generic.Field2,						-- EmployeeID
		Generic.Field7,							-- Product,
 		NULL,								-- Policy,
		'0001',								-- Division
		'001',								-- PolicyEligibilityGroupClass,
		'01',								-- Choice,
		Generic.Field9,						        -- EffectiveDateofEmployeeCoverage,
		Generic.Field11,						-- CoverageTerminationDate,
		CASE Generic.Field7
			WHEN 'STD' THEN '00000000 '
			WHEN 'LTD' THEN RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Generic.Field12,',','') AS DECIMAL(9,2))/12)*100)),8)
			ELSE NULL
		END,								-- Earnings,
		CASE Generic.Field7
			WHEN 'STD' THEN 'WK '
			WHEN 'LTD' THEN 'MO '
			ELSE NULL
		END,								-- EarningsPeriod,
		'000000'							-- EmployeePostTaxContribution,
	From DataIOGeneric Generic
	   	WHERE Generic.mapJobID = @intJobID	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage record 
	******************************************************************/
	Set @varLogMsg = 'Update Coverage Record for Product, Policy etc.'

	Update COV
		SET 	Product = j.Field2,
			Policy = j.Field3,
			PolicyEligibilityGroupClass = j.Field4,
			Choice = j.Field5,
			EmployeePostTaxContribution = j.Field6
			From DataIOTCSCoverage COV
				 INNER JOIN mapJobDataConfig j
					ON	j.mapJobID = COV.mapJobID
					AND 	j.mapJobDataConfigDetailID = 311
					AND 	j.Field1 = COV.Product
	Where COV.mapJobID = @intJobID
		and COV.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage record 
	******************************************************************/
	Set @varLogMsg = 'Update Coverage Record for Product, Policy etc.'

	Update COV
		SET 	Product = j.Field2,
			Policy = j.Field3,
			PolicyEligibilityGroupClass = j.Field4,
			Choice = j.Field5,
			EmployeePostTaxContribution = j.Field6
			From DataIOTCSCoverage COV
				 INNER JOIN mapJobDataConfig j
					ON	j.mapJobID = COV.mapJobID
					AND 	j.mapJobDataConfigDetailID = 311
					AND 	j.Field1 = COV.Product
	Where COV.mapJobID = @intJobID
		and COV.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage record for Division
	******************************************************************/
	Set @varLogMsg = 'Update Coverage record for Division'

	Update Cov
		SET 	Division = Right(FMLA2.ReportingGroup,4)
			From DataIOTCSCoverage Cov
		Inner Join DataIOTCSFMLA2 FMLA2
			On Cov.mapJobID = FMLA2.mapJobID
			AND Cov.EmployeeID = FMLA2.EmployeeID
	Where Cov.mapJobID = @intJobID
	and Cov.mapDirectionFlag = 0
	and Cov.Product = '0469'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Demo record for Work State
	******************************************************************/
	Set @varLogMsg = 'Update Demo Record for Work State'

	Update Demo
		SET 	WorkStateProvince = Generic.Field19
			From DataIOTCSDemo Demo
		Inner Join DataIOGeneric Generic
			On Demo.mapJobID = Generic.mapJobID
			AND Demo.EmployeeID = '00' + Generic.Field2
			AND Generic.Field19 IS NOT NULL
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
