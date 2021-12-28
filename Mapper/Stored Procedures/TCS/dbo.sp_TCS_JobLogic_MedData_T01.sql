Create Procedure stage.sp_TCS_JobLogic_MedData_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for MedData Inc

	Inputs : ClientID
	JobID:	7356
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			4/10/2020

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

	SET @intClientID = 22262
	SET @intJobID = 7356
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MedData_T01'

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
			'MedData, Inc',
			'1')
		
	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
	/******************************************************************
	Update Demo Record with Position ID
	******************************************************************/
	Set @varLogMsg = 'Update Demo Record with Position ID'

	Update d
		SET 	EmployeeID = Generic.Field2
		From DataIOTCSDemo d
		INNER Join DataIOGeneric Generic
			On d.mapJobID = Generic.mapJobID
			AND Generic.Field2 <> 'Position ID'
			AND d.EmployeeID = Generic.Field1
	Where d.mapJobID = @intJobID
	and d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Coverage Record with Position ID
	******************************************************************/
	Set @varLogMsg = 'Update Coverage Record with Position ID'

	Update d
		SET 	EmployeeID = Generic.Field2
		From DataIOTCSCoverage d
		INNER Join DataIOGeneric Generic
			On d.mapJobID = Generic.mapJobID
			AND Generic.Field2 <> 'Position ID'
			AND d.EmployeeID = Generic.Field1
	Where d.mapJobID = @intJobID
	and d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update FMLA1 Record with Position ID
	******************************************************************/
	Set @varLogMsg = 'Update FMLA1 Record with Position ID'

	Update d
		SET 	EmployeeID = Generic.Field2
		From DataIOTCSFMLA1 d
		INNER Join DataIOGeneric Generic
			On d.mapJobID = Generic.mapJobID
			AND Generic.Field2 <> 'Position ID'
			AND d.EmployeeID = Generic.Field1
	Where d.mapJobID = @intJobID
	and d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Update FMLA2 Record with Position ID
	******************************************************************/
	Set @varLogMsg = 'Update FMLA2 Record with Position ID'

	Update d
		SET 	EmployeeID = Generic.Field2,
		HoursWorkedInPast12Months = 
			Right(Replace('000000' + cast(cast(field4 as money) + cast(field5 as money)  + cast(field6 as money) as varchar(8)),'.',''),6)		
		From DataIOTCSFMLA2 d
		INNER Join DataIOGeneric Generic
			On d.mapJobID = Generic.mapJobID
			AND Generic.Field2 <> 'Position ID'
			AND d.EmployeeID = Generic.Field1
	Where d.mapJobID = @intJobID
	and d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



	Update d
		SET 	HoursWorkedInPast12Months = '000000'
		From DataIOTCSFMLA2 d
		LEFT Join DataIOGeneric Generic
			On d.mapJobID = Generic.mapJobID
			AND Generic.Field2 <> 'Position ID'
			AND d.EmployeeID = Generic.Field2
	Where d.mapJobID = @intJobID
	and d.mapDirectionFlag = 0
	and Generic.Field1 is NULL
	and d.HoursWorkedInPast12Months is not null 

	 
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
