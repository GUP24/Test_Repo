Create Procedure stage.sp_TCS_JobLogic_Norton_Dashboard (
							@intClientID	  	as int,
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,
							@intAuditMode  		as int,
							@intTrackChanges	as int)
As Begin

/******************************************************************
Purpose :	This Proc will run job-specific logic for the Norton Dashboard FMLA Feed

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns :   None

Authors	:	Sean Macklin	06-Jan-2020

History:	

Notes:

*******************************************************************/
	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				Date
	Declare	@sRunDate				VarChar(11)
	Declare	@intJobArchiveId		Int

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)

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
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (Date, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar,@RunDate,106) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Set RestoreArchiveFromLoadLogID
		*******************************************************************/	
		Set @varLogMsg = 'Set RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue Output
									
		If (@vcRegValue Is Null or isNumeric(@vcRegValue) = 0)
		Begin
			Set @intJobArchiveId = -1
		End
		Else
		Begin
			Set @intJobArchiveId = Convert (int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@intJobArchiveId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Closed Date
		*******************************************************************/
		Set @varLogMsg = 'Build Closed Date'

		Select
			KeyField1 As EventId,
			Max (Cast (Field20 As Date)) As CloseDate,
			Max (Field6) As EventStatus
		Into #TmpEventClosedDates
		From ARchiveDataIOGenericFMLAHistory H
		Where	H.mapJobId = @intJobId
			And	H.mapRecordType = 'D'
			And H.mapArchiveEndLogId <= @intJobArchiveId
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'D'
												And H2.mapDirectionFlag = 0
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3
												And H2.mapArchiveEndLogId <= @intJobArchiveId)
		Group By KeyField1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Roll Up Intermittent Leaves
		*******************************************************************/
		Set @varLogMsg = 'Roll Up Intermittent Leaves'

		Select
			EventId,
			PeriodId,
--			Cast (BeginDate As Date) As BeginDate,
--			Cast (EndDate As Date) As EndDate,
			Sum (HoursAbsentQuantity) As HoursAbsentQuantity
		Into #TmpIA
		From DataIOFMLLeaveIntermittentAbsence 
		Where mapjobId = @intJobId
		Group By
			EventId,
			PeriodId--,
--			Cast (BeginDate As Date),
--			Cast (EndDate As Date)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodType,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '1Cancelled-Error'
				Else '4Pending'
			End),6,25) As LeaveStatus,
			Max (Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As Date)
			End) As ConfirmedRTWDate,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			Max (L.HoursPerWeekScheduledOffQuantity) As HoursPerWeekScheduledOffQuantity,
			CL.LongDescription As LeaveType,
			RL.LongDescription As LeaveReason,
			Space(255) As RecBreak,
			0 As CurrentLeave
		Into #TmpLeaveStatus
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = L.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpEventClosedDates CD
			On CD.EventId = L.EventId
		Where	L.mapJobID = @intJobID
--			And Cast (L.BeginDate As Date) >= IsNull (CD.CloseDate, Cast ('1900-01-01' As Date))
			And L.PeriodType <> 'INBND'
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodType,
			CL.LongDescription,
			RL.LongDescription,
			L.BeginDate,
			L.EndDate
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Leave List - Remove Non-Approved INT Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Remove Non-Approved INT Leaves'

		Delete TLS
		From #TmpLeaveStatus TLS
		Where Not Exists (Select *
						  From #TmpLeaveStatus TLS2
						  Where TLS2.EventId = TLS.EventId
						  And TLS.LeaveStatus <> 'Cancelled-Error')
			or 	(	TLs.PeriodType = 'INT'
				And TLS.LeaveStatus <> 'Approved')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Leave List - Set Break Field
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Break Field'

		Update TLS
			Set RecBreak = TLS.PeriodType + TLS.LeaveStatus + TLS.LeaveType + TLS.LeaveReason
		From #TmpLeaveStatus TLS

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Leave List - Get Current Period
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Get Current Period'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On	T2.EventId = T.EventId
			And	T2.EndDate = DateAdd (dd,-1,T.BeginDate)
			And T2.RecBreak = T.RecBreak
		Where T2.EventId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Leave List - Update Continuos Leaves End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Continuos Leaves End Date'

		Update T
			Set T.EndDate = Case When IsNull (T2.EndDate,T.EndDate) = '3000-12-31' Then Null Else IsNull (T2.EndDate,T.EndDate) End
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.RecBreak = T.RecBreak
			And Not Exists (Select *
							From #TmpLeaveStatus T3
							Where T3.EventId = T2.EventId
								And T3.RecBreak = T2.RecBreak
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatus T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.RecBreak = T.RecBreak
									And Not Exists (Select *
													From #TmpLeaveStatus T3
													Where T3.EventId = T4.EventId
														And T3.RecBreak = T4.RecBreak
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Approved Leave Days
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave Days'

		Select Distinct
			L.EventID,
			Sum (DateDiff (dd,L.BeginDate ,L.EndDate)+1) As ContDays
		Into #TmpLeaveStatusDays
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Where	L.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
			And L.PeriodType = 'FULL'
		Group By
			L.EventID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Write Detail Records - Leaves
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves'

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
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'D',																													-- mapRecordType
			Null,																													-- mapActionCode
			Case When Ev.OpenLeaveIndicatorCode = 'C' And @intJobArchiveId = -1 Then 99 End,										-- mapErrorCode
			Ev.EventId,																												-- KeyField1
			TLS.PeriodId,																											-- KeyField2
			Case
--				When TLS.PeriodType = 'INT' Then Convert (Varchar,TLS.PeriodId) + Convert (Varchar,IA.BeginDate,112)  + Convert (Varchar,IA.EndDate,112) 
				When TLS.PeriodType = 'INT' Then Convert (Varchar,TLS.PeriodId)
				Else Convert (Varchar,TLS.PeriodId)
			End,																													-- KeyField3
			dbo.mapProperCase (RTrim (Emp.LastName)),																				-- Last Name
			dbo.mapProperCase (RTrim (Emp.FirstName)),																				-- First Name
			RTrim (IsNull (TCS.EmployeeID,Emp.EmployeeID)),																			-- EEID
			Case TLS.PeriodType
				When 'INT' Then 'Intermittent'
				When 'RED' Then 'Reduced'
				Else 'Continuous'
			End,																										-- Schedule
			Case When TLS.PeriodType <> 'INT' Then Convert (Varchar,Cast (Ev.LastWorkDate As Date),101) End,					-- Last Day Worked
			Case 
				When Ev.OpenLeaveIndicatorCode = 'C' Then 'Closed'
				When TLS.EndDate < @RunDate Then 'Closed'
				Else 'Open'
			End,																													-- Event Status
			RTrim (Ev.CompleteClosedReasonCode),																					-- Closure Reason
			Case TLS.PeriodType
--				When 'INT' Then Convert (Varchar,IA.BeginDate,101)
				When 'INT' Then Convert (Varchar,TLS.BeginDate,101)
				Else Convert (Varchar,TLS.BeginDate,101)
			End,																													-- Cert Start Date
			Case TLS.PeriodType
--				When 'INT' Then Convert (Varchar,IA.EndDate,101)
				When 'INT' Then Convert (Varchar,TLS.EndDate,101)
				Else Convert (Varchar,TLS.EndDate,101)
			End,																													-- Cert End Date
			Convert (Varchar,Cast (Ev.RTWDate As Date),101),																		-- Estimated RTW
			Case Ev.RTWDateTypeCode 
				When 'P' Then 'Projected'
				When 'V' Then 'Verified'
				When 'C' Then 'Confirmed'
			End,																													-- RTW Status
			Case TLS.PeriodType
				When 'FULL' Then LDays.ContDays
			End,																													-- Approved Cont Days
			Case TLS.PeriodType
				When 'INT' Then IA.HoursAbsentQuantity
				When 'RED' Then TLS.HoursPerWeekScheduledOffQuantity
			End,																													-- Intermittent Hours Sum/ or Reduced Number of Weekly hours
			TCS.WeeklyScheduledWorkHours,																							-- Weekly # of Scheduled Hours
			dbo.mapProperCase (TLS.LeaveStatus),																					-- Leave Status
			RTrim (TLS.LeaveType),																									-- Leave Type
			RTrim (TLS.LeaveReason),																								-- Leave Reason
			RTrim (TCSFMLA.ManagerFirstName) + ' ' + RTrim (TCSFMLA.ManagerLastName),												-- Supervisor
			Cast (Ev.EventId As VarChar) + '-' + Cast (TLS.PeriodId As VarChar),													-- Leave Number / Period

			Case
				When @intJobArchiveId = -1 And Ev.OpenLeaveIndicatorCode = 'C' Then DateAdd (dd,-30,@RunDate)
				When Ev.OpenLeaveIndicatorCode = 'C'  And IsNull (CD.EventStatus,'Open') = 'Open' Then @RunDate
				Else Cd.CloseDate
			End																														-- Closed Date
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Left Join DataIOTCSDemo TCS
			On	TCS.mapJobID = Emp.mapJobId
			And	TCS.EmployeeTaxpayerID = Emp.TaxPayerID
		Left Join DataIOTCSFMLA2 TCSFMLA
			On	TCSFMLA.mapJobID = Emp.mapJobId
			And	TCSFMLA.EmployeeID = TCS.EmployeeID 
		Left Join #TmpLeaveStatusDays LDays
			On LDays.EventId = Ev.EventId
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Left Join #TmpIA IA
			On 	IA.EventID = TLS.EventID
			And	IA.PeriodId = TLS.PeriodId
		Left Join #TmpEventClosedDates CD
			On CD.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID
			And IsNull (Cast (TCS.EmploymentTerminationDate As Date),@RunDate) >= @RunDate
			And IsNull (Ev.CompleteClosedReasonCode,'') Not In ('Employee Cancelled','Set Up In Error')
			And (   Ev.OpenLeaveIndicatorCode = 'O'
				 or (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (CD.EventStatus,'Open') = 'Open' )
				 or (Ev.OpenLeaveIndicatorCode = 'C' And DateAdd (dd,30,IsNull (Cd.CloseDate,@RunDate)) >= @RunDate))
			And Not (TLS.PeriodType = 'INT' And IA.EventId Is Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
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

Go

exec dba.stagetodbo
Go
