Create Procedure stage.sp_TCS_JobLogic_Costco_SAP475_PriorPeriods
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

	Authors	:	Sean Macklin	12-Mar-2021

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

		/******************************************************************
		Build List of Current Last Sent Records
		*******************************************************************/
		Set @varLogMsg = 'Build List of Current Last Sent Records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapErrorCode,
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
			Field28,
			Field29,
			Field30,
			Field32,
			IsNull (Field63,0) As Field63,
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

		Create Index Idx1 On #TmpLastSentRecords (Keyfield1)
		
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent Records
		*******************************************************************/
		Set @varLogMsg = 'Build Sent Records'

		Select *
		Into #TmpSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapActionCode In ('N','C')
			And IsNull (H.Field64,'') <> 'TERM'
and h.keyfield1 <> 19202951

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpSentRecords (
			mapJobID,
			mapDirectionFlag,
			mapRecordType,
			mapArchiveBeginLogID,
			mapArchiveEndLogID,
			Field14)
		Include (KeyField1)

		Create Index Idx2 On #TmpSentRecords (
			KeyField1,
			KeyField2,
			KeyField3)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Sent Records
		*******************************************************************/
		Set @varLogMsg = 'Update Sent Records'

		Update LS
			Set Field4 = Case When H.KeyField3 = 'Action Reason Code Change' Then H.Field11 Else H.Field4 End,
				Field5 = Case When H.KeyField3 = 'Update Start Date' Then H.Field11 Else H.Field5 End,
				Field7 = Case When H.KeyField3 = 'Updated End Date' Then H.Field11 Else H.Field7 End
		From #TmpSentRecords LS
		Inner Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobID = LS.mapJobID 
			And H.mapRecordType = 'DC'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.KeyField1 = LS.KeyField1
			And H.KeyField2 = Right (LS.Field13,2) + '-' + LS.Field63
			And H.mapRecordId = (Select Top 1 H2.mapRecordId
										From ArchiveDataIOGenericFMLAHistory H2
										Where	H2.mapJobID = LS.mapJobID 
											And H2.mapRecordType = 'DC'
											And H2.mapDirectionFlag = 0
											And H2.mapErrorCode Is Null
											And H2.mapActionCode In ('N','C')
											And H2.KeyField1 = LS.KeyField1
											And H2.KeyField2 = Right (LS.Field13,2) + '-' + LS.Field63
								Order By H2.mapDatachangeDate Desc,
											Case H2.KeyField3
												When 'Update Start Date' Then 3
												When 'Updated End Date' Then 2
												When 'Action Reason Code Change' Then 1
											End)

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
		From #TmpSentRecords
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field14 Is Not Null
			and mapArchiveBeginLogID <= @iRunLogId
			and mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		
		Create Index Idx1 On #TmpEmployeeTypes (EventId)
		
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
			End As ConfirmedRTWDate
		Into #TmpLinkedLeaves
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePArtyId
			And EvN.EventId <> EvP.EventId
			And Not (	 EvP.OpenLeaveIndicatorCode = 'C'
					 And IsNull (EvP.ClosedReasonCode,'') = 'ERROR')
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
							Left Join DataIOFMLRefLeaveProtectionType LPT
								On	LPPS.mapJobId = LPT.mapJobId
								And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
							Where LPPS.EventID = EvP.EventId
								And LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY'
								And LPPS.ProtectionStatusDescription = 'Approved')
			And (   CLR.SAPLeaveReason Is Not Null
				 or (RFL.ShortDescription = 'PANDEMIC' And EvP.LeaveDescription In ('EE quarantine - Sick','Other quarantine - Sick')))
			And DateAdd (dd,1,Lv.EndDate) = LV2.BeginDate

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
			ConfirmedRTWDate)
		Select
			EvP.EventId As InitialEventId,
			EvN.EventId As EventId,
			Case
				When EvP.RTWDateTypeCode = 'C' Then Cast (EvP.RTWDate As Date)
				When EvN.RTWDateTypeCode = 'C' Then Cast (EvN.RTWDate As Date)
			End As ConfirmedRTWDate
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePArtyId
			And EvP.LastWorkDate = EvN.LastWorkDate
			And EvN.EventId <> EvP.EventId
			And Not (	 EvP.OpenLeaveIndicatorCode = 'C'
					 And IsNull (EvP.ClosedReasonCode,'') = 'ERROR')
		Left Join #TmpLinkedLeaves TLL
			On TLL.InitialEventId = EvP.EventId
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = EvP.ReasonForLeaveId
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = EvP.mapJobId
			And	RFL.Id = EvP.ReasonForLeaveID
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

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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
			L.CurrentStatus,
			L.BeginDate As ContinuousBeginDate,
			Convert (Varchar,Case When L.EndDate = '3000-12-31' And L.PeriodTypeCode = 'FULL' Then IsNull (DateAdd (dd,-1,L2.BeginDate),L.EndDate) Else L.EndDate End, 23) As ContinuousEndDate
		Into #TmpLeavesPrior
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

		Create Index Idx1 On #TmpLeavesPrior (
			EventID,
			PeriodId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Adjusts Overlapping Leaves
		*******************************************************************/
		Set @varLogMsg = 'Adjusts Overlapping Leaves'


		Update L 
			Set l.begindate = IsNull (DateAdd (dd,1,Cast (Stuff (stuff(LS.Field7,3,0,'/'),6,0,'/') As Date)), L.BeginDate)
		From #TmpLeavesPrior L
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
		Where 
			L.EndDate <> '3000-12-31'
			And L.PeriodTypeCode = 'FULL'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave Ranges
		*******************************************************************/
		Set @varLogMsg = 'Build Leave Ranges'

		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			H.Field2 As PersonnelNumber,
			H.Field9 As Indicator,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOABeginDate,
			Cast (Stuff (stuff(H.Field7,3,0,'/'),6,0,'/') As Date) As LOAEndDate
		Into #TmpLeaveRanges
		From #TmpSentRecords H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.Field9 In ('U')
			And H.Field27 Is Not Null
			And Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) <= Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date)
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3
												And H2.Field63 =  H.Field63)

		Set @RecCount = @@RowCount

		Insert Into #TmpLeaveRanges
		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			H.Field2 As PersonnelNumber,
			H.Field9 As Indicator,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOABeginDate,
			'3900-01-01' As LOAEndDate
		From #TmpSentRecords H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.Field9 In ('C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)		

		Set @RecCount = @RecCount + @@RowCount

		Insert Into #TmpLeaveRanges
		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			H.Field2 As PersonnelNumber,
			H.Field9 As Indicator,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOABeginDate,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOAEndDate
		From #TmpSentRecords H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.Field9 In ('D')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)	

		Set @RecCount = @RecCount + @@RowCount
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount As VarChar(10))

		Create Index Idx1 On #TmpLeaveRanges (
			EventID)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get Sent Rows - Prior Periods
		*******************************************************************/
		Set @varLogMsg = 'Get Sent Rows - Prior Periods'

		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			Cast (Right (Field13,2) As Int) As PeriodId,
			H.KeyField1,
			H.Field1 As AICRecordID,
			H.Field2 As PersonnelNumber,
			H.Field3 As LeaveNumber,
			H.Field4 As ActionReason,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOABeginDate,
			H.Field6 As BenefitsStopDate,
			H.Field7 As LOAEndDate,
			H.Field8 As LastDayofWaitingPeriod,
			H.Field9 As Indicator,
			H.Field10,
			H.Field13,
			H.Field29,
			Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date) As SentLOAEndDate,
			Cast ('1900-01-01' As Date) As StartDate,
			Cast ('3900-01-01' As Date) As EndDate,
			Field63,
			Field64,
			Field65
		Into #TmpLastSentRecordsChangesPrior
		From #TmpSentRecords H
		Where	H.Field9 In ('U')
			And H.Field27 Is Not Null
			And H.mapErrorCode Is Null
			And Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) <= Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date)
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where	H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3
												And H2.mapErrorCode Is Null
												And H2.mapJobRunLogId < (Select Min (H3.mapJobRunLogId)
																			From #TmpSentRecords H3
																			Where	H3.KeyField1 = H.KeyField1
																				And H3.KeyField2 = H.KeyField2
																				And H3.KeyField3 = H.KeyField3
																				And H3.Field9 = 'C'
																				And H3.mapJobRunLogId > H.mapJobRunLogId))		

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get Sent Rows - Prior Periods
		*******************************************************************/
		Set @varLogMsg = 'Get Sent Rows - Prior Periods'

		Select *
		Into #TmpAllSent
		From #TmpLastSentRecordsChangesPrior

		Set @RecCount = @@RowCount

		Insert Into #TmpAllSent
		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			Cast (Right (Field13,2) As Int) As PeriodId,
			H.KeyField1,
			H.Field1 As AICRecordID,
			H.Field2 As PersonnelNumber,
			H.Field3 As LeaveNumber,
			H.Field4 As ActionReason,
			Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) As LOABeginDate,
			H.Field6 As BenefitsStopDate,
			H.Field7 As LOAEndDate,
			H.Field8 As LastDayofWaitingPeriod,
			H.Field9 As Indicator,
			H.Field10,
			H.Field13,
			H.Field29,
			Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date) As SentLOAEndDate,
			Cast ('1900-01-01' As Date) As StartDate,
			Cast ('3900-01-01' As Date) As EndDate,
			Field63,
			Field64,
			Field65
		From #TmpSentRecords H
		Where	H.Field9 In ('U')
			And H.Field27 Is Not Null
			And H.mapErrorCode Is Null
			And Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) <= Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date)
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where	H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3
												And H2.Field9 = 'U')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Prior Sent Rows - Set Start Date
		*******************************************************************/
		Set @varLogMsg = 'Prior Sent Rows - Set Start Date'

		Update LS
			Set StartDate = DateAdd (dd,1,LS2.LOAEndDate)
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join #TmpLeaveRanges LS2
			On	LS2.PersonnelNumber = LS.PersonnelNumber
			And (LS2.Indicator <> 'D' or LS2.EventId = LS.EventId)
			And	LS2.LOAEndDate < Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
			And	LS2.LOAEndDate = (Select Max (LS3.LOAEndDate)
									From #TmpLeaveRanges LS3
									Where	LS3.PersonnelNumber = LS.PersonnelNumber
										And (LS3.Indicator <> 'D' or LS3.EventId = LS.EventId)
										And	LS3.LOAEndDate < Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Prior Sent Rows - Set End Date
		*******************************************************************/
		Set @varLogMsg = 'Prior Sent Rows - Set End Date'

		Update LS
			Set EndDate = DateAdd (dd,-1,LS2.LOABeginDate)
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join #TmpLeaveRanges LS2
			On	LS2.PersonnelNumber = LS.PersonnelNumber
			And (LS2.Indicator <> 'D' or LS2.EventId = LS.EventId)
			And	LS2.LOABeginDate > LS.LOABeginDate
			And	LS2.LOABeginDate = (Select Min (LS3.LOABeginDate)
									From #TmpLeaveRanges LS3
									Where	LS3.PersonnelNumber = LS.PersonnelNumber
										And (LS3.Indicator <> 'D' or LS3.EventId = LS.EventId)
										And	LS3.LOABeginDate > LS.LOABeginDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Sent Leave List'

		Select Distinct
			Cast (H.KeyField1 As Int) As EventId,
			Cast (Right (Field13,2) As Int) As PeriodId,
			H.KeyField1,
			H.Field1 As AICRecordID,
			H.Field2 As PersonnelNumber,
			H.Field3 As LeaveNumber,
			H.Field4 As ActionReason,
			H.Field5 As LOABeginDate,
			H.Field6 As BenefitsStopDate,
			H.Field7 As LOAEndDate,
			H.Field8 As LastDayofWaitingPeriod,
			H.Field9 As Indicator,
			H.Field10,
			H.Field27 As SentLOAEndDate,
			H.Field5 As ContinuousBeginDate
		Into #TmpLastSentRecordsChanges
		From #TmpSentRecords H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And (   H.Field9 In ('D','U')
				 or (H.Field49 Like 'Change File -%' And H.Field9 ='C'))
			And H.Field27 Is Not Null
			And Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) <= Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date)
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Changes Sent RTW
		*******************************************************************/
		Set @varLogMsg = 'Build Changes Sent RTW'

		Select Distinct
			H.KeyField1 As EventId,
			Cast (Stuff (stuff(IsNull (H.Field27,'01013900'),3,0,'/'),6,0,'/') As DateTime) As 'RTWDate'
		Into #TmpRTWChanges
		From #TmpSentRecords H
		Inner Join #TmpLastSentRecordsChanges LS
			On LS.KeyField1 = H.KeyField1
		Where	H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.Field9 = ('U')
			And H.mapActionCode In ('N','C')
			And IsNull(H.mapErrorCode,10) = '10'
			And Cast (Stuff (stuff(IsNull (H.Field27,'01013900'),3,0,'/'),6,0,'/') As DateTime)  < Cast (Stuff (stuff(IsNull (LS.LOAEndDate,'01013900'),3,0,'/'),6,0,'/') As DateTime)
			And H.mapJobRunLogID = (Select Max (H3.mapJobRunLogID)
									From #TmpSentRecords H3
									Where	H3.mapJobID = @intJobID
										And H3.mapRecordType = 'DT'
										And H3.mapDirectionFlag = 0
										And H3.KeyField1 = H.KeyField1
										And H3.Field9 = 'U'
										And H3.mapActionCode In ('N','C')
										And IsNull(H3.mapErrorCode,10) = '10'
										And Cast (Stuff (stuff(IsNull (H3.Field27,'01013900'),3,0,'/'),6,0,'/') As DateTime)  < Cast (Stuff (stuff(IsNull (LS.LOAEndDate,'01013900'),3,0,'/'),6,0,'/') As DateTime))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Approved Leave List - Build Linked Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Build Linked Leaves'

		Select
			Ev.EmployeePartyID,
			Ev.EventId,
			L.BeginDate
		Into #TmpLinked
		From #TmpLeavesPrior L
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

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpLinked (
			EmployeePartyID,
			EventId)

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
		Into #T1Changes
		From #TmpLeavesPrior Lv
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
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join #TmpRTWChanges RTW
			On RTW.EVentId = Cast (Lv.EventId As VarChar)
		Where Lv.mapJobID = @intJobID
			And (	Lv.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeavesPrior L2 Where L2.mapJobId = @intJobID And L2.EventId = Lv.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And Cast (Lv.BeginDate As Date) > Cast (IsNull (RTW.RTWDAte, '1900-01-01') As Date)
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And Lv.CurrentStatus Not Like 'Cancelled%'
		Group By
			Lv.EventID,
			Lv.PeriodID,
			Lv.BeginDate,
			Lv.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #T1Changes (EventId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Cancelled Maternity Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Cancelled Maternity Leave List'

		Insert Into #T1Changes (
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
		From #TmpLeavesPrior Lv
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
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join #T1Changes Mat
			On Mat.EventID = Lv.EventID
		Left Join #TmpRTWChanges RTW
			On RTW.EVentId = Cast (Lv.EventId As VarChar)
		Where Lv.mapJobID = @intJobID
			And (	Lv.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeavesPrior L2 Where L2.mapJobId = @intJobID And L2.EventId = Lv.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
			And Cast (Lv.BeginDate As Date) > Cast (IsNull (RTW.RTWDAte, '1900-01-01') As Date)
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
			Row_Number () Over (Partition By Ta.EventID Order By Cast (Ta.LeaveBeginDate As DateTime)  Asc) As RowNumber,
			Ta.*,
			0 As StartLeave,
			0 As EndLeave
		Into #T2Changes
		From #T1Changes Ta

		Create Index Idx1 On #T2Changes (EventId, RowNumber)

		-- Mark first Leave after a Period or Reason has changed
		Update T2
			Set StartLeave = 	Case
									When TPrior.EventId Is Null	Then 1
									When Cast (T2.LeaveBeginDate As Datetime) <> DateAdd (dd,1,TPrior.LeaveEndDate) Then 1
									Else 0
								End
		From #T2Changes T2
		Left Join #T2Changes TPrior
			On	TPrior.EventId = T2.EventId
			And	TPrior.RowNumber = T2.RowNumber - 1

		-- Mark Last Leave after a Period or Reason has changed
		Update T2
			Set EndLeave = 	Case
								When TNext.EventId Is Null	Then 1
								When Cast (TNext.LeaveBeginDate As DateTime) <> DateAdd (dd,1,T2.LeaveEndDate) Then 1
								Else 0
							End
		From #T2Changes T2
		Left Join #T2Changes TNext
			On	TNext.EventId = T2.EventId
			And	TNext.RowNumber = T2.RowNumber + 1

		-- Store End Date of last Leave in Continuous Reason Code set to first Leave in set 
		Update T2
			Set LeaveEndDate = T3.LeaveEndDate
		From #T2Changes T2
		Inner Join #T2Changes T3
			On	T3.EventId = T2.EventId
			And T3.StartLeave = 0
			And	T3.RowNumber = (Select Min (T4.RowNumber)
								From #T2Changes T4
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
		Into #TmpLeaveStatusMatChanges
		From #T2Changes
		Where StartLeave = 1

		Create Index Idx1 On #TmpLeaveStatusMatChanges (EventId, LeaveBeginDate)

		--Mark the first set for each Leave as Current, since the last sent RTW date was used in the selection, this will be the first leave after the RTW date.
		Update #TmpLeaveStatusMatChanges
			Set CurrentLeave = 1
		From #TmpLeaveStatusMatChanges T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatusMatChanges T2 Where T2.EventID = T.EventID Order By Cast (T2.LeaveBeginDate As DateTime) Desc, Cast (T2.LeaveEndDate As Datetime) Desc)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Build Changes Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Changes Approved Leave List'

		Create Table #TmpLeaveStatusChanges (
			EventID Int,
			PeriodID Int,
			PersonnelNumber VarChar (100),
			LeaveStatus Varchar (50),
			PeriodTypeCode Varchar (50),
			ConfirmedRTWDate Date,
			BeginDate Date,
			EndDate Date,
			ContinuousBeginDate Date,
			ContinuousEndDate Date,
			CancelledBeginDate Date,
			CurrentLeave Int)

		Create Index Idx1 On #TmpLeaveStatusChanges (
			EventId,
			PeriodId)
		Insert Into #TmpLeaveStatusChanges (
			EventID,
			PeriodID,
			PersonnelNumber,
			LeaveStatus,
			PeriodTypeCode,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			ContinuousBeginDate,
			ContinuousEndDate,
			CurrentLeave)
		Select Distinct
			L.EventID,
			L.PeriodID,
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) 
							+ Case 
								When LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY' Then '3CancelleD'
								When LPPS.ProtectionStatusDescription = 'Approved' Then '6'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'APPROVED-NON COUNT' Then '5Approved'
								When LPPS.ProtectionStatusDescription = 'Pending' Then '4'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled' Then '1'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Denied' Then '2'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled-Error' Then '1Cancelled'
								Else '4Pending'
							End),6,25) As LeaveStatus,
			L.PeriodTypeCode,
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And L2.EventId Is Not Null
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
			End As ConfirmedRTWDate,
			L.BeginDate,
			L.EndDate,
			L.BeginDate,
			L.EndDate,
			0 As CurrentLeave
		From #TmpLeavesPrior L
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
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTWChanges RTW
			On RTW.EventId = Cast (L.EventId As VarChar)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Join #TmpLinked L2
			On	L2.EmployeePartyID = Ev.EmployeePartyID 
			And	Cast (L2.BeginDate As Date) = DateAdd (dd,1,L.EndDate)
			And L2.EventId <> Ev.EventId
		Where L.mapJobID = @intJobID
			And (	L.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeavesPrior L2 Where L2.mapJobId = @intJobID And L2.EventId = L.EventId And L2.PeriodTypeCode = 'Full'))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And Not (		RL.ShortDescription Like '%Pregnancy%'
					 And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2')
		Group By
			L.EventID,
			L.PeriodID,
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And L2.EventId Is Not Null
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
			End,
			L.PeriodTypeCode,
			L.BeginDate,
			L.EndDate

		Set @RecCount = @@RowCount
		
		Insert Into #TmpLeaveStatusChanges (
			EventID,
			PeriodID,
			PersonnelNumber,
			LeaveStatus,
			PeriodTypeCode,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			ContinuousBeginDate,
			ContinuousEndDate,
			CurrentLeave)
		Select Distinct
			L.EventID,
			L.PeriodID,
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) 
							+ Case 
								When LPT.LongDescription = 'ADA - TRANSITION TO FULL DUTY' Then '1Cancelled'
								When LPPS.ProtectionStatusDescription = 'Approved' Then '6'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'APPROVED-NON COUNT' Then '5Approved'
								When LPPS.ProtectionStatusDescription = 'Pending' Then '4'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Denied' Then '2'+LPPS.ProtectionStatusDescription
								When LPPS.ProtectionStatusDescription = 'Cancelled-Error' Then '1Cancelled'
								Else '4Pending'
							End),6,25) As LeaveStatus,
			L.PeriodTypeCode,
			Case
				When Ev.RTWDateTypeCode = 'C' And TLL.EventId Is Null Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And Mat.LeaveEndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (Mat.LeaveEndDate As DateTime))
			End As ConfirmedRTWDate,
			Mat.LeaveBeginDate,
			Mat.LeaveEndDate,
			Mat.LeaveBeginDate,
			Mat.LeaveEndDate,
			0 As CurrentLeave
		From #TmpLeavesPrior L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join #TmpLeaveStatusMatChanges Mat
			On	Mat.EventId = L.EventId
			And Cast (Mat.LeaveBeginDate As DateTime) <= Cast (L.BeginDate As DateTime)
			And Cast (Mat.LeaveEndDate As DateTime) >= Cast (L.EndDate As DateTime)
and Not (Mat.EventId = 16517934 and Mat.PeriodId = 1)
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = L.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTWChanges RTW
			On RTW.EventId = Cast (L.EventId As VarChar)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Join #TmpLinkedLeaves TLL
			On	TLL.EventId = Ev.EventId
		Where L.mapJobID = @intJobID
			And (	L.PeriodTypeCode = 'Full'
				 or Not Exists (Select * From #TmpLeavesPrior L2 Where L2.mapJobId = @intJobID And L2.EventId = L.EventId And L2.PeriodTypeCode = 'Full'))
			And Cast (Mat.LeaveEndDate As DateTime) >= IsNull (RTW.RTWDate,Cast (Mat.LeaveEndDate As DateTime))
			And IsNull (LPT.LongDescription,'') <> 'NY State DBL/PFL Combined'
			And RL.ShortDescription Like '%Pregnancy%'
			And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2'
		Group By
			L.EventID,
			L.PeriodID,
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),
			Case
				When Ev.RTWDateTypeCode = 'C' And TLL.EventId Is Null Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	Coalesce (ET.EmployeeTypeCode,R8.EmployeeTypeCode,'') <> 'B2' 
					And Mat.LeaveEndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (Mat.LeaveEndDate As DateTime))
			End,
			L.PeriodTypeCode,
			Mat.LeaveBeginDate,
			Mat.LeaveEndDate

		Set @RecCount = @RecCount  + @@RowCount

		Delete T1
		From #TmpLeaveStatusChanges T1
		Where T1.LeaveStatus = 'CANCELLED'
			And Exists (select *
						From #TmpLeaveStatusChanges T2
						Where	T2.EventId = T1.EVentId
							And T2.LeaveStatus = 'Approved'
							And Cast (T1.BeginDate As Date) >= Cast (T2.BeginDate As Date)
							And Cast (T1.BeginDate As Date) <= Cast (T2.EndDate As Date))
		
		Update #TmpLeaveStatusChanges
			Set CancelledBeginDate = (Select Min (BeginDate)
										From #TmpLeaveStatusChanges T2
										Where	T2.EventId = T.EventId
											And T2.BeginDate > T.EndDate
											And T2.LeaveStatus = 'CANCELLED'
											And Exists (Select * From #TmpLeaveStatusChanges T3 Where	T3.EventId = T2.EventId And T3.BeginDate > T2.EndDate And T3.LeaveStatus <> 'CANCELLED'))
		From #TmpLeaveStatusChanges T
		Where	T.LeaveStatus <> 'CANCELLED'

		Update TLS
			Set LeaveStatus = 'Approved'
		From #TmpLeaveStatusChanges TLS
		Inner Join #TmpLastSentRecordsChanges LS
			On	TLS.EventId = LS.EventId
			And	TLS.PeriodID = LS.PeriodId
		Where TLS.LeaveStatus <> 'Approved'
			And LeaveStatus <> 'CANCELLED'

		Update #TmpLeaveStatusChanges
			Set CurrentLeave = 1
		From #TmpLeaveStatusChanges T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatusChanges T2 Where T2.EventID = T.EventID And	T2.LeaveStatus <> 'CANCELLED' Order By T2.BeginDate, T2.PeriodID)
			And	T.LeaveStatus <> 'CANCELLED'

		Update #TmpLeaveStatusChanges
			Set CurrentLeave = 1
		From #TmpLeaveStatusChanges T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatusChanges T2 Where T2.EventID = T.EventID Order By T2.BeginDate, T2.PeriodID)
			And Not Exists (Select * From #TmpLeaveStatusChanges T2 Where T2.EventID = T.EventId And CurrentLeave = 1)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Changes Approved Leave List - Set ContinuousEndDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousEndDate'
 
		Update T
			Set ContinuousEndDate = IsNull (T2.EndDate,T.EndDate)
		From #TmpLeaveStatusChanges T
		Left Join #TmpLeaveStatusChanges T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.LeaveStatus <> 'Cancelled'
--			And T2.LeaveStatus = 'Approved'
			And Not Exists (Select *
							From #TmpLeaveStatusChanges T3
							Where T3.EventId = T2.EventId
								And T3.LeaveStatus <> 'Cancelled'
--								And T3.LeaveStatus = 'Approved'
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatusChanges T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.LeaveStatus <> 'Cancelled'
--									And T4.LeaveStatus = 'Approved'
									And Not Exists (Select *
													From #TmpLeaveStatusChanges T3
													Where T3.EventId = T4.EventId
														And T3.LeaveStatus <> 'Cancelled'
--														And T3.LeaveStatus = 'Approved'
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
--		Where T.LeaveStatus = 'Approved'
		Where T.LeaveStatus <> 'Cancelled'		
			And T.EndDate <> IsNull (T2.EndDate,T.EndDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Changes Approved Leave List - Set ContinuousBeginDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousBeginDate'

		Update T
			Set ContinuousBeginDate = T2.BeginDate
		From #TmpLeaveStatusChanges T
		Left Join (	Select 
						EventId,
						ContinuousEndDate,
						Min (BeginDate) As BeginDate
					From #TmpLeaveStatusChanges
					Group By 	EventId,
								ContinuousEndDate) T2
			On T2.EventId = T.EventId
			And	T2.ContinuousEndDate = T.ContinuousEndDate
		Where T.LeaveStatus <> 'Cancelled'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		/******************************************************************
		Build Changes Approved Leave List - Set ContinuousEndDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousEndDate'

		Update T
			Set ContinuousEndDate = IsNull (T2.EndDate,T.EndDate)
		From #TmpLeavesPrior T
		Left Join #TmpLeavesPrior T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.CurrentStatus <> 'Cancelled'
			and T2.PeriodTypeCode = 'FULL'
			And Not Exists (Select *
							From #TmpLeavesPrior T3
							Where T3.EventId = T2.EventId
								And T3.CurrentStatus <> 'Cancelled'
								and T3.PeriodTypeCode = 'FULL'
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
--								And (T3.BeginDate = DateAdd (dd,1,T2.EndDate) or T3.BeginDate  = T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeavesPrior T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.CurrentStatus <> 'Cancelled'
									and T4.PeriodTypeCode = 'FULL'
									And Not Exists (Select *
													From #TmpLeavesPrior T3
													Where T3.EventId = T4.EventId
														And T3.PeriodID <> T4.PeriodID
														And T3.CurrentStatus <> 'Cancelled'
														and T3.PeriodTypeCode = 'FULL'
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
--														And (T3.BeginDate = DateAdd (dd,1,T4.EndDate) or T3.BeginDate = T4.EndDate)))
		Where	T.CurrentStatus  <> 'Cancelled'
			and T.PeriodTypeCode = 'FULL'
			And T.EndDate <> IsNull (T2.EndDate,T.EndDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Changes Approved Leave List - Set ContinuousBeginDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousBeginDate'

		Update T
			Set ContinuousBeginDate = T2.BeginDate
		From #TmpLeavesPrior T
		Left Join (	Select 
						EventId,
						ContinuousEndDate,
						Min (BeginDate) As BeginDate
					From #TmpLeavesPrior
					Group By 	EventId,
								ContinuousEndDate) T2
			On T2.EventId = T.EventId
			And	T2.ContinuousEndDate = T.ContinuousEndDate
		Where	T.CurrentStatus <> 'Cancelled'
			and T.PeriodTypeCode = 'FULL'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

		/******************************************************************
		Build Changes Approved Leave List - Set ContinuousBeginDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousBeginDate'

		Update TLS
			Set ContinuousBeginDate = Replace (Convert (VarChar(10),LSC.BeginDate,101),'/','')
		From #TmpLastSentRecordsChanges TLS
		Left Join #TmpRTWChanges RTW
			On RTW.EVentId = TLS.EventId
		Inner Join #TmpLeaveStatusChanges LS
			On	LS.EventId = TLS.EventId
			And	LS.PeriodId = TLS.PeriodId
		Inner Join #TmpLeaveStatusChanges LSC
			On	LSC.EventId = TLS.EventId
			And	LSC.ContinuousEndDate = LS.ContinuousEndDate 
			And LSC.BeginDate > IsNull (RTW.RTWDate,'1900-01-01')
			And LSC.BeginDate  = (Select Min (LSC2.BeginDate)
								From #TmpLeaveStatusChanges LSC2
								Where	LSC2.EventId = TLS.EventId
									And	LSC2.ContinuousEndDate = LS.ContinuousEndDate
									And LSC2.BeginDate > IsNull (RTW.RTWDate,'1900-01-01'))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Action Reason Code Change
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Action Reason Code Change'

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
			LS.EventId,																												-- KeyField1
			Right (LS.Field13,2) + '-' + LS.Field63,																				-- KeyField2
			'Action Reason Code Change',																							-- KeyField3
			LS.AICRecordID,																											-- AIC Record ID
			LS.PersonnelNumber,																										-- Personnel Number
			LS.LeaveNumber,																											-- Leave Number
			LS.ActionReason,																										-- Action Reason
			Replace (Convert (VarChar(10),Cast (LS.LOABeginDate As DateTime),101),'/',''),											-- LOA Begin Date
			LS.BenefitsStopDate,																									-- Benefits Stop Date
			LS.LOAEndDate,																											-- LOA End Date
			LS.LastDayofWaitingPeriod,																								-- Last Day of Waiting Period
			LS.Indicator,																											-- Indicator
			'Action Reason Code Change',																							-- Manual Change Request
			AR.ActionReason																											-- New Start Date
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And Ev.EventId = LS.EventId
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobId
			And Lv.EventId = LS.EventId
			And Lv.PeriodId = LS.PeriodId
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And	D.KeyField1 = LS.KeyField1
		Left Join #TmpLeaveStatusChanges TLS
			On	TLS.EventId = LS.EventId
			And	TLS.PeriodId = LS.PeriodId
		Left Join #TmpLeaveStatusChanges TLS2
			On	TLS2.PersonnelNumber = TLS.PersonnelNumber
			And TLS2.BeginDate <= LS.EndDate
			And TLS2.EndDate >= LS.StartDate
			And (   TLS2.PeriodId <> TLS.PeriodId
				 or TLS2.EventId <> TLS.EventId)
			And TLS2.LeaveStatus <> 'Cancelled'
			And TLS2.BeginDate = (Select Min (TLS3.BeginDate)
								  From #TmpLeaveStatusChanges TLS3
									Where	TLS3.EventId = TLS2.EventId
										And TLS3.BeginDate <= LS.EndDate
										And TLS3.EndDate >= LS.StartDate
										And (TLS3.PeriodId <> TLS.PeriodId or TLS3.EventId <> TLS.EventId)
										And TLS3.LeaveStatus <> 'Cancelled')
			And TLS.LeaveStatus = 'Cancelled'
		Left Join (	Select
						Ev.EventId,
						Lv.PeriodId,
						Case
							When CL.LongDescription Like '%WC%' Then '05'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
							When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
							Else IsNull (CLR.SAPLeaveReason,'01')
						End As ActionReason
					From #TmpLeavesPrior LS
					Inner Join DataIOFMLEvent Ev
						On	Ev.mapJobId = @intJobId
						And	Ev.EventId = LS.EventId
					Left Join #TmpLeavesPrior Lv
						On	Lv.EventId = LS.EventId
						And	Lv.PeriodId = LS.PeriodId
					Left Join carCostcoLeaveReasons CLR
						On	CLR.UnumId = Ev.ReasonForLeaveId
					Left Outer Join DataIOFMLRefLeaveClassification CL
						On	CL.mapJobId = Ev.mapJobId
						And CL.ClassificationID = Lv.ClassificationID
					Left Join DataioFMLRefReasonForLeave RFL
						On	RFL.mapJobId = Ev.mapJobId
						And	RFL.Id = Ev.ReasonForLeaveID) AR
			On	AR.EventId = TLS.EventId
			And	AR.PeriodId = TLS.PeriodId
		Left Join DataIOFMLEvent EV2
			On	Ev2.mapJobId = @intJobId
			And Ev2.EventId = LS.EventId
		Left Join carCostcoLeaveReasons CLR2
			On	CLR2.UnumId = Ev2.ReasonForLeaveId
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Where	LS.EndDate <> '3900-01-01'
			And Not (CLR.SAPLeaveReason Is Null  And IsNull (CL.LongDescription,'') Not Like '%WC%')
			And IsNull (Ev.CoverageType,'') <>'DBLTT'
			And LS.ActionReason <> AR.ActionReason

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Write Prior Changes Detail Records - Start Date
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Start Date'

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
/*
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			LS.EventId,																												-- KeyField1
			Right (LS.Field13,2) + '-' + LS.Field63,																				-- KeyField2
			'Update Start Date',																									-- KeyField3
			LS.AICRecordID,																											-- AIC Record ID
			LS.PersonnelNumber,																										-- Personnel Number
			LS.LeaveNumber,																											-- Leave Number
			LS.ActionReason,																										-- Action Reason
			Replace (Convert (VarChar(10),Cast (LS.LOABeginDate As DateTime),101),'/',''),											-- LOA Begin Date
			LS.BenefitsStopDate,																									-- Benefits Stop Date
			LS.LOAEndDate,																											-- LOA End Date
			LS.LastDayofWaitingPeriod,																								-- Last Day of Waiting Period
			LS.Indicator,																											-- Indicator
			'Update Start Date',																									-- Manual Change Request
			Replace (Convert (VarChar(10),Cast (TL.BeginDate As Date),101),'/','')													-- New Start Date
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And Ev.EventId = LS.EventId
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobId
			And Lv.EventId = LS.EventId
			And Lv.PeriodId = LS.PeriodId
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And	D.KeyField1 = LS.KeyField1
		Left Join #TmpLeavesPrior TL
			On	TL.EventId = LS.EventId
			And Cast (TL.BeginDate As Date)<= LS.EndDate
			And Cast (TL.EndDate As Date) >= LS.StartDate
			And TL.CurrentStatus <> 'Cancelled'
			And TL.PeriodTypeCode = 'FULL'
			And TL.BeginDate = (Select Min (TL3.BeginDate)
								  From #TmpLeavesPrior TL3
									Where	TL3.EventId = LS.EventId
										And Cast (TL3.BeginDate As Date) <= LS.EndDate
										And Cast (TL3.EndDate As Date) >= LS.StartDate
										And TL3.PeriodTypeCode = 'FULL'
										And TL3.CurrentStatus <> 'Cancelled'
										And Not Exists (Select *
														From #TmpAllSent LS2
														Where LS2.PersonnelNumber = LS.PersonnelNumber
														And LS2.EventId <> LS.EventId
														And Cast (TL3.BeginDate As Date) <= Cast (Stuff (stuff(LS2.LOAEndDate,3,0,'/'),6,0,'/') As Date)
														And Cast (TL3.EndDate As Date) >= Cast (LS2.LOABeginDate As Date)))
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Where	Cast (TL.BeginDate As Date) <> LS.LOABeginDate
*/
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			LS.EventId,																												-- KeyField1
			Right (LS.Field13,2) + '-' + LS.Field63,																				-- KeyField2
			'Update Start Date',																									-- KeyField3
			LS.AICRecordID,																											-- AIC Record ID
			LS.PersonnelNumber,																										-- Personnel Number
			LS.LeaveNumber,																											-- Leave Number
			LS.ActionReason,																										-- Action Reason
			Replace (Convert (VarChar(10),Cast (LS.LOABeginDate As DateTime),101),'/',''),											-- LOA Begin Date
			LS.BenefitsStopDate,																									-- Benefits Stop Date
			LS.LOAEndDate,																											-- LOA End Date
			LS.LastDayofWaitingPeriod,																								-- Last Day of Waiting Period
			LS.Indicator,																											-- Indicator
			'Update Start Date',																									-- Manual Change Request
			Replace (Convert (VarChar(10),Cast (TL.BeginDate As Date),101),'/','')													-- New Start Date
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And Ev.EventId = LS.EventId
		Inner Join #TmpLeaveStatusChanges Lv
			On	Lv.EventId = LS.EventId
			And Lv.PeriodId = LS.PeriodId
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And	D.KeyField1 = LS.KeyField1
		Left Join #TmpLeavesPrior TL
			On	TL.EventId = LS.EventId
			And Cast (TL.BeginDate As Date)<= LS.EndDate
			And Cast (TL.EndDate As Date) >= LS.StartDate
			And TL.PeriodTypeCode = 'FULL'
			And TL.CurrentStatus <> 'Cancelled'
			And TL.ContinuousBeginDate <= Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
			And TL.ContinuousEndDate >= Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
			And TL.BeginDate = (Select Min (TL3.BeginDate)
								  From #TmpLeavesPrior TL3
									Where	TL3.EventId = LS.EventId
										And Cast (TL3.BeginDate As Date) <= LS.EndDate
										And Cast (TL3.EndDate As Date) >= LS.StartDate
										And TL3.ContinuousBeginDate <= Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
										And TL3.ContinuousEndDate >= Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
										And TL3.ContinuousBeginDate = TL.ContinuousBeginDate
										And TL3.PeriodTypeCode = 'FULL'
										And TL3.CurrentStatus <> 'Cancelled'
										And Not Exists (Select *
														From #TmpAllSent LS2
														Where LS2.PersonnelNumber = LS.PersonnelNumber
														And LS2.EventId <> LS.EventId
														And Cast (TL3.BeginDate As Date) <= Cast (Stuff (stuff(LS2.LOAEndDate,3,0,'/'),6,0,'/') As Date)
														And Cast (TL3.EndDate As Date) >= Cast (LS2.LOABeginDate As Date)))
		Where	Cast (TL.BeginDate As Date) <> LS.LOABeginDate
			And Year (LS.LOABeginDate ) >= 2021

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - End Date
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - End Date'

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
			LS.EventId,																												-- KeyField1
			Right (LS.Field13,2) + '-' + LS.Field63,																				-- KeyField2
			'Updated End Date',																										-- KeyField3
			LS.AICRecordID,																											-- AIC Record ID
			LS.PersonnelNumber,																										-- Personnel Number
			LS.LeaveNumber,																											-- Leave Number
			LS.ActionReason,																										-- Action Reason
			Replace (Convert (VarChar(10),Cast (LS.LOABeginDate As Date),101),'/',''),												-- LOA Begin Date
			LS.BenefitsStopDate,																									-- Benefits Stop Date
			LS.LOAEndDate,																											-- LOA End Date
			LS.LastDayofWaitingPeriod,																								-- Last Day of Waiting Period
			LS.Indicator,																											-- Indicator
			'Update End Date',																										-- Manual Change Request
			Replace (Convert (VarChar(10),Case 
				When LS.Field64 = 'RTW' And Ev.RTWDateTypeCode = 'C' And Lv2.EventId Is Null Then DateAdd (dd,-1,Ev.RTWDate)
				When LS.Field64 = 'End' Then Cast (TL.EndDate As Date)
			End,101),'/','')																										-- New Value
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And Ev.EventId = LS.Field65
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobId
			And Lv.EventId = LS.EventId
			And Lv.PeriodId = LS.PeriodId
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And	D.KeyField1 = LS.KeyField1
		Left Join #TmpLeavesPrior TL
			On	TL.EventId = LS.EventId
			And Cast (TL.BeginDate As Date)<= LS.EndDate
			And Cast (TL.EndDate As Date) >= LS.StartDate
			And TL.CurrentStatus <> 'Cancelled'
			And TL.PeriodTypeCode = 'FULL'
			And TL.EndDate = (Select Max (TL3.EndDate)
								  From #TmpLeavesPrior TL3
									Where	TL3.EventId = LS.EventId
										And Cast (TL3.BeginDate As Date) <= LS.EndDate
										And Cast (TL3.EndDate As Date) >= LS.StartDate
										And TL3.PeriodTypeCode = 'FULL'
										And TL3.CurrentStatus <> 'Cancelled'
										And TL3.EndDate Not Like '3%'
										And Not Exists (Select *
														From #TmpAllSent LS2
														Where LS2.PersonnelNumber = LS.PersonnelNumber
														And LS2.EventId <> LS.EventId
														And Cast (TL3.BeginDate As Date) <= Cast (Stuff (stuff(LS2.LOAEndDate,3,0,'/'),6,0,'/') As Date)
														And Cast (TL3.EndDate As Date) >= Cast (LS2.LOABeginDate As Date)))
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLLeave Lv2
			On	Lv2.mapJobId = @intJobId
			And Lv2.EventId = LS.EventId
			And Cast (Lv2.BeginDate As Date)>= Cast (Stuff (stuff(LS.LOAEndDate,3,0,'/'),6,0,'/') As Date)
			And Cast (Lv2.BeginDate As Date) <= Cast (Ev.RTWDate As Date)
			And Lv2.PeriodId <> Lv.PeriodId
		Where 
			Replace (Convert (VarChar(10),Case 
				When LS.Field64 = 'RTW' And Ev.RTWDateTypeCode = 'C' And Lv2.EventId Is Null Then DateAdd (dd,-1,Ev.RTWDate)
				When LS.Field64 = 'End' Then Cast (TL.EndDate As Date)
			End,101),'/','') <> LS.LOAEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Cancel Leave
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Cancel Leave'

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
			LS.EventId,																												-- KeyField1
			Right (LS.Field13,2) + '-' + LS.Field63,																				-- KeyField2
			'Cancel Out Leave',																										-- KeyField3
			LS.AICRecordID,																											-- AIC Record ID
			LS.PersonnelNumber,																										-- Personnel Number
			LS.LeaveNumber,																											-- Leave Number
			LS.ActionReason,																										-- Action Reason
			Replace (Convert (VarChar(10),Cast (LS.LOABeginDate As DateTime),101),'/',''),											-- LOA Begin Date
			LS.BenefitsStopDate,																									-- Benefits Stop Date
			LS.LOAEndDate,																											-- LOA End Date
			LS.LastDayofWaitingPeriod,																								-- Last Day of Waiting Period
			LS.Indicator,																											-- Indicator
			'Cancel Out Leave',																										-- Manual Change Request
			Null																													-- New Start Date
		From #TmpLastSentRecordsChangesPrior LS
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And Ev.EventId = LS.EventId
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobId
			And Lv.EventId = LS.EventId
			And Lv.PeriodId = LS.PeriodId
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And	D.KeyField1 = LS.KeyField1
		Left Join #TmpLeavesPrior TL
			On	TL.EventId = LS.EventId
			And Cast (TL.BeginDate As Date)<= LS.EndDate
			And Cast (TL.EndDate As Date) >= LS.StartDate
			And TL.PeriodTypeCode = 'FULL'
			And TL.EndDate = (Select Max (TL3.EndDate)
								  From #TmpLeavesPrior TL3
									Where	TL3.EventId = LS.EventId
										And Cast (TL3.BeginDate As Date) <= LS.EndDate
										And Cast (TL3.EndDate As Date) >= LS.StartDate
										And TL3.PeriodTypeCode = 'FULL')
		Left Join #TmpLeavesPrior TL2
			On	TL2.EventId = LS.EventId
			And DateAdd (dd,1,Cast (TL2.BeginDate As Date)) <= LS.SentLOAEndDate
			And DateAdd (dd,1,Cast (TL2.EndDate As Date)) >= LS.LOABeginDate
			And TL2.CurrentStatus <> 'Cancelled'
			And TL2.PeriodTypeCode = 'FULL'
			And TL2.EndDate = (Select Max (TL3.EndDate)
								  From #TmpLeavesPrior TL3
									Where	TL3.EventId = LS.EventId
										And DateAdd (dd,1,Cast (TL3.BeginDate As Date)) <= LS.SentLOAEndDate
										And DateAdd (dd,1,Cast (TL3.EndDate As Date)) >= LS.LOABeginDate
										And TL3.PeriodTypeCode = 'FULL'
										And TL3.CurrentStatus <> 'Cancelled')
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Where	LS.EndDate <> '3900-01-01'
			And LS.Field10 <> 'Cancelled' And TL.CurrentStatus = 'Cancelled'
			And TL2.EventId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Update End Date Row to Current Start Date Row
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Update End Date Row to Current Start Date Row'

		Update D
			Set Field5 = D2.Field11
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobID = @intJobID
			And D2.mapRecordType = 'DC'
			And D2.mapDirectionFlag = 0
			And D2.Keyfield1 = D.KeyField1
			And D2.Keyfield2 = D.KeyField2
			And D2.Keyfield3 = 'Update Start Date'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DC'
			And D.mapDirectionFlag = 0
			And D.Keyfield3 = 'Updated End Date'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Update Action Code Row to Current End Date Row
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Update End Date Row to Current Start Date Row'

		Update D
			Set Field5 = D2.Field5,
				Field7 = D2.Field11
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobID = @intJobID
			And D2.mapRecordType = 'DC'
			And D2.mapDirectionFlag = 0
			And D2.Keyfield1 = D.KeyField1
			And D2.Keyfield2 = D.KeyField2
			And D2.Keyfield3 = 'Updated End Date'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DC'
			And D.mapDirectionFlag = 0
			And D.Keyfield3 = 'Action Reason Code Change'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Cancelled Leave Replacement
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Cancelled Leave Replacement'

		Select Distinct
			TLS.EventId As KeyField1,																											-- KeyField1
			TLS.PeriodId As KeyField2,																											-- KeyField2
			'Cancel Out Leave Replace' As KeyField3,																							-- KeyField3
			'999999' As Field1,																													-- AIC Record ID
			TLS.PersonnelNumber As Field2,																										-- Personnel Number
			Right ('0000000000' + Cast (TLS.EventId As VarChar),10) + '-' + Right ('00' + Cast (TLS.PeriodId As VarChar),2) As Field3,			-- Leave Number
			Case
				When CL.LongDescription Like '%WC%' Then '05'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				Else IsNull (CLR.SAPLeaveReason,'01')
			End As Field4,																														-- Action Reason
			Replace (Convert (VarChar(10),Cast (TLS.BeginDate As DateTime),101),'/','') As Field5,												-- LOA Begin Date
			Null As Field6,																														-- Benefits Stop Date
			Replace (Convert (VarChar(10),TLS.ContinuousEndDate,101),'/','') As Field7,															-- LOA End Date
			D.Field8,																															-- Last Day of Waiting Period
			'U' As Field9,																														-- Indicator
			'Replace Cancelled Leave ' + D.Field3 As Field10,																					-- Manual Change Request
			Null  As Field11																													-- New Start Date
		Into #TmpReplacement
		From DataIOGenericFMLA D
		Inner Join #TmpLeaveStatusChanges TLS
			On	TLS.PersonnelNumber = D.Field2
			And	TLS.LeaveStatus <> 'Cancelled'
			And	TLS.BeginDate <= Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date)
			And	TLS.ContinuousEndDate >= Cast (Stuff (stuff(D.Field7,3,0,'/'),6,0,'/') As Date)
			And TLS.PeriodTypeCode = 'FULL'
		Left Join #TmpLeaveStatusChanges TLSCurr
			On	TLSCurr.PersonnelNumber = D.Field2
			And	TLSCurr.LeaveStatus <> 'Cancelled'
			And	TLSCurr.BeginDate <= Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date)
			And	TLSCurr.ContinuousEndDate >= Cast (Stuff (stuff(D.Field7,3,0,'/'),6,0,'/') As Date)
			And	TLSCurr.EventId = D.KeyField1
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EventId = TLS.EventId
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobId = D.mapJobId
			And	Lv.EventId = TLS.EventId
			And Lv.PeriodId = TLS.PeriodId
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = Ev.mapJobId
			And	RFL.Id = Ev.ReasonForLeaveID
		Left Join #TmpSentRecords SR
			On SR.KeyField1 = TLS.EventId
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DC'
			And D.mapDirectionFlag = 0
			And D.Keyfield3 = 'Cancel Out Leave'
			And TLSCurr.EventId Is Null
			And IsNull (Ev.CoverageType,'') <> 'DBLTT'
			And Not (Ev.OpenLeaveIndicatorCode = 'C' And ClosedReasonCode In ('ERROR','CANC'))
			And Not (CLR.SAPLeaveReason Is Null  And IsNull (CL.LongDescription,'') Not Like '%WC%')
			And SR.KeyField1 Is Null
			And Not (	 Ev.CoverageType = 'PFL'
					 And Cast (Lv.BeginDate As Date) <= '2020-10-16')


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
			KeyField1,																												-- KeyField1
			KeyField2,																												-- KeyField2
			KeyField3,																												-- KeyField3
			Field1,																													-- AIC Record ID
			Field2,																													-- Personnel Number
			Field3,																													-- Leave Number
			Field4,																													-- Action Reason
			Field5,																													-- LOA Begin Date
			Field6,																													-- Benefits Stop Date
			Case When Field7 = '12313000' Then Null Else Field7 End,																-- LOA End Date
			Field8,																													-- Last Day of Waiting Period
			Field9,																													-- Indicator
			Field10,																												-- Manual Change Request
			Field11																													-- New Start Date
		From #TmpReplacement T
		Where KeyField1 = (Select Max (KeyField1)
							 From #TmpReplacement T2
							 Where T2.Field10 = T.Field10)
			And	KeyField2 = (Select Max (KeyField2)
							 From #TmpReplacement T2
							 Where T2.Field10 = T.Field10
								And	T2.Keyfield1 = T.KeyField1)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build List of Last Sent D Rows
		*******************************************************************/
		Set @varLogMsg = 'Build List of Last Sent D Rows'

		Select *
		Into #TmpSentDRows
		From #TmpSentRecords H
		Where	H.Field9 In ('D')
			And H.Field27 Is Not Null
			And H.mapErrorCode Is Null
			And Cast (Stuff (stuff(H.Field5,3,0,'/'),6,0,'/') As Date) <= Cast (Stuff (stuff(H.Field27,3,0,'/'),6,0,'/') As Date)
			And DateDiff (dd,Stuff (stuff(H.Field57,3,0,'/'),6,0,'/'),Stuff (stuff(H.Field5,3,0,'/'),6,0,'/')) < 3
			And H.Field50 Like '%D row for leave less than 4 days%'
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From #TmpSentRecords H2
											Where	H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3
												And H2.mapErrorCode Is Null
												And H2.mapJobRunLogId < (Select Min (H3.mapJobRunLogId)
																			From #TmpSentRecords H3
																			Where	H3.KeyField1 = H.KeyField1
																				And H3.KeyField2 = H.KeyField2
																				And H3.KeyField3 = H.KeyField3
																				And H3.Field9 = 'C'
																				And H3.mapJobRunLogId > H.mapJobRunLogId))	

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records - Restore Leave Consecutive time more than 5 days
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records - Restore Leave Consecutive time more than 5 days'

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
			Right (D.Field13,2) + '-' + D.Field63,																					-- KeyField2
			'Restore Leave Consecutive time more than 5 days',																		-- KeyField3
			D.Field1,																												-- AIC Record ID
			D.Field2,																												-- Personnel Number
			D.Field3,																												-- Leave Number
			D.Field4,																												-- Action Reason
			D.Field5,																												-- LOA Begin Date
			D.Field6,																												-- Benefits Stop Date
			D.Field57,																												-- LOA End Date
			D.Field8,																												-- Last Day of Waiting Period
			'U',																													-- Indicator
			'Restore Leave Consecutive time more than 5 days',																		-- Manual Change Request
			Null																													-- New Start Date
		From  #TmpSentDRows D
		Left Join #TmpLastSentRecords LS
			On	LS.Field2 = D.Field2
			And DateAdd (dd,-1,Stuff (stuff(LS.Field5,3,0,'/'),6,0,'/')) = Stuff (stuff(D.Field57,3,0,'/'),6,0,'/')
			And LS.Field9 <> 'D'
		Left Join #TmpLastSentRecordsChangesPrior LSP
			On	LSP.PersonnelNumber = D.Field2
			And DateAdd (dd,-1,LOABeginDate) = Stuff (stuff(D.Field57,3,0,'/'),6,0,'/')
			And LSP.Indicator <> 'D'
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobId = @intJobID
			And	Lv.EventId = D.KeyField1
			And Cast (Lv.BeginDate As Date) = Stuff (stuff(D.Field5,3,0,'/'),6,0,'/')
			And Lv.CurrentStatus Not Like 'Cancelled%'
		Where LSP.KeyField1 Is Not Null
			Or LS.KeyField1 Is Not Null
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Prior Changes Detail Records -  - Add new Leave Period
		*******************************************************************/
		Set @varLogMsg = 'Write Prior Changes Detail Records -  - Add new Leave Period'

		Select Distinct
			KeyField1 As EventId,
			Field2 As EmployeeId
		Into #TmpSentEmployeeIDs
		From #TmpSentRecords
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0

		Select LR.EventId,
			   LR.LOABeginDate
		Into #TmpLeaveEndDates
		From #TmpLeaveRanges LR
		Inner Join (Select 
						EventId,
						Max (LOAEndDate) As LOAEndDate
					From #TmpLeaveRanges
					Group By EventId) LR2
			On LR2.EventId = LR.EventId
		Where LR.LOAEndDate = LR2.LOAEndDate 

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
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DC',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			LP.EventId,																												-- KeyField1
			LP.PeriodId,																											-- KeyField2
			'Add new Leave Period',																									-- KeyField3
			'999999',																												-- AIC Record ID
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),											-- Personnel Number
			IsNull (Lo.CMSNumber,Right ('0000000000' + Cast ( LP.EventId As VarChar),10) + '-' + Right ('00' + Cast (LP.PeriodId As VarChar),2)),			-- Leave Number
			Case
				When CL.LongDescription Like '%WC%' Then '05'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				Else IsNull (CLR.SAPLeaveReason,'01')
			End,																													-- Action Reason
			Replace (Convert (Varchar,Cast (LP.BeginDate As Date),101),'/',''),														-- LOA Begin Date
			Null,																													-- Benefits Stop Date
			Replace (Convert (Varchar,Cast (LP.EndDate As Date),101),'/',''),														-- LOA End Date
			Case
				When IsNull (ET.EmployeeTypeCode,R8.EmployeeTypeCode) = 'B2' Then Replace (Convert (VarChar(10),DateAdd (dd,13,Cast (LP.BeginDate As Date)),101),'/','')
			End,																													-- Last Day of Waiting Period
			'U',																													-- Indicator
			'Add New Leave Period ',
			Null,
			@varLogMsg
		From #TmpLeavesPrior LP
		Inner Join #TmpLeaveEndDates LED
			On LED.EventId = LP.EventId
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobID
			And	Ev.EventId = LP.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join #TmpEmployeeTypes ET
			On ET.EventId = Ev.EventId
		Left Join DataioFMLRefReasonForLeave RFL
			On	RFL.mapJobId = Ev.mapJobId
			And	RFL.Id = Ev.ReasonForLeaveID
		Left Join CarCostcoCMSNumberLookup Lo
			On	Lo.EventId = Ev.EventId
			And	Cast (LP.BeginDate As Date)<= Cast (IsNull (Lo.LeaveBeginDate, LP.BeginDate) As Date)
			And (  (Cast (LP.BeginDate As Date) <= Ev.RTWDate And Ev.RTWDateTypeCode = 'C')
				 or Ev.RTWDate Is Null)
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = LP.ClassificationID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join #TmpLeaveRanges LR
			On LR.PersonnelNumber = Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8)
			And LR.LOABeginDate <= Cast (LP.EndDate As Date)
			And LR.	LOAEndDate >= Cast (LP.BeginDate As Date)
			And Indicator <> 'D'
		Where	LP.PeriodTypeCode = 'FULL'
			And LP.CurrentStatus <> 'Cancelled'
			And Convert (VarChar(10),Cast (LP.BeginDate As Date),112) >= '20060101'
			And LR.EventId Is Null
			And Case
				When CL.LongDescription Like '%WC%' Then '05'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'EE quarantine - Sick' Then '03'
				When RFL.ShortDescription = 'PANDEMIC' And Ev.LeaveDescription = 'Other quarantine - Sick' Then '01'
				Else CLR.SAPLeaveReason
			End Is Not Null
			And Not (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('ERROR','CANC','DEATH'))
			And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '0000ABCD'
			And Cast (LP.EndDate As Date) < LED.LOABeginDate
			And Year (Cast (LP.BeginDate As Date)) >= 2021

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