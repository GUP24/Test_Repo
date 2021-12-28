Create Procedure stage.sp_TCS_JobLogic_FinastraUSA_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for FinastraUSA

Inputs : EmployersID
		JobID
		LoadLogID
		TestMode

Returns : None

Authors : Jay Buckley August 24,2020 TASK0462056

History:

Notes:

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)

	Set @varStoredProc = 'sp_TCS_JobLogic_FinastraUSA_T01'

	Begin Try
		/*****************************************************************************
		Get Customer Number from Employer Table
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from mapEmployers'

		Declare @CustomerNumber VARCHAR(9)
		
		Set @CustomerNumber = 
		(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

		/*****************************************************************************
		Update Header Record
		******************************************************************************/

		Set @varLogMsg = 'Update Header record client name and timnestamp'
		
		Update HDR
			Set HDR.CustomerName = EMP.EmployerName,
				HDR.ProcessDateTime = REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-')
		From DataIOTCSHeader HDR
			Inner Join mapEmployers EMP
				On EMP.mapEmployersID = @intClientID
		Where HDR.mapJobID = @intJobID
			and HDR.mapDirectionFlag = 0
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/********************************************************************************************
		Create FMLA1 records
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
		)
	 
		SELECT 
			getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'05'
			,@CustomerNumber		-- CustomerNumber
			,C.Field1				-- EmployeeID
			,LEFT(C.Field4,10)		-- EmployeeHomePhone
		From DataIOGeneric_200 C 
		Where MapJobID = @intJobID
				And   C.Field1 != 'EEID'
				
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/********************************************************************************************
		Create FMLA2 records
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
		
		SELECT  
			getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'06'
			,@CustomerNumber							--CustomerNumber
			,C.Field1									--EmployeeID
			,C.Field5									--ManagerFirstName
			,C.Field6									--ManagerLastName
			,C.Field7									--ManagerEmail
			,'125000'									--HoursWorkedInPast12Months
			,C.Field8									--SalaryorHourlyWageIndicator	
			,'N'										--WorkOnSunday	
			,'Y'										--WorkOnMonday	
			,'Y'										--WorkOnTuesday	
			,'Y'										--WorkOnWednesday	
			,'Y'										--WorkOnThursday	
			,'Y'										--WorkOnFriday	
			,'N'										--WorkOnSaturday	
			,'N'										--DoDaysOffChangeDuringLeave	
			,Demo.Occupation							--EmployeeJobTitle
			,'Finastra USA Corp.'						--OfficeName	
			,'000001'	  								--ReportingGroup	

			From DataIOGeneric_200 C
				Left Join DataIOTCSDemo Demo
					On Demo.mapJobID = @intJobID
						and Demo.EmployeeID = C.Field1
						and Demo.mapDirectionFlag = 0
			Where C.MapJobID = @intJobID
				And   C.Field1 != 'EEID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
	/*****************************************************************************
		Update Trailer Record Counts
	******************************************************************************/

		Set @varLogMsg = 'Update Trailer Record Counts'
		Declare @intTotalFMLA1DataRecords int
		Declare @intTotalFMLA2DataRecords int

		Set @intTotalFMLA1DataRecords = (SELECT COUNT(*)
					FROM DataIOTCSFMLA1
					WHERE mapClientID = @intClientID
					AND mapJobID = @intJobID
					AND mapErrorCode IS NULL)
		Set @intTotalFMLA2DataRecords = (SELECT COUNT(*)
					FROM DataIOTCSFMLA2
					WHERE mapClientID = @intClientID
					AND mapJobID = @intJobID
					AND mapErrorCode IS NULL)


		Update Trlr
		Set Trlr.TotalFMLA1DataRecords = REPLACE(STR(@intTotalFMLA1DataRecords, 9), ' ', '0'),
			Trlr.TotalFMLA2DataRecords = REPLACE(STR(@intTotalFMLA2DataRecords, 9), ' ', '0')
		From DataIOTCSTrailer Trlr
		Where Trlr.mapJobID = @intJobID
			AND Trlr.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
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

		--This wilAl Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End

go
dba.stagetodbo
go