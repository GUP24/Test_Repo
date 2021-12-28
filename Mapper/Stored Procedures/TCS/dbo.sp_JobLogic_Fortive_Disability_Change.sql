Create Procedure stage.sp_JobLogic_Fortive_Disability_Change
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
	Purpose	:	This Proc will run job-specific logic for Fortive

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	11-Nov-2021

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varSPName				varchar(50)
	Declare @varLogMsg				varchar(500)

	Declare @vcRegValue				varchar(255)  
	Declare @dRunDate				Date
	Declare	@sRunDate				VarChar(8)
	Declare @iRunLogId				Int
	Declare @PeriodEndDate			Date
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

		Set @PeriodEndDate =	Case DateName (dw,@dRunDate)
									When 'Monday' Then DateAdd (dd,4,@dRunDate)
									When 'Tuesday' Then DateAdd (dd,3,@dRunDate)
									When 'Wednesday' Then DateAdd (dd,2,@dRunDate)
									When 'Thursday' Then DateAdd (dd,1,@dRunDate)
									Else @dRunDate
								End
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
											StatusReason VarChar(60),
											Protection VarChar(100))

		Insert Into @StatusReasonList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			LPPS.ProtectionStatusDescription,
			RTrim (PSR.LongDescription),
			RTrim (LPT.LongDescription)
		From DataIOFMLLeaveProtectionStatus_230 LPPS
		Inner Join DataIOFMLLeave_230 Lv
			On	Lv.mapJobId = LPPS.mapJobId
			And Lv.EventID = LPPS.EventID
			And Lv.PeriodID = LPPS.PeriodID
			And Lv.mapErrorCode Is Null
		Left Outer Join DataIOFMLRefProtectionStatusReason_230 PSR
			On	PSR.mapJobID = LPPS.mapJobId
			And PSR.ID = LPPS.ProtectionStatusReasonID
		Left Join DataIOFMLRefLeaveProtectionType_230 LPT
			On	LPPS.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Where LPPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***************************************************
		Create Report Tab Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Report Tab Lookup Table'

		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Max (Case LPT.ProtectionTypeID
					When 1572 Then 'Military'
					When 1488 Then 'Jury'
					When 1484 Then 'Jury'
					When 1485 Then 'Jury'
					When 1490 Then 'Parental'
					When 1667 Then 'Parental'
					When 1487 Then 'Family'
				End) As ReportTab
		Into #LeaveTab
		From DataIOFMLLeaveProtectionStatus_230 LPPS
		Left Join DataIOFMLRefLeaveProtectionType_230 LPT
			On	LPPS.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Where LPPS.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription = 'Approved'
		Group By	LPPS.EventID,
					LPPS.PeriodID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct 
			Lv.mapJobId,
			Lv.EventID,
			Lv.PeriodId,
			Lv.PeriodTypeCode,
			Lv.BeginDate,
			Lv.EndDate,
			Lv.ClassificationID,
			Lv.CurrentStatus,
			Lv.BeginDate As ContinuousBeginDate,
			Lv.EndDate As ContinuousEndDate,
			IsNull (LT.ReportTab,'') As ReportTab,
			Stuff((Select Distinct ( ',' + LST.StatusReason)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					Order By ',' + LST.StatusReason
					For XML Path('')),1,1,'') As PeriodStatusReason,
			Stuff((Select Distinct ( ',' + LST.Protection)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					Order By ',' + LST.Protection
					For XML Path('')),1,1,'') As Protections
		Into #TmpLeaves
		From DataIOFMLLeave_230 Lv
		Left Join #LeaveTab LT
			On	LT.EventId = Lv.EventId
			And	LT.PeriodId = Lv.PeriodId
			And Lv.PeriodTypeCode <> 'INT'
		Where	Lv.mapjobid = @intJobID
			And Lv.PeriodTypeCode <> 'INT'
			And Lv.CurrentStatus = 'Approved'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpLeaves (
			EventID,
			PeriodId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Approved Leave List - Set ContinuousEndDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousEndDate'

		Update T
			Set ContinuousEndDate = IsNull (T2.EndDate,T.EndDate)
		From #TmpLeaves T
		Left Join #TmpLeaves T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.ClassificationID = T.ClassificationID
			And T2.ReportTab = T.ReportTab
			And T2.PeriodStatusReason = T.PeriodStatusReason
			And T2.Protections = T.Protections
			And Not Exists (Select *
							From #TmpLeaves T3
							Where T3.EventId = T2.EventId
								And T3.ClassificationID = T2.ClassificationID
								And T3.ReportTab = T2.ReportTab
								And T3.PeriodStatusReason = T2.PeriodStatusReason
								And T3.Protections = T2.Protections
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
--								And (T3.BeginDate = DateAdd (dd,1,T2.EndDate) or T3.BeginDate  = T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaves T4
								Where	T4.EventId = T.EventId
									And T4.ClassificationID = T.ClassificationID
									And T4.ReportTab = T.ReportTab
									And T4.PeriodStatusReason = T.PeriodStatusReason
									And T4.Protections = T.Protections
									And T4.BeginDate >= T.BeginDate
									And Not Exists (Select *
													From #TmpLeaves T3
													Where T3.EventId = T4.EventId
														And T3.PeriodID <> T4.PeriodID
														And T3.ReportTab = T4.ReportTab
														And T3.PeriodStatusReason = T4.PeriodStatusReason
														And T3.Protections = T4.Protections
														And T3.ClassificationID = T4.ClassificationID
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
--														And (T3.BeginDate = DateAdd (dd,1,T4.EndDate) or T3.BeginDate = T4.EndDate)))
		Where T.EndDate <> IsNull (T2.EndDate,T.EndDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Approved Leave List - Set ContinuousBeginDate
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List - Set ContinuousBeginDate'

		Update T
			Set ContinuousBeginDate = T2.BeginDate
		From #TmpLeaves T
		Left Join (	Select 
						EventId,
						ContinuousEndDate,
						Min (BeginDate) As BeginDate
					From #TmpLeaves
					Group By 	EventId,
								ContinuousEndDate) T2
			On T2.EventId = T.EventId
			And	T2.ContinuousEndDate = T.ContinuousEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Rollup Leaves
		*******************************************************************/
		Set @varLogMsg = 'Rollup Leaves'

		Select Distinct
					mapJobId,
					EventID,
					Row_Number () Over (Partition By EventID Order By Cast (BeginDate As DateTime)  Asc) As PeriodCount,
					PeriodTypeCode,
					BeginDate,
					EndDate,
					ClassificationID,
					CurrentStatus,
					ReportTab,
					PeriodStatusReason,
					Protections
		Into #TmpLeavesRollup
		From (Select Distinct
					mapJobId,
					EventID,
					PeriodTypeCode,
					ContinuousBeginDate As BeginDate,
					ContinuousEndDate As EndDate,
					ClassificationID,
					CurrentStatus,
					ReportTab,
					PeriodStatusReason,
					Protections
				From #TmpLeaves) T

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - FMLA
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - FMLA'

		Insert Into DataIOGenericFMLA_230 (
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
			Field20,
			Field21,
			Field22,
			Field23,
			Field24)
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
			Lv.PeriodCount,																											-- KeyField3
			Null,																													-- Field1	New/Change Indicator
			RTrim (Emp.LastName) + ', ' + RTrim (Emp.FirstName),																	-- Field2	Name
			Null,																													-- Field3	First Name
			Cast (Replace (Emp.EmployeeId,' ','') As Int),																			-- Field4	Employee ID
			RG.ShortName,																											-- Field5	Report Group
			JDC.Field3,																												-- Field6	Opco 3 character code
			JDC.Field4,																												-- Field7	client pay group #
			Ev.EventId,																												-- Field8	Leave Number
			Lv.PeriodCount,																											-- Field9	Period
			Convert (Varchar,Cast (Ev.RequestDate As Date),101),																	-- Field10	Leave Request
			RL.ShortDescription,																									-- Field11	Leave Reason
			Case Lv.PeriodTypeCode
				When 'RED' Then 'Reduced'
				When 'FULL' Then 'Full'
				When 'INT' Then 'Intermittent'
				Else Lv.PeriodTypeCode
			End,																													-- Field12	Leave Sched. Type
			RLC.LongDescription,																									-- Field13	Classification
			Convert (Varchar,Cast (Ev.LastWorkDate As Date),101),																	-- Field14	Last Day Worked
			Convert (Varchar,Cast (Lv.BeginDate As Date),101),																		-- Field15	Period Start
			Case
				When Lv.EndDate Not Like '3%' Then Convert (Varchar,Cast (Lv.EndDate As Date),101)
			End,																													-- Field16	Period End
			Convert (Varchar,Cast (Ev.RTWDate As Date),101),																		-- Field17	RTW Date
			Case Ev.RTWDateTypeCode
				When 'C' Then 'Confirmed'
				When 'V' Then 'Verified'
				When 'P' Then 'Projected'
			End,																													-- Field18	RTW Status
			dbo.mapProperCase (Lv.CurrentStatus),																					-- Field19	Period Status
			Lv.PeriodStatusReason,																									-- Field20	Period Status Reason
			lV.Protections,																											-- Field21	Protections
			TCSDemo.WorkStateProvince,																								-- Field22	Work State
			Case Ev.OpenLeaveIndicatorCode
				When 'O' Then 'OP'
				Else 'CL'
			End,																													-- Field23	Leave Event Status
			Lv.ReportTab																											-- Field24	Report Tab
		From DataioFMLEvent_230 Ev
		Inner Join #TmpLeavesRollup Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
		Inner Join DataIOFMLEmployee_230 Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Inner Join DataIOFMLPolicyHolderReportGroup_230 RG
			On	RG.mapJobID = Emp.mapJobID
			And RG.ReportGroupID = Emp.ReportGroupID
		Inner Join DataIOFMLRefReasonForLeave_230 RL
			On	RL.mapJobID = Ev.mapJobID
			and RL.Id = Ev.ReasonForLeaveId
		Inner Join DataIOFMLRefLeaveClassification_230 RLC
			On	RLC.mapJobID = Lv.mapJobID
			and RLC.ClassificationID = Lv.ClassificationID
		Left Join DataIOTCSDemo_230 TCSDEmo
			On	TCSDemo.mapJobId = Ev.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxpayerId
		Left Join mapJobDataConfig JDC
			On	JDC.mapJobDataConfigDetailID = 3438
			And	JDC.mapClientID = @intClientID
			And	JDC.mapJobID = Ev.mapJobID
			And	JDC.ActiveConfiguration = 1
			And	JDC.Field1 = RG.ShortName
		Where Ev.mapjobid = @intJobID
			And Lv.CurrentStatus = 'Approved'
			And RL.LongDescription <> 'ADA'
			And	DateDiff (wk,IsNull (JDC.Field5,@dRunDate),@dRunDate) % 2 = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		/***************************************************
		Create Status STD Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Status STD Lookup Table'

		Declare @HasStateDis Table (
			ClaimId Int,
			HasStateDis Varchar (1))

		Insert Into @HasStateDis
		Select Distinct ClaimId,'Y'
		From DataioComponentPayee_230
		Where mapJobId = @intjobid
		And ComponentCode = 'SD'
		And EndDate >= @dRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Get Non-Payable Periods
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Get Non-Payable Periods'

		Select 
			ClaimId,
			BeginDate,
			EndDate,
			BeginDate As ContinuousBeginDate,
			EndDate As ContinuousEndDate
		Into #TmpNPPFull
		From
		(	Select 
				CP.ClaimID,
				Cast (CP.BeginDate As Date) As BeginDate,
				Cast (CP.EndDate As Date) As EndDate
			From DataIOClaimPaymentDetail_230 CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP'
			Union
			Select 
				CP.ClaimID,
				Cast (CP.BeginDate As Date) As BeginDate,
				Cast (CP.EndDate As Date) As EndDate
			From DataIOComponentPayee_230 CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP') As Tmp
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Get Int Time
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Get Int Time'

			Insert Into #TmpNPPFull
			Select Distinct
				STD.ClaimId,
				Cast (IA.BeginDate As Date) As BeginDate,
				Cast (IA.BeginDate As Date) As EndDate,
				Cast (IA.BeginDate As Date) As ContinuousBeginDate,
				Cast (IA.BeginDate As Date) As ContinuousEndDate
			From DataIOFMLEVentSTDClaim_230 STD
			Inner Join DataIOFMLLeave_230 Lv
				On	Lv.mapJobId = STD.mapJobId
				And	LV.EventId = STD.EventId
				And Lv.PeriodTYpeCode=  'INT'
			Inner Join DataIOFMLLeaveIntermittentAbsence_230 IA
				On	IA.mapJobId = STD.mapJobId
				And	IA.EventId = STD.EventId
				And IA.PeriodId=  Lv.PeriodId
			Left Join #TmpNPPFull Npp
				On	NPP.ClaimId = STD.ClaimID
				And NPP.BeginDate <= Cast (IA.BeginDate As Date)
				And NPP.EndDate >= Cast (IA.BeginDate As Date)
			Where STD.mapjobid = @intJobID
				And STD.ClaimId <> 0
				And NPP.ClaimId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Link Continuous Periods - End Date
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Link Continuous Periods - End Date'

		Update T
			Set ContinuousEndDate = IsNull (T2.EndDate,T.EndDate)
		From #TmpNPPFull T
		Left Join #TmpNPPFull T2
			On T2.ClaimId = T.ClaimId
			And T2.BeginDate >= T.BeginDate
			And Not Exists (Select *
							From #TmpNPPFull T3
							Where T3.ClaimId = T2.ClaimId
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpNPPFull T4
								Where	T4.ClaimId = T.ClaimId
									And T4.BeginDate >= T.BeginDate
									And Not Exists (Select *
													From #TmpNPPFull T3
													Where T3.ClaimId = T4.ClaimId
														And T3.BeginDate <> T4.BeginDate
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
		Where T.EndDate <> IsNull (T2.EndDate,T.EndDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Link Continuous Periods - Begin Date
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Link Continuous Periods - Begin Date'

		Update T
			Set ContinuousBeginDate = T2.BeginDate
		From #TmpNPPFull T
		Left Join (	Select 
						ClaimId,
						ContinuousEndDate,
						Min (BeginDate) As BeginDate
					From #TmpNPPFull
					Group By 	ClaimId,
								ContinuousEndDate) T2
			On T2.ClaimId = T.ClaimId
			And	T2.ContinuousEndDate = T.ContinuousEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Build Claim Dates
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Build Claim Dates'

		Select Distinct
			CL.ClaimId,
			IsNull (DIO.KeyField1,CL.ClaimId) As EventId,
			IsNull (DIO.KeyField3,CL.ClaimId) As PeriodId,
			Cast (DIO.Field15 As Date) As StartDate,
			Cast (DIO.Field16 As Date) As EndDate
		Into #TmpClaimDates
		From DataioClaim_230 Cl
		Left Join DataioFMLEventSTDCLaim_230 STDC
			On	STDC.mapJobId = CL.mapJobId
			And	STDC.ClaimId=  Cl.ClaimId
		Left Join DataIOGenericFMLA_230 DIO
			On DIO.mapJobId = CL.mapJobId
			And DIO.mapRecordTYpe = 'DT'
			And DIO.KeyField1 = STDC.EventId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Rollup NPP time
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Rollup NPP time'

		Select Distinct
			NPP.ClaimId,
			C.EventId,
			C.PeriodId,
			NPP.ContinuousBeginDate As BeginDate,
			NPP.ContinuousEndDate As EndDate,
			NPP.ContinuousBeginDate As MinBeginDate,
			NPP.ContinuousEndDate As MaxEndDate
		Into #Tmp
		From #TmpNPPFull NPP
		Inner Join #TmpClaimDates C
			On C.ClaimId = NPP.ClaimId
		Where	NPP.ContinuousBeginDate < C.EndDate
			And NPP.ContinuousEndDate > C.StartDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Index NPP time
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Index NPP time'

		Select Distinct
			NPP.ClaimId,
			NPP.EventId,
			NPP.PeriodId,
			NPP.BeginDate,
			NPP.EndDate,
			Row_Number () Over (Partition By NPP.ClaimId Order By Cast (NPP.BeginDate As Date)  Asc) As RCount,
			Row_Number () Over (Partition By NPP.ClaimId Order By Cast (NPP.BeginDate As Date) Desc) As DRCount
		Into #TmpNPPRanges
		From #Tmp NPP

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Build Claim Time
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Build Claim Time'

		Select Distinct
			CL.ClaimId,
			NPP.EventId,
			NPP.PeriodId,
			Case
				When NPPPrior.ClaimId Is Null Then Cast (CL.StartDate As date)
				Else DateAdd (dd,1,NPPPrior.EndDate)
			End As StartDate,
			DateAdd (dd,-1,NPP.BeginDate) As EndDate,
			0 As ClaimRow
		Into #TmpCLaimRanges
		From #TmpClaimDates Cl
		Inner Join #TmpNPPRanges NPP
			On	NPP.ClaimId = CL.ClaimId
			And	NPP.EventId = CL.EventId
			And	NPP.PeriodId = CL.PeriodId
		Left Join #TmpNPPRanges NPPPrior
			On	NPPPrior.ClaimId = CL.ClaimId
			And	NPPPrior.EventId = CL.EventId
			And	NPPPrior.PeriodId = CL.PeriodId
			And NPPPrior.RCount = NPP.RCount - 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Add non NPP Claims
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Add non NPP Claims'

		Insert Into #TmpCLaimRanges
		Select Distinct
			CL.ClaimId,
			CL.EventId,
			CL.PeriodId,
			Cast (CL.StartDate As Date),
			Cast (CL.EndDate As Date),
			0
		From #TmpClaimDates Cl
		Left Join #TmpCLaimRanges CR
			On	CR.ClaimId = CL.ClaimId
			And CR.EventId = CL.EventId
			And CR.PeriodId = CL.PeriodId
		Where CR.ClaimId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Build Claim Time - Last Period
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Build Claim Time - Last Period'

		Insert Into #TmpCLaimRanges
		Select Distinct
			CL.ClaimId,
			CL.EventId,
			CL.PeriodId,
			DateAdd (dd,1,NPP.EndDate),
			CL.EndDate,
			0
		From #TmpClaimDates Cl
		Inner Join #TmpNPPRanges NPP
			On	NPP.ClaimId = CL.ClaimId
			And NPP.EventId = CL.EventId
			And NPP.PeriodId = CL.PeriodId
			And NPP.DRCount = 1
			And dateadd (dd,1,NPP.EndDate) < CL.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		NPP Periods - Set Row Count
		*******************************************************************/
		Set @varLogMsg = 'NPP Periods - Set Row Count'

		Update CR
			Set ClaimRow = T.RCount
		From #TmpCLaimRanges CR
		Inner Join (Select
						ClaimId,
						EventId,
						PeriodId,
						StartDate,
						Row_Number () Over (Partition By ClaimId,EventId, PeriodId Order By Cast (StartDate As Date)  Asc) As RCount
					From #TmpCLaimRanges) T
					On T.ClaimId = CR.ClaimID
					And T.EventId = CR.EventId
					And T.PeriodId = CR.PeriodId
					And T.StartDate = CR.StartDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		/******************************************************************
		Write Detail Records - STD
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - STD'

		Insert Into DataIOGenericFMLA_230 (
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
			Field20,
			Field21,
			Field22,
			Field23,
			Field24,
			Field25,
			Field26,
			Field27,
			Field28,
			Field29,
			Field30,
			Field31)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT-STD',																												-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
--			CL.ClaimId,																												-- KeyField1
			Cast (CL.ClaimId As VarChar) + '-'+ Cast (CR.ClaimRow As Varchar),														-- KeyField1
			IsNull (DIO.Field8,CL.ClaimId),																							-- KeyField2
			IsNull (DIO.Field9,CL.ClaimId),																							-- KeyField3
			Null,																													-- Field1	New/Change Indicator
			RTrim (Me.NameLast) + ', ' + RTrim (Me.NameFirst),																		-- Field2	Name
			Null,																													-- Field3	First Name
			Cast (Replace (TCSDemo.EmployeeId,' ','') As Int),																		-- Field4	Employee ID
			Cast (IA.DivisionID As Int),																							-- Field5	Division number
			JDC.Field3,																												-- Field6	Opco 3 character code
			JDC.Field4,																												-- Field7	client pay group #
			Cl.ClaimId,																												-- Field8	BAS Claim #
			Convert (VarChar,CLI.LastWorkDate,101),																					-- Field9	Last Day Worked
			Convert (VarChar,CLI.DisabilityBeginDate,101),																			-- Field10	STD DOD
			Convert (Char(10),DateAdd (dd,1,IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101),		-- Field11	Benefit Start
			Convert (VarChar,CLI.DisabilityCertifyEndDate,101),																		-- Field12	Approved Thru
			HS.HasStateDis,																											-- Field13	State Disability Offset
			TCSDemo.WorkStateProvince,																								-- Field14	Work State from TCS file
			M.OCICurrentStatus,																										-- Field15	STD Status
			M.OCIStatusReason,																										-- Field16	STD Status Reason
			Convert (VarChar,CS.BeginRowDate,101),																					-- Field17	STD Status reason Date
			Case IA.paygroupid
				When '001' Then 'Y'
				Else 'N'
			End,																													-- Field18	PTO Top Up
			Convert (Varchar,IsNull (STD.UserMaximumDurationDate,STD.PlanMaximumDurationDate),101),									-- Field19	Maximum Duration Date
			DIO.Field8,																												-- Field20	Leave Number
			DIO.Field9,																												-- Field21	Period
			DIO.Field11,																											-- Field22	Leave Reason
			DIO.Field12,																											-- Field23	Leave Sched. Type
--			DIO.Field15,																											-- Field24	Period Start
--			DIO.Field16,																											-- Field25	Period End
			Convert (VarChar,CR.StartDate,101),																						-- Field24	Period Start
			Convert (VarChar,CR.EndDate,101),																						-- Field25	Period End
			DIO.Field19,																											-- Field26	Period Status
			DIO.Field20,																											-- Field27	Period Status Reason
			DIO.Field21,																											-- Field28	Protections
			DIO.Field23,																											-- Field29	Leave Event Status
			Convert (VarChar,PaymentPeriodBeginDate,101),																			-- Field30	Pay Begin Date
			Convert (VarChar,PaymentPeriodEndDate,101)																				-- Field31	Pay End Date
		From DataioClaim_230 CL
		Inner Join DataIOMember_230 Me
			On	Me.mapJobId = Cl.mapJobId
			And	Me.MemberId = Cl.MemberId
		Inner Join DataIOIndividualAgreement_230 IA
			On	IA.SubscriberID = Cl.SubscriberID
			And IA.ClaimID = Cl.ClaimID
			And IA.mapJobID = Cl.mapJobID
		Inner Join DataIOClaimantInfo_230 CLI
			On	CLI.SubscriberID = Cl.SubscriberID
			And CLI.ClaimID = Cl.ClaimID
			And CLI.mapJobID = Cl.mapJobID
			And CLI.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimantInfo_230 Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Inner Join DataIOClaimStatus_230 CS
			On	CS.SubscriberID = Cl.SubscriberID
			And CS.ClaimID = Cl.ClaimID
			And CS.mapJobID = Cl.mapJobID
			And CS.BeginRowDate = (Select Max (BeginRowDate) From DataIOClaimStatus_230 Where ClaimID = CS.ClaimID And mapJobID = CS.mapJobID)
		Inner Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Left Join DataIOSTDClaimCoverage_230 STD
			On	STD.mapJobId = CL.mapJobId
			And STD.ClaimId = CL.ClaimId
		Left Join @HasStateDis HS
			On HS.ClaimId = Cl.ClaimId
		Left Join DataioFMLEventSTDCLaim_230 STDC
			On	STDC.mapJobId = CL.mapJobId
			And	STDC.ClaimId=  Cl.ClaimId
		Left Join DataIOGenericFMLA_230 DIO
			On DIO.mapJobId = CL.mapJobId
			And DIO.mapRecordTYpe = 'DT'
			And DIO.mapErrorCode Is Null
			And DIO.KeyField1 = STDC.EventId
		Inner Join #TmpCLaimRanges CR
			On	CR.ClaimId = CL.ClaimId
			And	CR.EventId = IsNull (DIO.Field8, CL.ClaimId)
			And	CR.PeriodId = IsNull (DIO.Field9, CL.ClaimId)
		Left Join DataIOTCSDemo_230 TCSDEmo
			On	TCSDemo.mapJobId = Cl.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (Me.SSN,'-','')
		Left Join mapJobDataConfig JDC
			On	JDC.mapJobDataConfigDetailID = 3438
			And	JDC.mapClientID = @intClientID
			And	JDC.mapJobID = CL.mapJobID
			And	JDC.ActiveConfiguration = 1
			And	JDC.Field1 = Convert (VarChar, Cast (IA.DivisionID As Int))
		Left Join DataIOClaimStatus_230 CS1
			On	CS1.mapjobid = CL.mapJobId
			And	CS1.ClaimId = CL.ClaimId
			And	CS1.ClaimStatusTypeCode = 'PAYINP'
		Left Join DataIOClaimPayment_230 CPay
			On CPay.mapJobId = CL.mapJobId
			And CPay.ClaimId = CL.ClaimId
			And CPay.PaymentPeriodBeginDate <= CR.EndDate
			And CPay.PaymentPeriodEndDate >= CR.StartDate
			And CPay.PaymentPeriodBeginDate <= @PeriodEndDate
			And CPay.PaymentPeriodEndDate >= Case When JDC.Field5 Is Null Then DateAdd (dd,-6,@PeriodEndDate) Else DateAdd (dd,-13,@PeriodEndDate) End
			And CPay.PaymentPeriodBeginDate = (Select max (CPay2.PaymentPeriodBeginDate)
												From DataIOClaimPayment_230 CPay2
												Where	CPay2.mapJobId = CL.mapJobId
													And CPay2.ClaimId = CL.ClaimId
													And CPay2.PaymentPeriodBeginDate <= CR.EndDate
													And CPay2.PaymentPeriodEndDate >= CR.StartDate
													And CPay2.PaymentPeriodBeginDate <= @PeriodEndDate
													And CPay2.PaymentPeriodEndDate >= Case When JDC.Field5 Is Null Then DateAdd (dd,-6,@PeriodEndDate) Else DateAdd (dd,-13,@PeriodEndDate) End)

		Where	CL.mapJobId = @intJobId
			And CS1.ClaimId Is Not Null
			And	DateAdd (dd,1,IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) <= Cast (DIO.Field16 As Date)
			and CLI.DisabilityCertifyEndDate >= Cast (DIO.Field15 As Date)
			And	DateDiff (wk,IsNull (JDC.Field5,@dRunDate),@dRunDate) % 2 = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Intermittent
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Intermittent'

		Insert Into DataIOGenericFMLA_230 (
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
			Field16)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT-INT',																												-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Ev.EventId,																												-- KeyField1
			Lv.PeriodId,																											-- KeyField2
			Cast (IA.BeginDate As Varchar) + Cast (IA.EndDate As VarChar) + Cast (IA.HoursAbsentQuantity As Varchar),				-- KeyField3
			Null,																													-- Field1	New/Change Indicator
			RTrim (Emp.LastName) + ', ' + RTrim (Emp.FirstName),																	-- Field2	Name
			Null,																													-- Field3	First Name
			Cast (Replace (Emp.EmployeeId,' ','') As Int),																			-- Field4	Employee ID
			RG.ShortName,																											-- Field5	Report Group
			JDC.Field3,																												-- Field6	Opco 3 character code
			JDC.Field4,																												-- Field7	client pay group #
			Ev.EventId,																												-- Field8	Leave Number
			Lv.PeriodId,																											-- Field9	Period
			RL.ShortDescription,																									-- Field10	Leave Reason
			Convert (VarChar,IA.BeginDate,101),																						-- Field11	Intermittent Date
			IsNull (IA.HoursAbsentQuantity,0),																						-- Field12	Hours
			RLC.LongDescription,																									-- Field13	Classification
			dbo.mapProperCase (Lv.CurrentStatus),																					-- Field14	Period Status
			Case Ev.OpenLeaveIndicatorCode
				When 'O' Then 'OP'
				Else 'CL'
			End,																													-- Field15	Leave Event Status
			TCSDemo.WorkStateProvince																								-- Field16	Work State
		From DataioFMLEvent_230 Ev
		Inner Join DataIOFMLLeave_230 Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
		Inner Join DataIOFMLLeaveIntermittentAbsence_230 IA
			On	IA.mapJobId = Lv.mapJobId
			And	IA.EventId = Lv.EventId
			And IA.PeriodId = Lv.PeriodId
		Inner Join DataIOFMLEmployee_230 Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Inner Join DataIOFMLPolicyHolderReportGroup_230 RG
			On	RG.mapJobID = Emp.mapJobID
			And RG.ReportGroupID = Emp.ReportGroupID
		Inner Join DataIOFMLRefReasonForLeave_230 RL
			On	RL.mapJobID = Ev.mapJobID
			and RL.Id = Ev.ReasonForLeaveId
		Inner Join DataIOFMLRefLeaveClassification_230 RLC
			On	RLC.mapJobID = Lv.mapJobID
			and RLC.ClassificationID = Lv.ClassificationID
		Left Join DataIOTCSDemo_230 TCSDEmo
			On	TCSDemo.mapJobId = Ev.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxpayerId
		Left Join mapJobDataConfig JDC
			On	JDC.mapJobDataConfigDetailID = 3438
			And	JDC.mapClientID = @intClientID
			And	JDC.mapJobID = Ev.mapJobID
			And	JDC.ActiveConfiguration = 1
			And	JDC.Field1 = RG.ShortName
		Left Join #LeaveTab LT
			On	LT.EventId = Ev.EventId
			And	LT.PeriodId = Lv.PeriodId
		Left Join DataIOGenericFMLA_230 DIO
			On DIO.mapJobId = Ev.mapJobId
			And DIO.mapRecordTYpe = 'DT-STD'
			And DIO.mapErrorCode Is Null
			And DIO.Field20	= Ev.EventId
			And DIO.Field21 = Lv.PeriodId
		Where Ev.mapjobid = @intJobID
			And Lv.CurrentStatus = 'Approved'
			And Lv.PeriodTypeCode = 'INT'
			And RL.LongDescription <> 'ADA'
			And (	LT.ReportTab Is Not Null
				 or DIO.KeyField1 Is Not Null)
			And	DateDiff (wk,IsNull (JDC.Field5,@dRunDate),@dRunDate) % 2 = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageTodbo
Go
