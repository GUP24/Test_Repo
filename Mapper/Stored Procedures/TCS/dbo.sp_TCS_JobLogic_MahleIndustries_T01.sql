create Procedure stage.sp_TCS_JobLogic_MahleIndustries_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Mahle Industries

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Larry Huse 11/30/15 QC #204655

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	DECLARE @intTotalIndividualBasicDataRecords int
	DECLARE @intTotalCoverageRecords int
	DECLARE @intTotalPaymentDeductionRecords int
	DECLARE @intTotalFMLA1DataRecords int
	DECLARE @intTotalFMLA2DataRecords int

	declare @RecordCount int
	declare @MinRecordID int


	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22074
	SET @intJobID = 4110
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = object_name(@@procid)

	Begin Try
	


	update dbo.DataIOTCSHeader
	set CustomerName = 'MAHLE Industries, Incorporated'
		,ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000' 
	where mapJobID = @intJobID
	and mapErrorCode is null
	and CustomerNumber = '330950227'
	and mapDirectionFlag = 0

	/* For the second record, we want to error it out. */
	update dbo.DataIOTCSHeader
	set mapErrorCode = '99'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and CustomerNumber != '330950227'
	and mapDirectionFlag = 0

	select @RecordCount = count(*)
	from dbo.DataIOTCSHeader
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	/* if there is more than one header record, then we will identify the minimum mapRecordID and then
	set the errorCode = 99 for all of the other header records.
	*/
	if @RecordCount > 1
	begin
		select @MinRecordID = min(mapRecordID)
		from dbo.DataIOTCSHeader
		where mapJobID = @intJobID
		and mapErrorCode is null
		and mapDirectionFlag = 0

		update dbo.DataIOTCSHeader
		set mapErrorCode = '99'
		where mapJobID = @intJobID
		and mapErrorCode is null
		and mapRecordID != @MinRecordID
		and mapDirectionFlag = 0
	end

	/* For the second record, we want to error it out. */
	update dbo.DataIOTCSTrailer
	set mapErrorCode = '99'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and CustomerNumber != '330950227'
	and mapDirectionFlag = 0


	
	select @RecordCount = count(*)
	from dbo.DataIOTCSTrailer
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	/* if there is more than one trailer record, then we will identify the minimum mapRecordID and then
	set the errorCode = 99 for all of the other trailer records.
	*/

	if @RecordCount > 1
	begin
		select @MinRecordID = min(mapRecordID)
		from dbo.DataIOTCSTrailer
		where mapJobID = @intJobID
		and mapErrorCode is null
		and mapDirectionFlag = 0

		update dbo.DataIOTCSTrailer
		set mapErrorCode = '99'
		where mapJobID = @intJobID
		and mapErrorCode is null
		and mapRecordID != @MinRecordID
		and mapDirectionFlag = 0
	end

	update dbo.DataIOTCSDemo
	set CustomerNumber = '330950227'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	update dbo.DataIOTCSCoverage
	set CustomerNumber = '330950227'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	update dbo.DataIOTCSDeduction
	set CustomerNumber = '330950227'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	update dbo.DataIOTCSFMLA1
	set CustomerNumber = '330950227'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0

	update dbo.DataIOTCSFMLA2
	set CustomerNumber = '330950227'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0


	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	SET @varLogMsg = 'Update Trailer Counts'                                                                       
	                                                                      

	SET @varLogMsg = 'Get Record Counts'   
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get Demo Record Counts'  

	SELECT @intTotalIndividualBasicDataRecords = COUNT(*)
	FROM DataIOTCSDemo
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Coverage Record Counts'  

	SELECT @intTotalCoverageRecords = COUNT(*)
	FROM DataIOTCSCoverage
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Deduction Record Counts'  

	SELECT @intTotalPaymentDeductionRecords = COUNT(*)
	FROM DataIOTCSDeduction
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get FMLA1 Record Counts'  

	SELECT @intTotalFMLA1DataRecords = COUNT(*)
	FROM DataIOTCSFMLA1
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get FMLA2 Record Counts'  

	SELECT @intTotalFMLA2DataRecords = COUNT(*)
	FROM DataIOTCSFMLA2
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	/*****************************************************************************          
	 Insert Kindred Trailer Record Counts
	******************************************************************************/           

	SET @varLogMsg = 'Insert Trailer Record Counts'   

	UPDATE DOTR
	SET TotalIndividualBasicDataRecords = REPLACE(STR(@intTotalIndividualBasicDataRecords, 9), ' ', '0'),
		TotalCoverageRecords = REPLACE(STR(@intTotalCoverageRecords, 10), ' ', '0'),
		TotalPaymentDeductionRecords = REPLACE(STR(@intTotalPaymentDeductionRecords, 9), ' ', '0'),
		TotalFMLA1DataRecords = REPLACE(STR(@intTotalFMLA1DataRecords, 9), ' ', '0'),
		TotalFMLA2DataRecords = REPLACE(STR(@intTotalFMLA2DataRecords, 9), ' ', '0')	
	FROM DataIOTCSTrailer DOTR
	WHERE DOTR.mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	



       
	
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
