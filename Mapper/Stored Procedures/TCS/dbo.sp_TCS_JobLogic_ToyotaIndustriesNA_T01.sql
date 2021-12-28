Create Procedure stage.sp_TCS_JobLogic_ToyotaIndustriesNA_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for ToyotaIndustries North America

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley February 20, 2019 TASK0302923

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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_ToyotaIndustriesNA_T01'

	Begin Try
	
		/******************************************************************                                                                    
	
		  Set Run Date                                                                    
	
		*******************************************************************/                                                                     
		SET @varLogMsg = 'Set Run Date'                                                            

		EXEC sp_mapGetDBRegValue @intClientID,                                                           
			@intJobID,                                                           
			'JobRunDate',                           
			@vcRegValue OUTPUT                                                          
	
		IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
		BEGIN                                                          
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
		END                                                
		ELSE                                                          
		BEGIN                                                       
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
		END

	/******************************************************************
	Create NY DBL Coverage records 
	******************************************************************/
	Set @varLogMsg = 'Create NY DBL Coverage - for EEs w/NY Work State and no 0008 Coverage'
		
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
		Demo.CustomerNumber,
		Demo.EmployeeID,											-- EmployeeID
		'0008',														-- Product,
		'00912093',													-- Policy,
		'0002', 													-- Division
		'003', 														-- PolicyEligibilityGroupClass,
		'01', 														-- Choice,
		Case 														-- Effecive Date of Coverage
			When Convert(VarChar,Cast(Demo.HireDate As DateTime),111) > '2019/01/01' THEN Demo.HireDate
			ELSE '01/01/2019'
		END,
		NULL,														-- Termination Date
		'00000000', 												-- Earnings,
		'WK ',														-- EarningsPeriod,
		'026000' 													-- EmployeePostTaxContribution
	From DataIOTCSDemo Demo
		Inner Join DataIOTCSCoverage C
			On C.mapJobID = Demo.mapJobID
			AND C.mapDirectionFlag = 0
			AND C.EmployeeID = Demo.EmployeeID
			AND NOT Exists (Select * from DataIOTCSCoverage C2
						Where C2.mapJobID = C.mapJobID
							AND C2.mapDirectionFlag = 0
							AND C2.EmployeeID = C.EmployeeID
							AND C2.Product = '0008')
   	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
		AND Demo.WorkStateProvince = 'NY'
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/*****************************************************************************
	Error out Existing Trailer records
	******************************************************************************/
	Set @varLogMsg = 'Error out Existing Trailer records'
	
	UPDATE DataIOTCSTrailer
		SET mapErrorCode = 99
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND DataIOTCSTrailer.mapRecordID <> (select TOP 1 mapRecordID from DataIOTCSTrailer where mapJobID = @intJobID
					AND mapDirectionFlag = 0)
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	Set @varLogMsg = 'Update Trailer Counts'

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