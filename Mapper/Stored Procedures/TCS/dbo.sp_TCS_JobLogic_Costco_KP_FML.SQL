Create Procedure stage.sp_TCS_JobLogic_Costco_KP_FML
				(
				@intClientID As int,
				@intJobID As int,
				@intSystemID As int,
				@intJobRunLogID As int,
				@intTestMode As int,
				@intAuditMode As int,
				@intTrackChanges As int
				)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for Costco - KP

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Ray Shannon 16/01/2018

	History :

	Notes : FMLA

	*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate DateTime
	Declare @sdteRunDate Varchar(8)
	Declare @key varchar(30)
	Declare @iRunLogId Int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 22043
	Set @intJobID = 2678
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/

	Begin Try

		Set @varStoredProc = OBJECT_NAME(@@PROCID)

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
		Else
		Begin
			Set @dteRunDate = Convert (DateTime, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @sdteRunDate = Convert (VarChar(8), @dteRunDate, 112)

		Set @varLogMsg = @varLogMsg + ' - ' + @sdteRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '3'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '2'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '1Cancelled'
				Else '4Pending'
			End),6,25) As LeaveStatus,
			'' As PLECProtection
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
			And LPT.LongDescription <> 'NY State DBL/PFL Combined'
			And LPT.LongDescription <> 'ADA - TRANSITION TO FULL DUTY'
		Where LPPS.mapJobID = @intJobID
			And L.PeriodTypeCode = 'Full'
		Group By
			LPPS.EventID,
			LPPS.PeriodID
		Order By
			LPPS.EventID,
			LPPS.PeriodID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update LS
			Set PLECProtection = Case When LPT.ShortDescription In ('Costco PLEC','Costco PLEC EXT') Then 'Y' Else '' End
		From #TmpLeaveStatus LS
		Inner Join DataIOFMLLeaveProtectionStatus LP
			On	LP.mapJobId = @intJobId
			And LP.EventId = LS.EventID
			And LP.PeriodId = LS.PeriodId
			And Case LP.ProtectionStatusDescription
					When 'APPROVED-NON COUNT' Then 'Approved'
					When 'Cancelled-Error' Then 'Cancelled'
					Else LP.ProtectionStatusDescription
				End = LS.LeaveStatus
		Inner Join DataIOFMLRefLeaveProtectionType LPT
					On	LPT.mapJobId = LP.mapJobId
					And LPT.ProtectionTypeID = LP.ProtectionTypeID 
		Where LPT.ShortDescription In ('Costco PLEC','Costco PLEC EXT')

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Header Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Header Record Mapping'

		Select @key = 'H'

		Insert Into DataIOGenericFMLA (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2)
		Select Distinct
			@intJobID,													-- mapJobID
			@intJobRunLogID,											-- mapJobRunLogID
			0,															-- mapDirectionFlag
			@intSystemID,												-- mapSystemID
			@intClientID,												-- mapClientID
			'H',														-- mapRecordType
			NULL,														-- mapActionCode
			NULL,														-- mapErrorCode
			@key,														-- KeyField1
			@key,														-- KeyField2
			@key,														-- KeyField3
			'H',														-- RecordType
			REPLACE(Convert(VarChar(10), @dteRunDate, 101),'/','')		-- Create Date

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping'

		Insert Into DataIOGenericFMLA (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,																				-- Record Type (Field1)
			Field2,																				-- Location Number (Field2)
			Field3,																				-- Location Name (Field3)
			Field4,																				-- Employee First Name (Field4)
			Field5,																				-- Employee Last Name (Field5)
			Field6,																				-- Employee Number (Field6)
			Field7,																				-- Salaried or Hourly (Field7)
			Field8,																				-- FTE (Field8)
			Field9,																				-- Date Of Hire (Field9)
			Field10,																			-- Location/State Province (Field10)
			Field11,																			-- Employee Status (Field11)
			Field12,																			-- LOA Reason Code (Field12)
			Field13,																			-- Unum Leave Reason (Field13)
			Field14,																			-- Leave Status (Field14)
			Field15,																			-- Leave Request Type (Field15)
			Field16,																			-- LOA Benefit Date (Field16)
			Field17,																			-- LOA Stop Date (Field17)
			Field18,																			-- Benefit End Date (Field18)
			Field19,																			-- Event Type (Field19)
			Field20,																			-- Deleted On (Field20)
			Field21,																			-- Deleted Reason (Field21)
			Field22,																			-- Job Title (Field22)
			Field23,																			-- Department (Field23)
			Field24,																			-- CIMS Number (Field24)
			Field25,																			-- Confirmed RTW (Field25)
			Field27,																			-- CIMS Number (Field27)
			Field28,																			-- Protection Of PLEC (Field28)
			Field40,																			-- Leave Begin Date
			Field41,																			-- Leave End Date
			Field42,																			-- RTW Date
			Field60)																			-- tracking the status 'O/C' (Field60)
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'D',																				-- mapRecordType
			NULL,																				-- mapActionCode
			NULL,																				-- mapErrorCode
			L.EventID,																			-- KeyField1
			L.EventID,																			-- KeyField2
			L.PeriodID,																			-- KeyField3
			'D',																				-- Record Type (Field1)
			Right('0000' + Convert(NVARCHAR, R8.DepartmentLocationText), 4),					-- Location Number (Field2)
			R8.DepartmentDescriptionText,														-- Location Name (Field3)
			Emp.FirstName,																		-- Employee First Name (Field4)
			Emp.LastName,																		-- Employee Last Name (Field5)
			IsNull(EMP.EmployeeID,R8.EmployeeIdentifier),										-- Employee Number (Field6)
			R8.FTE,																				-- Salaried or Hourly (Field7)
			Case
				When TCSDemo.WeeklyScheduledWorkHours = 40.00 Then 'Full Time'
				When TCSDemo.WeeklyScheduledWorkHours = 30.00 Then 'Part Time'
				When TCSDemo.WeeklyScheduledWorkHours = 20.00 Then 'Limited Part Time'
			End,																				-- FTE (Field8)
			Convert(VarChar(10),Cast(TCSDemo.HireDate As DateTime),101),						-- Date Of Hire (Field9)
			TCSDemo.WorkStateProvince,															-- Location/State Province (Field10)
			Case
				When R8.EmployeeStatusCode = 'Terminated' Then R8.EmployeeStatusCode
				When Convert (VarChar,Cast(L.EndDate As DateTime),112) > @sdteRunDate Then 'Leave'
				When EV.OpenLeaveIndicatorCode = 'O' Then 'Leave'
				When L.CurrentStatus = 'DENIED' and L.EndDate Like '3000%' Then R8.EmployeeStatusCode
				When Convert (VarChar,Cast(L.EndDate As DateTime),112) < @sdteRunDate Then R8.EmployeeStatusCode
				Else R8.EmployeeStatusCode
			End,																				-- Employee Status (Field11)
			Case
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				When CL.LongDescription Like '%WC%' Then '05'
				Else SAP.SAPLeaveReason
			End,																				-- LOA Reason Code (Field12)
			RFL.ShortDescription,																-- Unum Leave Reason (Field13)
			Case
				When L.CurrentStatus = 'DENIED' and L.EndDate Like '3000%' Then 'Closed'
				When Convert (VarChar,Cast(L.EndDate As DateTime),112) > @sdteRunDate Then 'Open'
				When Convert (VarChar,Cast(L.EndDate As DateTime),112) < @sdteRunDate Then 'Closed'
				When EV.OpenLeaveIndicatorCode = 'O' Then 'Open'
				Else 'Closed'
			End,																				-- Leave Status (Field14)
			'Continuous',																		-- Leave Request Type (Field15)
			Convert(VarChar(10),Cast(L.BeginDate As DateTime),101),								-- LOA Benefit Date (Field16)
			Case
				When L.EndDate Like '3000%' Then Null
				When Cast(L.EndDate As DateTime) > @dteRunDate Then Null
				Else Convert(VarChar(10),Cast(L.EndDate As DateTime),101)
			End,																				-- LOA Stop Date (Field17)
			R8.BillingPropertyIdentifier,														-- Leave Type (Field18)
			Cast(L.EventID As varchar) + '-' + Cast(L.PeriodID As Varchar),						-- Event Type (Field19)
			Null,																				-- Deleted On (Field20)
			Null,																				-- Deleted Reason (Field21)
			R8.JobDescriptionText,																-- Job Title (Field22)
			R8.DepartmentCode,																	-- Department (Field23)
			Lo.CMSNumber,																		-- CIMS Number (Field24)
			Null,																				-- Confirmed RTW (Field25)
			Case When L.CurrentStatus = 'DENIED' Then 'Y' End,									-- Denial Indicator (Field27)
			LPPS.PLECProtection,																-- Protection Of PLEC  (Field28)
			L.BeginDate,																		-- Leave Begin Date
			L.EndDate,																			-- Leave End Date
			Case Ev.RTWDateTypeCode When 'C' Then Ev.RTWDate End,								-- RTW Date
			EV.OpenLeaveIndicatorCode															-- Event Status (Field60)
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Left Join DataIOFMLRefReasonForLeave Rfl
			On	Rfl.ID = Ev.ReasonForLeaveID
			And	Rfl.mapJobID = ev.mapJobID
		Inner Join #TmpLeaveStatus LPPS
			On	LPPS.EventID = Ev.EventID
		Inner Join DataIOFMLLeave L
			On	L.mapJobID = Emp.mapJobID
			And	L.EventID = Ev.EventID
			And	L.PeriodId = LPPS.PeriodId
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Emp.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
			and Not (R8.TaxpayerIdentifier = '546817408' And R8.BillingPropertyIdentifier Is Null)
		Inner Join mapJobDataConfig JDC
			On JDC.mapJobDataConfigDetailID = 227
			And	JDC.mapJobID = Ev.mapJobId
			And	JDC.ActiveConfiguration = 1
			And JDC.Field1 = R8.DepartmentLocationText
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons SAP
			On	SAP.UnumID = RFL.ID
		Left Join CarCostcoCMSNumberLookup Lo
			On Lo.EventId = Ev.EventId
		Left Join carCostcoPFLExclusions Exc
			On	Exc.EventId = Ev.EventId
		Where	Ev.mapJobID = @intJobID
			And Convert (VarChar(10),Cast (L.BeginDate As DateTime),112) >= '20060101'
			And	IsNull(Emp.TaxPayerID,'') != ''
			And (   SAP.SAPLeaveReason Is Not Null
				 or RFL.ID In (15,9851)
				 or (	CL.LongDescription Like '%STATE%'
					 And CL.LongDescription Like '%Corp%')
				or RFL.ShortDescription = 'PANDEMIC'
				or CL.LongDescription Like '%WC%')
			And RFL.ShortDescription Not In ('MILITARY','FAMILY MILITARY')--,'MILITARY CAREGIVER')
			And L.CurrentStatus Not In ('Cancelled')
			And IsNull(EMP.EmployeeID,R8.EmployeeIdentifier) <> 'ABCD'
			And Ev.EventId <> '66131'
			And Not (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (ClosedReasonCode,'') = 'ERROR')
			And Not (	ev.openleaveindicatorcode = 'C'
				and L.CurrentStatus = 'Denied'
				And Not Exists (Select * From ArchiveDataIOGenericfmlahistory H 
								Where	H.mapJobID = 5712
									And H.mapRecordType = 'DT'
									And H.mapDirectionFlag = 0
									And IsNull(H.mapErrorCode,10) = '10'
									And H.mapActionCode In ('N','C')
									And H.keyfield1 = Cast (L.EventId As VarChar)))
--									And H.keyfield1 = L.EventId))
			And Not (Ev.CoverageType = 'PFL' And Cast (Ev.RequestDate As Date) < Cast (JDC.Field2 As Date) And Exc.EventId Is Null)
			And IsNull (Ev.CoverageType,'') <> 'DBLTT'
And IsNull (R8.EmployeeStatusCode,'')  <> 'Terminated'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Update End Date of Denied Leaves
		*******************************************************************/
		Set @varLogMsg = 'Update End Date of Denied Leaves'

		Update D2
			Set Field17 = D2.Field16,
				Field50 = IsNull (D2.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.mapErrorCode Is Null
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And ((   Cast (D.Field16 As DateTime) > Cast (D2.Field16 As DateTime)  And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) <= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime) 
				 or Cast (D.Field16 As DateTime) >= Cast (D2.Field16 As DateTime)  And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) < Cast (IsNull (D2.Field17,'01/01/3000') As DateTime)))
			And D2.Field27 = 'Y'
			And D2.Field17 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Create Audit Records
		*******************************************************************/
		Set @varLogMsg = 'Create Audit Records'

		Insert Into DataIOGenericFMLA (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,																				-- Record Type (Field1)
			Field2,																				-- Location Number (Field2)
			Field3,																				-- Location Name (Field3)
			Field4,																				-- Employee First Name (Field4)
			Field5,																				-- Employee Last Name (Field5)
			Field6,																				-- Employee Number (Field6)
			Field7,																				-- Salaried or Hourly (Field7)
			Field8,																				-- FTE (Field8)
			Field9,																				-- Date Of Hire (Field9)
			Field10,																			-- Location/State Province (Field10)
			Field11,																			-- Employee Status (Field11)
			Field12,																			-- LOA Reason Code (Field12)
			Field13,																			-- Unum Leave Reason (Field13)
			Field14,																			-- Leave Status (Field14)
			Field15,																			-- Leave Request Type (Field15)
			Field16,																			-- LOA Benefit Date (Field16)
			Field17,																			-- LOA Stop Date (Field17)
			Field18,																			-- Benefit End Date (Field18)
			Field19,																			-- Event Type (Field19)
			Field20,																			-- Deleted On (Field20)
			Field21,																			-- Deleted Reason (Field21)
			Field22,																			-- Job Title (Field22)
			Field23,																			-- Department (Field23)
			Field24,																			-- CIMS Number (Field24)
			Field25,																			-- Confirmed RTW (Field25)
			Field27,																			-- Denial Indicator (Field27)
			Field28,																			-- Protection Of PLEC (Field28)
			Field40,																			-- Leave Begin Date
			Field41,																			-- Leave End Date
			Field42,																			-- RTW Date
			Field60)																			-- tracking the status 'O/C' (Field60)
		Select
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			'AU',
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,																				-- Record Type (Field1)
			Field2,																				-- Location Number (Field2)
			Field3,																				-- Location Name (Field3)
			Field4,																				-- Employee First Name (Field4)
			Field5,																				-- Employee Last Name (Field5)
			Field6,																				-- Employee Number (Field6)
			Field7,																				-- Salaried or Hourly (Field7)
			Field8,																				-- FTE (Field8)
			Field9,																				-- Date Of Hire (Field9)
			Field10,																			-- Location/State Province (Field10)
			Field11,																			-- Employee Status (Field11)
			Field12,																			-- LOA Reason Code (Field12)
			Field13,																			-- Unum Leave Reason (Field13)
			Field14,																			-- Leave Status (Field14)
			Field15,																			-- Leave Request Type (Field15)
			Field16,																			-- LOA Benefit Date (Field16)
			Field17,																			-- LOA Stop Date (Field17)
			Field18,																			-- Benefit End Date (Field18)
			Field19,																			-- Event Type (Field19)
			Field20,																			-- Deleted On (Field20)
			Field21,																			-- Deleted Reason (Field21)
			Field22,																			-- Job Title (Field22)
			Field23,																			-- Department (Field23)
			Field24,																			-- CIMS Number (Field24)
			Field25,																			-- CIMS Number (Field25)
			Field27,																			-- Confirmed RTW (Field27)
			Field28,																			-- Protection Of PLEC (Field28)
			Field40,																			-- Leave Begin Date
			Field41,																			-- Leave End Date
			Field42,																			-- RTW Date
			Field60																				-- tracking the status 'O/C' (Field60)
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		Mark Overlapped Leaves
		*******************************************************************/
		Set @varLogMsg = 'Mark Overlapped Leaves'

		Update D
			Set Field26 = 'Y',
				mapErrorCode = 90,
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.mapErrorCode Is Null
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And ((   Cast (D.Field16 As DateTime) > Cast (D2.Field16 As DateTime)  And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) <= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime) 
				 or Cast (D.Field16 As DateTime) >= Cast (D2.Field16 As DateTime)  And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) < Cast (IsNull (D2.Field17,'01/01/3000') As DateTime)))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Mark Concurrent Leaves
		*******************************************************************/
		Set @varLogMsg = 'Mark Concurrent Leaves'

		Update D
			Set Field26 = 'Y',
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.mapErrorCode Is Null
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And Cast (D.Field16 As DateTime) >= Cast (D2.Field16 As DateTime) 
			And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) <= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime) 

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Report only 1 concurrent leave for employee
		*******************************************************************/
		Set @varLogMsg = 'Report only 1 concurrent leave for employee'

		Update D
			Set mapErrorCode = 90,
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.Field26 = 'Y'
			And D2.mapErrorCode Is Null
			And D.Keyfield1 > D2.KeyField1
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field26 = 'Y'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Adjust End Date of overlapping Leaves
		*******************************************************************/
		Set @varLogMsg = 'Adjust End Date of overlapping Leaves'

		Update D
			Set D.Field16 = Convert (VarChar,DateAdd (dd,1,D2.Field17),101),
				D.Field26 = 'P',
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And Cast (D.Field16 As DateTime) >= Cast (D2.Field16 As DateTime)
			And Cast (D.Field16 As DateTime) <= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime)
			And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) >= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime)
			And D.Field26 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Mark Leaves with excluded concurrent Leaves
		*******************************************************************/
		Set @varLogMsg = 'Mark Leaves with excluded concurrent Leaves'

		Update D
			Set Field26 = 'Y',
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.mapErrorCode Is Null
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And Cast (D.Field16 As DateTime) <= Cast (D2.Field16 As DateTime) 
			And Cast (IsNull (D.Field17,'01/01/3000') As DateTime) >= Cast (IsNull (D2.Field17,'01/01/3000') As DateTime) 
--			And D.Field26 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Report only 1 concurrent leave for employee
		*******************************************************************/
		Set @varLogMsg = 'Report only 1 concurrent leave for employee'

		Update D
			Set mapErrorCode = 90,
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId= D.mapJobId
			And	D2.mapRecordType = D.mapRecordType
			And D2.mapDirectionFlag = 0
			And D2.Field6 = D.Field6
			And D2.KeyField1 <> D.KeyField1
			And D2.Field26 = 'Y'
			And D2.mapErrorCode Is Null
			And D.Keyfield1 > D2.KeyField1
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field26 = 'Y'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Mark concurrent records on Audit File
		*******************************************************************/
		Set @varLogMsg = 'Mark concurrent records on Audit File'

		Update A
			Set Field26 = D.Field26,
				Field50 = IsNull (D.Field50,'') + ' ' + @varLogMsg
		From DataIOGenericFMLA A
		Inner Join DataIOGenericFMLA D
			On	D.mapJobId= A.mapJobId
			And	D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.Keyfield1 = A.Keyfield1
			And D.Keyfield2 = A.Keyfield2
			And D.Keyfield3 = A.Keyfield3
			And Not (IsNull(D.Field26,'') = 'Y' And D.mapErrorCode Is Null)
		Where	A.mapJobID = @intJobID
			And A.mapRecordType = 'AU'
			And A.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() As varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0

		RaisError(@varMessage, 16, 1)
	End Catch

End
Go

Exec dba.StageToDbo
Go