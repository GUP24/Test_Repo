Create Procedure stage.sp_TCS_JobLogic_Costco_SAP475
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

		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set  @varLogMsg = 'Build List of last sent records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapJobRunLogId,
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
			Field13,
			Field27,
			Field29,
			Field32,
			Field63,
			Field64,
			Field65
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And IsNull (H.mapErrorCode,'10') = 10
			And H.mapActionCode In ('N','C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And IsNull (H2.mapErrorCode,'10') = 10
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create Index Idx1 On #TmpLastSentRecords (Field2, Keyfield1)
		Create Index Idx2 On #TmpLastSentRecords (Field2)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leaves List
		*******************************************************************/
		Set @varLogMsg = 'Build Leaves List'

		Select *
		Into #TmpDataioFMLLeave
		From DataioFMLLeave
		where mapjobid = 5712

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create NonClustered Index Idx1
		On #TmpDataioFMLLeave (mapJobID,EventID,PeriodTypeCode,CurrentStatus)
		Include (BeginDate,EndDate)

		Create NonClustered Index Idx2
		On #TmpDataioFMLLeave (mapJobID,PeriodTypeCode,CurrentStatus)
		Include (EventID,EndDate)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW Dates - Prior Periods
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW Dates - Prior Periods'

		Create Table #TmpRTW (
			EventId Int,
			EmployeeId VarChar(50),
			BeginDate Date,
			PriorRTWDate Date,
			RTWDate Date,
			EmpPriorRTWDate Date)

		Create NonClustered Index Idx1
		On #TmpRTW (EventId)

		Create NonClustered Index Idx2
		On #TmpRTW (EmployeeId)
		Include (EventId)

		Insert Into #TmpRTW (
			EventId,
			EmployeeId,
			PriorRTWDate)
		Select Distinct
			LS.KeyField1 As EventId,
			LS.Field2,
			Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) As 'RTWDate'
		From #TmpLastSentRecords LS
		Left Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And IsNull (H.Field27,'') <> IsNull (LS.Field27,'')
			And Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) < Cast (Stuff (stuff(LS.Field5,3,0,'/'),6,0,'/') As Date)
			And	H.KeyField1 = LS.KeyField1
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
									From ArchiveDataIOGenericFMLAHistory H2
									Where	H2.mapJobID = @intJobID
										And H2.mapRecordType = 'DT'
										And H2.mapDirectionFlag = 0
										And IsNull (H2.Field27,'') <> IsNull (LS.Field27,'')
										And Cast (IsNull (Stuff (stuff(H2.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) < Cast (Stuff (stuff(LS.Field5,3,0,'/'),6,0,'/') As Date)
										And H2.KeyField1 = H.KeyField1)
		Left Join DataIOFMLLeave Lv
			On	Lv.mapJobId = H.mapJobId
			And	Lv.EventID = H.KeyField1
			And	cast (Lv.BeginDate As date) > Cast (IsNull (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date)
			And Lv.PeriodTypeCode = 'FULL'
		Where	Lv.EventId Is Null
			And LS.Field9 = 'U'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW Dates - Prior Periods Current RTW
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW Dates - Prior Periods Current RTW'

		Update RTW
			Set RTWDate = Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date)
		From #TmpRTW RTW
		Inner Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			and H.mapArchiveBeginLogID <= @iRunLogId
			and H.mapArchiveEndLogID >= @iRunLogId
			And H.KeyField1 = RTW.EventId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW Dates - Employee Prior Periods Current RTW
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW Dates - Employee Prior Periods Current RTW'

		Select
			EventId,
			 Max (Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date)) As EmpPriorRTWDate
		Into #TmpRollup
		From #TmpRTW RTW
		Inner Join 	#TmpLastSentRecords LS
			On LS.KeyField1 = RTW.EventID
		Inner Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.Field9 = 'U'
			And H.mapActionCode In ('N','C')
			And IsNull(H.mapErrorCode,10) = '10'
			And H.KeyField1 <> RTW.EventId
			And H.Field2 = RTW.EmployeeId
			And H.Field27 Is Not Null
			And Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) < Cast (IsNull (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date)
		Group By EventId


		Update RTW
			Set EmpPriorRTWDate = IsNull (T.EmpPriorRTWDate,'1900-01-01')
		From #TmpRTW RTW
		Left Join 	#TmpRollup T
			On T.EventId = RTW.EventID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW Dates - Current Period
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW Dates - Current Period'

		Insert Into #TmpRTW (
			EventId,
			BeginDate,
			RTWDate)
		Select Distinct
			H.KeyField1 As EventId,
			(Select Min (Cast (IsNull (Stuff (stuff(H2.Field5,3,0,'/'),6,0,'/'),'1900-01-01') As Date))
			From #TmpLastSentRecords H2
			Where	H2.Field2 = H.Field2
				And H2.KeyField1 <> H.KeyField1
				And Cast (Stuff (stuff(H2.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(H.Field7,3,0,'/'),6,0,'/') As Date)) As 'BeginDate',
			Cast (IsNull (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) As 'RTWDate'
		From ArchiveDataIOGenericFMLAHistory H
		Left Join #TmpRTW RTW
			On	RTW.EventID = H.KeyField1
		Where	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			and H.mapArchiveBeginLogID <= @iRunLogId
			and H.mapArchiveEndLogID >= @iRunLogId
			And RTW.EventID Is Null
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent Employee RTW Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Sent Employee RTW Dates'

		Select Distinct
			H.KeyField1 As EventId,
			H.Field2 As PersonnelNumber,
			H.Field4 As ActionReason,
			Case 
				When H.Field9 = 'D' Then Cast (Stuff (stuff(IsNull (H.Field27,'01011900'),3,0,'/'),6,0,'/') As Date)
				When H.Field9 = 'C' Then Cast ('3000-01-01' As Date)
				Else Cast (Stuff (stuff(IsNull (H.Field27,'01013900'),3,0,'/'),6,0,'/') As Date)
			End As 'RTWDate'
		Into #TmpEmployeeRTW
		From ArchiveDataIOGenericFMLAHistory H
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = H.mapJobId
			And	Ev.EVentId = H.KeyField1
			And Not (   Ev.OpenLeaveIndicatorCode = 'C'
					And	IsNull (Ev.ClosedReasonCode,'') = 'HIST')
		Where	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.Field9 In ('C','U','D')
			And H.mapActionCode In ('N','C')
			And IsNull(H.mapErrorCode,10) = '10'
			And H.mapJobRunLogID = (Select Max (H3.mapJobRunLogID)
									From ArchiveDataIOGenericFMLAHistory H3
									Where	H3.mapJobID = @intJobID
										And H3.mapRecordType = 'DT'
										And H3.mapDirectionFlag = 0
										And H3.KeyField1 = H.KeyField1
										And H3.Field9 In ('C','U','D')
										And H3.mapActionCode In ('N','C')
										And IsNull(H3.mapErrorCode,10) = '10')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpEmployeeRTW (EventId)
		Create Index Idx2 On #TmpEmployeeRTW (PersonnelNumber)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Rollup Employee RTW Dates
		*******************************************************************/
		Set @varLogMsg = 'Rollup Employee RTW Dates'

		Select
			EventId,
			(Select Max (RTWDate)
			 From #TmpEmployeeRTW ERTW
			Where ERTW.PersonnelNumber =  Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8)
			and ERTW.EventId <> Ev.EventId) As RTWDate
		Into #TmpMaxRTW
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Where Ev.mapJobId = @intjobid
		
		Create Index Idx1 On #TmpMaxRTW (EventId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent LOA Begin Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Sent LOA Begin Dates'

		Select Distinct
			KeyField2 As EventId,
			Max (mapDataChangeDate) As mapDataChangeDate,
			Cast (Stuff (stuff(Field5,3,0,'/'),6,0,'/') As Date) As 'LOABeginDate'
		Into #TmpLOAScratch
		From ArchiveDataIOGenericFMLAHistory
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapActionCode In ('N','C')
			And IsNull(mapErrorCode,10) = '10'
			And Field9 = 'C'
		Group By
			KeyField2,
			Field5

		Select 
			EventId,
			LOABeginDate
		Into #TmpLOADates
		From #TmpLOAScratch T1
		Where T1.mapDataChangeDate = (Select Max (T2.mapDataChangeDate) From #TmpLOAScratch T2 Where T2.EventId = T1.EventId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		
		Create Index Idx1 On #TmpLOADates (EventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Linked Leaves - BeginDate
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Leaves - BeginDate'

		Select Distinct
			EvP.EventId As InitialEventId,
			EvN.EventId As EventId,
			Case
				When EvP.RTWDateTypeCode = 'C' Then Cast (EvP.RTWDate As Date)
				When EvN.RTWDateTypeCode = 'C' Then Cast (EvN.RTWDate As Date)
			End As ConfirmedRTWDate,
			Case
				When EvP.RTWDateTypeCode = 'C' Then EvP.EventId
				When EvN.RTWDateTypeCode = 'C' Then EvN.EventId
			End As ConfirmedSource
		Into #TmpLinkedLeaves
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePartyId
			And EvN.EventId <> EvP.EventId
			And Not (	 EvP.OpenLeaveIndicatorCode = 'C'
					 And IsNull (EvP.ClosedReasonCode,'') = 'ERROR')
			And IsNull (EvP.CoverageType,'') <> 'DBLTT'
			And (	 EvP.OpenLeaveIndicatorCode = 'O'
				 or (Evp.RTWDateTypeCode = 'C' And Evp.RTWDate Is Not Null))
		Inner Join Dataiofmlleave Lv
			On Lv.mapJobId = EvN.mapJobId
			And Lv.EventId = EvN.EventId
			And Lv.PeriodTypeCode = 'FULL'
			And Lv.CurrentStatus = 'APPROVED'
			And Lv.EndDate = (Select Max (Lv2.EndDate)
								From Dataiofmlleave Lv2
								Where	Lv2.mapJobId = EvN.mapJobId
									And Lv2.EventId = EvN.EventId
									And Lv2.PeriodTypeCode = 'FULL'
									And Lv2.CurrentStatus = 'APPROVED')
		Inner Join Dataiofmlleave Lv2
			On Lv2.mapJobId = EvP.mapJobId
			And Lv2.EventId = EvP.EventId
			And Lv2.PeriodTypeCode = 'FULL'
			And Lv2.CurrentStatus = 'APPROVED'
			And Lv2.BeginDate = (Select Min (Lv3.BeginDate)
								From Dataiofmlleave Lv3
								Where	Lv3.mapJobId = EvP.mapJobId
									And Lv3.EventId = EvP.EventId
									And Lv3.PeriodTypeCode = 'FULL'
									And Lv3.CurrentStatus = 'APPROVED')
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = EvP.ReasonForLeaveId
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = EvP.mapJobId
			And	RFL.Id = EvP.ReasonForLeaveID
		Where	EvN.mapJobId = @intJobID
			And Not Exists (Select Distinct *
							From DataIOFMLLeaveProtectionStatus LPPS
							Inner Join DataIOFMLRefLeaveProtectionType LPT
								On	LPPS.mapJobId = LPT.mapJobId
								And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
							Where LPPS.EventID = EvP.EventId
								And LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY'
								And LPPS.ProtectionStatusDescription = 'Approved')
			And (   CLR.SAPLeaveReason Is Not Null
				 or (RFL.ShortDescription = 'PANDEMIC' And EvP.LeaveDescription In ('EE quarantine - Sick','Other quarantine - Sick')))
			And DateAdd (dd,1,Lv.EndDate) = LV2.BeginDate
			And Not Exists (Select *
							From #TmpDataioFMLLeave L
							Left Join #TmpDataioFMLLeave L2
								On	L2.mapJobId = L.mapJobId
								And	L2.EventId = L.EventId
								And L2.BeginDate = DateAdd (dd,1,L.EndDate)
								And	L2.PeriodTypeCode = 'FULL'
								And L2.CurrentStatus <> 'Cancelled'
							where	L.mapjobid = @intJobID
								and	L.eventid = EvP.EventId
								And	L.PeriodTypeCode = 'FULL'
								And	L.CurrentStatus <> 'Cancelled'
								And L.EndDate <> (Select Max (L3.EndDate)
													From #TmpDataioFMLLeave L3
													where	L3.mapjobid = L.mapJobId
														and	L3.eventid = L.eventid 
														And	L3.PeriodTypeCode = 'FULL'
														And	L3.CurrentStatus <> 'Cancelled')
								And L2.EventId Is Null)
			And IsNull (EvN.CoverageType,'') <> 'DBLTT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpLinkedLeaves (
			EventId)

		Create Index Idx2 On #TmpLinkedLeaves (
			InitialEventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Linked Leaves - Last Work Date
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Leaves - Last Work Date'

		Insert Into #TmpLinkedLeaves (
			InitialEventId,
			EventId,
			ConfirmedRTWDate,
			ConfirmedSource)
		Select Distinct
			EvP.EventId As InitialEventId,
			EvN.EventId As EventId,
			Case
				When EvP.RTWDateTypeCode = 'C' Then Cast (EvP.RTWDate As Date)
				When EvN.RTWDateTypeCode = 'C' Then Cast (EvN.RTWDate As Date)
			End As ConfirmedRTWDate,
			Case
				When EvP.RTWDateTypeCode = 'C' Then EvP.EventId
				When EvN.RTWDateTypeCode = 'C' Then EvN.EventId
			End As ConfirmedSource
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePArtyId
			And EvP.LastWorkDate = EvN.LastWorkDate
			And EvN.EventId <> EvP.EventId
			And Not (	 EvP.OpenLeaveIndicatorCode = 'C'
					 And IsNull (EvP.ClosedReasonCode,'') = 'ERROR')
			And IsNull (EvP.CoverageType,'') <> 'DBLTT'
		Left Join #TmpLinkedLeaves TLL
			On TLL.InitialEventId = EvP.EventId
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = EvP.ReasonForLeaveId
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = EvP.mapJobId
			And	RFL.Id = EvP.ReasonForLeaveID
		Inner Join #TmpDataioFMLLeave Lv
			On	Lv.mapJobId = EvP.mapJobId
			And	Lv.EventId = EvP.EventId
			And Lv.PeriodTypeCode = 'Full'
			And Lv.CurrentStatus <> 'Cancelled'
		Where EvN.mapJobId = @intJobID
			And EvN.EventId = (Select Min (Ev2.EventId)
								From DataIOFMLEvent Ev2
								Where EvP.mapJobId = @intJobID
									And EvP.EmployeePartyId = Ev2.EmployeePArtyId
									And EvP.LastWorkDate = Ev2.LastWorkDate)
			And Not Exists (Select Distinct *
							From DataIOFMLLeaveProtectionStatus LPPS
							Left Join DataIOFMLRefLeaveProtectionType LPT
								On	LPPS.mapJobId = LPT.mapJobId
								And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
							Where LPPS.EventID = EvP.EventId
								And LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY'
								And LPPS.ProtectionStatusDescription = 'Approved')
			And TLL.EventId Is Null
			And (   CLR.SAPLeaveReason Is Not Null
				 or (RFL.ShortDescription = 'PANDEMIC' And EvP.LeaveDescription In ('EE quarantine - Sick','Other quarantine - Sick')))
			And Not Exists (Select *
							From #TmpDataioFMLLeave L
							Left Join #TmpDataioFMLLeave L2
								On	L2.mapJobId = L.mapJobId
								And	L2.EventId = L.EventId
								And L2.BeginDate = DateAdd (dd,1,L.EndDate)
								And	L2.PeriodTypeCode = 'FULL'
								And L2.CurrentStatus <> 'Cancelled'
							where	L.mapjobid = @intJobID
								and	L.eventid = EvP.EventId
								And	L.PeriodTypeCode = 'FULL'
								And	L.CurrentStatus <> 'Cancelled'
								And L.EndDate <> (Select Max (L3.EndDate)
													From #TmpDataioFMLLeave L3
													where	L3.mapjobid = L.mapJobId
														and	L3.eventid = L.eventid 
														And	L3.PeriodTypeCode = 'FULL'
														And	L3.CurrentStatus <> 'Cancelled')
								And L2.EventId Is Null)
			And IsNull (EvN.CoverageType,'') <> 'DBLTT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Remove Duplicate Linked Leaves
		*******************************************************************/
		Set @varLogMsg = 'Remove Duplicate Linked Leaves'

		Select TPL.*,
				Row_Number () Over (Partition By TPL.EventID Order By TPL.ConfirmedRTWDate Desc, TPL.ConfirmedSource Desc) As RowNumber
		Into #TmpDel
		From #TmpLinkedLeaves TPL
		Inner Join (Select EventId
					From #TmpLinkedLeaves
					Group By EventId
					Having Count (*) > 1) T
			On T.EventId = TPL.EventId
		Order By TPL.EventId

		Delete #TmpLinkedLeaves 
		From #TmpLinkedLeaves TPL
		Inner Join #TmpDel D
			On	D.EventId=  TPL.EventId
			And D.RowNumber <> 1
			And TPL.InitialEventId <> D.InitialEventId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get Last Sent Employee Type
		*******************************************************************/
		Set @varLogMsg = 'Get Last Sent Employee Type'

		Select Distinct
			KeyField1 As EventId,
			Field14 As EmployeeTypeCode
		Into #TmpEmployeeTypes
		From ArchiveDataIOGenericFMLAHistory
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And Field14 Is Not Null
			and mapArchiveBeginLogID <= @iRunLogId
			and mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		
		Create Index Idx1 On #TmpEmployeeTypes (EventId)
		
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Sent Leaves'

		Select Distinct
			H.KeyField2 As EventId
		Into #TmpSentLeaves
		From ArchiveDataIOGenericFMLAHistory H
		Where	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.Field50 like '%Error out Duplicate C rows%'
			And Not Exists (Select *
							From ArchiveDataIOGenericFMLAHistory H2
							Where	H2.mapJobID = @intJobID
								And H2.mapRecordType = 'DT'
								And H2.mapDirectionFlag = 0
								And H2.mapActionCode In ('N','C')
								And IsNull(H2.mapErrorCode,10) = '10'
								And H2.Keyfield1 = H.Keyfield1)
		Group By
			H.KeyField2

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpSentLeaves (EventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct 
			L.mapJobId,
			L.mapErrorCode,
			L.EventID,
			L.PeriodID,
			L.ClassificationID,
			L.WorkScheduleID,
			L.BeginDate,
			Convert (Varchar,Case When L.EndDate = '3000-12-31' And L.PeriodTypeCode = 'FULL' Then IsNull (DateAdd (dd,-1,L2.BeginDate),L.EndDate) Else L.EndDate End, 23) As EndDate,
			L.RequestDate,
			L.PeriodTypeCode,
			L.CancelledIndicatorCode,
			L.HoursPerWeekScheduledOffQuantity,
			L.CreateDate,
			L.UpdateDate,
			L.CurrentStatus
		Into #TmpLeaves
		From DataIOFMLLeave L
		Left Join DataIOFMLLeave L2
			On	L2.mapJobId = L.mapJobId
			And L2.EventId = L.EventId
			And Cast (L2.BeginDate As Date) > Cast (L.BeginDate As Date)
			And Cast (L2.BeginDate As Date) = (Select Min (Cast (L3.BeginDate As Date))
												From DataIOFMLLeave L3
												Where	L3.mapJobId = @intJobID
													And L3.EventId = L.EventId
													And Cast (L3.BeginDate As Date) > Cast (L.BeginDate As Date))
		Where L.mapjobid = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpLeaves (
			EventID,
			PeriodId)

		Create NonClustered Index Idx2 On #TmpLeaves (mapJobId)
		Include (mapErrorCode,EventID,PeriodID,BeginDate,EndDate,PeriodTypeCode)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Adjust Overlapping Leaves
		*******************************************************************/
		Set @varLogMsg = 'Adjust Overlapping Leaves'

		Update L 
			Set l.begindate = IsNull (DateAdd (dd,1,Cast (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/') As Date)), L.BeginDate)
		From #TmpLeaves L
		Inner Join DataioFMLEvent Ev
			On	Ev.mapJobId = @intJobID
			And	Ev.EventId = L.EventId
		Inner Join DataioFMLEvent Ev2
			On	Ev2.mapJobId = @intJobID
			And Ev2.EmployeePartyId = Ev.EmployeePartyId
			And Ev2.EventId <> L.EventId
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = Ev2.EventId
			And	LS.Field9 = 'U'
			And Cast (L.BeginDate As Date) >= Cast (Stuff (stuff(LS.Field5,3,0,'/'),6,0,'/') As Date)
			And Cast (L.BeginDate As Date) <= Cast (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/') As Date)
			And Cast (L.EndDate As Date) > Cast (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/') As Date)
			And LS.Field7 Not Like '%3000%'
		Where 
			L.EndDate <> '3000-12-31'
			And L.PeriodTypeCode = 'FULL'
And L.EventId <> 19224602

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Maternity Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Maternity Leave List'

		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			LV.BeginDate As LeaveBeginDate,
			LV.EndDate As LeaveEndDate,
			Min (LV.CurrentStatus) As CurrentStatus
		Into #T1
		From #TmpLeaves Lv
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	Lv.mapJobId = LPPS.mapJobId
			And Lv.EventID	 = LPPS.EventID
			And Lv.PeriodID = LPPS.PeriodID
			And Lv.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	Lv.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Lv.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = Cast (Lv.EventId As VarChar)
		Left Join #TmpMaxRTW ERTW
			On ERTW.EventId = Ev.EventId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Where Lv.mapJobID = @intJobID
			And (	Lv.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeaves L2 Where L2.mapJobId = @intJobID And L2.EventId = Lv.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And (   (	Cast (Lv.BeginDate As Date) > IsNull (RTW.RTWDate,Cast ('1900-01-01' As Date))
					 And (Cast (Lv.BeginDate As Date) > IsNull (ERTW.RTWDate,Cast ('1900-01-01' As Date)) or Cast (Lv.EndDate As Date) < RTW.BeginDate)
					 And RTW.PriorRTWDate Is Null)
				 or (	Cast (Lv.BeginDate As Date) <= RTW.RTWDate
					And Cast (Lv.BeginDate As Date) > RTW.PriorRTWDate 
					And Cast (Lv.BeginDate As Date) >= RTW.EmpPriorRTWDate
					And RTW.PriorRTWDate Is Not Null))
			And Lv.CurrentStatus Not Like 'Cancelled%'
		Group By
			Lv.EventID,
			Lv.PeriodID,
			Lv.BeginDate,
			Lv.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #T1 (EventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Cancelled Maternity Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Cancelled Maternity Leave List'

		Insert Into #T1 (
			EventID,
			PeriodID,
			LeaveBeginDate,
			LeaveEndDate,
			CurrentStatus)
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			LV.BeginDate As LeaveBeginDate,
			LV.EndDate As LeaveEndDate,
			Min (LV.CurrentStatus) As CurrentStatus
		From #TmpLeaves Lv
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	Lv.mapJobId = LPPS.mapJobId
			And Lv.EventID	 = LPPS.EventID
			And Lv.PeriodID = LPPS.PeriodID
			And Lv.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	Lv.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Lv.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = Cast (Lv.EventId As VarChar)
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join #T1 Mat
			On Mat.EventID = Lv.EventID
		Where Lv.mapJobID = @intJobID
			And (	Lv.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeaves L2 Where L2.mapJobId = @intJobID And L2.EventId = Lv.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And Cast (Lv.BeginDate As Date) > IsNull (RTW.RTWDate,Cast ('1900-01-01' As Date))
			And Lv.CurrentStatus <> 'Denied'
			And Lv.CurrentStatus Like 'Cancelled%'
			And Mat.EventID Is Null
		Group By
			Lv.EventID,
			Lv.PeriodID,
			Lv.BeginDate,
			Lv.EndDate
		Order BY
			Lv.EventID,
			Lv.PeriodID

		-- Create column with index of Approved Period Ids
		Select 
			Row_Number () Over (Partition By Ta.EventID Order By Cast (Ta.LeaveBeginDate As Date)  Asc) As RowNumber,
			Ta.*,
			0 As StartLeave,
			0 As EndLeave
		Into #T2
		From #T1 Ta

		Create Index Idx1 On #T2 (EventId, RowNumber)

		-- Mark first Leave after a Period or Reason has changed
		Update T2
			Set StartLeave = 	Case
									When TPrior.EventId Is Null	Then 1
									When Cast (T2.LeaveBeginDate As Date) <> DateAdd (dd,1,TPrior.LeaveEndDate) Then 1
									Else 0
								End
		From #T2 T2
		Left Join #T2 TPrior
			On	TPrior.EventId = T2.EventId
			And	TPrior.RowNumber = T2.RowNumber - 1

		-- Mark Last Leave after a Period or Reason has changed
		Update T2
			Set EndLeave = 	Case
								When TNext.EventId Is Null	Then 1
								When Cast (TNext.LeaveBeginDate As Date) <> DateAdd (dd,1,T2.LeaveEndDate) Then 1
								Else 0
							End
		From #T2 T2
		Left Join #T2 TNext
			On	TNext.EventId = T2.EventId
			And	TNext.RowNumber = T2.RowNumber + 1

		-- Store End Date of last Leave in Continuous Reason Code set to first Leave in set 
		Update T2
			Set LeaveEndDate = T3.LeaveEndDate
		From #T2 T2
		Inner Join #T2 T3
			On	T3.EventId = T2.EventId
			And T3.StartLeave = 0
			And	T3.RowNumber = (Select Min (T4.RowNumber)
								From #T2 T4
								Where	T4.EventId = T3.EventId
									And	T4.RowNumber >= T2.RowNumber
									And T4.StartLeave = 0
									And T4.EndLeave = 1)
		Where
				T2.StartLeave = 1
			And T2.EndLeave = 0

		-- Select just the First Leave in each set since it now has the Begin And End Date of each set of Leaves with the same ReasonForAbsense and no gaps in the dates.
		Select
			EventID,
			PeriodId,
			LeaveBeginDate,
			LeaveEndDate,
			0 As CurrentLeave
		Into #TmpLeaveStatusMat
		From #T2
		Where StartLeave = 1

		Create Index Idx1 On #TmpLeaveStatusMat (EventId, LeaveBeginDate)

		--Mark the first set for each Leave as Current, since the last sent RTW date was used in the selection, this will be the first leave after the RTW date.
		Update #TmpLeaveStatusMat
			Set CurrentLeave = 1
		From #TmpLeaveStatusMat T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatusMat T2 Where T2.EventID = T.EventID Order By Cast (T2.LeaveBeginDate As Date) Desc, Cast (T2.LeaveEndDate As Date) Desc)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Approved Leave List - Build Linked Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Build Linked Leaves'

		Select
			Ev.EmployeePartyID,
			Ev.EventId,
			L.BeginDate,
			L.EndDate
		Into #TmpLinked
		From #TmpLeaves L
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Where	L.CurrentStatus Not Like 'Cancelled%'
			And PeriodTypeCode <> 'INT'
			And (   RL.ShortDescription Like 'Newborn%'
				 or Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2')
			And Not (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('ERROR','CANC'))
			And Not (CLR.SAPLeaveReason Is Null  And IsNull (CL.LongDescription,'') Not Like '%WC%')
			And IsNull (Ev.CoverageType,'') <> 'DBLTT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpLinked (
			EmployeePartyID,
			EventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Non-Pregnancy Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Non-Pregnancy Leaves'

		Create Table #TmpLeaveStatus (
			EventID Int,
			PeriodID Int,
			LeaveStatus Varchar (50),
			ConfirmedRTWDate Date,
			BeginDate Date,
			EndDate Date,
			CancelledBeginDate Date,
			ContinuousEndDate Date,
			CurrentLeave Int,
			PriorPeriod Bit)

		Create Index Idx1 On #TmpLeaveStatus (
			EventID,
			PeriodID)

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			LeaveStatus,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			ContinuousEndDate,
			CurrentLeave,
			PriorPeriod)
		Select Distinct
			L.EventID,
			L.PeriodID,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) 
							+ Case 
								When LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY' And LPPS.ProtectionStatusDescription In ('Approved','Pending') Then '3Cancelled'
								When LPPS.ProtectionStatusDescription = 'Approved' Then '6'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'APPROVED-NON COUNT' Then '5Approved'
								When LPPS.ProtectionStatusDescription = 'Pending' Then '4'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled' Then '1'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Denied' Then '2'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled-Error' Then '1Cancelled'
								Else '4Pending'
							End),6,25) As LeaveStatus,

			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As Date)
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And L2.EventId Is Not Null
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As Date))
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As Date))
			End As ConfirmedRTWDate,
			L.BeginDate,
			L.EndDate,
			L.EndDate,
			0 As CurrentLeave,
			Max (Case When RTW.PriorRTWDate Is Null And Cast (L.BeginDate As Date) <= IsNull (ERTW.RTWDate,Cast ('1900-01-01' As Date)) Then 1 End)
		From #TmpLeaves L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = Cast (L.EventId As VarChar)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Join #TmpEmployeeRTW ERTW2
			On ERTW2.EventId = Ev.EventId
		Left Join #TmpMaxRTW ERTW
			On ERTW.EventId = Ev.EventId
		Left Join #TmpLinked L2
			On	L2.EmployeePartyID = Ev.EmployeePartyID 
			And	(   Cast (L2.BeginDate As Date) = DateAdd (dd,1,L.EndDate)
				 or (	Cast (L2.BeginDate As Date) >= Cast (L.BeginDate As Date)
					 And Cast (L2.BeginDate As Date) <= Cast (L.EndDate As Date)
					 And Cast (L.EndDate As Date) > Cast (L.EndDate As Date)))
			And L2.EventId <> Ev.EventId
			And Not Exists (Select *
							From #TmpLeaves L3
							Where	L3.EventId = L.EventId
								And	Cast (L3.BeginDate As Date) = DateAdd (dd,1,L.EndDate)
								And L3.CurrentStatus <> 'Cancelled')
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join #TmpLeaves LvFull
			On	LvFull.mapjobid = L.mapJobId
			and LvFull.EventId = L.EventId
			And Cast (LvFull.BeginDate As Date) > Cast (L.EndDate As Date)
			And LvFull.PeriodTypeCode = 'FULL'
		Left Join #TmpLeaves LvRed
			On	LvRed.mapjobid = L.mapJobId
			and LvRed.EventId = L.EventId
			And Cast (LvRed.BeginDate As Date) > Cast (L.EndDate As Date)
			And LvRed.PeriodTypeCode <> 'FULL'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			And LvRed.CurrentStatus <> 'Cancelled'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Where L.mapJobID = @intJobID
			And (	L.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeaves L2 Where L2.mapJobId = @intJobID And L2.EventId = L.EventId And L2.PeriodTypeCode = 'Full'))
			And (   (	Cast (L.BeginDate As Date) > IsNull (RTW.RTWDate,Cast ('1900-01-01' As Date))
					 And (Cast (L.BeginDate As Date) > IsNull (ERTW.RTWDate,Cast ('1900-01-01' As Date)) or Cast (L.EndDate As Date) < RTW.BeginDate)
					 And RTW.PriorRTWDate Is Null)
				 or (	Cast (L.BeginDate As Date) <= RTW.RTWDate
					And Cast (L.BeginDate As Date) > RTW.PriorRTWDate 
					And Cast (L.BeginDate As Date) >= RTW.EmpPriorRTWDate
					And RTW.PriorRTWDate Is Not Null))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And Not (		RL.ShortDescription Like '%Pregnancy%'
					 And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2')
		Group By
			L.EventID,
			L.PeriodID,
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As Date)
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And L2.EventId Is Not Null
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As Date))
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As Date))
			End,
			L.BeginDate,
			L.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Pregnancy Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Pregnancy Leaves'

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			LeaveStatus,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			ContinuousEndDate,
			CurrentLeave,
			PriorPeriod)
		Select Distinct
			L.EventID,
			L.PeriodID,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) 
							+ Case 
								When LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY' And LPPS.ProtectionStatusDescription = 'Approved' Then '3Cancelled'
								When LPPS.ProtectionStatusDescription = 'Approved' Then '6'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'APPROVED-NON COUNT' Then '5Approved'
								When LPPS.ProtectionStatusDescription = 'Pending' Then '4'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled' Then '1'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Denied' Then '2'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled-Error' Then '1Cancelled'
								Else '4Pending'
							End),6,25) As LeaveStatus,
			Case
				When Ev.RTWDateTypeCode = 'C' And TLL.EventId Is Null Then Cast (EV.RTWDate As Date)
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And Mat.LeaveEndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (Mat.LeaveEndDate As Date))
			End As ConfirmedRTWDate,
			Mat.LeaveBeginDate,
			Mat.LeaveEndDate,
			Mat.LeaveEndDate,
			0 As CurrentLeave,
			Max (Case When RTW.PriorRTWDate Is Null And Cast (L.BeginDate As Date) <= IsNull (ERTW.RTWDate,Cast ('1900-01-01' As Date)) Then 1 End)
		From #TmpLeaves L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join #TmpLeaveStatusMat Mat
			On	Mat.EventId = L.EventId
			And Cast (Mat.LeaveBeginDate As Date) <= Cast (L.BeginDate As Date)
			And Cast (Mat.LeaveEndDate As Date) >= Cast (L.EndDate As Date)
			and Not (Mat.EventId = 16517934 and Mat.PeriodId = 1)
			And Cast (Mat.LeaveBeginDate As Date) = (Select Min (Cast (Mat2.LeaveBeginDate As Date))
													From #TmpLeaveStatusMat Mat2
													Where	Mat2.EventId = L.EventId
													And Cast (Mat2.LeaveBeginDate As Date) <= Cast (L.BeginDate As Date)
													And Cast (Mat2.LeaveEndDate As Date) >= Cast (L.EndDate As Date))
			And Cast (Mat.LeaveEndDate As Date) = (Select Min (Cast (Mat2.LeaveEndDate As Date))
													From #TmpLeaveStatusMat Mat2
													Where	Mat2.EventId = L.EventId
													And Cast (Mat2.LeaveBeginDate As Date) <= Cast (L.BeginDate As Date)
													And Cast (Mat2.LeaveEndDate As Date) >= Cast (L.EndDate As Date))
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = Cast (L.EventId As VarChar)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Join #TmpEmployeeRTW ERTW2
			On ERTW2.EventId = Ev.EventId
		Left Join #TmpMaxRTW ERTW
			On ERTW.EventId = Ev.EventId
		Left Join #TmpLinkedLeaves TLL
			On	TLL.EventId = Ev.EventId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join #TmpLeaves LvFull
			On	LvFull.mapjobid = L.mapJobId
			and LvFull.EventId = L.EventId
			And Cast (LvFull.BeginDate As Date) > Cast (L.EndDate As Date)
			And LvFull.PeriodTypeCode = 'FULL'
		Left Join #TmpLeaves LvRed
			On	LvRed.mapjobid = L.mapJobId
			and LvRed.EventId = L.EventId
			And Cast (LvRed.BeginDate As Date) > Cast (L.EndDate As Date)
			And LvRed.PeriodTypeCode <> 'FULL'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			And LvRed.CurrentStatus <> 'Cancelled'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Where L.mapJobID = @intJobID
			And (	L.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeaves L2 Where L2.mapJobId = @intJobID And L2.EventId = L.EventId And L2.PeriodTypeCode = 'Full'))
			And (  Cast (Mat.LeaveEndDate As Date) >= IsNull (RTW.RTWDate,Cast (Mat.LeaveEndDate As Date)) or RTW.PriorRTWDate Is Not Null)
			And (   (	Cast (L.BeginDate As Date) > IsNull (RTW.RTWDate,Cast ('1900-01-01' As Date))
					 And (Cast (L.BeginDate As Date) > IsNull (ERTW.RTWDate,Cast ('1900-01-01' As Date)) or Cast (L.EndDate As Date) < RTW.BeginDate)
					 And RTW.PriorRTWDate Is Null)
				 or (	Cast (L.BeginDate As Date) <= RTW.RTWDate
					And Cast (L.BeginDate As Date) > RTW.PriorRTWDate 
					And Cast (L.BeginDate As Date) >= RTW.EmpPriorRTWDate
					And RTW.PriorRTWDate Is Not Null))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2'
		Group By
			L.EventID,
			L.PeriodID,
			Case
				When Ev.RTWDateTypeCode = 'C' And TLL.EventId Is Null Then Cast (EV.RTWDate As Date)
				When	(Ev.OpenLeaveIndicatorCode = 'C' or (LvFull.EventId Is Null And LvRed.EventId Is Not Null))
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And Mat.LeaveEndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (Mat.LeaveEndDate As Date))
			End,
			Mat.LeaveBeginDate,
			Mat.LeaveEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Delete Cancelled leaves where Approved exist
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Delete Cancelled leaves where Approved exist'

			Delete T1
			From #TmpLeaveStatus T1
			Where T1.LeaveStatus = 'CANCELLED'
			And Exists (select *
						From #TmpLeaveStatus T2
						Where	T2.EventId = T1.EVentId
							And T2.LeaveStatus = 'Approved'
							And Cast (T1.BeginDate As Date) >= Cast (T2.BeginDate As Date)
							And Cast (T1.BeginDate As Date) <= Cast (T2.EndDate As Date))
		
		Update #TmpLeaveStatus
			Set CancelledBeginDate = (Select Min (BeginDate)
										From #TmpLeaveStatus T2
										Where	T2.EventId = T.EventId
											And T2.BeginDate > T.EndDate
											And T2.LeaveStatus = 'CANCELLED'
											And Exists (Select * From #TmpLeaveStatus T3 Where	T3.EventId = T2.EventId And T3.BeginDate > T2.EndDate And T3.LeaveStatus <> 'CANCELLED')
									)
		From #TmpLeaveStatus T
		Where	T.LeaveStatus <> 'CANCELLED'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Update Current Leave not Cancelled
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Update Current Leave not Cancelled'

		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatus T2 Where T2.EventID = T.EventID And	T2.LeaveStatus <> 'CANCELLED' Order By T2.BeginDate, T2.PeriodID)
			And	T.LeaveStatus <> 'CANCELLED'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Update Current Leave
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Update Current Leave'

		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatus T2 Where T2.EventID = T.EventID Order By T2.BeginDate, T2.PeriodID)
			And Not Exists (Select * From #TmpLeaveStatus T2 Where T2.EventID = T.EventId And CurrentLeave = 1)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List - Set ContinuousEndDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousEndDate'

		Update T
			Set ContinuousEndDate = IsNull (T2.EndDate,T.EndDate)
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.LeaveStatus <> 'Cancelled'
			And Not Exists (Select *
							From #TmpLeaveStatus T3
							Where T3.EventId = T2.EventId
								And T3.LeaveStatus <> 'Cancelled'
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatus T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.LeaveStatus <> 'Cancelled'
									And Not Exists (Select *
													From #TmpLeaveStatus T3
													Where T3.EventId = T4.EventId
														And T3.LeaveStatus <> 'Cancelled'
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
		Where T.LeaveStatus <> 'Cancelled'
			And T.EndDate <> IsNull (T2.EndDate,T.EndDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Leave List for RTW Date for Leaves rolling into new Leave
		*******************************************************************/
		Set @varLogMsg = 'Update Leave List for RTW Date for Leaves rolling into new Leave'

		Select Distinct
			L.EventID,
			L.PeriodID,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) 
							+ Case 
								When LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY' And LPPS.ProtectionStatusDescription = 'Approved' Then '1Cancelled'
								When LPPS.ProtectionStatusDescription = 'Approved' Then '6'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'APPROVED-NON COUNT' Then '5Approved'
								When LPPS.ProtectionStatusDescription = 'Pending' Then '4'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled' Then '1'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Denied' Then '2'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled-Error' Then '1Cancelled'
								Else '4Pending'
							End),6,25) As LeaveStatus,
			L.BeginDate,
			L.EndDate,
			0 As CurrentLeave
		Into #TmpLeaveStatusAll
		From #TmpLeaves L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = Cast (L.EventId As VarChar)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Where L.mapJobID = @intJobID
			And (	L.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeaves L2 Where L2.mapJobId = @intJobID And L2.EventId = L.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And Not (		RL.ShortDescription Like '%Pregnancy%'
					 And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2')
		Group By
			L.EventID,
			L.PeriodID,
			L.BeginDate,
			L.EndDate

		Create Index Idx1 On #TmpLeaveStatusAll (
			EventID,
			PeriodID)


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Insert Into #TmpLeaveStatusAll (
			EventID,
			PeriodID,
			BeginDate,
			EndDate,
			LeaveStatus,
			CurrentLeave)
		Select
			EventID,
			PeriodId,
			LeaveBeginDate,
			LeaveEndDate,
			CurrentStatus,
			0 As CurrentLeave
		From #T2

		Update #TmpLeaveStatusAll
			Set CurrentLeave = 1
		From #TmpLeaveStatusAll T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatusAll T2 Where T2.EventID = T.EventID Order By T2.BeginDate)
			And Not Exists (Select * From #TmpLeaveStatusAll T2 Where T2.EventID = T.EventId And CurrentLeave = 1)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update RTW Date for Leaves rolling into new Leave
		*******************************************************************/
		Set @varLogMsg = 'Update RTW Date for Leaves rolling into new Leave'

		Update TLS
			Set TLS.ConfirmedRTWDate = TLS2.BeginDate
		From #TmpLinkedLeaves TLL
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = TLL.EventId
		Inner Join #TmpLeaveStatusAll TLS2
			On	TLS2.EventId = TLL.InitialEventId
			And	TLS2.BeginDate = DateAdd (dd,1,TLS.ContinuousEndDate)
			And TLS2.LeaveStatus <> 'Cancelled'
		Left Join #TmpLeaveStatusAll TLS3
			On	TLS3.EventId = TLL.EventId
			And	TLS3.BeginDate = DateAdd (dd,1,TLS.ContinuousEndDate)
			And TLS3.LeaveStatus <> 'Cancelled'
		Inner Join DataIOFMLEVent EV
			On	Ev.mapJobId = @intJobID 
			And	Ev.EventId = TLL.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join (Select
								Ev.EventId,
								Lv.PeriodId,
								Case
									When CL.LongDescription Like '%WC%' Then '05'
									When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
									When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
									Else IsNull (CLR.SAPLeaveReason,'01')
								End As ActionReason
					From DataioFMLEvent EV
							Inner Join #TmpLeaves Lv
								On	Lv.mapJobId = Ev.mapJobId
								And	Lv.EventId = Ev.EventId
							Left Outer Join DataIOFMLRefLeaveClassification CL
								On	CL.mapJobId = Ev.mapJobId
								And CL.ClassificationID = Lv.ClassificationID
							Left Join carCostcoLeaveReasons CLR
								On	CLR.UnumId = Ev.ReasonForLeaveId
							Left Join DataioFMLRefReasonForLeave RFL
								On	RFL.mapJobId = Ev.mapJobId
								And	RFL.Id = Ev.ReasonForLeaveID
					Where Ev.mapjobid = @intJobID) CLR1
			On	CLR1.EventId =  TLS.EventId
			And	CLR1.PeriodId = TLS.PeriodId
		Left Join (Select
								Ev.EventId,
								Lv.PeriodId,
								Case
									When CL.LongDescription Like '%WC%' Then '05'
									When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
									When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
									Else IsNull (CLR.SAPLeaveReason,'01')
								End As ActionReason
					From DataioFMLEvent EV
							Inner Join #TmpLeaves Lv
								On	Lv.mapJobId = Ev.mapJobId
								And	Lv.EventId = Ev.EventId
							Left Outer Join DataIOFMLRefLeaveClassification CL
								On	CL.mapJobId = Ev.mapJobId
								And CL.ClassificationID = Lv.ClassificationID
							Left Join carCostcoLeaveReasons CLR
								On	CLR.UnumId = Ev.ReasonForLeaveId
							Left Join DataioFMLRefReasonForLeave RFL
								On	RFL.mapJobId = Ev.mapJobId
								And	RFL.Id = Ev.ReasonForLeaveID
					Where Ev.mapjobid = @intJobID) CLR2
			On	CLR2.EventId =  TLS2.EventId
			And	CLR2.PeriodId = TLS2.PeriodId
		Where Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And TLS3.EventId Is Null
			And IsNull (CLR1.ACtionReason,'03') <> IsNull (CLR2.ACtionReason,'03')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update RTW Date for Non B2 Leaves rolling into new Leave with same Action
		*******************************************************************/
		Set @varLogMsg = 'Update RTW Date for Non B2 Leaves rolling into new Leave with same Action'

		Update TLS
			Set TLS.ConfirmedRTWDate = Case When Ev.RTWDateTypeCode = 'C' Then Ev.RTWDate Else Null End,
------------------------------------------------------------------------------------------------------------------------------------------------
				TLS.CancelledBeginDate = Null
------------------------------------------------------------------------------------------------------------------------------------------------
		From #TmpLinkedLeaves TLL
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = TLL.EventId
		Inner Join #TmpLeaveStatusAll TLS2
			On	TLS2.EventId = TLL.InitialEventId
			And	(   Abs (DateDiff (dd,TLS2.BeginDate,TLS.EndDate)) < 2
				 or (	Cast (TLS2.BeginDate As Date) >= Cast (TLS.BeginDate As Date)
					 And Cast (TLS2.BeginDate As Date) <= Cast (TLS.EndDate As Date)))
			And TLS2.LeaveStatus <> 'Cancelled'
		Left Join #TmpLeaveStatusAll TLS3
			On	TLS3.EventId = TLL.EventId
			And TLS3.PeriodId <> TLS.PeriodId
			And Abs (DateDiff (dd,TLS3.BeginDate,TLS.EndDate)) < 2
			And TLS3.LeaveStatus <> 'Cancelled'
		Inner Join DataIOFMLEVent EV
			On	Ev.mapJobId = @intJobID 
			And	Ev.EventId = TLL.InitialEventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join (Select
						Ev.EventId,
						Lv.PeriodId,
						Case
							When CL.LongDescription Like '%WC%' Then '05'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
							Else IsNull (CLR.SAPLeaveReason,'01')
						End As ActionReason
					From DataioFMLEvent EV
					Inner Join #TmpLeaves Lv
						On	Lv.mapJobId = Ev.mapJobId
						And	Lv.EventId = Ev.EventId
					Left Outer Join DataIOFMLRefLeaveClassification CL
						On	CL.mapJobId = Ev.mapJobId
						And CL.ClassificationID = Lv.ClassificationID
					Left Join carCostcoLeaveReasons CLR
						On	CLR.UnumId = Ev.ReasonForLeaveId
					Left Join DataioFMLRefReasonForLeave RFL
						On	RFL.mapJobId = Ev.mapJobId
						And	RFL.Id = Ev.ReasonForLeaveID
					Where Ev.mapjobid = @intJobID) CLR1
			On	CLR1.EventId =  TLS.EventId
			And	CLR1.PeriodId = TLS.PeriodId
		Left Join (Select
						Ev.EventId,
						Lv.PeriodId,
						Case
							When CL.LongDescription Like '%WC%' Then '05'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
							Else IsNull (CLR.SAPLeaveReason,'01')
						End As ActionReason
					From DataioFMLEvent EV
					Inner Join #TmpLeaves Lv
						On	Lv.mapJobId = Ev.mapJobId
						And	Lv.EventId = Ev.EventId
					Left Outer Join DataIOFMLRefLeaveClassification CL
						On	CL.mapJobId = Ev.mapJobId
						And CL.ClassificationID = Lv.ClassificationID
					Left Join carCostcoLeaveReasons CLR
						On	CLR.UnumId = Ev.ReasonForLeaveId
					Left Join DataioFMLRefReasonForLeave RFL
						On	RFL.mapJobId = Ev.mapJobId
						And	RFL.Id = Ev.ReasonForLeaveID
					Where Ev.mapjobid = @intJobID) CLR2
			On	CLR2.EventId =  TLS2.EventId
			And	CLR2.PeriodId = TLS2.PeriodId
--------------------------
		Left Join  #TmpLastSentRecords SR
			On SR.KeyField1 = TLL.InitialEventId
--------------------------
		Where Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And TLS3.EventId Is Null
			And IsNull (CLR1.ACtionReason,'03') = IsNull (CLR2.ACtionReason,'03')
--------------------------
			And SR.KeyField1 Is Null
--------------------------

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Set Continuos Periods to same RTW Date
		*******************************************************************/
		Set @varLogMsg = 'Set Continuos Periods to same RTW Date'

		Update TLS
			Set ConfirmedRTWDate = TLS2.ConfirmedRTWDate,
----------------------------------------------------------------------------------------------------------------------
				CancelledBeginDate = TLS2.CancelledBeginDate
----------------------------------------------------------------------------------------------------------------------
		From #TmpLeaveStatus TLS
		Inner Join #TmpLeaveStatus TLS2
			On	TLS2.EventId = TLS.EventId
			And	TLS2.ContinuousEndDate = TLS2.ContinuousEndDate
--			And TLS2.ConfirmedRTWDate <> IsNull (TLS.ConfirmedRTWDate,'1900-01-01')
------------------------------------------------------------------------------------------------------------------------------------------------
			And (	TLS2.ConfirmedRTWDate <> IsNull (TLS.ConfirmedRTWDate,'1900-01-01')
				 or IsNull (TLS2.CancelledBeginDate,'1900-01-01') <> IsNull (TLS.CancelledBeginDate,'1900-01-01'))
------------------------------------------------------------------------------------------------------------------------------------------------
			And TLS2.BeginDate = DateAdd (dd,1,TLS.EndDate)
			And TLS2.LEaveSTatus <> 'Cancelled'
		Where	TLS.LeaveStatus <> 'Cancelled'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update RTW Date for B2 Employee Leaves
		*******************************************************************/
		Set @varLogMsg = 'Update RTW Date for B2 Employee Leaves'

		Update TLS
			Set TLS.ConfirmedRTWDate = Ev.RTWDate
		From #TmpLinkedLeaves TLL
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = TLL.EventId
			And TLS.ConfirmedRTWDate is Null
		Inner Join #TmpLeaveStatusAll TLS2
			On	TLS2.EventId = TLL.InitialEventId
			And Abs (DateDiff (dd,TLS2.BeginDate,TLS.EndDate)) < 2
			And TLS2.LeaveStatus = 'Approved'
		Left Join #TmpLeaveStatusAll TLS3
			On	TLS3.EventId = TLL.EventId
			And Abs (DateDiff (dd,TLS3.BeginDate,TLS.EndDate)) < 2
			And TLS3.LeaveStatus = 'Approved'
		Inner Join DataIOFMLEVent EV
			On	Ev.mapJobId = @intJobID 
			And	Ev.EventId = TLL.InitialEventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Where Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') = 'B2' 
			And Ev.RTWDateTypeCode = 'C'
			And Ev.RTWDAte Is not NUll
			And TLS3.EventId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update RTW Date for Continuous Leave
		*******************************************************************/
		Set @varLogMsg = 'Update RTW Date for Continuous Leave'

		Update TLS
			Set ConfirmedRTWDate = TLS2.ConfirmedRTWDate
		From #TmpLeaveStatus TLS
		Inner Join #TmpLeaveStatus TLS2
			On	TLS2.EventId = TLs.EventId
			And TLS2.ContinuousEndDate = TLS.ContinuousEndDate
			And TLS2.PeriodId <> TLs.PeriodId
			And TLS2.ConfirmedRTWDate Is Not Null
		Where TLS.ConfirmedRTWDate Is Null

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
			Field13,
			Field27,
			Field28,
			Field29,
			Field31,
			Field32,
			Field14,
			Field15,
			Field48,
			Field49,
			Field64,
			Field65,
			Field50)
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
			Ev.EventId,																												-- KeyField3
			'999999',																												-- AIC Record ID
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),											-- Personnel Number
			IsNull (Lo.CMSNumber,Right ('0000000000' + Cast ( Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (TLS.PeriodId As VarChar),2)),			-- Leave Number
			Case
				When CL.LongDescription Like '%WC%' Then '05'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				Else IsNull (CLR.SAPLeaveReason,'01')
			End,																													-- Action Reason
			Case 
				When Lv.PeriodTypeCode <> 'Full' Then Replace (Convert (VarChar(10),Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date),101),'/','')
				Else Replace (Convert (VarChar(10),Cast (TLS.BeginDate As Date),101),'/','')
			End,																													-- LOA Begin Date
			Null,																													-- Benefits Stop Date
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field7
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) Then
					Replace (Convert (VarChar(10),DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)),101),'/','')
				When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then
					Replace (Convert (VarChar(10),DateAdd (dd,-1,TLS.ConfirmedRTWDate),101),'/','')
				When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																						Else Cast (TLS.BeginDate As Date)
																					End Then LS.Field27
				Else Replace (Convert (VarChar(10),DateAdd (dd,-1,TLS.CancelledBeginDate),101),'/','')
			End,																													-- LOA End Date
			Case
				When IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2' Then Replace (Convert (VarChar(10),DateAdd (dd,13,Cast (TLS.BeginDate As Date)),101),'/','')
			End,																													-- Last Day of Waiting Period
			Null,																													-- Indicator
			Case
				When IsNull (Ev.CoverageType,'') = 'DBLTT' Then 'CANCELLED'
				When (Ev.OpenLeaveIndicatorCode = 'C' And ClosedReasonCode In ('ERROR','CANC')) Then 'CANCELLED'
				When Lv.PeriodTypeCode <> 'Full' Then 'CANCELLED'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then TLS.LeaveStatus
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then TLS.LeaveStatus
				When  CLR.SAPLeaveReason Is Null  And IsNull (CL.LongDescription,'') Not Like '%WC%' Then 'CANCELLED'
				Else TLS.LeaveStatus
			End,
			Ev.OpenLeaveIndicatorCode,
			Right ('0000000000' + Cast ( Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (TLS.PeriodId As VarChar),2),
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field27
				Else Replace (Convert (VarChar(10),DateAdd (dd,-1,Coalesce (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate,TLS.CancelledBeginDate)),101),'/','')
			End,
			Case 
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) > Cast (TLS.BeginDate As Date) Then
					Case
						When Not (DateDiff (dd,TLS.BeginDate,IsNull (TLS.ConfirmedRTWDate,@dRunDate)) > 3 or DateDiff (dd,TLS.BeginDate,IsNull (TLS.ConfirmedRTWDate,@dRunDate)) < 0) Then 1
					End
				Else Case 
						When DateDiff (dd,TLS.BeginDate,TLS.EndDate) > 3 And TLS.EndDate Not Like '3000%' Then Null
						When Not (DateDiff (dd,TLS.BeginDate,@dRunDate) > 3 or DateDiff (dd,TLS.BeginDate,@dRunDate) < 0) Then 1
					End
			End,
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field29
				When Ev.RTWDateTypeCode = 'C' Then Ev.RTWDate
			End,
			Lv.PeriodId,
			JDC.Field1,
			IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode),
			R8.EmployeeTypeCode,
			RTrim (Emp. FirstName) + ' ' + RTrim (Emp.LastName),
			Case
				When Ev.CoverageType = 'PFL' And Cast (Ev.RequestDate As Date) < Cast (JDC.Field2 As Date) And Exc.EventId Is Null Then 'PFL Request of ' + Ev.RequestDate + ' Prior To Location start of ' + JDC.Field2
			End,
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field64
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) Then 'RTW'
				When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then 'RTW'
				When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																						Else Cast (TLS.BeginDate As Date)
																					End Then LS.Field64
				Else 'End'
			End,																													-- End Date Type
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field65
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) And TPL.ConfirmedRTWDate Is Not Null Then TPL.ConfirmedSource
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) And TPL.ConfirmedRTWDate Is Null Then TLS.EventId
				When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then Ev.EventId
				When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																						Else Cast (TLS.BeginDate As Date)
																					End Then LS.Field65


				Else Ev.EventId
			End,																													-- End Date Source
			'Write'
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
			And PriorPeriod Is Null
		Inner Join #TmpLeaves Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
			And	Lv.PeriodId = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join mapJobDataConfig JDC
			On JDC.mapJobDataConfigDetailID = 226
			And	JDC.mapJobID = Ev.mapJobId
			And	JDC.ActiveConfiguration = 1
			And JDC.Field1 = R8.DepartmentLocationText
		Left Join CarCostcoCMSNumberLookup Lo
			On	Lo.EventId = Ev.EventId
			And	Cast (TLS.BeginDate As Date)<= Cast (IsNull (Lo.LeaveBeginDate, TLS.BeginDate) As Date)
			And (  Cast (TLS.BeginDate As Date) <= TLS.ConfirmedRTWDate
				 or TLS.ConfirmedRTWDate Is Null)
		Left Join carCostcoPFLExclusions Exc
			On	Exc.EventId = Ev.EventId
		Left Join #TmpLOADates LOA
			On	LOA.EventId = Ev.EventId
		Left Join #TmpLinkedLeaves TLL
			On	TLL.InitialEventId = Ev.EventId
			And	IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2'
		Left Join #TmpLinkedLeaves TPL
			On	TPL.EventId = Ev.EventId
			And	IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2'
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = Ev.mapJobId
			And	RFL.Id = Ev.ReasonForLeaveID
		Left Join #TmpSentLEaves SL
			On	SL.EventId = Ev.EventId
		Left Join #TmpLastSentRecords LS
			On LS.KeyField1 = Ev.EventId
		Left Join (Select 
						L.PeriodID,
						L.EventID,
						L.PeriodTypeCode,
						Row_Number() Over (Partition By L.EventId  Order By L.BeginDate Desc) As CurrentLeave
					From DataIOFMLLeave L
					Inner Join DataIOFMLEvent Ev
						On	Ev.mapJobId = L.mapJobId
						And	Ev.EventId = L.EventId
						And Ev.RTWDateTypeCode = 'C'
						And Ev.RTWDate Is Not Null
					Where	L.mapjobid = @intJobID
						And Cast (L.BeginDate As Date) < Cast (Ev.RTWDate As Date)) LvR
			On	LvR.Eventid = Ev.EventId
			And	LvR.CurrentLeave = 1
			And LvR.PeriodTypeCode <> 'FULL'
		Left Join #TmpLeaves LvFull 
			On	LvFull.mapjobid = Lv.mapJobId
			and LvFull.EventId = Lv.EventId
			And Cast (LvFull.BeginDate As Date) > Cast (Lv.EndDate As Date)
			And LvFull.PeriodTypeCode = 'FULL'
		Left Join #TmpLeaves LvRed
			On	LvRed.mapjobid = Lv.mapJobId
			and LvRed.EventId = Lv.EventId
			And Cast (LvRed.BeginDate As Date) > Cast (Lv.EndDate As Date)
			And LvRed.PeriodTypeCode <> 'FULL'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			And LvRed.CurrentStatus <> 'Cancelled'
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Where	Ev.mapJobId = @intJobID
			And Convert (VarChar(10),Cast (TLS.BeginDate As Date),112) <= @sRunDate
			And Convert (VarChar(10),Cast (TLS.BeginDate As Date),112) >= '20060101'
			And (	Ev.OpenLeaveIndicatorCode <> 'C'
				or (LvFull.EventId Is Null And LvRed.EventId Is Not Null)
				 or IsNull (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate) Is Not Null
				 or SL.eventid Is Not Null
 				 or TLS.LeaveStatus = 'Cancelled'
				 or (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('ERROR','CANC','DEATH')))
			And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '0000ABCD'
			And Ev.EventId <> '66131'
And Ev.EventId <>  17310297
And Ev.EventId <>  16914488

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Set End Date for Termed Employees
		*******************************************************************/
		Set @varLogMsg = 'Set End Date for Termed Employees'

		Select EmployeeID
		Into #t
		From (Select
				*,
				Row_Number () Over (Partition By TaxpayerID Order By LoadRecordCreateTimestamp Desc) as RN 
				From tcsIndividualInfo 
				Where mapjobid = @intJobID) I 
		Where I.RN = 1

		Select
			TCSDemo.TaxpayerID,
			EmployTerminationDate As EmploymentTerminationDate
		Into #TmpTerm
		From tcsIndividualInfo TCSDemo
		Inner Join #t t
			On	t.EmployeeID = TCSDemo.EmployeeID
		Where	TCSDemo.mapJobID = @intJobID
			And Cast (TCSDEmo.EmployTerminationDate As Date) < @dRunDate

		Create Index Idx1 on #TmpTerm (TaxpayerID)

		Update D
			Set Field7 = Replace (Convert (VarChar(10), dbo.mapmaxdate (Cast (Stuff (stuff(Field5,3,0,'/'),6,0,'/') As Date),Cast (EmploymentTerminationDate As Date)),101),'/',''),
				Field27 = Replace (Convert (VarChar(10), dbo.mapmaxdate (Cast (Stuff (stuff(Field5,3,0,'/'),6,0,'/') As Date),Cast (EmploymentTerminationDate As Date)),101),'/',''),
				Field29 = Cast (EmploymentTerminationDate As Date),
				Field49 = 'EE Terminated',
				Field64 = 'TERM',
				Field65 = Ev.EventId
		From DataiogenericFMLA D
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EventId = D.KeyField1
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Inner Join #TmpTerm TCSDemo
			On	TCSDemo.TaxpayerID = Emp.TaxPayerID
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field7 Is Null
			And D.Field49 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Records - Add new Leave Period
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Records - Add new Leave Period'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Ev.EventId,																												-- KeyField1
			Ev.EventId,																												-- KeyField2
			'Add new Leave Period',																									-- KeyField3
			'999999',																												-- AIC Record ID
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),											-- Personnel Number
			IsNull (Lo.CMSNumber,Right ('0000000000' + Cast ( Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (TLS.PeriodId As VarChar),2)),			-- Leave Number
			Case
				When CL.LongDescription Like '%WC%' Then '05'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				Else IsNull (CLR.SAPLeaveReason,'01')
			End,																													-- Action Reason
			Case 
				When Lv.PeriodTypeCode <> 'Full' Then Replace (Convert (VarChar(10),Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date),101),'/','')
				Else Replace (Convert (VarChar(10),Cast (TLS.BeginDate As Date),101),'/','')
			End,																													-- LOA Begin Date
			Null,																													-- Benefits Stop Date
			Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then LS.Field7
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) Then
					Replace (Convert (VarChar(10),DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)),101),'/','')
				When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then
					Replace (Convert (VarChar(10),DateAdd (dd,-1,TLS.ConfirmedRTWDate),101),'/','')
				When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																						Else Cast (TLS.BeginDate As Date)
																					End Then LS.Field27
				Else Replace (Convert (VarChar(10),DateAdd (dd,-1,TLS.CancelledBeginDate),101),'/','')
			End,																													-- LOA End Date
			Case
				When IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2' Then Replace (Convert (VarChar(10),DateAdd (dd,13,Cast (TLS.BeginDate As Date)),101),'/','')
			End,																													-- Last Day of Waiting Period
			'U',																													-- Indicator
			'Add New Leave Period',
			Null
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
			And PriorPeriod Is Not Null
		Inner Join #TmpLeaves Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
			And	Lv.PeriodId = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join mapJobDataConfig JDC
			On JDC.mapJobDataConfigDetailID = 226
			And	JDC.mapJobID = Ev.mapJobId
			And	JDC.ActiveConfiguration = 1
			And JDC.Field1 = R8.DepartmentLocationText
		Left Join CarCostcoCMSNumberLookup Lo
			On	Lo.EventId = Ev.EventId
			And	Cast (TLS.BeginDate As Date)<= Cast (IsNull (Lo.LeaveBeginDate, TLS.BeginDate) As Date)
			And (  Cast (TLS.BeginDate As Date) <= TLS.ConfirmedRTWDate
				 or TLS.ConfirmedRTWDate Is Null)
		Left Join carCostcoPFLExclusions Exc
			On	Exc.EventId = Ev.EventId
		Left Join #TmpLOADates LOA
			On	LOA.EventId = Ev.EventId
		Left Join #TmpLinkedLeaves TLL
			On	TLL.InitialEventId = Ev.EventId
			And	IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2'
		Left Join #TmpLinkedLeaves TPL
			On	TPL.EventId = Ev.EventId
			And	IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2'
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = Ev.mapJobId
			And	RFL.Id = Ev.ReasonForLeaveID
		Left Join #TmpSentLEaves SL
			On	SL.EventId = Ev.EventId
		Left Join #TmpLastSentRecords LS
			On LS.KeyField1 = Ev.EventId
		Left Join (Select 
						L.PeriodID,
						L.EventID,
						L.PeriodTypeCode,
						Row_Number() Over (Partition By L.EventId  Order By L.BeginDate Desc) As CurrentLeave
					From DataIOFMLLeave L
					Inner Join DataIOFMLEvent Ev
						On	Ev.mapJobId = L.mapJobId
						And	Ev.EventId = L.EventId
						And Ev.RTWDateTypeCode = 'C'
						And Ev.RTWDate Is Not Null
					Where	L.mapjobid = @intJobID
						And Cast (L.BeginDate As Date) < Cast (Ev.RTWDate As Date)) LvR
			On	LvR.Eventid = Ev.EventId
			And	LvR.CurrentLeave = 1
			And LvR.PeriodTypeCode <> 'FULL'
		Left Join #TmpLastSentRecords LSEmp
			On LSEmp.Field2 = Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8)
			And Cast (IsNull (Stuff (stuff(LSEmp.Field5,3,0,'/'),6,0,'/'),'1900-01-01') As Date) <=	Case
																										When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then Cast (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/') As Date) 
																										When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) Then
																											DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate))
																										When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then
																											DateAdd (dd,-1,TLS.ConfirmedRTWDate)
																										When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																																												When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																																												Else Cast (TLS.BeginDate As Date)
																																											End Then Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) 
																										Else Replace (Convert (VarChar(10),DateAdd (dd,-1,TLS.CancelledBeginDate),101),'/','')
																									End
			And Cast (IsNull (Stuff (stuff(LSEmp.Field7,3,0,'/'),6,0,'/'),'1900-01-01') As Date) >= Case 
																										When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																										Else Cast (TLS.BeginDate As Date)
																									End

		Where	Ev.mapJobId = @intJobID
			And Convert (VarChar(10),Cast (TLS.BeginDate As Date),112) <= @sRunDate
			And Convert (VarChar(10),Cast (TLS.BeginDate As Date),112) >= '20060101'
			And (	Ev.OpenLeaveIndicatorCode <> 'C'
				 or IsNull (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate) Is Not Null
				 or SL.eventid Is Not Null
 				 or TLS.LeaveStatus = 'Cancelled'
				 or (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('ERROR','CANC','DEATH')))
			And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '0000ABCD'
			And Case
				When LvR.Eventid Is Not Null And LS.Field9 = 'U' Then Cast (IsNull (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/'),'1900-01-01') As Date) 
				When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) >= Cast (TLS.BeginDate As Date) Then
					DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate))
				When DateAdd (dd,-1,TLS.ConfirmedRTWDate) >= Cast (TLS.BeginDate As Date) Then
					DateAdd (dd,-1,TLS.ConfirmedRTWDate)
				When Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date) > Case 
																						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
																						Else Cast (TLS.BeginDate As Date)
																					End Then Cast (IsNull (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/'),'1900-01-01') As Date) 
				Else DateAdd (dd,-1,TLS.CancelledBeginDate)
			End >	Case 
						When Lv.PeriodTypeCode <> 'Full' Then Cast (IsNull(LOA.LOABeginDate,TLS.BeginDate) As Date)
						Else Cast (TLS.BeginDate As Date)
					End
			And lsEmp.KeyField1 Is Null
			And Ev.EventId <> '66131'
And Ev.EventId <>  17310297
And Ev.EventId <>  16914488

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Detail Records - Update Detail Records when RTW Date Changes
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Update Detail Records when RTW Date Changes'

		Update D 
			Set D.Field3 = LS.Field3,
				D.Field4 = LS.Field4,
				D.Field5 = LS.Field5,
				D.Field10 = LS.Field10,
				D.Field13 = LS.Field13
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
				On	LS.KeyField1 = D.KeyField1
				And	LS.Field9 = 'U'
				And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field64 <> 'TERM'
			And Case 
					When LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled' Then 'Cancel Out Leave'
					When LS.Field5 <> D.Field5 Then 'Update Start Date'
					When LS.Field4 <> D.Field4 Then 'Action Reason Code Change'
					When D.Field13 <> D.Field13 Then 'Period Change'
				End Is Not Null
			And Cast (Stuff (Stuff(LS.Field7,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (Stuff(D.Field7,3,0,'/'),6,0,'/') As Date)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Detail Records - Update Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Update Detail Records'

		Update D 
			Set D.mapActionCode = 'C',
				D.Field49 = IsNull (D.Field49 + ' ','') + 'Change File'
							+	Case 
									When LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled' Then ' - Cancel Out Leave'
									Else ''
								End
							+	Case 
									When Lv.EventId Is Null And Lv2.EventId Is Not Null Then '- Cancel Out Leave Intermittent Periods Only'
									Else ''
								End
							+	Case 
									When LS.Field5 <> D.Field5 Then ' - Update Start Date'
									Else ''
								End
							+	Case 
									When Cast (Stuff (Stuff(LS.Field7,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (Stuff(D.Field7,3,0,'/'),6,0,'/') As Date) Then ' - Update End Date'
									Else ''
								End
							+	Case 
									When LS.Field4 <> D.Field4 Then ' - Action Reason Code Change'
									Else ''
								End,
				D.Field9 = Case
								When LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled' Then 'D'
								When Lv.EventId Is Null Then 'D'
								Else 'U'
							End
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
				On	LS.KeyField1 = D.KeyField1
				And	LS.Field9 = 'U'
				And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Left Join DataIOFMLLeave LV
			On	Lv.mapJobId = @intJobID
			And Lv.EventId = D.KeyField1
			And	Lv.PeriodTypeCode = 'FULL'
		Left Join DataIOFMLLeave LV2
			On	Lv2.mapJobId = @intJobID
			And Lv2.EventId = D.KeyField1
			And	Lv2.PeriodTypeCode <> 'FULL'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field64 <> 'TERM'
			And Case 
					When LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled' Then 'Cancel Out Leave'
					When LS.Field5 <> D.Field5 Then 'Update Start Date'
					When Cast (Stuff (Stuff(LS.Field7,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (Stuff(D.Field7,3,0,'/'),6,0,'/') As Date) Then 'Update End Date'
					When LS.Field4 <> D.Field4 Then 'Action Reason Code Change'
					When Lv.EventId Is Null And Lv2.EventId Is Not Null Then 'Cancel Out Leave Intermittent Periods Only'
				End Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Detail Records - Restore Cancelled Leaves
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Restore Cancelled Leaves'

		Update D 
			Set D.mapActionCode = 'C',
				D.Field49 = IsNull (D.Field49 + ' ','') + 'Change File - Add New Leave Period',
				D.Field9 = 'U',
				D.Field7 = LS.Field7,
				D.Field27 = LS.Field7
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'D'
			And LS.Field7 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.Field64,'') <> 'TERM'
			And LS.Field10 = 'Cancelled'
			And D.Field10 <> 'Cancelled'
			And D.Field5 = LS.Field5

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Detail Records - Update Detail Records Period Change
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Update Detail Records Period Change'

		Update D 
			Set D.mapActionCode = 'C',
				D.Field49 = IsNull (D.Field49,'')
							 +	Case
									When D.Field49 Like '%Change File%' Then  '- Period Change'
									Else 'Change File - Period Change (Not Sent)'
								End,
				D.Field9 = Case
								When LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled' Then 'D'
								Else 'U'
							End
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
				On	LS.KeyField1 = D.KeyField1
				And	LS.Field9 = 'U'
				And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field64 <> 'TERM'
			And LS.Field13 <> D.Field13

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Changes Detail Records - Cancel Out Leave
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Cancel Out Leave'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			D.KeyField1,																											-- KeyField2
			'Cancel Out Leave',																										-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			LS.Field4,																												-- Action Reason
			LS.Field5,																												-- LOA Begin Date
			LS.Field6,																												-- Benefits Stop Date
			LS.Field7,																												-- LOA End Date
			LS.Field8,																												-- Last Day of Waiting Period
			LS.Field9,																												-- Indicator
			'Cancel Out Leave',																										-- Manual Change Request
			Null																													-- New Start Date
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'U'
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And LS.Field10 <> 'Cancelled' And D.Field10 = 'Cancelled'
			And D.Field64 <> 'TERM'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Write Changes Detail Records - Cancel Out Leave Intermittent Periods Only
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Cancel Out Leave Intermittent Periods Only'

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
			Field11)		
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			LS.KeyField1,																											-- KeyField1
			LS.KeyField1,																											-- KeyField2
			'Cancel Out Leave Intermittent',																						-- KeyField3
			LS.Field1,																												-- AIC Record ID
			LS.Field2,																												-- Personnel Number
			LS.Field3,																												-- Leave Number
			LS.Field4,																												-- Action Reason
			LS.Field5,																												-- LOA Begin Date
			LS.Field6,																												-- Benefits Stop Date
			LS.Field7,																												-- LOA End Date
			LS.Field8,																												-- Last Day of Waiting Period
			LS.Field9,																												-- Indicator
			'Cancel Out Leave Intermittent Periods Only',																			-- Manual Change Request
			Null																													-- New Start Date
		From #TmpLastSentRecords LS
		Left Join DataIOFMLLeave LV
			On	Lv.mapJobId = @intJobID
			And Lv.EventId = LS.KeyField1
			And	Lv.PeriodTypeCode = 'FULL'
		Where	LS.Field9 = 'U'
			And Lv.EventId Is Null
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Write Changes Detail Records - Update Start Date
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Update Start Date'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			D.KeyField1,																											-- KeyField2
			'Update Start Date',																									-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			LS.Field4,																												-- Action Reason
			LS.Field5,																												-- LOA Begin Date
			LS.Field6,																												-- Benefits Stop Date
			LS.Field7,																												-- LOA End Date
			LS.Field8,																												-- Last Day of Waiting Period
			LS.Field9,																												-- Indicator
			'Update Start Date',																									-- Manual Change Request
			D.Field5																												-- New Start Date
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'U'
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And LS.Field5 <> D.Field5
			And D.Field64 <> 'TERM'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Write Changes Detail Records - Updated End Date
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Update End Date'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			D.KeyField1,																											-- KeyField2
			'Updated End Date',																										-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			LS.Field4,																												-- Action Reason
			LS.Field5,																												-- LOA Begin Date
			LS.Field6,																												-- Benefits Stop Date
			LS.Field7,																												-- LOA End Date
			LS.Field8,																												-- Last Day of Waiting Period
			LS.Field9,																												-- Indicator
			'Update End Date',																										-- Manual Change Request
			D.Field7																												-- New Start Date
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'U'
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field64 <> 'TERM'
			And Cast (Stuff (Stuff(LS.Field7,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (Stuff(D.Field7,3,0,'/'),6,0,'/') As Date)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Write Changes Detail Records - Action Reason Code Change
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Action Reason Code Change'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			D.KeyField1,																											-- KeyField2
			'Action Reason Code Change',																							-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			LS.Field4,																												-- Action Reason
			LS.Field5,																												-- LOA Begin Date
			LS.Field6,																												-- Benefits Stop Date
			LS.Field7,																												-- LOA End Date
			LS.Field8,																												-- Last Day of Waiting Period
			LS.Field9,																												-- Indicator
			'Action Reason Code Change',																							-- Manual Change Request
			D.Field4																												-- New Start Date
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'U'
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(LS.Field27,3,0,'/'),6,0,'/') As Date)
		Where mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field64 <> 'TERM'
			And LS.Field4 <> D.Field4

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Write Changes Detail Records - Restore Cancelled Leaves
		*******************************************************************/
		Set @varLogMsg = 'Write Changes Detail Records - Restore Cancelled Leaves'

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
			Field11)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			D.KeyField1,																											-- KeyField2
			'Add New Leave Period',																									-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			D.Field4,																												-- Action Reason
			D.Field5,																												-- LOA Begin Date
			D.Field6,																												-- Benefits Stop Date
			D.Field7,																												-- LOA End Date
			D.Field8,																												-- Last Day of Waiting Period
			'U',																												-- Indicator
			'Add New Leave Period',																									-- Manual Change Request
			Null																													-- New Start Date
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.Field9 = 'D'
			And LS.Field7 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.Field64,'') <> 'TERM'
			And LS.Field10 = 'Cancelled'
			And D.Field10 <> 'Cancelled'
			And D.Field5 = LS.Field5

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	


		/******************************************************************
		Create Prior Period Change Records
		*******************************************************************/
		Set @varLogMsg = 'Create Prior Period Change Records'

		Exec dbo.sp_TCS_JobLogic_Costco_SAP475_PriorPeriods
							@intClientID,
							@intJobID,
							@intSystemID,
							@intJobRunLogID,
							@intTestMode,
							@intAuditMode,
							@intTrackChanges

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
