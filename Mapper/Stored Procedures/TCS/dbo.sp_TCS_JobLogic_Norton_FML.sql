Create Procedure stage.sp_TCS_JobLogic_Norton_FML (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run FML job-specific logic for Norton HealthCare

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Ray Shannon 05-May-2016

	History :

	Notes : New Feed QC #207414
	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate DateTime
	Declare @intArchiveId int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 22056
	SET @intJobID = 3336
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	Begin Try

		Set @varStoredProc = 'sp_TCS_JobLogic_Norton_FML'

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'JobRunDate',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @dteRunDate = GetDate()
		End
		Else Begin
			Set @dteRunDate = Convert (DateTime, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
			Set @intArchiveId = -1
		End
		Else
		Begin
			Set @intArchiveId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intArchiveId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Get Sent RTW Dates
		*******************************************************************/	
		Set @varLogMsg = 'Get Sent RTW Dates'

		Select
			KeyField1 As EventId,
			Field3 As RTWDate
		Into #TmpRTWDates
		From ArchiveDataIOGenericFMLAHistory
		Where	mapJobId = @intJobID
			And	mapArchiveBeginLogID <= @intArchiveId
			And	mapArchiveEndLogID >= @intArchiveId
			And	mapDirectionFlag = 0
			And mapRecordType = 'RTW'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		1. 'LEAVE - PROTECTED' - Earliest Effective date.
		*******************************************************************/
		Set @varLogMsg = 'Leave - Protected'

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
			Field4,
			Field5,
			Field50,
			Field51)
		Select Distinct
			@dteRunDate,
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'D',
			Lv.EventID,
			Cast(Lv.EventID as varchar) + Cast(LV.PeriodID as varchar),
			LPT.ShortDescription,
			SubString(Ind.EmployeeTaxpayerID,6,4),
			Rtrim (Ind.EmployeeID),
			'LEAVE',
			Convert (VarChar, Cast(Lv.BeginDate As DateTime),112),
			'PROTECTED',
			Lv.EventID,
			Lv.PeriodID
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOFMLLeave Lv
			ON	Lv.mapJobID = Ev.mapJobID
			And Lv.EventID = Ev.EventID
			And Lv.PeriodTypeCode = 'FULL'
		Inner Join DataIOTCSDemo Ind
			ON	Ind.mapJobID = Ev.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLLeaveProtectionStatus Lps
			ON	Lps.mapjobid = Ev.mapJobID
			And Lps.EventID = Lv.EventID
			And Lps.PeriodID = Lv.PeriodID
		Left Outer Join DataIOFMLRefReasonForLeave Rfl
			ON	Rfl.ID = Ev.ReasonForLeaveID
			And Rfl.mapJobID = @intJobID
		Left Outer Join DataIOFMLRefLeaveProtectionType LPT
			On	LPT.mapJobID = Lps.mapJobId
			And LPT.ProtectionTypeID = Lps.ProtectionTypeID
		Where	Ev.mapJobID = @intJobID
			And Lps.ProtectionStatusDescription like 'Approved%'
			And Cast (Lv.BeginDate As DateTime) = (Select Min (Cast (Lv2.BeginDate As Datetime))
								From DataIOFMLLeave Lv2
								Left Join #TmpRTWDates RTW
									On RTW.EventId = Lv2.EventId
								Where	Lv2.EventID = Ev.EventID
									And Lv2.mapJobID = Ev.mapJobID
									And Lv2.PeriodTypeCode = 'FULL'
									And Lv2.CurrentStatus = 'Approved'
									And  Cast(Lv2.BeginDate As DateTime) >= Cast (IsNull (RTW.RTWDate,'1900-01-01') As DateTime))
			And Cast(Lv.BeginDate as datetime) <= @dteRunDate
			And LPT.ShortDescription in ('FMLA','Norton Parental Leav')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		2. 'LEAVE - NOT PROTECTED' - Earliest Effective date.
		*******************************************************************/
		Set @varLogMsg = 'Leave - Not Protected'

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
			Field4,
			Field5,
			Field50,
			Field51)
		Select Distinct
			@dteRunDate,
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'D',
			Lv.EventID,
			Cast(Lv.EventID As VarChar) + Cast(LV.PeriodID As VarChar),
			LPT.ShortDescription,
			SubString(Ind.EmployeeTaxpayerID,6,4),
			RTrim (Ind.EmployeeID),
			'LEAVE',
			Convert (VarChar, Cast(Lv.BeginDate As DateTime),112),
			'NOTPROTECTED',
			Lv.EventID,
			Lv.PeriodID
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And Lv.EventID = Ev.EventID
			And Lv.PeriodTypeCode = 'FULL'
		Inner Join DataIOTCSDemo Ind
			On	Ind.mapJobID = Ev.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLLeaveProtectionStatus Lps
			On	Lps.mapjobid = Ev.mapJobID
			And Lps.EventID = Lv.EventID
			And Lps.PeriodID = Lv.PeriodID
		Left Outer Join DataIOFMLRefReasonForLeave Rfl
			On	Rfl.ID = Ev.ReasonForLeaveID
			And Rfl.mapJobID = @intJobID
		Left Outer Join DataIOFMLRefLeaveProtectionType LPT
			On	LPT.mapJobID = Lps.mapJobId
			And LPT.ProtectionTypeID = Lps.ProtectionTypeID
		Where	Ev.mapJobID = @intJobID
			And	Lps.ProtectionStatusDescription like 'Approved%'
			And Cast (Lv.BeginDate As DateTime) = (Select Min (Cast (Lv2.BeginDate As Datetime))
								From DataIOFMLLeave Lv2
								Left Join #TmpRTWDates RTW
									On RTW.EventId = Lv2.EventId
								Where	Lv2.EventID = Ev.EventID
									And Lv2.mapJobID = Ev.mapJobID
									And Lv2.PeriodTypeCode = 'FULL'
									And Lv2.CurrentStatus = 'Approved'
									And  Cast(Lv2.BeginDate As DateTime) >= Cast (IsNull (RTW.RTWDate,'1900-01-01') As DateTime))
			And	Cast(Lv.BeginDate As DateTime) <= @dteRunDate
			And	LPT.ShortDescription Not In ('FMLA','%STD%','Norton Parental Leav')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		3. 'STD - NOT PROTECTED' - Earliest Effective date.
		*******************************************************************/
		Set @varLogMsg = 'STD - Leave Not Protected'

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
			Field4,
			Field5,
			Field50,
			Field51)
		Select Distinct
			@dteRunDate,
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'D',
			Lv.EventID,
			Cast(Lv.EventID As VarChar) + Cast(LV.PeriodID As VarChar),
			CL.LongDescription,
			SubString(Ind.EmployeeTaxpayerID,6,4),
			RTrim (Ind.EmployeeID),
			'STD',
			Convert (VarChar, Cast(Lv.BeginDate As DateTime),112),
			'NOTPROTECTED',
			Lv.EventID,
			Lv.PeriodID
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And Lv.EventID = Ev.EventID
			And Lv.PeriodTypeCode = 'FULL'
		Inner Join DataIOTCSDemo Ind
			On	Ind.mapJobID = Ev.mapJobID
			And	Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLLeaveProtectionStatus Lps
			On	Lps.mapjobid = Ev.mapJobID
			And	Lps.EventID = Lv.EventID
			And	Lps.PeriodID = Lv.PeriodID
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And	CL.ClassificationID = Lv.ClassificationID
		Where	Ev.mapJobID = @intJobID
			And	Lps.ProtectionStatusDescription like 'Approved%'
			And Cast (Lv.BeginDate As DateTime) = (Select Min (Cast (Lv2.BeginDate As Datetime))
								From DataIOFMLLeave Lv2
								Left Join #TmpRTWDates RTW
									On RTW.EventId = Lv2.EventId
								Where	Lv2.EventID = Ev.EventID
									And Lv2.mapJobID = Ev.mapJobID
									And Lv2.PeriodTypeCode = 'FULL'
									And Lv2.CurrentStatus = 'Approved'
									And  Cast(Lv2.BeginDate As DateTime) >= Cast (IsNull (RTW.RTWDate,'1900-01-01') As DateTime))
			And	CL.LongDescription in ('STD')
			And	EV.OpenLeaveIndicatorCode not in ('C')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		4. 'Term Pending - TERMPENDING' - Earliest Effective date.
		*******************************************************************/
		Set @varLogMsg = 'TERMPENDING - TERMPENDING'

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
		Field4,
		Field5,
		Field50,
		Field51)
		Select Distinct
			@dteRunDate,
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'D',
			Lv.EventID,
			Cast(Lv.EventID As VarChar) + Cast(LV.PeriodID As VarChar),
			CL.LongDescription,
			SubString(Ind.EmployeeTaxpayerID,6,4),
			RTrim (Ind.EmployeeID),
			'TERMPENDING',
			Convert (VarChar, Cast(Lv.BeginDate As DateTime),112),
			'TERMPENDING',
			Lv.EventID,
			Lv.PeriodID
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And	Lv.EventID = Ev.EventID
			And Lv.PeriodTypeCode = 'FULL'
		Inner Join DataIOTCSDemo Ind
			On	Ind.mapJobID = Ev.mapJobID
			And	Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLLeaveProtectionStatus Lps
			On	Lps.mapjobid = Ev.mapJobID
			And	Lps.EventID = Lv.EventID
			And	Lps.PeriodID = Lv.PeriodID
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And	CL.ClassificationID = Lv.ClassificationID
		Where	Ev.mapJobID = @intJobID
			And	Lps.ProtectionStatusDescription like 'Approved%'
			And Cast (Lv.BeginDate As DateTime) = (Select Min (Cast (Lv2.BeginDate As Datetime))
								From DataIOFMLLeave Lv2
								Left Join #TmpRTWDates RTW
									On RTW.EventId = Lv2.EventId
								Where	Lv2.EventID = Ev.EventID
									And Lv2.mapJobID = Ev.mapJobID
									And Lv2.PeriodTypeCode = 'FULL'
									And Lv2.CurrentStatus = 'Approved'
									And  Cast(Lv2.BeginDate As DateTime) >= Cast (IsNull (RTW.RTWDate,'1900-01-01') As DateTime))
			And	CL.LongDescription in ('STD')
			And	EV.OpenLeaveIndicatorCode in ('C')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Confirmed RTW Records
		*******************************************************************/
		Set @varLogMsg = 'Confirmed RTW Records'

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
			Field3)
		Select Distinct
			@dteRunDate,
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'RTW',
			Ev.EventID,
			Ev.EventID,
			Ev.EventID,
			Rtrim (Ind.EmployeeID),
			SubString(Ind.EmployeeTaxpayerID,6,4),
			Convert (VarChar,Cast (Ev.RTWDate As DateTime), 112)
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOTCSDemo Ind
			On	Ind.mapJobID = Ev.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLLEave Lv
			On Lv.mapJobId = Ev.mapJobId
			And Lv.EventId = Ev.EventId
			And Lv.PeriodTypeCode = 'FULL'
			And	Lv.CurrentStatus Like 'Approved%'
		Left  Join tcsIndividualInfo TCS
			On	TCS.mapJobID = Ev.mapJobID
			And	Rtrim (Ind.EmployeeID) = SubString (TCS.EmployeeID, PatIndex ('%[^0 ]%', TCS.EmployeeID + ' '), Len(TCS.EmployeeID))
		Where Ev.mapJobID = @intJobID
			And Ev.RTWDate Is Not Null
			And Ev.RTWDateTypeCode = 'C'
			And Convert (VarChar,Cast (Ev.RTWDate As DateTime), 112) <= Convert (VarChar,@dteRunDate,112)
--			And	TCS.KeyEmployeeCode <>'Y'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
		/*****************************************************************
		Error out Exec employees that come across on the TCS file
		*****************************************************************/
		Set @varLogMsg = 'Error out Exec employees that on the TCS file'

		Update DataIOGenericFMLA
			Set mapErrorCode = '89'
		From DataIOGenericFMLA DIO
		Inner Join tcsIndividualInfo TCS
			On	DIO.mapJobID = TCS.mapJobID
			And	DIO.mapClientID = TCS.mapClientID
			And	DIO.Field2 = SubString (TCS.EmployeeID, PatIndex ('%[^0 ]%', TCS.EmployeeID + ' '), Len(TCS.EmployeeID))
		Where	DIO.mapJOBID = @intJobID
			And mapRecordType = 'D'
			And	TCS.KeyEmployeeCode = 'Y'
*/
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try
	/**********************************************************************************************
	**********************************************************************************************/
	Begin Catch

		--Get the SP Name
		Select @varStoredProc = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = Case @intError
								When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
								Else 'General Error at ' + Cast(@intError as varchar)
							End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0

		RaisError(@varMessage, 16, 1)

	End Catch
End
Go

Exec dba.stageToDbo
Go