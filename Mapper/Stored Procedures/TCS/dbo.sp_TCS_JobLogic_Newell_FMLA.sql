Create Procedure stage.sp_TCS_JobLogic_Newell_FMLA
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
	Purpose : This Proc will run job-specific logic for Newel FMLA Feed

	Inputs : ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

	Returns : None

	Authors : Sean Macklin 22-July-2019

	History :

	Notes : FMLA

	*******************************************************************/
	Declare @intError int
	Declare @varSPName varchar(50)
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

		Set @varSPName = OBJECT_NAME(@@PROCID)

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
		Build Linked CLaims List
		*******************************************************************/
		Set @varLogMsg = 'Build Linked CLaims List'

		Select Distinct
			CL.ClaimID,
			Ev.EventID
		Into #TmpLinkedClaims
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Left Join DataIOFMLEventSTDClaim STD
			On STD.mapJobID = Cl.mapJobID
			And STD.ClaimID = CL.ClaimID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Where CL.mapJobID = @intJobID
			And STD.ClaimId Is Null

		Union

		Select Distinct
			STD.ClaimID,
			STD.EventID
		From DataIOFMLEventSTDClaim STD
		Where STD.mapJobID = @intJobID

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
				When LPT.ShortDescription = 'Newell Paid Maternit' Then '01Newell Paid Maternity'
				When LPT.ShortDescription = 'Newell Paid Mat Bond' Then '02Newell Paid Bonding'
When 2=1 Then '03Paid California'
				When CL.LongDescription like '%STD%' Then '04STD'
				When LPT.ShortDescription = 'Newell Paid Parental' Then '05Newell Paid Parental'
				When CL.LongDescription Like '%Paid%'And LPT.ShortDescription = 'Newell Military' Then '06Paid Military'
				When LPT.ShortDescription = 'Newell SF PPLO' Then '07Paid San Francisco'
				When LPT.ShortDescription = 'Newell Military' Then '08Unpaid Military'
				When LPT.ShortDescription= 'Newell Jury Duty' And DateDiff (dd,L.BeginDate,L.EndDate) > 7 Then '09Jury Duty' -- if greater than 7 days
				When CL.LongDescription Like '%WC%' and CL.LongDescription Like '%fml%' Then '10WC/FML'
				When CL.LongDescription = 'State' Then '11State only'
				When CL.LongDescription = 'FMLA' Then '12FMLA only'
				When LPT.ShortDescription = 'Newell Personal' Then '13Personal'
				When CL.LongDescription like '%WC%' Then '14WC only'
				When LPT.ShortDescription = 'Newell Brands EBL' Then '15Newell Brands EBL'
				When LPT.ShortDescription = '2017 Newell Jarden' Then '162017 Newell Jarden'
				When LPT.ShortDescription = '2017 Newell Paid SAP' Then '172017 Newell Paid SAP'
				When CL.LongDescription Like '%State%' And CL.LongDescription Like '%FML%' Then '18WC/FMLA'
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
			And Not (LPT.ShortDescription = 'Newell Bereavement' And (CL.LongDescription Like '%Corp%' or CL.LongDescription = ''))
			And LPT.ShortDescription Not Like '%ADA%'
			And L.PeriodTypeCode = 'FULL'
		Group By	L.EventID,
					L.PeriodID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Approved
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List- Approved'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			'Approved' As LeaveStatus,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			TRL.LeaveReasonCode,
			0 As CurrentLeave
		Into #TmpLeaveStatusApprT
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
		Inner Join #TmpLeaveReasons TRL
			On	TRL.EventId = L.EventId
			And	TRL.PeriodId = L.PeriodId
			And TRL.LeaveReasonCode Is Not Null
		Where	L.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
			And Not (LPT.ShortDescription = 'Newell Bereavement' And (CL.LongDescription Like '%Corp%' or CL.LongDescription = ''))
			And LPT.ShortDescription Not Like '%ADA%'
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
		Build Leave List - Denied STD
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Add Denied STD Rows'

		Insert Into #TmpLeaveStatusApprT
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			Lv.PeriodTypeCode,
			'Approved' As LeaveStatus,
			Cast (Lv.BeginDate As Date) As BeginDate,
			Cast (Lv.EndDate As Date) As EndDate,
			'STD' As LeaveReasonCode,
			0 As CurrentLeave
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Lv.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join #TmpLinkedClaims TC
			On	TC.EventId = Lv.EventId
/*
		Inner Join DataIOClaimStatus CS
			On	CS.mapJobId = Lv.mapJobID
			And	CS.ClaimId = TC.ClaimId
			And CS.BeginRowDate <= lv.EndDate
			And CS.EndRowDate >= lv.BeginDate
			And (   CS.ClaimStatusEventCode = 'OP'
				 or (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'PAYINP'))
			And CS.ClaimStatusTypeCode <> 'DECPEN'
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
									From DataIOClaimStatus CS2
									Where	CS2.mapJobId = Lv.mapJobID
										And	CS2.ClaimId = TC.ClaimId
										And CS2.BeginRowDate <= lv.EndDate
										And CS2.EndRowDate >= lv.BeginDate)
*/
		Inner Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = Lv.mapJobID
			And	CLI.ClaimID = TC.ClaimID
			And	CLI.DisabilityCertifyEndDate >= Lv.EndDate
		Where	Lv.mapJobID = @intJobID
			And CL.LongDescription Like '%STD%'
			And Not Exists (Select *
							From DataIOFMLLeaveProtectionStatus LPPS
							Where Lv.mapJobId = LPPS.mapJobId
								And Lv.EventID	 = LPPS.EventID
								And Lv.PeriodID = LPPS.PeriodID
								And Lv.mapErrorCode Is Null
								And LPPS.ProtectionStatusDescription = 'APPROVED')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Set Current Leave Full
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Current Leave - Full Approved'

		Select 
			Row_Number () Over (Partition By Ta.EventID Order By Ta.BeginDate  Asc) As RowNumber,
			Ta.*,
			0 As StartLeave,
			0 As EndLeave
		Into #T2
		From #TmpLeaveStatusApprT Ta

		-- Mark first Leave after a Period or Reason has changed
		Update T2
			Set StartLeave = 	Case
									When TPrior.EventId Is Null	Then 1
									When T2.LeaveReasonCode <> TPrior.LeaveReasonCode Then 1
									When T2.BeginDate <> DateAdd (dd,1,TPrior.EndDate) Then 1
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
								When T2.LeaveReasonCode <> TNext.LeaveReasonCode Then 1
								When TNext.BeginDate <> DateAdd (dd,1,T2.EndDate) Then 1
								Else 0
							End
		From #T2 T2
		Left Join #T2 TNext
			On	TNext.EventId = T2.EventId
			And	TNext.RowNumber = T2.RowNumber + 1

		-- Store End Date of last Leave in Continuse Reason Code set to first Leave in set 
		Update T2
			Set EndDate = T3.EndDate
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
			PeriodTypeCode,
			LeaveStatus,
			BeginDate,
			EndDate,
			LeaveReasonCode,
			Case When PeriodTypeCode = 'FULL' Then 1 Else 0 End As CurrentLeave
		Into #TmpLeaveStatusAppr
		From #T2
		Where	StartLeave = 1
			or PeriodTypeCode <> 'FULL'
		Order By EventId, BeginDate

		Create Index Idx1 On #TmpLeaveStatusAppr (
			EventId, BeginDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Set Current Leave Reduced
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Current Leave Reduced - Approved'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatusAppr T
		Where T.PeriodId = (Select Top 1 PeriodId From #TmpLeaveStatusAppr T2 Where T2.EventId = T.EventId And T2.PeriodTypeCode <> 'FULL'  And T2.LeaveReasonCode = T.LeaveReasonCode Order By Cast (T2.BeginDate As Date), T2.PeriodId)
			And T.PeriodTypeCode <> 'FULL'
			And Not Exists (Select *
							From #TmpLeaveStatusAppr T2
							Where	T2.EventId = T.EventId
								And	T2.BEginDate > T.BeginDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Cancelled
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Cancelled'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			'Cancelled' As LeaveStatus,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			TRL.LeaveReasonCode,
			0 As CurrentLeave
		Into #TmpLeaveStatusCanc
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
		Inner Join #TmpLeaveReasons TRL
			On	TRL.EventId = L.EventId
			And	TRL.PeriodId = L.PeriodId
			And TRL.LeaveReasonCode Is Not Null
		Inner Join #TmpLeaveSTatusAppr TLS
			On	TLS.EventId = L.EVentId
			And	TLS.CurrentLEave = 1
			And L.BeginDate > TLS.BeginDate
		Where	L.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Cancelled%'
			And Not (LPT.ShortDescription = 'Newell Bereavement' And (CL.LongDescription Like '%Corp%' or CL.LongDescription = ''))
			And LPT.ShortDescription Not Like '%ADA%'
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
		Build Leave List - Set Current Leave - Cancelled
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Current Leave - Cancelled'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatusCanc T
		Where T.PeriodId = (Select Top 1 PeriodId From #TmpLeaveStatusCanc T2 Where T2.EventId = T.EventId  And T2.LeaveReasonCode = T.LeaveReasonCode Order By Cast (T2.BeginDate As Date), T2.PeriodId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Denied
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Denied'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			'Denied' As LeaveStatus,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			TRL.LeaveReasonCode,
			0 As CurrentLeave
		Into #TmpLeaveStatusDen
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
		Inner Join #TmpLeaveReasons TRL
			On	TRL.EventId = L.EventId
			And	TRL.PeriodId = L.PeriodId
			And TRL.LeaveReasonCode Is Not Null
		Inner Join #TmpLeaveSTatusAppr TLS
			On	TLS.EventId = L.EVentId
			And	TLS.CurrentLEave = 1
			And L.BeginDate > TLS.BeginDate
		Where	L.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Denied%'
			And Not (LPT.ShortDescription = 'Newell Bereavement' And (CL.LongDescription Like '%Corp%' or CL.LongDescription = ''))
			And LPT.ShortDescription Not Like '%ADA%'
			And Ev.OpenLeaveIndicatorCode = 'C'
			And Not (    Ev.RTWDate Is Not Null
					 And Ev.RTWDateTypeCode = 'C')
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
		Build Leave List - Set Current Leave - Denied
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Current Leave - Denied'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatusDen T
		Where T.PeriodId = (Select Top 1 PeriodId From #TmpLeaveStatusDen T2 Where T2.EventId = T.EventId  And T2.LeaveReasonCode = T.LeaveReasonCode Order By Cast (T2.BeginDate As Date), T2.PeriodId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Merge Leave Lists
		*******************************************************************/
		Set @varLogMsg = 'Merge Leave Lists'

		Create Table #TmpLeaveStatus (
			EventID Int,
			PeriodID Int,
			PeriodTypeCode VarChar (255),
			LeaveStatus VarChar(255),
			BeginDate Date,
			EndDate Date,
			LeaveReasonCode VarChar (255),
			CurrentLeave Int)
		Declare @RowCount Int


		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			BeginDate,
			EndDate,
			LeaveReasonCode,
			CurrentLeave
		)
		Select
			TLS.EventID,
			TLS.PeriodID,
			TLS.PeriodTypeCode,
			TLS.LeaveStatus,
			TLS.BeginDate,
			TLS.EndDate,
			TLS.LeaveReasonCode,
			Case When Canc.EventId Is Null Then TLS.CurrentLeave Else 0 End
		From #TmpLeaveStatusAppr TLS
		Left Join #TmpLeaveStatusCanc Canc
			On	Canc.EventId = TLS.EventID
			And Canc.BeginDate >= TLS.EndDate

		Set @RowCount = @@RowCount

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			BeginDate,
			EndDate,
			LeaveReasonCode,
			CurrentLeave
		)
		Select
			TLS.EventID,
			TLS.PeriodID,
			TLS.PeriodTypeCode,
			TLS.LeaveStatus,
			TLS.BeginDate,
			TLS.EndDate,
			TLS.LeaveReasonCode,
			Case When Appr.EventId Is Null Then TLS.CurrentLeave Else 0 End
		From #TmpLeaveStatusCanc TLS
		Left Join #TmpLeaveStatus Appr
			On	Appr.EventId = TLS.EventID
			And Appr.CurrentLeave = 1

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			BeginDate,
			EndDate,
			LeaveReasonCode,
			CurrentLeave
		)
		Select
			TLS.EventID,
			TLS.PeriodID,
			TLS.PeriodTypeCode,
			TLS.LeaveStatus,
			TLS.BeginDate,
			TLS.EndDate,
			TLS.LeaveReasonCode,
			TLS.CurrentLeave
		From #TmpLeaveStatusDen TLS
		Left Join #TmpLeaveStatus Appr
			On	Appr.EventId = TLS.EventID
			And Appr.CurrentLeave = 1
		Where Appr.EventId Is Null

		Set @RowCount = @RowCount + @@RowCount

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Set End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set End Date'

		Update T
			Set T.EndDate = Case When IsNull (T2.EndDate,T.EndDate) = '3000-12-31' Then Null Else IsNull (T2.EndDate,T.EndDate) End
		From #TmpLeaveStatus T
		Left Join #TmpLeaveStatus T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.LeaveStatus Not In ('Cancelled','Denied')
			And T2.PeriodTypeCode = 'Full'
			And T2.LeaveReasonCode = T.LeaveReasonCode
			And Not Exists (Select *
							From #TmpLeaveStatus T3
							Where T3.EventId = T2.EventId
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate)
								And T3.LeaveReasonCode = T2.LeaveReasonCode
								And T3.LeaveStatus Not In ('Cancelled','Denied'))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatus T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.LeaveStatus Not In ('Cancelled','Denied')
									And T4.LeaveReasonCode = T.LeaveReasonCode
									And Not Exists (Select *
													From #TmpLeaveStatus T3
													Where T3.EventId = T4.EventId
														And T3.LeaveStatus Not In ('Cancelled','Denied')
														And T3.LeaveReasonCode = T4.LeaveReasonCode
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
		Where T.LeaveStatus Not In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping - Leaves
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - Leaves'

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
			Field1,																																	-- EEID
			Field2,																																	-- Last Name
			Field3,																																	-- First Name
			Field4,																																	-- S/H Identifier
			Field5,																																	-- New or Change
			Field6,																																	-- Report Group
			Field7,																																	-- Work State
			Field8,																																	-- Status
			Field9,																																	-- Schedule Type
			Field10,																																-- Leave of Absence Type
			Field11,																																-- Last Day Worked
			Field12,																																-- Delivery Date
			Field13,																																-- Leave Start Date
			Field14,																																-- Approved Leave Period End Date
			Field15,																																-- 4 week date for unpaid leave
			Field16,																																-- RTW date
			Field17,																																-- RTW Type (PT/FT)
			Field18,																																-- Leave Denied, No FT Confirmed RTW
			Field19,																																-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			Field20,																																-- STD Max Duration closure flag (Y or blank)
			Field21,																																-- Approved LTD Benefit Begin date
			Field22,																																-- Open ADA flag at time of LTD claim approval
			Field23,																																-- Work Related Flag
			Field24,																																-- Leave /Claim Id
			Field25,																																-- Leave Status
			Field27,																																-- Status Date
			Field28,																																-- Status Date
			Field29,																																-- STD Benefit Start Date
			Field30,																																-- RTW Status
			Field31,																																-- STD Indicator
			Field49)
		Select Distinct
			@intJobID,																																-- mapJobID
			@intJobRunLogID,																														-- mapJobRunLogID
			0,																																		-- mapDirectionFlag
			@intSystemID,																															-- mapSystemID
			@intClientID,																															-- mapClientID
			'DT',																																	-- mapRecordType
			Null,																																	-- mapActionCode
			Null,																																	-- mapErrorCode
			Ev.EventId,																																-- KeyField1
			TLS.LeaveReasonCode,																													-- KeyField2
			Convert (VarChar,TLS.BeginDate,101),																									-- KeyField3
			Emp.EmployeeID,																															-- EEID
			Emp.LastName,																															-- Last Name
			Emp.FirstName,																															-- First Name
			TCS.EarningTypeCode,																													-- S/H Identifier
			Null,																																	-- New or Change
			RG.LongName,																															-- Report Group
			TCS.WorkLocationJurisdictionCode,																										-- Work State
			Case
				When TLS.LeaveReasonCode = 'WC NO FML' Then 'REVIEW'
				Else dbo.mapProperCase (TLS.LeaveStatus)
			End,																																	-- Status
			Case TLS.PeriodTypeCode
				When 'FULL' Then 'Continuous'
				Else 'Reduced'
			End,																																	-- Schedule Tpe 
			TLS.LeaveReasonCode,																													-- Leave of Absence Type
			Convert (VarChar,Cast (Ev.LastWorkDate As DateTime),101),																				-- Last Day Worked
			Convert(VarChar(10), Ev.ActualDeliveryDate, 101),																						-- Delivery Date
			Convert (VarChar,TLS.BeginDate,101),																									-- Leave Start Date
			Convert (VarChar,TLS.EndDate,101),																										-- Approved Leave Period End Date
			Case When TLS.LeaveReasonCode In ('Personal', 'Unpaid State','Unpaid Military') /*And DateDiff (wk,TLS.BeginDate,TLS.EndDate) >= 4 */Then
				Convert (Varchar,DateAdd (dd,1,DateAdd (wk,4,TLS.BeginDate)),101)
			End,																																	-- 4 week date for unpaid leave
			Case When Ev.RTWDateTypeCode In ('C','V') Then Convert (VarChar,Cast (Ev.RTWDate As DateTime),101) End,									-- RTW date
			Case
				When TLS.PeriodTypeCode = 'RED'  And Ev.RTWDateTypeCode In ('C','V')  Then 'PT'
				When TLS.PeriodTypeCode = 'Full'  And Ev.RTWDateTypeCode In ('C','V') Then 'FT'
			End,																																	-- RTW Type (PT/FT)
			Case
				When TLS.LeaveStatus = 'Denied' And Not (Ev.RtwDate Is Not Null And EV.RTWDateTypeCode = 'C') Then 'Y' 
				When TLSDen.EventId Is Not Null  And Not (Ev.RtwDate Is Not Null And EV.RTWDateTypeCode = 'C') Then 'Y'
				When TLS.LeaveReasonCode = 'WC NO FML' Then 'Y'
			End,																																	-- Leave Denied, No FT Confirmed RTW
			Case
				When Ev.OpenLeaveIndicatorCode = 'C'  And Not (Ev.RtwDate Is Not Null And EV.RTWDateTypeCode = 'C') And LPPS.EventId Is Null Then 'Y' 
			End,																																	-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			Case When LPPS.EventId Is Not Null And CLI.IsSTD = 1 Then 'Y' End,																		-- STD Max Duration closure flag (Y or blank)
			Null,																																	-- Approved LTD Benefit Begin date
			Null,																																	-- Open ADA flag at time of LTD claim approval
			Case When TLS.LeaveReasonCode Like '%WC%' Then 'Y' End,																					-- Work Related Flag
			Ev.EventId,																																-- Leave /Claim Id
			Case
				When TLS.LEaveStatus = 'Cancelled' Then 'C'
				Else Ev.OpenLeaveIndicatorCode
			End,
			(Select Convert (VarChar(10),Max(UpdateDate),101)
			From DataIOFMLLeaveProtectionStatus
			Where	mapjobid = @intJobID 
				And EventID = TLS.EventID 
				And PeriodID = TLS.PeriodID),
			Case When TLS.LeaveReasonCode = 'STD' Then Convert (Char(10),CLI.DisabilityBeginDate, 101) End,
			Case When CLI.IsSTD = 1 Then Convert (VarChar, CLI.BenefitStartDate, 101) End,															-- STD Benefit Start Date
			Case RTWDateTypeCode
				When 'C' Then 'Confirmed'
				When 'V' Then 'Verified'
			End,																																	-- RTW Status
			Case When CLI.IsSTD = 1 Then 'Y' End,																									-- STD Indicator
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EVentId
			And	TLS.CurrentLeave = 1
		Left Join #TmpLEaveStatusDen TLSDen
			On	TLSDen.EventId = Ev.EVentId
			And	TLSDen.CurrentLeave = 1
			And TLSDen.BeginDate > TLS.EndDate
		Left Join DataIOFMLPolicyHolderReportGroup Rg
			On	Rg.mapJobID = Emp.mapJobID
			And Rg.ReportGroupID = Emp.ReportGroupID
		Left Join tcsIndividualInfo TCS
			On	TCS.mapJobId = eV.mapJobId
			And TCS.TaxpayerID = Emp.TaxpayerID 
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId =Ev.mapJobId And TaxpayerID = Emp.TaxpayerID )
		Left Join (Select
						STD.EventId,
						Max (CLI.ActualMaternityDeliveryDate) As ActualMaternityDeliveryDate,
						Max (CLI.DisabilityBeginDate) As DisabilityBeginDate,
						Max (DateAdd(dd, 1, IsNull (CC.UserEliminationPeriodEndDate,CC.PlanEliminationPeriodEndDate))) As BenefitStartDate,
						Max (Case When IP.ClaimId is Not Null Then 1 Else 0 End) As IsSTD
					From DataIOFmlEventSTDClaim STD
					Inner Join  DataIOClaimantInfo CLI
						On	CLI.mapJobId = STD.mapJobId
						And CLI.ClaimId = STD.ClaimID
					Left Join DataIOSTDClaimCoverage CC
						On	CC.mapJobId = STD.mapJobId
						And CC.ClaimId = STD.ClaimID
					Left Join DataIOIndividualPlan IP
							On	IP.mapJobID = STD.mapJobID
							And	IP.ClaimID = STD.ClaimID
							And IP.EligibilityGroupLabelCode In ('002','003','004','005','011','012','013','021')
					Where STD.mapJobID  = @intJobID
					Group By STD.EventId) CLI
			On	CLI.EventId = Ev.EventId
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On LPPS.mapJobId=  Ev.mapJobId
			And LPPS.EventId = Ev.EventId
			And LPPS.ProtectionStatusReasonID = 210236
		Where Ev.mapJobId = @intJobID
			And TLS.BeginDate <= @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build LTD Claim List
		*******************************************************************/
		Set @varLogMsg = 'Build LTD Claim List'

		Select Distinct
			CL.ClaimID,
			Ev.EventID,
			Max (Case
				When LCL.LongDescription Like '%STD%'Then 1 
				Else 0
			End) As STD,
			Max (Case
				When Ev.OpenLeaveIndicatorCode = 'O' And LPT.ShortDescription Like '%ADA%' Then 1 Else 0
			End) As ADA
		Into #TmpLTDClaims
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Left Join DataIOFMLEventSTDClaim STD
			On STD.mapJobID = Cl.mapJobID
			And STD.ClaimID = CL.ClaimID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	LPPS.mapJobId = Ev.mapJobId
			And LPPS.EventID = Ev.EventID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = LPPS.mapJobId
			And Lv.EventID	 = LPPS.EventID
			And Lv.PeriodID = LPPS.PeriodID
		Inner Join DataIOFMLRefLeaveClassification LCL
			On	LCL.mapJobId = Ev.mapJobId
			And LCL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLRefLeaveProtectionType LPT 
			On	LPT.mapJobID = LPPS.mapJobId 
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
		Left Join DataIOFMLRefProtectionStatusReason SR
			On	SR.mapJobId = LPPS.mapJobId
			And	SR.ID = LPPS.ProtectionStatusReasonID
		Where CL.mapJobID = @intJobID
			And CL.AdminAreaCode = 'LTD'
			And (   (   LPPS.ProtectionStatusDescription Like 'Approved%'
					And Ev.OpenLeaveIndicatorCode = 'O'
					And LPT.ShortDescription Like '%ADA%')
				 or (   LPPS.ProtectionStatusDescription Like 'Denied%'
					And LCL.LongDescription Like '%STD%'
					And SR.ShortDescription = 'Time Exhausted'))
		Group By
			CL.ClaimID,
			Ev.EventID
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping - ADA LTD
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - ADA LTD'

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
			Field1,																																	-- EEID
			Field2,																																	-- Last Name
			Field3,																																	-- First Name
			Field4,																																	-- S/H Identifier
			Field5,																																	-- New or Change
			Field6,																																	-- Report Group
			Field7,																																	-- Work State
			Field8,																																	-- Status
			Field9,																																	-- Schedule Type
			Field10,																																-- Leave of Absence Type
			Field11,																																-- Last Day Worked
			Field12,																																-- Delivery Date
			Field13,																																-- Leave Start Date
			Field14,																																-- Approved Leave Period End Date
			Field15,																																-- 4 week date for unpaid leave
			Field16,																																-- Part Time Confirmed RTW date 
			Field17,																																-- Confirmed RTW
			Field18,																																-- Leave Denied, No FT Confirmed RTW
			Field19,																																-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			Field20,																																-- STD Max Duration closure flag (Y or blank)
			Field21,																																-- Approved LTD Benefit Begin date
			Field22,																																-- Open ADA flag at time of LTD claim approval
			Field23,																																-- Work Related Flag
			Field24,																																-- Leave /Claim Id
			Field25,																																-- Leave Status
			Field49)
		Select Distinct
			@intJobID,																																-- mapJobID
			@intJobRunLogID,																														-- mapJobRunLogID
			0,																																		-- mapDirectionFlag
			@intSystemID,																															-- mapSystemID
			@intClientID,																															-- mapClientID
			'DT',																																	-- mapRecordType
			Null,																																	-- mapActionCode
			Null,																																	-- mapErrorCode
			CL.ClaimId,																																-- KeyField1
			CL.ClaimId,																																-- KeyField2
			CL.ClaimId,																																-- KeyField3
			TCS.EmployeeID,																															-- EEID
			Me.NameLast,																															-- Last Name
			Me.NameFirst,																															-- First Name
			TCS.EarningTypeCode,																													-- S/H Identifier
			Null,																																	-- New or Change
			RG.LongName,																															-- Report Group
			TCS.WorkLocationJurisdictionCode,																										-- Work State
			'Open',																																	-- Status
			Null,																																	-- Schedule Tpe 
			'LTD',																																	-- Leave of Absence Type
			Convert(VarChar(10), DateAdd (dd,1,CLI.LastWorkDate), 101),																				-- Last Day Worked
			Convert(VarChar(10), CLI.ActualMaternityDeliveryDate, 101),																				-- Delivery Date
			Null,																																	-- Leave Start Date
			CLI.DisabilityCertifyEndDate,																											-- Approved Leave Period End Date
			Null,																																	-- 4 week date for unpaid leave
			Null,																																	-- Part Time Confirmed RTW date 
			Null,																																	-- Confirmed RTW
			Null,																																	-- Leave Denied, No FT Confirmed RTW
			Null,																																	-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			Null,																																	-- STD Max Duration closure flag (Y or blank)
			Convert (VarChar,IsNull (DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101),		-- Approved LTD Benefit Begin date
			Case When LC.ClaimId Is Not Null Then 'Y' End,																							-- Open ADA flag at time of LTD claim approval
			Null,																																	-- Work Related Flag
			CL.ClaimId,																																-- Leave /Claim Id
			'C',
			@varLogMsg
		From DataIOClaim Cl
		Inner Join DataIOMember ME
			On	Cl.SubscriberID = ME.SubscriberID
			And Cl.mapJobID = ME.mapJobID
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = Cl.ClaimId
			And	CS.mapJobId = Cl.mapJobID  
			And CS.BeginRowDate <= @dteRunDate
			And CS.EndRowDate >= @dteRunDate
--			And (   CS.ClaimStatusEventCode = 'OP'
--				 or (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'PAYINP'))
			And CS.ClaimStatusTypeCode = 'PAYINP'
		Inner Join DataIOClaimantInfo CLI   
			On	CLI.mapJobID = Cl.mapJobID
			And CLI.ClaimID = Cl.ClaimID
		Inner Join DataIOLTDClaimCoverage LTD
			On	LTD.mapJobID = Cl.mapJobID
			And	LTD.SubscriberID = Cl.SubscriberID
			And LTD.ClaimID = Cl.ClaimID
		Left Join tcsIndividualInfo TCS
			On	TCS.mapJobId = Cl.mapJobId
			And TCS.TaxpayerID = Replace (ME.SSN,'-','')
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = Cl.mapJobId And TaxpayerID = Replace (ME.SSN,'-',''))
		Left Join #TmpLTDClaims LC
			On	LC.ClaimId = Cl.ClaimId
			And	LC.ADA = 1
		Left Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Cl.mapJobId
			And	Emp.TaxpayerId = Replace (ME.SSN,'-','')
		Left Join DataIOFMLPolicyHolderReportGroup Rg
			On	Rg.mapJobID = Emp.mapJobID
			And Rg.ReportGroupID = Emp.ReportGroupID
		Where CL.mapJobId = @intJobID
			And IsNull (DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)) <= @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping - STD Exhausted LTD
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - STD Exhausted LTD'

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
			Field1,																																	-- EEID
			Field2,																																	-- Last Name
			Field3,																																	-- First Name
			Field4,																																	-- S/H Identifier
			Field5,																																	-- New or Change
			Field6,																																	-- Report Group
			Field7,																																	-- Work State
			Field8,																																	-- Status
			Field9,																																	-- Schedule Type
			Field10,																																-- Leave of Absence Type
			Field11,																																-- Last Day Worked
			Field12,																																-- Delivery Date
			Field13,																																-- Leave Start Date
			Field14,																																-- Approved Leave Period End Date
			Field15,																																-- 4 week date for unpaid leave
			Field16,																																-- Part Time Confirmed RTW date 
			Field17,																																-- Confirmed RTW
			Field18,																																-- Leave Denied, No FT Confirmed RTW
			Field19,																																-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			Field20,																																-- STD Max Duration closure flag (Y or blank)
			Field21,																																-- Approved LTD Benefit Begin date
			Field22,																																-- Open ADA flag at time of LTD claim approval
			Field23,																																-- Work Related Flag
			Field24,																																-- Leave /Claim Id
			Field25,																																-- Leave Status
			Field49)
		Select Distinct
			@intJobID,																																-- mapJobID
			@intJobRunLogID,																														-- mapJobRunLogID
			0,																																		-- mapDirectionFlag
			@intSystemID,																															-- mapSystemID
			@intClientID,																															-- mapClientID
			'DT',																																	-- mapRecordType
			Null,																																	-- mapActionCode
			Null,																																	-- mapErrorCode
			CL.ClaimId,																																-- KeyField1
			CL.ClaimId,																																-- KeyField2
			CL.ClaimId,																																-- KeyField3
			TCS.EmployeeID,																															-- EEID
			Me.NameLast,																															-- Last Name
			Me.NameFirst,																															-- First Name
			TCS.EarningTypeCode,																													-- S/H Identifier
			Null,																																	-- New or Change
			RG.LongName,																															-- Report Group
			TCS.WorkLocationJurisdictionCode,																										-- Work State
			'Pending',																																-- Status
			Null,																																	-- Schedule Tpe 
			'LTD',																																	-- Leave of Absence Type
			Null,																																	-- Last Day Worked
			Null,																																	-- Delivery Date
			Null,																																	-- Leave Start Date
			Null,																																	-- Approved Leave Period End Date
			Null,																																	-- 4 week date for unpaid leave
			Null,																																	-- Part Time Confirmed RTW date 
			Null,																																	-- Confirmed RTW
			Null,																																	-- Leave Denied, No FT Confirmed RTW
			Null,																																	-- Approved leave that closes with no FT conf RTW that is not max duration or pregnancy to bonding
			'Y',																																	-- STD Max Duration closure flag (Y or blank)
			Null,																																	-- Approved LTD Benefit Begin date
			Null,																																	-- Open ADA flag at time of LTD claim approval
			Null,																																	-- Work Related Flag
			CL.ClaimId,																																-- Leave /Claim Id
			'C',
			@varLogMsg
		From DataIOClaim Cl
		Inner Join DataIOMember ME
			On	Cl.SubscriberID = ME.SubscriberID
			And Cl.mapJobID = ME.mapJobID
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = Cl.ClaimId
			And	CS.mapJobId = Cl.mapJobID  
			And CS.BeginRowDate <= @dteRunDate
			And CS.EndRowDate >= @dteRunDate
			And (   CS.ClaimStatusEventCode = 'NT'
				 or (CS.ClaimStatusEventCode = 'OP' And CS.ClaimStatusTypeCode In ('EPPEND','DECPEN')))
		Left Join tcsIndividualInfo TCS
			On	TCS.mapJobId = Cl.mapJobId
			And TCS.TaxpayerID = Replace (ME.SSN,'-','')
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = Cl.mapJobId And TaxpayerID = Replace (ME.SSN,'-',''))
		Inner Join #TmpLTDClaims LC
			On	LC.ClaimId = Cl.ClaimId
			And	LC.STD = 1
		Left Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Cl.mapJobId
			And	Emp.TaxpayerId = Replace (ME.SSN,'-','')
		Left Join DataIOFMLPolicyHolderReportGroup Rg
			On	Rg.mapJobID = Emp.mapJobID
			And Rg.ReportGroupID = Emp.ReportGroupID
		Where CL.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() As varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varLogMsg = @varSPName + ' :: ' + IsNull(@varLogMsg,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0

		RaisError(@varLogMsg, 16, 1)
	End Catch

End

go
dba.stagetodbo
go
