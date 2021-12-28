Create Procedure stage.sp_TCS_JobLogic_MSKCC_Benefit
						(   @intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for MSKCC

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	31-May-2018

	History	:	

	Notes	:		

	*******************************************************************/
	 
	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @key					varchar(30)  
	Declare @RecCount				Int;

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22069
		SET		@intJobID 			= 5832
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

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
			Set @runDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build MSK Medical Leave Approved Leave End Dates
		*******************************************************************/
		Set @varLogMsg = 'Build MSK Medical Leave Approved Leave End Dates'

		Select Distinct
			Ev.EmployeePartyID,
			Max (Cast (Case When IsNull (L.EndDate,'3000-01-01') Like '3000%' Then L.BeginDate Else L.EndDate End As DateTime)) As EndDate
		Into #TmpLeaveEndDate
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
		Where LPPS.mapJobID = @intJobID
			And L.PeriodTypeCode = 'Full'
			And LPT.LongDescription = 'MSK Medical Leave'
			And LPPS.ProtectionStatusDescription In ('Approved','APPROVED-NON COUNT','Pending')
			And DateDiff (dd,L.EndDate,@RunDate) <= 365
		Group By
			Ev.EmployeePartyID
		Order By
			Ev.EmployeePartyID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************
		Build MSK Medical Leave Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build MSK Medical Leave Approved Leave List'

		Select Distinct
			Ev.EmployeePartyID,
			LPPS.EventID,
			LPPS.PeriodID,
			SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '1Cancelled'
				Else '4Pending'
			End),6,25) As LeaveStatus,
			LPT.LongDescription,
			Case
				When DateDiff (dd,L.BeginDate,LED.EndDate) > 365 Then DateAdd (dd,-364,LED.EndDate)
				Else L.BeginDate
			End As BeginDate,
			L.EndDate,
			0 As CurrentLeave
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
		Inner Join #TmpLeaveEndDate LED
			On LED.EmployeePartyId = Ev.EmployeePartyId
		Where LPPS.mapJobID = @intJobID
			And L.PeriodTypeCode = 'Full'
			And LPT.LongDescription = 'MSK Medical Leave'
			And LPPS.ProtectionStatusDescription In ('Approved','APPROVED-NON COUNT','Pending')
			And DateDiff (dd,L.EndDate,LED.EndDate) <= 365
		Group By
			Ev.EmployeePartyId,
			LPPS.EventID,
			LPPS.PeriodID,
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As DateTime)
			End,
			Case
				When DateDiff (dd,L.BeginDate,LED.EndDate) > 365 Then DateAdd (dd,-364,LED.EndDate)
				Else L.BeginDate
			End,
			L.EndDate,
			LPT.LongDescription

		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.EventId = (Select Top 1 T2.EventId From #TmpLeaveStatus T2 Where T2.EmployeePartyID = T.EmployeePartyID Order By BeginDate Desc, EventId, PeriodId)
			And T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatus T2 Where T2.EmployeePartyID = T.EmployeePartyID Order By BeginDate Desc, EventId, PeriodId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************
		 Build Leave Start And End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave Start And End Date'
/*		
		Select
			Lv.EventId,
			Sum (Case When IsNull (Lv.EndDate,'3000-01-01') Like '3000%' Then 1 Else DateDiff (dd,Lv.BeginDate, Lv.EndDate) + 1 End) As NumDays,
			Max (Case When IsNull (Lv.EndDate,'3000-01-01') Not Like '3000%' Then Lv.EndDate Else Lv.BeginDate End) As LastDate
		Into #TmpNumDays
		From #TmpLeaveStatus Lv
		Group By Lv.EventId
*/
		Select
			Lv.EmployeePartyID,
			Sum (Case When IsNull (Lv.EndDate,'3000-01-01') Like '3000%' Then 1 Else DateDiff (dd,Lv.BeginDate, Lv.EndDate) + 1 End) As NumDays,
			Max (Case When IsNull (Lv.EndDate,'3000-01-01') Not Like '3000%' Then Lv.EndDate Else Lv.BeginDate End) As LastDate
		Into #TmpNumDays
		From #TmpLeaveStatus Lv
		Group By Lv.EmployeePartyID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Header Record
		*******************************************************************/
		Set @varLogMsg = 'Write Header Record'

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
			Field1)
		Select
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'H',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			'H1',																																-- KeyField1
			'H1',																																-- KeyField2
			'H1',																																-- KeyField3
			Convert (VarChar,@runDate,101)																										-- Record Count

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
			KeyField3)
		Select
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'H',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			'H2',																																-- KeyField1
			'H2',																																-- KeyField2
			'H2'																																-- KeyField3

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
			Field18,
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
			Field16)
		Select
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'H',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			'H3',																																-- KeyField1
			'H3',																																-- KeyField2
			'H3',																																-- KeyField3
			'Employee Last name',
			'Employee First Name',
			'Employee ID',
			'SSN',
			'Leave Event Status',
			'Leave Number',
			'Leave Period',
			'Leave Reason',
			'Leave Schedule Type',
			'Leave Period Start Date',
			'Leave Period End Date',
			'Period Status',
			'Protection',
			'Days Used',
			'Total Days Used',
			'Days Remaining',
			'Report Date'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records'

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
			Field18)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			IsNull (Rtrim(Emp.EmployeeID),''),																									-- KeyField1
			Ev.EventId,																															-- KeyField2
			Lv.PeriodId,																														-- KeyField3
			dbo.mapProperCase (Emp.LastName),																									-- Employee Last name
			dbo.mapProperCase (Emp.FirstName),																									-- Employee First Name
			Rtrim(Emp.EmployeeID),																												-- Employee ID
			Emp.TaxpayerId,																														-- SSN
			Ev.EventId,																															-- Leave Number
			Lv.PeriodId,																														-- Leave Period
			Case
				When RSN.CategoryDescription = 'Family' Then 'Family'
				When RSN.ShortDescription In ('NEWBORN RELATIVE')  Then 'Family'
				Else 'Self'
			End,																																-- Leave Reason
			'Continuous',																														-- Leave Schedule Type
			Convert (VarChar,Cast (Lv.BeginDate As Datetime),101),																				-- Leave Period Start Date
			Case When Lv.EndDate Like '3000%' Then Null Else Convert (VarChar,Cast (Lv.EndDate As Datetime),101) End,							-- Leave Period End Date
			dbo.mapProperCase (Lv.LeaveStatus),																									-- Period Status
			Lv.LongDescription,																													-- Protection
			Case When IsNull (Lv.EndDate,'3000-01-01') Like '3000%' Then 1 Else DateDiff (dd,Lv.BeginDate, Lv.EndDate) + 1 End,					-- Days Used
			Case When Lv.CurrentLeave = 1 Then Nd.NumDays End,																					-- Total Days Used
			Case When Lv.CurrentLeave= 1 Then 182 - Nd.NumDays End,																				-- Days Remaining
			Case When Lv.CurrentLeave= 1 Then Convert (VarChar,DateAdd (dd,182 - Nd.NumDays,Nd.LastDate),101) End,								-- Report Date
			Convert (VarChar,DateAdd (dd,182 - Nd.NumDays,Nd.LastDate),112),																	-- Report Date
			Case Ev.OpenLeaveIndicatorCode When 'O' Then 'Open' Else 'Closed' End																-- Leave Event Status
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus Lv
			On	Lv.EventId = Ev.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Inner Join #TmpNumDays ND
			On Nd.EmployeePartyId = Ev.EmployeePartyId
        Inner Join mapJobsRegistry Jr  /* Added for this task id - TASK0274384 */
		    On Ev.mapJobID = Jr.mapJobsID
           And Jr.KeyValue = 'DaysCutoffPoint'
		Where Ev.mapjobid = @intJobID 
			And 182 - Nd.NumDays < Jr.Value /*Updated as per TASK0274384*/
			And (   Nd.NumDays < 182
				 or Convert (VarChar,DateAdd (dd,182 - Nd.NumDays,Nd.LastDate),112)	> @sRunDate)
			And (	Convert (VarChar,DateAdd (dd,182 - Nd.NumDays,Nd.LastDate),112)	> @sRunDate
				 or Exists (Select *
						From DataIOFMLEvent Ev2
						Inner Join #TmpLeaveStatus Lv2
							On	Lv2.EventId = Ev2.EventId
						Where	Ev2.mapJobId = Ev.mapJobId
							And Ev2.EmployeePartyId = Ev.EmployeePartyId
							And Ev2.OpenLeaveIndicatorCode = 'O'))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
		/******************************************************************
		 Write Trailer Record
		*******************************************************************/
		Set @varLogMsg = 'Write Trailer Record'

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
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			'T',																																-- KeyField1
			'999999999',																														-- KeyField2
			'999999999',																														-- KeyField3
			'999999999',																														-- Record Type
			Count (*)																															-- Record Count
		From DataIOGenericFMLA
		Where mapjobid = @intJobID 
			And mapRecordType = 'DT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
		/******************************************************************
		 Write Blank Detail Record
		*******************************************************************/
		Set @varLogMsg = 'Write Blank Detail Record'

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
			Field17)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			KeyField1,
			KeyField1,
			'999999',
			Field17
		from DataIOGenericFMLA
		Where mapjobid = @intJobID 
			And mapRecordType = 'DT'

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

Exec dba.StageToDBO
Go