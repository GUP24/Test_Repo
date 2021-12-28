Create Procedure stage.sp_TCS_JobLogic_Ally_IntermittentLeaves (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS file processor

	Inputs : ClientID
	JobID
	SystemId
	JobRunLogID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Séamus Cunningham QC#201766 31-March-2015

	History:

	Notes:
	-- EXEC DBA.StageToDBO

	Sample:

	Declare @intClientID as int
	Declare @intJobID as int
	Declare @intSystemID as int
	Declare @intJobRunLogID as int
	Declare @intTestMode as int
	Declare @intAuditMode as int
	Declare @intTrackChanges as int

	Set @intClientID = 22054
	Set @intJobID = 3894
	Set @intSystemID = 3
	Set @intLogLoadID = -1
	Set @intJobRunLogID = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0


	EXEC dbo.sp_TCS_JobLogic_Norton_IntermittentLeaves @intClientID,
	@intJobID,
	@intSystemId,
	@intJobRunLogID,
	@intTestMode,
	@intAuditMode,
	@intTrackChanges
	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)

	Declare @vcRegValue varchar(255)
	Declare @dteRunDate DateTime
	Declare @ReportBeginDate VarChar(8)
	Declare @iRunLogId Int

	/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID int
	DECLARE @intLogLoadID int
	DECLARE @intTestMode int
	DECLARE @intAuditMode int
	DECLARE @intTrackChanges int

	SET @intEmployersID = 20001
	SET @intJobsID = 1382
	SET @intLogLoadID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set NoCount On

	Set @varStoredProc = 'sp_TCS_JobLogic_Ally_IntermittentLeaves'

	Begin Try

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Get Run Date
		*******************************************************************/
		Set @varLogMsg = 'Get Report Begin Date'

		Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT

		If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0)
		Begin
			Set @dteRunDate = GetDate()
		End
		Else
		Begin
			Set @dteRunDate = Convert (DateTime, @vcRegValue)
		End

		Set @ReportBeginDate = Convert(Varchar,DATEADD(dd, -(DATEPART(dw, @dteRunDate)-1), @dteRunDate),112)

		Set @varLogMsg = @varLogMsg + ': ' + @ReportBeginDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		Get DataIOFMLLeaveProtectionStatus
		******************************************************************************/
		Set @varLogMsg = 'Get DataIOFMLLeaveProtectionStatus'

		Select
			EventId,
			PeriodId,
			SubString (Max (Right ('0000' + Cast (PeriodID As VarChar(3)),4) +	Case ProtectionStatusDescription
																					When 'Approved' Then '6Approved'
																					When 'APPROVED-NON COUNT' Then '5Approved'
																					When 'Pending' Then '4Pending'
																					When 'Cancelled' Then '3Cancelled'
																					When 'Cancelled-Error' Then '3Cancelled'
																					When 'Denied' Then '2Denied'
																					Else '4Pending'
																				End),6,25) As ProtectionStatusDescription
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus (NoLock)
		Where mapJobId = @intJobID
		Group By EventId,PeriodId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		Write Detail Records
		******************************************************************************/
		Set @varLogMsg = 'Write Detail Records'

		Insert Into DataIOGenericFMLA (
			mapDataChangeDate, 
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
			KeyField1, 
			KeyField2, 
			KeyField3, 
			Field1, 
			Field2, 
			Field3, 
			Field5, 
			Field7, 
			Field8, 
			Field9, 
			Field20)
		Select Distinct
			getdate(),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'D',
			Cast (Ev.EventId As VarChar) + Case L.PeriodTypeCode
												When 'INT' Then Stat.ProtectionStatusDescription
												Else 'Cancelled'
											End,
			Convert (VarChar, Lv.BeginDate, 112) + SubString (Convert (VarChar, Lv.BeginDate , 109),13,8) + Right (Convert (VarChar, Lv.BeginDate , 109),2),
			Convert (VarChar, Lv.EndDate, 112) + SubString (Convert (VarChar, Lv.EndDate , 109),13,8) + Right (Convert (VarChar, Lv.EndDate , 109),2),
			Rtrim(Emp.LastName) + ', ' + Rtrim(Emp.FirstName),
			Rtrim(Ind.EmployeeID),
			R8.OrganizationGroupIdentifier,
			Convert (VarChar, Lv.BeginDate, 112),
			SubString (Convert (VarChar, Lv.BeginDate , 109),13,8) + Right (Convert (VarChar, Lv.BeginDate , 109),2),
			SubString (Convert (VarChar, Lv.EndDate , 109),13,8) + Right (Convert (VarChar, Lv.EndDate , 109),2),
			Case L.PeriodTypeCode
				When 'INT' Then Stat.ProtectionStatusDescription
				Else 'Cancelled'
			End,
			Ev.EventID
		From DataIOFMLLeaveIntermittentAbsence Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = Lv.mapJobID
			And Ev.EventID = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On Emp.mapJobID = Lv.mapJobID
			And Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOTCSDemo Ind
			On Ind.mapJobID = Lv.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
/*
		Inner Join DataIOFMLLeaveProtectionStatus Lps
			On Lps.mapjobid = Lv.mapJobID
			And Lps.EventID = Lv.EventID
			And Lps.PeriodID = Lv.PeriodID
*/
		Inner Join DataIOFMLLeave L
			On L.mapJobID = Lv.mapJobID
			And L.EventID = Lv.EventID
			And L.PeriodID = Lv.PeriodID
		Left Join dwMapRecord8 R8
			On R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Inner Join #TmpLeaveStatus Stat
			On	Stat.EventId = Lv.EventId
			And Stat.PeriodId = Lv.PeriodId
		Where	Lv.mapJobID = @intJobID
			And Convert (VarChar, LV.BeginDate, 112) >= '20140101'
			And Convert (VarChar, LV.BeginDate, 112) < Convert (VarChar,  @dteRunDate, 112)


			And Lv.HoursAbsentQuantity <> 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		Update Intermittent Hours
		******************************************************************************/
		Set @varLogMsg = 'Update Intermittent Hours'

		Update F
			Set Field6 = Lv.HoursAbsentQuantity
		From DataIOGenericFMLA F
		Inner Join (Select
						EventID,
						Convert (VarChar, BeginDate, 112) As LeaveBeginDate,
						SubString (Convert (VarChar, BeginDate , 109),13,8) + Right (Convert (VarChar, BeginDate , 109),2) As LeaveBeginTime,
						SubString (Convert (VarChar, EndDate , 109),13,8) + Right (Convert (VarChar, EndDate , 109),2) As LeaveEndTime,
						Max (HoursAbsentQuantity) As HoursAbsentQuantity
					From DataIOFMLLeaveIntermittentAbsence
					Where mapJobID = @intJobID
					Group By
						EventID,
						Convert (VarChar, BeginDate, 112),
						SubString (Convert (VarChar, BeginDate , 109),13,8) + Right (Convert (VarChar, BeginDate , 109),2),
						SubString (Convert (VarChar, EndDate , 109),13,8) + Right (Convert (VarChar, EndDate , 109),2)) Lv
			On	Lv.EventID = F.Field20
			And Lv.LeaveBeginDate = F.Field5
			And Lv.LeaveBeginTime = F.Field7
			And Lv.LeaveEndTime = F.Field8
		Where F.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		Update Date Reported
		- Correct duplicate records when using the Date Reported field.
		******************************************************************************/

		Set @varLogMsg = ' Update Date Date Reported'

		Update F
			Set F.Field4 = DataIO.Date_Reported
		From DataIOGenericFMLA F
		Inner Join (Select
						Lv.EventId
						,Convert (VarChar, Lv.BeginDate, 112)
						+ SubString (Convert (VarChar, Lv.BeginDate , 109),13,8)
						+ Right (Convert (VarChar, Lv.BeginDate , 109),2) as KeyField2
						,Convert (VarChar, Lv.EndDate, 112)
						+ SubString (Convert (VarChar, Lv.EndDate , 109),13,8)
						+ Right (Convert (VarChar, Lv.EndDate , 109),2) As KeyField3,
						Min(Convert (VarChar, Lv.ReportDate, 112)) as Date_Reported
					From DataIOFMLLeaveIntermittentAbsence Lv
					Where Lv.mapJobID = @intJobID
					Group By
						EventId,
						Convert (VarChar, Lv.BeginDate, 112)
						+ SubString (Convert (VarChar, Lv.BeginDate , 109),13,8)
						+ Right (Convert (VarChar, Lv.BeginDate , 109),2),
						Convert (VarChar, Lv.EndDate, 112)
						+ SubString (Convert (VarChar, Lv.EndDate , 109),13,8)
						+ Right (Convert (VarChar, Lv.EndDate , 109),2)) DataIO
			On	DataIO.EventId = F.Field20
			And DataIO.KeyField2 = F.KeyField2
			And DataIO.KeyField3 = F.KeyField3
		Where F.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		If RestoreArchiveFromLoadLogID is not -1
		>>> Update Date Sent to Payroll
		- Get previous reported dates from Archive
		---------------------------------------------
		- Then update remaining records with current run date
		******************************************************************************/
		Set @varLogMsg = ' Update Date Sent to Payroll'

		if @iRunLogId <> -1
		Begin

			Update F
				Set F.Field10 = ArcData.Field10
			From DataIOGenericFMLA F
			Inner Join (Select
						Arc.KeyField1,
						Arc.KeyField2,
						Arc.KeyField3,
						Arc.Field10
						From ArchiveDataIOGenericFMLAHistory Arc
						Where
							Arc.mapJobID = @intJobID
							and Arc.mapArchiveBeginLogID <= @iRunLogId
							and mapArchiveEndLogID >= @iRunLogId) ArcData
				On	ArcData.KeyField1 = F.KeyField1
				And ArcData.KeyField2 = F.KeyField2
				And ArcData.KeyField3 = F.KeyField3
			Where F.mapJobId = @intJobID

		End

		Update F
			Set F.Field10 = Convert (VarChar,@dteRunDate, 112)
		From DataIOGenericFMLA F
		Where
			F.mapJobId = @intJobID
		and F.Field10 is null
		And Convert (VarChar, F.Field5, 112) < Convert (VarChar,@dteRunDate, 112)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*****************************************************************************
		Error out records not reported in current week
		ISD(QC:202120):
		- Each week will start as a new week of data.
		- Each week will keep a running total for Monday, Wednesday and Friday and then well drop for the next week.
		- Each week will capture a weeks worth of data.
		******************************************************************************/
		Set @varLogMsg = 'Error Out Records not reported in current week'

		Update F
			Set F.mapErrorCode = 101
		From DataIOGenericFMLA F
		Where
			F.mapJobId = @intJobID
		and F.Field10 < @ReportBeginDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch

		--Get the SP Name From the SysObjects Table
		Select @varSPName = object_name(@@procid)
		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0

		RaisError(@varMessage, 16, 1)

	End Catch

End


go
dba.stagetodbo
go
