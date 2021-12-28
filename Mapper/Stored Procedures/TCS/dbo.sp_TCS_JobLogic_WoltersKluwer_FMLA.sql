Create Procedure stage.sp_TCS_JobLogic_WoltersKluwer_FMLA
						(
							@intClientID		as int,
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
	Purpose	:	This Proc will run job-specific logic for WoltersKluwer

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	07-Oct-2019

	History	:	

	Notes	:		

	*******************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate DateTime
	Declare @sdteRunDate Varchar(8)


	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22138
		SET		@intJobID 			= 6929
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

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
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave Reasons
		*******************************************************************/
		Set @varLogMsg = 'Build Leave Reasons'

		Select Distinct
			L.EventID,
			L.PeriodID,
			'Approved' As LeaveStatus,
			SubString (Min (Case
				When LPT.ShortDescription = 'Wolters Kluwer Milit' Then '01LVUNP1'
				When LPT.ShortDescription = 'Wolters Kluwer Perso' And CL.LongDescription Like '%Corporate%'Then '02LVUNP1'
				When CL.LongDescription like '%STD%' Then '04PDSTD'
				Else '05FMLA1'
			End),3,255) As LeaveReasonCode
		Into #TmpLeaveReasons
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Ev.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join DataIOFMLRefLeaveProtectionType LPT 
			On	LPT.mapJobID = LPPS.mapJobId 
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
		Where	L.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
			And L.PeriodTypeCode = 'FULL'
			And LPT.LongDescription <> 'NY State DBL/PFL Combined                                                                           '
		Group By L.EventID,
				L.PeriodID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			'Approved' As LeaveStatus,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			Cast (L.BeginDate As Date) As OriginalBeginDate,
			TRL.LeaveReasonCode,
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
		Inner Join #TmpLeaveReasons TRL
			On	TRL.EventId = L.EventId
			And	TRL.PeriodId = L.PeriodId
			And LeaveReasonCode Is Not Null
		Where	L.mapJobID = @intJobID
			And L.CurrentStatus Like 'Approved%'
			And L.PeriodTypeCode = 'FULL'
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			L.BeginDate,
			L.EndDate,
			TRL.LeaveReasonCode

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Get Current Period
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Get Current Period'

		---------------------------------------------------------------------------------------------------------------------------------------------------------------------
		--	Current Leave is the first leave in a sequence of leaves
		--	with the same Leave Reason and either:
		--		no gap in time between them
		--		or a Denied Leave between them
		--		or an Intermittent Leave shorter than 3 days between them.
		--	9.	If we have sent a row for an approved leave period and there is a period set up that is denied in between another approved period, do not send a new row for either the denied or approved period, 
		--		unless the Leave Type changes for the approved leave period.  
		--	10.	If there is an intermittent row that is less than 3 days that is coded in between approved full periods, do not send a new row, unless the next full approved period after the intermittent period has a new Leave/Action Reason code.
		---------------------------------------------------------------------------------------------------------------------------------------------------------------------
		
		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On	T2.EventId = T.EventId
			And	(T2.EndDate = DateAdd (dd,-1,T.BeginDate)
				 or Exists (Select * From DataIOFMLLeave L
							Where	L.mapJobId = @intJobID
								And	L.EventId = T.EventId
								And Cast (L.BeginDate As Date) >= T2.BeginDate
								And Cast (L.BeginDate As Date) <= T.BeginDate
								And L.PeriodTypeCode = 'FULL'
								And L.CurrentStatus = 'Denied')
				 or Exists (Select * From DataIOFMLLeave L
							Where	L.mapJobId = @intJobID
								And	L.EventId = T.EventId
								And Cast (L.BeginDate As Date) >= T2.BeginDate
								And Cast (L.BeginDate As Date) <= T.BeginDate
								And L.PeriodTypeCode = 'INT'
								And L.CurrentStatus = 'Approved'
								And DateDiff (dd,L.BeginDate,L.EndDate) <= 3))
			And T2.LeaveReasonCode = T.LeaveReasonCode
			And T2.PeriodTypeCode = T.PeriodTypeCode
		Where T2.EventId Is Null


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update End Date'

		---------------------------------------------------------------------------------------------------------------------------------------------------------------------
		--	Set the End date of Current Leaves to be the end date of the latest starting leave prior to the next Current Leave, so the Begin to End Date of all Leaves marked
		--	as Current is the Begin End Date of the full range of Leaves between the Leaves marked as Current.
		---------------------------------------------------------------------------------------------------------------------------------------------------------------------

		Update T
			Set T.EndDate = Case When IsNull (T2.EndDate,T.EndDate) = '3000-12-31' Then Null Else IsNull (T2.EndDate,T.EndDate) End
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.CurrentLeave = 0
			And T2.BeginDate = (Select Max (T3.BeginDate)
								From #TmpLeaveStatus T3
								Where	T3.EventId = T.EventID
									And T3.CurrentLeave = 0
									And T3.BeginDate> T.BeginDate
									And T3.BeginDate < IsNull ((Select Min (T4.BeginDate)
														From #TmpLeaveStatus T4
														Where	T4.EventId = T.EventID
															And T4.CurrentLeave = 1
															And T4.BeginDate> T.BeginDate),'3000-01-01'))
		Where T.CurrentLeave = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
			Field1,																				-- SSN
			Field2,																				-- UNUM Leave Event Number
			Field3,																				-- Employee Last Name
			Field4,																				-- Employee First Name
			Field5,																				-- Last Day Worked Date
			Field6,																				-- Leave Start Date
			Field7,																				-- Leave Reason
			Field8,																				-- Return To Work Date
			Field9,																				-- Return To Work Status
			Field10)
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'DT',																				-- mapRecordType
			Null,																				-- mapActionCode
			Null,																				-- mapErrorCode
			Ev.EventId,																			-- KeyField1
			Ev.EventId,																			-- KeyField2
			TLS.LeaveReasonCode + Convert (VarChar,TLS.BeginDate,112),							-- KeyField3
			Emp.TaxpayerId,																		-- SSN
			Ev.EventId,																			-- UNUM Leave Event Number
			RTrim (dbo.mapProperCase (Emp.LastName)),											-- Employee Last Name
			RTrim (dbo.mapProperCase (Emp.FirstName)),											-- Employee First Name
			Convert (VarChar,Cast (Ev.LastWorkDate As Date),112),								-- Last Day Worked Date
			Convert (VarChar,TLS.BeginDate,112),												-- Leave Start Date
			TLS.LeaveReasonCode,																-- Leave Reason
			Null,																				-- Return To Work Date
			Null,																				-- Return To Work Status
			Ev.OpenLeaveIndicatorCode
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EVentId
			And	TLS.CurrentLeave = 1
		Where Ev.mapJobId = @intJobID
			And TLS.BeginDate < @dteRunDate
			And IsNull (Ev.RTWDateTYpeCode,'') <> 'C'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping RTW
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping RTW'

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
			Field1,																				-- SSN
			Field2,																				-- UNUM Leave Event Number
			Field3,																				-- Employee Last Name
			Field4,																				-- Employee First Name
			Field5,																				-- Last Day Worked Date
			Field6,																				-- Leave Start Date
			Field7,																				-- Leave Reason
			Field8,																				-- Return To Work Date
			Field9,																				-- Return To Work Status
			Field10)
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'DT',																				-- mapRecordType
			Null,																				-- mapActionCode
			Null,																				-- mapErrorCode
			Ev.EventId,																			-- KeyField1
			Ev.EventId,																			-- KeyField2
			'RTW',																				-- KeyField3
			Emp.TaxpayerId,																		-- SSN
			Ev.EventId,																			-- UNUM Leave Event Number
			RTrim (dbo.mapProperCase (Emp.LastName)),											-- Employee Last Name
			RTrim (dbo.mapProperCase (Emp.FirstName)),											-- Employee First Name
			Null,																				-- Last Day Worked Date
			Null,																				-- Leave Start Date
			Null,																				-- Leave Reason
			Case
				When Ev.RTWDateTYpeCode in ('C') And Year (TLS.EndDate) = 3000 Then Convert (VarChar,Cast (Ev.RTWDate As Date),112)
				When Ev.RTWDateTYpeCode in ('C') And Year (TLS.EndDate) <> 3000 Then Convert (VarChar,DateAdd (dd,1,TLS.EndDate),112)
			End,																				-- Return To Work Date
			'Confirmed',																		-- Return To Work Status
			Ev.OpenLeaveIndicatorCode
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join (Select
						EventId,
						Max (EndDate) As EndDate
					From #TmpLeaveStatus
					Group By EventId) TLS

			On	TLS.EventId = Ev.EVentId
		Where Ev.mapJobId = @intJobID
			And Ev.RTWDateTYpeCode = 'C'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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

Exec dba.stagetodbo
Go

