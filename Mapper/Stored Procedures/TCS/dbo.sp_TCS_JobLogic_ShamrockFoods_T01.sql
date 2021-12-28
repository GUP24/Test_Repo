Create Procedure stage.sp_TCS_JobLogic_ShamrockFoods_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for Shamrock Foods

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley	12/31/2020

	History : Jay Buckley 12/1/2021 added code to default product 0192 earnings and earnings period
					also defaulting Date of Last Salary Change to spaces when the EE only has a coverage
					record for product 0192.
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
    Declare	@dteRunDate as datetime
	Declare @ConFigID as Varchar(50)
	Declare @CustomerNumber as Varchar(9)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 60000
	SET @intJobID = 
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_ShamrockFoods_T01'

	Begin Try
	/******************************************************************
    Set Run Date
    *******************************************************************/
    SET @varLogMsg = 'Set Run Date'

    EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT                                                          

    IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
		BEGIN
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
		END
	ELSE
		BEGIN
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)
		END

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Coverage Earnings and Earnings Period
    *******************************************************************/
    SET @varLogMsg = 'Update Coverage Earnings and Earnings Period - Loop 1'

	--- First Loop from DIG300
	Update COV
		Set COV.Earnings = RIGHT('00000000'+REPLACE(REPLACE(DIG3.Field57,' ',''),'.',''),8),
			COV.EarningsPeriod = DIG3.Field58
	From DataIOTCSCoverage COV
		Inner Join DataIOGeneric_300 DIG3
			On DIG3.mapClientID = @intClientID
			And DIG3.mapJobID = @intJobID
			And RIGHT('000000000'+DIG3.Field3,9) = RIGHT('000000000'+COV.EmployeeID,9)
			And RIGHT('0000'+DIG3.Field50,4) = COV.Product
	Where COV.mapClientID = @intClientID
			And COV.mapJobID = @intJobID
			And COV.mapErrorCode is NULL
			And RIGHT('0000'+DIG3.Field50,4) is not NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	--- Second Loop from DIG300
   SET @varLogMsg = 'Update Coverage Earnings and Earnings Period - Loop 2'

	Update COV
		Set COV.Earnings = RIGHT('00000000'+REPLACE(REPLACE(DIG3.Field67,' ',''),'.',''),8),
			COV.EarningsPeriod = DIG3.Field68
	From DataIOTCSCoverage COV
		Inner Join DataIOGeneric_300 DIG3
			On DIG3.mapClientID = @intClientID
			And DIG3.mapJobID = @intJobID
			And RIGHT('000000000'+DIG3.Field3,9) = RIGHT('000000000'+COV.EmployeeID,9)
			And RIGHT('0000'+DIG3.Field60,4) = COV.Product
	Where COV.mapClientID = @intClientID
			And COV.mapJobID = @intJobID
			And COV.mapErrorCode is NULL
			And RIGHT('0000'+DIG3.Field60,4) is not NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	--- Third Loop from DIG300
   SET @varLogMsg = 'Update Coverage Earnings and Earnings Period - Loop 3'

	Update COV
		Set COV.Earnings = RIGHT('00000000'+REPLACE(REPLACE(DIG3.Field77,' ',''),'.',''),8),
			COV.EarningsPeriod = DIG3.Field78
	From DataIOTCSCoverage COV
		Inner Join DataIOGeneric_300 DIG3
			On DIG3.mapClientID = @intClientID
			And DIG3.mapJobID = @intJobID
			And RIGHT('000000000'+DIG3.Field3,9) = RIGHT('000000000'+COV.EmployeeID,9)
			And RIGHT('0000'+DIG3.Field70,4) = COV.Product
	Where COV.mapClientID = @intClientID
			And COV.mapJobID = @intJobID
			And COV.mapErrorCode is NULL
			And RIGHT('0000'+DIG3.Field70,4) is not NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Coverage Earnings and Earnings Period for product 0192
    *******************************************************************/
    SET @varLogMsg = 'Update Coverage Earnings and Earnings Period - Product 0192'

	Update COV
		Set COV.Earnings = '00000000',
			COV.EarningsPeriod = 'WK '
	From DataIOTCSCoverage COV
	Where COV.mapClientID = @intClientID
			And COV.mapJobID = @intJobID
			And COV.mapErrorCode is NULL
			And COV.Product = '0192'
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/******************************************************************
    Update Coverage Employee ID
	*******************************************************************/
    SET @varLogMsg = 'Update Coverage Employee ID'

	Update COV
		Set COV.EmployeeID = DEMO.EmployeeID
	From DataIOTCSCoverage COV
		Inner Join DataIOTCSDemo DEMO
			On DEMO.mapClientID = @intClientID
			And DEMO.mapJobID = @intJobID
			And DEMO.EmployeeTaxPayerID = RIGHT('000000000'+COV.EmployeeID,9)
	Where COV.mapClientID = @intClientID
			And COV.mapJobID = @intJobID
			And COV.mapErrorCode is NULL
			And DEMO.EmployeeID is not NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/*****************************************************************************
	Update Hours Worked from car Table
	******************************************************************************/
	-- Get Job run date from Job Registry (if any)

	Set @varLogMsg = 'Get Job run date from Job registry'			
	-- If so then insert new Job registry key OR Update existing one.

	Declare @varRunDate date
	
	IF exists (Select * from mapJobsRegistry Where mapJobsID = @intJobID and KeyValue ='JobRunDate')
		BEGIN
			SET @varRunDate = (Select cast(Value as date) from mapJobsRegistry Where mapJobsID = @intJobID and KeyValue ='JobRunDate')
		END
	ELSE
		BEGIN
			SET @varRunDate = cast(getdate() as date)
		END

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Set @varLogMsg = 'Update Hours Worked from car Table'

	Declare @intRecCnt varchar(5)
	Declare @varSQL varchar(max)


	select @intRecCnt = Field1 
	from mapJobDataConfig
	where
	mapjobid = @intJobID
	AND dateadd(year, -1, @varRunDate)  between cast(Field3 as date) and cast(Field4 as date)

--	select @intRecCnt, 'Field value'
	SET @varSQL = 'SELECT Field1, CAST(FIELD' + @intRecCnt + ' AS INT)'
	SELECT @varSQL

	WHILE (cast(@intRecCnt as int) < 56  )
	 BEGIN    
	--		If (@intRecCnt < 52)
	--		BEGIN
				Set @intRecCnt = Cast(@intRecCnt as int) + 1
				set @varSQL = @varSQL + '+ CAST(' + 'Field' + cast(@intRecCnt as varchar(2)) + ' AS INT)'
	--			SELECT 'Record Count', @intRecCnt
	--		END
	END
	SET @varSQL = @varSQL + ' FROM carShamrockHrsWorked WHERE field1 != ''EEID Number'''

	CREATE TABLE #tmpHrsWrkd (EEID varchar(20), HrsWorked int)
	INSERT INTO #tmpHrsWrkd (EEID, HrsWorked)
	EXEC(@varSQL)
	
	UPDATE fmla2
	SET HoursWorkedInPast12Months = RIGHT('000000' + CAST(CAST(FMLA2.HoursWorkedInPast12Months AS INT) + t.HrsWorked AS VARCHAR(10)),6)
	FROM DataIOTCSFMLA2 fmla2 
			INNER JOIN #tmpHrsWrkd t
				ON fmla2.EmployeeID = t.EEID
	Where fmla2.MapJobID = @intJobID
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
    Update Demo Date of Last Salary Change
	*******************************************************************/
    SET @varLogMsg = 'Create and Update TMP table with EEs only having 0192'

	Create TABLE #TMP_Cov
		(EmployeeID nvarchar(25), CovRecCnt int, Product nvarchar(25))

	Insert into #TMP_Cov
	Select distinct EmployeeID, Count(EmployeeID), NULL
	From DataIOTCSCoverage
		Where mapClientID = @intClientID
			And mapJobID = @intJobID
			And mapErrorCode is NULL
	Group by EmployeeID

	Delete from #TMP_Cov
	Where CovRecCnt > 1

	Update T
		Set T.Product = (Select C.Product from DataIOTCSCoverage C
						Where C.mapClientID = @intClientID
							And C.mapJobID = @intJobID
							And C.mapErrorCode is NULL
							and C.EmployeeID = T.EmployeeID)
	From #TMP_Cov T

	Delete from #TMP_Cov
	Where Product != '0192'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	SET @varLogMsg = 'Update Demo Date of Last Salary Change'

	Update D
		Set D.DateofLastSalaryChange = NULL
	From DataIOTCSDemo D
	Inner Join #TMP_Cov T
		On T.EmployeeID = D.EmployeeID
	Where D.mapClientID = @intClientID
		And D.mapJobID = @intJobID
		And D.mapErrorCode is NULL
		And D.EmployeeID = T.EmployeeID

	Drop table #TMP_Cov

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	End Try
	
	Begin Catch
	
	--Get the SP name
	Select @varSPName = object_name(@@procid)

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