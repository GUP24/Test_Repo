Create Procedure stage.sp_TCS_JobLogic_NewYorkPresbyterian_Leave_Data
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
	Purpose	:	This Proc will run job-specific logic for Costco

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	24-Jan-2018 TASK0215772

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @dRunDate				Date
	Declare	@sRunDate				VarChar(8)
	Declare @RecCount				Int
	Declare @iRunLogId				Int

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (Date, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@dRunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***************************************************
		Create Status Reason Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Status Reason Lookup Table'

		Declare @StatusReasonList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											StatusReason VarChar(60))

		Insert Into @StatusReasonList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			LPPS.ProtectionStatusDescription,
			RTrim (PSR.LongDescription)
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Left Outer Join DataIOFMLRefProtectionStatusReason PSR
			On	PSR.mapJobID = LPPS.mapJobId
			And PSR.ID = LPPS.ProtectionStatusReasonID
		Where LPPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/***************************************************
		Create Grace Period Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Grace Period Lookup Table'
/*
		Select Distinct
			Ev.EventId,
			Case
				When LVPend.EventId Is Not Null And LVAppr.EventId Is Null Then Convert (VarChar,DateAdd (dd,44,dbo.mapMaxDate(Ev.RequestDate,Ev.BeginDate)),23)
				When LVPend.EventId Is Not Null And LVAppr.EventId Is Not Null And Ev.RTWDate Is Null Then Convert (VarChar,DateAdd (dd,44,Lv.BeginDate),23)
				When LVAppr.EventId Is Not Null Then Convert (VarChar,DateAdd (dd,44,IsNull (Ev.RTWDate,Lv.EndDate)),23)
			End As GraceDate
		Into #GracePeriods
		From DataioFMLEvent Ev
		Left Join DataIOFMLLeave LvPend
			On	LvPend.mapJobID = Ev.mapJobID
			And	LvPend.EventId = Ev.EventId
			And LvPend.CurrentStatus = 'Pending'
			And LvPend.PeriodTypeCode <> 'INT'
			And IsNull (LvPend.PeriodType,'') <> 'INBND'
		Left Join DataIOFMLLeave LvAppr
			On	LvAppr.mapJobID = Ev.mapJobID
			And	LvAppr.EventId = Ev.EventId
			And LvAppr.CurrentStatus = 'Approved'
			And LvAppr.PeriodTypeCode <> 'INT'
			And IsNull (LvAppr.PeriodType,'') <> 'INBND'
		Left Join (	Select
						mapJobID,
						EventId,
						Min (Cast (BeginDate As Date)) As BeginDate,
						Max (Cast (Case When EndDate Like '3000%' Then Null Else EndDate End As Date)) As EndDate
					From DataIOFMLLeave Lv
					Where	CurrentStatus = 'Approved'
						And	PeriodTypeCode <> 'INT'
						And IsNull (PeriodType,'') <> 'INBND'
					Group By
						mapJobID,
						EventId) Lv
			On	Lv.mapJobID = Ev.mapJobID
			And	Lv.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID
*/
		Select Distinct
			Ev.EventId,
			Case
				When LVP.EventId Is Not Null And LVA.EventId Is Null Then Convert (VarChar,DateAdd (dd,44,dbo.mapMaxDate(Ev.RequestDate,LvP.BeginDate)),23)
				When LVP.EventId Is Not Null And LVA.EventId Is Not Null And Ev.RTWDate Is Null Then Convert (VarChar,DateAdd (dd,44,LvA.BeginDate),23)
				When LVA.EventId Is Not Null Then Convert (VarChar,DateAdd (dd,44,IsNull (Ev.RTWDate,LvA.EndDate)),23)
			End As GraceDate
		Into #GracePeriods
		From DataioFMLEvent Ev
		Left Join (	Select
						mapJobID,
						EventId,
						Min (Cast (BeginDate As Date)) As BeginDate,
						Max (Cast (Case When EndDate Like '3000%' Then Null Else EndDate End As Date)) As EndDate
					From DataIOFMLLeave Lv
					Where	CurrentStatus = 'Approved'
						And	PeriodTypeCode <> 'INT'
						And IsNull (PeriodType,'') <> 'INBND'
					Group By
						mapJobID,
						EventId) LvA
			On	LvA.mapJobID = Ev.mapJobID
			And	LvA.EventId = Ev.EventId
		Left Join (	Select
						mapJobID,
						EventId,
						Min (Cast (BeginDate As Date)) As BeginDate,
						Max (Cast (Case When EndDate Like '3000%' Then Null Else EndDate End As Date)) As EndDate
					From DataIOFMLLeave Lv
					Where	CurrentStatus = 'Pending'
						And	PeriodTypeCode <> 'INT'
						And IsNull (PeriodType,'') <> 'INBND'
					Group By
						mapJobID,
						EventId) LvP
			On	LvP.mapJobID = Ev.mapJobID
			And	LvP.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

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
			Field13)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Ev.EventId,																												-- KeyField1
			Ev.EventId,																												-- KeyField2
			Lv.PeriodId,																											-- KeyField3
			RTrim (Emp.EmployeeId),																											-- EEID
			Ev.EventId,																												-- UNUM Leave Number
			Lv.PeriodId,																											-- UNUM Leave Period Number
			Convert (VarChar,Cast (Ev.LastWorkDate As Date),23),																	-- Last Date Worked
			Convert (VarChar,Cast (Ev.RequestDate As Date),23),																		-- Leave Request Date
			GP.GraceDate,																											-- Grace Date
			Lv.PeriodTypeCode,																										-- Leave Schedule Type
			Convert (VarChar,Cast (Lv.BeginDate As Date),23),																		-- Period Start Date
			Case
				When Lv.EndDate Not Like '300%' Then Convert (VarChar,Cast (Lv.EndDate As Date),23)
			End,																													-- Period End Date
			Lv.CurrentStatus,																										-- Period Status
			Stuff((Select Distinct ( ',' + LST.StatusReason)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					For XML Path('')),1,1,''),																						-- Period Status Reason
			Convert (VarChar,Cast (Ev.RTWDate As Date),23),																			-- RTW Date
			Ev.OpenLeaveIndicatorCode
		From DataioFMLEvent Ev
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And	Lv.EventId = Ev.EventId
		Inner Join	(Select 
						mapJobID,
						PartyId,
						Max (EmployeeId) EmployeeId
			From DataIOFMLEmployee Em
			Where Cast (EM.HireDate As Date) = (Select Max (Cast (EM2.HireDate As Date))
												From DataIOFMLEmployee Em2
												Where Em2.mapJobID = Em.mapJobID
													And Em2.PartyId = Em.PartyId)
					Group By	mapJobID,
								PartyId) Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join #GracePeriods GP
			On GP.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID
			And Lv.PeriodTypeCode <> 'INT'
			and IsNull (Lv.PeriodType,'') <> 'INBND'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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

Exec dba.StageTodbo
Go
