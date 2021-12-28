Create Procedure stage.sp_TCS_JobLogic_Ally_Status_FileV2 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As
Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Ally Status File

Inputs : ClientID
JobID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin 14 July 2019

History : 
Notes :

*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate DateTime
	Declare @NormalRunDate Datetime
	Declare @NextMonday DateTime
	Declare @PayPeriodBeginDate DateTime
	Declare @PayPeriodEndDate DateTime
	Declare @PaymentBeginDate DateTime
	Declare @PaymentEndDate DateTime

	Declare @ExtractDate DateTime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int
	Declare @intSystemID int 

	Set @intClientID = 22054
	SET @intJobID = 6304
	Set @intSystemID = 3
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varStoredProc = OBJECT_NAME(@@PROCID)

	Begin Try
	/******************************************************************
	Set Run Date, Pay Period Begin Date & Pay Period End Dates

	Pay Periods are two weeks long
	EX: pay period 6/16 - 6/29 will be covered by runs on Wed 6/25, Fri 6/27 & Wed 7/2, Fri 7/4
	If the week difference between the next Monday after the run date and 16 June 2014 is odd then the Pay Period Begin Date is 3 weeks prior to the Monday Date
	If the difference is even then the Pay Period Begin Date is 2 weeks prior to the Monday Date.

	Set @NextMonday = DateAdd (dd,9 - DatePart (dw,@RunDate), @RunDate) Gives the Monday after the run date - Used to give the same base date
	regardless of if the job is ran on Wednesday or Friday.

	(DateDiff (ww,'2014-06-16',@NextMonday) % 2) gives 0 or 1 depending on whether the difference is odd or even. subtract this from -2 to get
	either -2 or -3 to get the number of weeks to subtract to get to the Pay Period Begin Date
	*******************************************************************/
		Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates'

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

		Set @NextMonday = DateAdd (dd,9 - DatePart (dw,@RunDate), @RunDate)

		Set @PayPeriodBeginDate = DateAdd (ww,-2 - (DateDiff (ww,'2014-06-16',@NextMonday) % 2),@NextMonday)
		Set @PayPeriodEndDate = DateAdd (dd,13,@PayPeriodBeginDate)
		Set @ExtractDate = DateAdd (dd,-1,@RunDate)

		

		Set @NormalRunDate = Case DatePart (dw,@RunDate)
								When 1 Then DateAdd (dd,-2,@RunDate)	-- Sunday
								When 2 Then DateAdd (dd, 2,@RunDate)	-- Monday
								When 3 Then DateAdd (dd, 1,@RunDate)	-- Tuesday
								When 4 Then @RunDate					-- Wednesday
								When 5 Then DateAdd (dd,+1,@RunDate)	-- Thursday
								When 6 Then @RunDate					-- Friday
								When 7 Then DateAdd (dd,-1,@RunDate)	-- Saturday
							 End

		Set @PaymentBeginDate = Case 
									When DatePart( dw,@NormalRunDate) = 4 Then DateAdd (dd,-5,@NormalRunDate)
									When DatePart( dw,@NormalRunDate) = 6 Then DateAdd (dd,-9,@NormalRunDate)
								End
		Set @PaymentEndDate  = Case 
									When DatePart( dw,@NormalRunDate) = 4 Then DateAdd (dd,-1,@NormalRunDate)
									When DatePart( dw,@NormalRunDate) = 6 Then DateAdd (dd,-1,@NormalRunDate)
								End

		
--		Set @PaymentBeginDate  = Case when  @RunDate = '2019-03-15' Then '2019-03-08' Else @PaymentBeginDate End

/*		
		Set @PaymentBeginDate = '2019-03-01'
		Set @PaymentEndDate  = '2019-03-07'
*/
		
		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@RunDate,106) + ' Period ' + Convert (Varchar,@PayPeriodBeginDate,106) + ' To '+ Convert (Varchar,@PayPeriodEndDate,106)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Tier List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Tier List'

		Select
			CPO.ClaimId,
			CPO.BeginDate,
			CPO.EndDate,
			CPO.ComponentAmount,
			CPO.AdviceToPayServiceBenefitPercent,
			Dense_Rank() Over (Partition By CPO.ClaimId Order By CPO.AdviceToPayServiceBenefitPercent Desc) As PercentageDesc,
			Row_Number() Over (Partition By CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent Order By CPO.AdviceToPayServiceBenefitPercent Desc, BeginDate Asc) As BeginDateRank,
			Row_Number() Over (Partition By CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent Order By CPO.AdviceToPayServiceBenefitPercent Desc, EndDate Desc) As EndDateRank
		Into #TierList
		From (	Select
					PYE.ClaimId,
					PYE.BeginDate,
					PYE.EndDate,
					PYE.ComponentAmount,
					Convert (DECIMAL(10,2),100/(STD.PlanEarningsAmount/PYE.ComponentAmount)) As AdviceToPayServiceBenefitPercent
				From DataIOComponentPayee PYE
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.ComponentCode in ('Bb','Pbb','Rbb')
					And PYE.mapjobid=@intJobID
			Union
				Select
					PYE.ClaimId,
					PYE.BeginDate,
					PYE.EndDate,
					PYE.ComponentAmount,
					Case
						When 100/(STD.PlanEarningsAmount/PYE.ComponentAmount) < 1 Then 0.00
						Else Convert (DECIMAL(10,2),100/(STD.PlanEarningsAmount/PYE.ComponentAmount))
					End As AdviceToPayServiceBenefitPercent
				From DataIOComponentPayeeHST PYE
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.componentcode in ('Bb','Pbb','Rbb')
					and PYE.mapjobid=@intJobID) AS CPO

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Gross Benefit Amount
		*******************************************************************************************/
		Set @varLogMsg = 'Build Gross Benefit Amount'

		Select --Distinct
			T.ClaimId,
			T.ComponentAmount,
			T.BeginDate,
			T.EndDate
		Into #GrossBenefit
		From (Select 
					PYE.ClaimId,
					PYE.ComponentAmount,
					PYE.BeginDate,
					PYE.EndDate
				From DataIOComponentPayee PYE
				where 
						PYE.mapJobID = @intJobID
					And PYE.ComponentCode in ('BB','PBB','RBB')
			Union All
				Select Distinct
					PYE.ClaimId,
					PYE.ComponentAmount,
					PYE.BeginDate,
					PYE.EndDate
				From DataIOComponentPayeeHST  PYE
				where 
						PYE.mapJobID = @intJobID
					And PYE.ComponentCode in ('BB','PBB','RBB')) T

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Non-Payable Period List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Non-Payable Period List'

		Select
			ClaimID,
			BeginDate,
			EndDate,
			Row_Number() Over (Partition By ClaimID Order By BeginDate Desc, EndDate Desc) as rn
		Into #NPP
		From DataIOClaimPaymentDetail
		Where	mapJobID = @intJobID
			And ComponentCode = 'NPP'
			And BeginRowDate >= @PayPeriodBeginDate  
			And BeginRowDate <= @PayPeriodEndDate  

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Reduced Period List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Reduced Period List'

		Select Distinct
			ClaimID,
			Min (BeginDate) As BeginDate,
			Max (EndDate) As EndDate
		Into #TmpPartTimeRTW
		From DataIOComponentPayee
		Where	mapJobID = @intJobID
			And ComponentCode In ('RBB','PBB')
		Group By ClaimID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Leave List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct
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
			L.BeginDate,
			Convert (VarChar(10),Case When L.EndDate = '3000-12-31' Then IsNull (DateAdd (dd,-1,L2.BeginDate),L.EndDate) Else L.EndDate End,121) As EndDate
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Left Join DataIOFMLLeave L2
			On	L2.mapJobId = LPPS.mapJobId
			And L2.EventID	= LPPS.EventID
			And L2.PeriodID = LPPS.PeriodID + 1
			And L2.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Where LPPS.mapJobID = @intJobID
			And LPT.LongDescription  <> 'NY State DBL/PFL Combined'
		Group By
			LPPS.EventID,
			LPPS.PeriodID,
			L.BeginDate,
			L.EndDate,
			L2.BeginDate,
			L2.PeriodTypeCode

		Update TLS
			Set EndDate = Lv.EndDate
		From #TmpLeaveStatus TLS
		Inner Join DataIOFMLLEave LV
			On	Lv.mapJobId = @intJobId
			And	Lv.EventId = TLS.EventId
			And	Lv.PeriodId = TLS.PeriodId
		Inner Join #TmpLeaveStatus TLS2
			On	TLS2.EventID	= TLS.EventID
			And TLS2.PeriodID = TLS.PeriodID + 1
		Inner Join DataIOFMLLEave LV2
			On	Lv2.mapJobId = @intJobId
			And	Lv2.EventId = TLS2.EventId
			And	Lv2.PeriodId = TLS2.PeriodId
		Where 
				Lv.PeriodTypeCode = 'FULL'
			And Lv2.PeriodTypeCode = 'INT'
			And Lv.EndDate <> TLS.EndDate
			And TLS.LeaveStatus Not In ('DENIED','Cancelled')

		Create Index TmpLeaveStatusIdx On #TmpLeaveStatus (EventId Asc)

		Select
			Lv.EventId,
			Lv.PeriodId,
			Lv.PeriodTypeCode,
			Lv.CurrentStatus,
			TLS.BeginDate,
			TLS.EndDate,
			Row_Number () Over (Partition By Lv.EventId Order By TLS.EndDate Desc, Lv.CurrentStatus, Lv.PeriodTypeCode Desc) As Latest
		Into #TmpLatestLeave
		From #TmpLeaveStatus TLS
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobID = @intJobID
			And	Lv.EventId = TLS.EventId
			And Lv.PeriodId = TLS.PeriodId

		/*
			Exclude Cancelled Full Leaves where there is an overlapping Intermittent Leave
		*/
		Update T
			Set Latest = 99
		From #TmpLatestLeave T
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobID
			And LV.EventId = T.EventId
			And Lv.PeriodId = T.PeriodId
		Inner Join DataIOFMLLeave Lv2
			On	Lv2.mapJobId = @intJobID
			And Lv2.EventId = T.EventId
			And Lv2.PeriodId <> T.PeriodId
			And Lv2.PeriodTypeCode = 'INT'
			And Lv2.CurrentStatus <> 'DENIED              '
			And Cast (Lv2.BeginDate As DateTime) <= Cast (Lv.EndDate As DateTime) 
			And Cast (Lv2.EndDate As DateTime) >= Cast (Lv.BeginDate As DateTime) 
		Where
				T.Latest = 1
			And T.CurrentStatus = 'Cancelled'
			And T.PeriodTypeCode = 'FULL'

		/*
			Exclude Cancelled Int Leaves where there is an overlapping Full Leave
		*/
/*
		Update T
			Set Latest = 99
		From #TmpLatestLeave T
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobID
			And LV.EventId = T.EventId
			And Lv.PeriodId = T.PeriodId
		Inner Join DataIOFMLLeave Lv2
			On	Lv2.mapJobId = @intJobID
			And Lv2.EventId = T.EventId
			And Lv2.PeriodId <> T.PeriodId
			And Lv2.PeriodTypeCode = 'FULL'
			And Lv2.CurrentStatus <> 'DENIED'
			And Cast (Lv2.BeginDate As DateTime) <= Cast (Lv.EndDate As DateTime) 
			And Cast (Lv2.EndDate As DateTime) >= Cast (Lv.BeginDate As DateTime) 
		Where
				T.Latest = 1
			And T.CurrentStatus = 'Cancelled'
			And T.PeriodTypeCode = 'INT'
*/
		Update T
			Set Latest = 99
		From #TmpLatestLeave T
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = @intJobID
			And LV.EventId = T.EventId
			And Lv.PeriodId = T.PeriodId
		Inner Join DataIOFMLLeave Lv2
			On	Lv2.mapJobId = @intJobID
			And Lv2.EventId = T.EventId
			And Lv2.PeriodId <> T.PeriodId
			And Lv2.PeriodTypeCode = 'FULL'
			And Lv2.CurrentStatus <> 'DENIED'
			And Cast (Lv2.BeginDate As DateTime) <= Cast (Lv.EndDate As DateTime) 
			And Cast (Lv2.EndDate As DateTime) >= Cast (Lv.BeginDate As DateTime) 
			And Lv2.EndDate = (Select Max (Lv3.EndDate)
								From DataIOFMLLeave Lv3
								Where Lv3.mapJobId = @intJobID
								And Lv3.EventId = T.EventId
								And Lv3.PeriodId <> T.PeriodId
								And Lv3.PeriodTypeCode = 'FULL'
								And Lv3.CurrentStatus <> 'DENIED'
								And Cast (Lv3.BeginDate As DateTime) <= Cast (Lv.EndDate As DateTime) 
								And Cast (Lv3.EndDate As DateTime) >= Cast (Lv.BeginDate As DateTime))
		Where
				T.Latest = 1
			And (	T.CurrentStatus = 'Cancelled'
				 or LV2.EndDate > @RunDate)
			And Lv2.CurrentStatus <> 'Cancelled'
			And T.PeriodTypeCode = 'INT'

		Update T
			Set Latest = T2.NewSort
		From #TmpLatestLeave T
		Inner Join (Select	EventId,
							PeriodId,
							Row_Number () Over (Partition By EventId Order By Latest) As NewSort
					From #TmpLatestLeave) T2
			On T2.EventID = T.EventID
			And T2.PeriodID = T.PeriodID

		/*
			End of Exclude Cancelled Full Leaves where there is an overlapping Intermittent Leave
		*/

		Select
			Lv.EventId,
			Lv.PeriodId,
			Lv.PeriodTypeCode,
			Lv.CurrentStatus,
			Lv.BeginDate,
			Case TL.EndDate
				When '3000-12-31' Then Null
				Else TL.EndDate
			End As EndDate,
			Lv.CreateDate,
			Lv.HoursPerWeekScheduledOffQuantity,
			Lv.ClassificationId,
			Row_Number () Over (Partition By Lv.EventId Order By TL.EndDate Desc, Lv.CurrentStatus, Lv.PeriodTypeCode Desc) As Latest,
			Row_Number () Over (Partition By Lv.EventId Order By Lv.CurrentStatus, TL.EndDate Desc) As ApprovedLatest,
			Row_Number () Over (Partition By Lv.EventId Order By Lv.CurrentStatus, TL.EndDate Asc) As ApprovedEarliest
		Into #TmpLeaves
		From DataIOFMLLeave Lv
		Inner Join #TmpLatestLeave LL
			On	LL.EventID = Lv.EventID
			And LL.PeriodTypeCode <> 'INT'
			And	LL.Latest = 1
		Inner Join #TmpLeaveStatus TL
			On	TL.EventID = Lv.EventID
			And TL.PeriodId = Lv.PeriodId
		Inner Join DataIOFMLEvent Ev
			On Ev.mapJobId = @intJobID
			And Ev.EventID = Lv.EventID
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Where	Lv.mapJobID = @intJobID
			And Lv.PeriodTypeCode <> 'INT'


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Create Index TmpIdx On #TmpLeaves (EventId Asc, Latest Asc)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Approved Leave List

		This wil give a list of all leaves that occur after a gap in Begin and End Date.
		*******************************************************************************************/
		Set @varLogMsg = 'Build Approved Leave List'


		Select
			Lv.EventId,
			Lv.BeginDate,
			Row_Number () Over (Partition By Lv.EventId Order By TL.EndDate Desc) As Latest
		Into #TmpApprovedLeaves
		From DataIOFMLLeave Lv
		Inner Join #TmpLeaves TL
			On	TL.EventId = Lv.EventId
			And	TL.PeriodId = Lv.PeriodId
		Left Outer Join DataIOFMLLeave Lv2
			On	Lv2.mapJobID = Lv.mapJobID
			And Lv2.EventID = Lv.EventID
			And Lv2.EndDate = DATEADD (dd,-1,Lv.BeginDate)
			And Lv2.PeriodTypeCode <> 'INT'
			And Lv2.CurrentStatus = 'Approved'
		Where	Lv.mapJobID = @intJobID
			And Lv.PeriodTypeCode <> 'INT'
			And Lv.CurrentStatus = 'Approved'
			And Lv2.EventID Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build LTD Claim List
		*******************************************************************************************/
		Set @varLogMsg = 'Build LTD Claim List'

		Select Distinct
			Replace (Me.SSN,'-','') As SSN,
			CLI.LastWorkDate,
			CL.AdminAreaCode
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
		Where CL.mapJobID = @intJobID
			And CL.AdminAreaCode = 'LTD'
			And STD.ClaimID Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
		/*******************************************************************************************
		Build Claim Deductions List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Claim Deductions List'

		Select
			CPD.ClaimID,
			CPD.ClaimPaymentId,
			CPD.ComponentCode,
			Case
				When CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') Then CPD.ComponentAmount * -1
				Else CPD.ComponentAmount
			End As ComponentAmount,
			Row_Number() Over ( Partition By CPD.ClaimID, CPD.ClaimPaymentId Order By CPD.BeginRowDate, CPD.EndRowDate, CPD.BeginDate, CPD.EndDate, CPD.ComponentCode, CPD.ComponentAmount) As RowNum
		Into #TmpDeductions
		From DataIOClaimPaymentDetail CPD
		Inner Join DataIOClaimPaymentStatus CPS
			On	CPD.mapJobId = CPS.mapJobID
			AND CPD.ClaimID = CPS.ClaimID
			AND CPD.ClaimPaymentID = CPS.ClaimPaymentID
		Inner Join basComponentRefTable Ref
			On	Ref.mapJobID = CPD.mapJobID
			And Ref.ComponentCode = CPD.ComponentCode
		Where	CPD.mapJobID = @intJobID
			And Convert (VarChar,CPD.ExtractDate,112) = Convert (VarChar,@ExtractDate,112)
			And Ref.ComponentTypeCode = 'DST'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Claim Offsets List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Claim Offsets List'

		Select
			CPD.ClaimID,
			CPD.ClaimPaymentId,			
			CPD.ComponentCode,
			Case
				When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount	* -1
				Else CPD.ComponentAmount
			End As ComponentAmount,
			Row_Number() Over ( Partition By CPD.ClaimID, CPD.ClaimPaymentId Order By CPD.BeginRowDate, CPD.EndRowDate, CPD.BeginDate, CPD.EndDate, CPD.ComponentCode, CPD.ComponentAmount) As RowNum
		Into #TmpOffsets
		From DataIOClaimPaymentDetail CPD
		Inner Join DataIOClaimPayment CP
			On	CP.mapJobId = CPD.mapJobId
			And	CP.ClaimId = CPD.ClaimId
			And	CP.ClaimPaymentId = CPD.ClaimPaymentId
		Inner Join basComponentRefTable CRef
			On	CRef.ComponentCode = CPD.ComponentCode
			And CRef.mapJobID = CPD.mapJobID
		Inner Join DataIOClaimPaymentStatus CPS
			On	CPS.ClaimID = CPD.ClaimID
			And CPS.ClaimPaymentID = CPD.ClaimPaymentID
			And CPS.SubscriberID = CPD.SubscriberID
			And CPS.mapJobID = CPD.mapJobID
		Where
				CPD.mapJobID = @intJobID
			And Convert (VarChar,CPD.ExtractDate,112) = Convert (VarChar,@ExtractDate,112)
			And CRef.ComponentCategoryCode = 'OFF'
			And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR')
			And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM','ADV')
			And CPS.BatchCycleDate Is Not Null
--			And CP.PaymentTypeCode <> 'SPE'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Reduced Benefit List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Reduced Benefit List'
		
		Select
			CPD.ClaimID,
			CPD.ClaimPaymentId,			
			Sum (Case
				When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount	* -1
				Else CPD.ComponentAmount
			End) As ReducedAmount
		Into #TmpReduced
		From DataIOClaimPaymentDetail CPD
		Inner Join basComponentRefTable CRef
			On	CRef.ComponentCode = CPD.ComponentCode
			And CRef.mapJobID = CPD.mapJobID
		Inner Join DataIOClaimPaymentStatus CPS
			On	CPS.ClaimID = CPD.ClaimID
			And CPS.ClaimPaymentID = CPD.ClaimPaymentID
			And CPS.SubscriberID = CPD.SubscriberID
			And CPS.mapJobID = CPD.mapJobID
		Where
				CPD.mapJobID = @intJobID
			And Convert (VarChar,CPD.ExtractDate,112) = Convert (VarChar,@ExtractDate,112)
			And CRef.ComponentCategoryCode = 'RED'
			And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR')
			And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM','ADV')
			And CPS.BatchCycleDate Is Not Null
		Group By CPD.ClaimID,
				CPD.ClaimPaymentId
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build Gross Benefit List
		*******************************************************************************************/
		Set @varLogMsg = 'Build Gross Benefit List'

		Select
			CPD.ClaimID,	
			CPD.CLaimPaymentId,			
			Sum(IsNull(CPD.ComponentAmount, 0)+ IsNull (TR.ReducedAmount,0.00)) As PeriodGrossBenefitAmount,
			IsNull (Stuff(( Select ( ' ' + Cast (GB.ComponentAmount As Varchar(10))) From #GrossBenefit GB Where GB.ClaimId = CPD.ClaimId And GB.BeginDate <= CP.PaymentPeriodEndDate And GB.EndDate >= CP.PaymentPeriodBeginDate For XML Path ('')) ,1,1,''),
				(Select Replace (Convert (Char(10),ComponentAmount, 111),'/','-') From #TierList Where ClaimId=CPD.ClaimID And PercentageDesc=1 And BeginDateRank=1)) As GrossBenefitAmount
		Into #TmpGross
		From DataIOClaimPaymentDetail CPD	
		Inner Join DataIOClaimPayment CP
			On	CP.mapJobId = CPD.mapJobId
			And CP.ClaimId = CPD.ClaimID
			And CP.ClaimPaymentId = CPD.ClaimPaymentId
		Left Join #TmpReduced TR
			On	TR.ClaimId = CPD.ClaimId
			And TR.ClaimPaymentId = CPD.ClaimPaymentId
		Where CPD.mapJobID = @intJobID	 
			And CPD.ComponentCode In ('BB','PBB','RBB','MIN','ALLSRC','MISCAD')
			And Convert (VarChar,CPD.ExtractDate,112) = Convert (VarChar,@ExtractDate,112)
		Group By
			CPD.ClaimID,
			CPD.ClaimPaymentId,
			CP.PaymentPeriodBeginDate,
			CP.PaymentPeriodEndDate

	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		Build list of Claims that were closed at the start and end of period but open during
		*******************************************************************************************/
		Set @varLogMsg = 'Build list of Claims that were closed at the start and end of period but open during'

		Select Distinct
			CS.ClaimID
		Into #TmpReopened
		From DataIOClaimStatus CS
		Inner Join (Select	ClaimId,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate) As Latest
					From DataIOClaimStatus
					Where	mapJobID = @intJobID
						And BeginRowDate <= @PayPeriodBeginDate
						And EndRowDate >= @PayPeriodBeginDate
						And ClaimStatusEventCode = 'CL'
						And ClaimStatusTypeCode <> 'PAYINP') As CSStart
			On	CSStart.ClaimID = CS.ClaimID
			And CSStart.Latest = 1
		Inner Join (Select	ClaimId,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where	mapJobID = @intJobID
						And BeginRowDate <= @PayPeriodEndDate
						And EndRowDate >= @PayPeriodEndDate
						And ClaimStatusEventCode = 'CL'
						And ClaimStatusTypeCode <> 'PAYINP') As CSCurr
			On	CSCurr.ClaimID = CS.ClaimID
			And CSCurr.Latest =1
		Where mapjobid = @intJobID
			And CS.BeginRowDate <= @PayPeriodEndDate
			And CS.EndRowDate >= @PayPeriodBeginDate
			And (CS.ClaimStatusTypeCode = 'PAYINP' or CS.ClaimStatusEventCode <> 'CL')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		SISTD Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'SISTD Detail Mapping'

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
			Field31,
			Field32,
			Field33,
			Field34,
			Field35,
			Field36,
			Field37,
			Field38,
			Field39,
			Field40,
			Field41,
			Field42,
			Field43,
			Field44,
			Field45,
			Field46,
			Field47,
			Field48,
			Field49,
			Field51,
			Field52 ,
			Field53,
			Field54,
			Field55,
			Field56,
			Field57,
			Field58,
			Field59,
			Field60,
			Field61,
			Field62,
			Field63,
			Field64,
			Field65,
			Field66,
			Field67,
			Field70)
		Select Distinct
			@intJobID,																-- mapJobID
			@intJobRunLogID,														-- mapJobRunLogID
			0,																		-- mapDirectionFlag
			@intSystemID,															-- mapSystemID
			@intClientID,															-- mapClientID
			'CLM',																	-- mapRecordType
			NULL,																	-- mapActionCode
			NULL,																	-- mapErrorCode
			CL.ClaimId,																-- KeyField1
			IsNull (CP.ClaimPaymentID,CL.ClaimId),									-- KeyField2
			Case
				When R8.ProfessionalExperienceDate Is Not Null Then 'CL'
				When CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode = 'MUERR' Then 'CL'
				When Ev.EventId Is Not Null And Ev.OpenLeaveIndicatorCode = 'C' And Convert (Char(10),CLI.DisabilityBeginDate, 112) < '20131216' Then 'CL'
---------------------------
				When CSCurr.ClaimStatusReasonCode = '183' And CSCurr.ClaimStatusTypeCode <> 'PAYINP'  Then 'CL' --Max Benefits
---------------------------
				When Ev.EventId Is Not Null And Ev.OpenLeaveIndicatorCode	<> 'C' And (Ev.RTWDate Is Null or EV.RTWDateTypeCode <> 'C') Then 'OP'
				When Reopened.ClaimId Is Not Null Then 'OP'
				When CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode = 'PAYINP' Then 'OP'
				When CSCurr.ClaimStatusEventCode = 'NT' Then 'OP'
				Else CSCurr.ClaimStatusEventCode
			End,																	-- KeyField3
			R8.OrganizationGroupIdentifier,											-- Employee ID',
			Me.NameLast,															-- Last Name',
			Me.NameFirst,															-- First Name',
			Replace (Convert (Char(10),@PayPeriodBeginDate, 111),'/','-'),			-- Pay Period Begin Date',
			Replace (Convert (Char(10),@PayPeriodEndDate, 111),'/','-'),			-- Pay Period End Date',
			TCS.EmployStatusCode,													-- Employment Status',
			Ev.RTWDate,																-- Return to work Date',
			Case Ev.RTWDateTypeCode
				When 'C' Then 'Confirmed'
				When 'V' Then 'Verified'
				When 'P' then 'Projected'
			End,																	-- Return to work Status',
			Replace (Convert (Char(10),CP.PaymentPeriodBeginDate, 111),'/','-'),	-- Payment Start Date',
			Replace (Convert (Char(10),CP.PaymentPeriodEndDate, 111),'/','-'),		-- Payment End Date',
			CP.ClaimPaymentAmount, -- Payment Amount',
			Case
				When cp.PaymentTypeCode = 'SPE' Then Replace (Convert (Char(10),CP.PaymentPeriodBeginDate, 111),'/','-')
				Else (Select Replace (Convert (Char(10),BeginDate, 111),'/','-') From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=1 And BeginDateRank=1)
			End,																	-- Tier 1 Begin Date
			Case
				When cp.PaymentTypeCode = 'SPE' Then Replace (Convert (Char(10),CP.PaymentPeriodEndDate, 111),'/','-')
				Else (Select Replace (Convert (Char(10),EndDate, 111),'/','-') From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=1 And EndDateRank=1)
			End,																	-- Tier 1 End Date
			Case
				When cp.PaymentTypeCode = 'SPE' Then 100.00
				Else (Select AdviceToPayServiceBenefitPercent From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=1 And BeginDateRank=1)
			End,																	-- Tier 1 Benefit Percentage
			Case
				When cp.PaymentTypeCode = 'SPE' Then Null
				Else (Select Replace (Convert (Char(10),BeginDate, 111),'/','-') From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=2 And BeginDateRank=1)
			End,																	-- Tier 2 Begin Date
			Case
				When cp.PaymentTypeCode = 'SPE' Then Null
				Else (Select Replace (Convert (Char(10),EndDate, 111),'/','-') From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=2 And EndDateRank=1)
			End,																	-- Tier 2 End Date
			Case
				When cp.PaymentTypeCode = 'SPE' Then Null
				Else (Select AdviceToPayServiceBenefitPercent From #TierList Where ClaimId=CL.ClaimID And PercentageDesc=2 And BeginDateRank=1)
			End,																	-- Tier 2 Benefit Percentage
			Replace (Convert (Char(10),CL.ClaimReceiveDate, 111),'/','-'),			-- Date Claim Received',
			Replace (Convert (Char(10),CSAppr.RowCreateDate, 111),'/','-'),			-- Effective date of the Claim Approval',
			Case
				When CSCurr.ClaimStatusEventCode = 'OP' THEN 'Open'
				When CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode = 'PAYINP' Then 'Open'
				When CSCurr.ClaimStatusEventCode = 'CL' THEN 'Closed'
				When CSCurr.ClaimStatusEventCode = 'NT' THEN 'Notice of Claim'
			End,																	-- Current Claim Status',
			Replace (Convert (Char(10),CLI.LastWorkDate, 111),'/','-'),				-- Last Day Worked',
			Replace (Convert (Char(10),CLI.DisabilityBeginDate, 111),'/','-'),		-- Date of Disability',
			Replace (Convert (Char(10),CLI.DisabilityCertifyEndDate, 111),'/','-'), -- Certified Through (approved through)',
			Replace (Convert (VarChar(10),Coalesce (DateAdd (Day, Case When STD.UserEliminationDayQuantity = 0 Then 0 Else STD.UserEliminationDayQuantity * -1 + 1 End, STD.UserEliminationPeriodEndDate),
													DateAdd (Day, Case When STD.PlanEliminationQuantity = 0 Then 0 Else STD.PlanEliminationQuantity * -1 + 1 End, STD.PlanEliminationPeriodEndDate),
													DateAdd (Day, -1, CLI.DisabilityBeginDate)), 111),'/','-'),												-- Elimination Period Start Date',
			Replace (Convert (Char(10),Coalesce (STD.UserEliminationPeriodEndDate,
												 STD.PlanEliminationPeriodEndDate,
												 DateAdd (Day, -1, CLI.DisabilityBeginDate)), 111),'/','-'),												-- Elimination Period End Date',
			Replace (Convert (Char(10),NPP1.BeginDate, 111),'/','-'),				-- Non payable period begin date',
			Replace (Convert (Char(10),NPP1.EndDate, 111),'/','-'),					-- Non payable period end date',
			Replace (Convert (Char(10),NPP2.BeginDate, 111),'/','-'),				-- Non payable period begin date',
			Replace (Convert (Char(10),NPP2.EndDate, 111),'/','-'),					-- Non payable period end date',
			Replace (Convert (Char(10),NPP3.BeginDate, 111),'/','-'),				-- Non payable period begin date',
			Replace (Convert (Char(10),NPP3.EndDate, 111),'/','-'),					-- Non payable period end date',
			Replace (Convert (Char(10),NPP4.BeginDate, 111),'/','-'),				-- Non payable period begin date',
			Replace (Convert (Char(10),NPP4.EndDate, 111),'/','-'),					-- Non payable period end date',
			Case
				When Exists (Select Top 1 * From DataIOComponentPayee Where mapJobID = CL.mapJobID And ClaimID = CL.ClaimID And ComponentCode In ('RBB','PBB')) Then 'Reduced'
			End,																	-- Reduced Schedule Indicator',
			Case TCS.EarningTypeCode
				When 'H' Then 'Hourly'
				When 'S' Then 'Salary'
			End,																	-- Salary or hourly indicator',
			Case When CSCurr.ClaimStatusReasonCode = 'FUTCLM' Then 'Future' End,	-- Payroll Action needed
			Replace (Convert (Char(10),@RunDate, 111),'/','-'),						-- Feed Run Date'
			CL.ClaimId,																-- Claim Number
			Replace (Convert (Char(10),R8.ProfessionalExperienceDate, 111),'/','-'),			-- Employee Termination Date
			CSCurr.ClaimStatusTypeCode,												-- Claim Status Reason
--			Case
--				When CSCurr.ClaimStatusEventCode = 'CL'  And CSCurr.ClaimStatusTypeCode <> 'PAYINP' Then Replace (Convert (Char(10),CSCurr.RowCreateDate, 111),'/','-')
--			End																		-- Closed Claim Create Date
			Replace (Convert (Char(10),CSCurr.RowCreateDate, 111),'/','-'),																	-- Closed Claim Create Date
			Case
				When CPD.ClaimID Is Not Null Then 'Yes' 
				Else 'No' 
			End,																	-- Workers Comp
			Case  
				When (CLI.PrimaryDiagnosisCode between '630' And '676' or CLI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27')) Then 'Yes'  
				When (CD.PrimaryDiagnosisCode between '630' And '676' or CD.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27','O80','O26.9','O82')) Then 'Yes'
				Else 'No'
			End,																	-- Maternity Claim
			Lv.HoursPerWeekScheduledOffQuantity,									-- Reduced Scheduled Hours
			IsNull (TCS.EmployeeId,EmployeeIdentifier),								-- PulseID
			Case
				When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'Parental'
				When IP.EligibilityGroupLabelCode = '009' Then 'Caregiver'
			End,																	-- Paid Parental or Caregiver 
			Replace (Convert (Char(10),PT.BeginDate, 111),'/','-'),					-- Part_Time_Return_To_Work_Start_Date
			Replace (Convert (Char(10),PT.EndDate, 111),'/','-'),					-- Part_Time_Return_To_Work_End_Date
			Case When IP.EligibilityGroupLabelCode = '004' Then 'Yes' Else 'No' End,-- Executive_Employee
			R8.PayGroupIdentifier,													-- Pay_Group
			R8.PayrollEmployeeIdentifier,											-- File_No
			Replace (Convert (Char(10),DateAdd (dd,1,IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 111),'/','-'),		-- Benefit_Begin_Date
			Case
				When cp.PaymentTypeCode = 'SPE' Then Convert (Varchar,CP.ClaimPaymentAmount -( IsNull (Offset1.ComponentAmount,0.00) + IsNull (Offset2.ComponentAmount,0.00) + IsNull (Deduction1.ComponentAmount,0.00) + IsNull (Deduction2.ComponentAmount,0.00)))
				Else GBen.GrossBenefitAmount 
			End,																	-- Gross_Benefit
			Case
				When cp.PaymentTypeCode = 'SPE' Then  CP.ClaimPaymentAmount -(IsNull (Offset1.ComponentAmount,0.00) + IsNull (Offset2.ComponentAmount,0.00) + IsNull (Deduction1.ComponentAmount,0.00) + IsNull (Deduction2.ComponentAmount,0.00))
				Else GBen.PeriodGrossBenefitAmount
			End,																	-- Gross_Benefit_for_Period
			Offset1.ComponentCode,													-- Offset_Description1
			Offset1.ComponentAmount,												-- Offset_Amount1
			Offset2.ComponentCode,													-- Offset_Description2
			Offset2.ComponentAmount,												-- Offset_Amount2
			Case
				When cp.PaymentTypeCode = 'SPE' Then CP.ClaimPaymentAmount + IsNull (Deduction1.ComponentAmount,0.00) + IsNull (Deduction2.ComponentAmount,0.00)
				Else GBen.PeriodGrossBenefitAmount + IsNull (Offset1.ComponentAmount,0.00) + IsNull (Offset2.ComponentAmount,0.00) + IsNull (Deduction1.ComponentAmount,0.00) + IsNull (Deduction2.ComponentAmount,0.00)
			End,																	-- Net_Payable
			Deduction1.ComponentCode,												-- Deduction_Description1
			Deduction1.ComponentAmount,												-- Deductions_Amount1
			Deduction2.ComponentCode,												-- Deduction_Description2
			Deduction2.ComponentAmount,												-- Deductions_Amount2
			Replace (ME.SSN, '-', '')
		From DataIOClaim CL
		Left Join DataIOClaimPayment CP
			On	CP.mapJobId = CL.mapJobId
			And CP.ClaimId = CL.ClaimID
			And Convert (VarChar,DateAdd (hh,-2,CP.ClaimPaymentRecordCreateTimestamp),112) >= Convert (VarChar,@PaymentBeginDate,112)
			And Convert (VarChar,DateAdd (hh,-2,CP.ClaimPaymentRecordCreateTimestamp),112) <= Convert (VarChar,@PaymentEndDate,112)
--			And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) >= Convert (VarChar,@PaymentBeginDate,112)
--			And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) <= Convert (VarChar,@PaymentEndDate,112)
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Left Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Left Join tcsIndividualInfo TCS
			On	TCS.mapJobId = CL.mapJobId
			And TCS.TaxpayerID = Replace (ME.SSN, '-', '')
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = CL.mapJobId And TaxpayerID = Replace (ME.SSN, '-', ''))
		Left Join (Select
						ESTD.ClaimID,
						E.EventId,
						E.RTWDate,
						E.RTWDateTypeCode,
						E.OpenLeaveIndicatorCode,
						Row_Number () Over (Partition By ESTD.ClaimId Order By Case When E.RTWDateTypeCode = 'C' Then 0 Else 1 End, E.RTWDate Desc) As Latest
					 From DataIOFMLEventSTDClaim ESTD
					 Inner Join #TmpLeaveStatus TLS
						On TLS.EventId = ESTD.EventId
					 Inner Join DataIOFMLEvent E
						On	E.mapJobId = @intJobID
						And E.EventID = ESTD.EventID
					 Where ESTD.mapJobID = @intJobID) Ev
			On	Ev.ClaimID = CL.ClaimID
			And	Latest = 1
		Inner Join DataIOSTDClaimCoverage STD
			On	STD.mapJobId = CL.mapJobId
			And STD.ClaimId = CL.ClaimId
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CSCurr
			On	CSCurr.ClaimID = CL.ClaimID
			And CSCurr.Latest =1
		Left Join (Select	ClaimId,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Asc) As Earliest
					From DataIOClaimStatus
					Where	mapJobID = @intJobID
						And ClaimStatusTypeCode='PAYINP') As CSAppr
			On	CSAppr.ClaimID = CL.ClaimID
			And CSAppr.Earliest=1
		Left Join DataIOClaimPaymentDetail CPD
			On CPD.mapJobId = CL.mapJobId
			And CPD.ClaimID = CL.ClaimID
			And CPD.ComponentCode In ('Wct', 'Wcp', 'Rgr')
		Left Join #NPP NPP1
			On	NPP1.ClaimID = CL.ClaimID
			And NPP1.rn = 1
		Left Join #NPP NPP2
			On	NPP2.ClaimID = CL.ClaimID
			And NPP2.rn = 2
		Left Join #NPP NPP3
			On	NPP3.ClaimID = CL.ClaimID
			And NPP3.rn = 3
		Left Join #NPP NPP4
			On	NPP4.ClaimID = CL.ClaimID
			And NPP4.rn = 4
		Left Join #TmpLeaves Lv
			On	Lv.EventId = Ev.EventId
			And Lv.PeriodID = (Select Max (Lv2.PeriodId) From #TmpLeaves LV2 Where Lv2.EventID = Lv.EventID And Lv2.HoursPerWeekScheduledOffQuantity Is Not Null)
			And Exists (Select Top 1 * From DataIOComponentPayee Where mapJobID = CL.mapJobID And ClaimID = CL.ClaimID And ComponentCode In ('RBB','PBB'))
		Left Join DataIOIndividualPlan IP
			On	IP.mapJobID = CL.mapJobID
			And IP.ClaimID = CL.ClaimID
		Left Join DataIOClaimDiagnosis CD  
			On	CD.mapJobID = CL.mapJobId
			And CD.SourceClaimID = CL.ClaimId
		Left Join #TmpPartTimeRTW PT
			On PT.ClaimId = CL.ClaimId
		Left Join #TmpGross GBen
			On	GBen.ClaimId = CL.ClaimId
			And	GBen.ClaimPaymentId = CP.ClaimPaymentID
		Left Join #TmpOffsets Offset1
			On	OffSet1.ClaimId = CL.ClaimId
			And	OffSet1.ClaimPaymentId = CP.ClaimPaymentID
			And OffSet1.RowNum = 1
		Left Join #TmpOffsets Offset2
			On	OffSet2.ClaimId = CL.ClaimId
			And	OffSet2.ClaimPaymentId = CP.ClaimPaymentID
			And OffSet2.RowNum = 2
		Left Join #TmpDeductions Deduction1
			On	Deduction1.ClaimId = CL.ClaimId
			And	Deduction1.ClaimPaymentId = CP.ClaimPaymentID
			And Deduction1.RowNum = 1
		Left Join #TmpDeductions Deduction2
			On	Deduction2.ClaimId = CL.ClaimId
			And	Deduction2.ClaimPaymentId = CP.ClaimPaymentID
			And Deduction2.RowNum = 2
		Left Join #TmpReopened	Reopened
			On Reopened.ClaimId = CL.ClaimId
		Where	CL.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		LTD Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'LTD Detail Mapping'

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
			Field6,
			Field9,
			Field10,
			Field11,
			Field13,
			Field21,
			Field23,
			Field24,
			Field25,
			Field37,
			Field39,
			Field40,
			Field41,
			Field42,
			Field43,
			Field44,
			Field45,
			Field46,
			Field48,
			Field49,
			Field51,
			Field52 ,
			Field53,
			Field70)
		Select Distinct
			@intJobID,																						-- mapJobID
			@intJobRunLogID,																				-- mapJobRunLogID
			0,																								-- mapDirectionFlag
			@intSystemID,																					-- mapSystemID
			@intClientID,																					-- mapClientID
			'CLM',																							-- mapRecordType
			NULL,																							-- mapActionCode
			NULL,																							-- mapErrorCode
			CL.ClaimId,																						-- KeyField1
			CL.ClaimID,																						-- KeyField2
			Case
				When CLI.DisabilityBeginDate < dateadd (month,-14,@RunDate) Then 'CL'
				When R8.ProfessionalExperienceDate Is Not Null Then 'CL'
				When CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode = 'PAYINP' Then 'OP'
				Else CSCurr.ClaimStatusEventCode
			End,																							-- KeyField3
			R8.OrganizationGroupIdentifier,																	-- Employee ID',
			Me.NameLast,																					-- Last Name',
			Me.NameFirst,																					-- First Name',
			TCS.EmployStatusCode,																			-- Employment Status',
			Replace (Convert (Char(10),DateAdd (dd,1,LTD.UserEliminationPeriodEndDate), 111),'/','-'),		-- LTD Benefit Begin Date',
			Replace (Convert (Char(10),DateAdd (dd,151,LTD.UserEliminationPeriodEndDate), 111),'/','-'),	-- LTD (5 months approved begin date)',
			Replace (Convert (Char(10),DateAdd (dd,183,LTD.UserEliminationPeriodEndDate), 111),'/','-'),	-- LTD 26 weeks Date',
			Case
				When CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode <> 'PAYINP' Then Replace (Convert (Char(10),CPS.BatchCycleDate, 111),'/','-')
			End,																							-- Payment End Date',
			Replace (Convert (Char(10),CL.ClaimReceiveDate, 111),'/','-'),									-- Date Claim Received',
			Case
				When CSCurr.ClaimStatusEventCode = 'OP' THEN 'Open'
				When CSCurr.ClaimStatusEventCode = 'CL' THEN 'Closed'
				When CSCurr.ClaimStatusEventCode = 'NT' THEN 'Notice of Claim'
			End,																							-- Current Claim Status',
			Replace (Convert (Char(10),CLI.LastWorkDate, 111),'/','-'),										-- Last Day Worked',
			Replace (Convert (Char(10),CLI.DisabilityBeginDate, 111),'/','-'),								-- Date of Disability'
			Case
				When Exists (Select Top 1 * From DataIOComponentPayee Where mapJobID = CL.mapJobID And ClaimID = CL.ClaimID And ComponentCode In ('RBB','PBB')) Then 'Reduced'
			End,																							-- Reduced Schedule Indicator',
			'LTD',																							-- Payroll Action Needed
			Replace (Convert (Char(10),@RunDate, 111),'/','-'),												-- Feed Run Date'
			CL.ClaimId,																						-- Claim Number
			Replace (Convert (Char(10),R8.ProfessionalExperienceDate, 111),'/','-'),						-- Employee Termination Date
			CSCurr.ClaimStatusTypeCode,																		-- Claim Status Reason
--			Case
--				When CSCurr.ClaimStatusEventCode = 'CL' Then Replace (Convert (Char(10),CSCurr.RowCreateDate, 111),'/','-')
--			End,																							-- Closed Claim Create Date
			Replace (Convert (Char(10),CSCurr.RowCreateDate, 111),'/','-'),																	-- Closed Claim Create Date
			Case
				When CPD.ClaimID Is Not Null Then 'Yes' 
				Else 'No' 
			End,																							-- Workers Comp
			Case  
				When (CLI.PrimaryDiagnosisCode between '630' And '676' or CLI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27')) Then 'Yes'  
				When (CD.PrimaryDiagnosisCode between '630' And '676' or CD.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27','O80','O26.9','O82')) Then 'Yes'
				Else 'No'
			End,																							-- Maternity Claim
			IsNull (TCS.EmployeeId,EmployeeIdentifier),														-- PulseID
			Case
				When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'Parental'
				When IP.EligibilityGroupLabelCode = '009' Then 'Caregiver'
			End,																							-- Paid Parental or Caregiver 
			Replace (Convert (Char(10),PT.BeginDate, 111),'/','-'),											-- Part_Time_Return_To_Work_Start_Date
			Replace (Convert (Char(10),PT.EndDate, 111),'/','-'),											-- Part_Time_Return_To_Work_End_Date
			Case When IP.EligibilityGroupLabelCode = '004' Then 'Yes' Else 'No' End,						-- Executive_Employee
			Replace (ME.SSN, '-', '')
		From DataIOClaim CL
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Left Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Left Join tcsIndividualInfo TCS
			On	TCS.mapJobId = CL.mapJobId
			And TCS.TaxpayerID = Replace (ME.SSN, '-', '')
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = CL.mapJobId And TaxpayerID = Replace (ME.SSN, '-', ''))
		Inner Join DataIOLTDClaimCoverage LTD
			On	LTD.mapJobId = CL.mapJobId
			And LTD.ClaimId = CL.ClaimId
		Inner Join (Select	ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By ClaimStatusEffectiveDate Desc, RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CSCurr
			On	CSCurr.ClaimID = CL.ClaimID
			And CSCurr.Latest =1
		Left Join	(Select
						ClaimId, 
						Max (BatchCycleDate) As BatchCycleDate
					From DataIOClaimPaymentStatus
					Where mapJobID = @intJobID
					Group By ClaimID) CPS
			On	CPS.ClaimID = Cl.ClaimID
		Left Join DataIOClaimPaymentDetail CPD
			On CPD.mapJobId = CL.mapJobId
			And CPD.ClaimID = CL.ClaimID
			And CPD.ComponentCode In ('Wct', 'Wcp', 'Rgr')
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = CL.mapJobID
			And IP.ClaimID = CL.ClaimID
		Inner Join DataIOClaimDiagnosis CD  
			On	CD.mapJobID = CL.mapJobId
			And CD.SourceClaimID = CL.ClaimId
		Left Join #TmpPartTimeRTW PT
			On PT.ClaimId = CL.ClaimId
		Where	CL.mapJobID = @intJobID
			And CSCurr.ClaimStatusReasonCode <> 'FUTCLM'
			And Not (	CSCurr.ClaimStatusEventCode = 'CL'
					And CSCurr.ClaimStatusTypeCode <> 'PAYINP'
					And CSCurr.ClaimStatusEffectiveDate < @PayPeriodBeginDate)
			And CSCurr.ClaimStatusEventCode <> 'NT'
			And CSCurr.ClaimStatusTypeCode Not In ('RLREV','DECPEN')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		FMLA Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'FMLA Detail Mapping'

		Select 
			EventID,
			Min (BeginDate) As BeginDate,
			Max (EndDate) As EndDate
		Into #TmpRedLeaves
		From DataIOFMLLeave
		Where mapJobID = @intJobID
		And PeriodTypeCode = 'RED'
		And CurrentStatus = 'APPROVED'
		Group By EventID

		Select
			Ev.EventId,
			Min (Cast (Lv.BeginDate As Date)) As BeginDate
		Into #TmpFutureLeaves
		From FMLEventLeavePeriod Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And	Ev.EventId = Lv.fmlevent_EventId
			And	Ev.OpenLeaveIndicatorCode = 'O'
		Where	Lv.mapjobid = @intJobID
			And Cast (Lv.mapJobRunDate As Date) =  Cast (@RunDate As Date)
			And Cast (Lv.BeginDate As Date) > Cast (@RunDate As Date)
		Group By Ev.EventId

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
			Field31,
			Field32,
			Field33,
			Field34,
			Field35,
			Field36,
			Field37,
			Field38,
			Field39,
			Field40,
			Field41,
			Field42,
			Field43,
			Field44)
		Select Distinct
			@intJobID,																-- mapJobID
			@intJobRunLogID,														-- mapJobRunLogID
			0,																		-- mapDirectionFlag
			@intSystemID,															-- mapSystemID
			@intClientID,															-- mapClientID
			'EV',																	-- mapRecordType
			NULL,																	-- mapActionCode
			NULL,																	-- mapErrorCode
			Ev.EventId, 															-- KeyField1
			Ev.EventId, 															-- KeyField2
			Case
--				When R8.ProfessionalExperienceDate Is Not Null Then 'CL'
				When Ev.OpenLeaveIndicatorCode = 'C' And Convert (Varchar,Ev.CreateDate,112) <= 20131216 Then 'CL'
				When CL1.LongDescription Like '%LTD%' And Ev.OpenLeaveIndicatorCode = 'C' Then 'CL'
				When LTD.SSN Is Not Null And Ev.OpenLeaveIndicatorCode = 'C' Then 'CL'
				When Ev.OpenLeaveIndicatorCode = 'C' And STD.ClaimID Is Null And ClosedReasonCode In ('ERROR','CANC','DEN') Then 'CL'
				When Ev.OpenLeaveIndicatorCode = 'C' And ClaimStatusEventCode = 'CL' And (ClaimStatusTypeCode = 'MUERR' or ClosedReasonCode In ('ERROR','CANC','DEN')) Then 'CL'
				When Ev.RTWDate Is Null or EV.RTWDateTypeCode <> 'C' or Ev.OpenLeaveIndicatorCode <> 'C'Then 'OP'
				Else 'CL'
			End,																	-- KeyField3
			R8.OrganizationGroupIdentifier,											-- EEID',
			Emp.LastName,															-- Last Name',
			Emp.FirstName,															-- First Name',
			TCS.EmployStatusCode,													-- Employment Status',
			Lv1.PeriodTypeCode,														-- Leave Type',
			Replace (Convert (Char(10),Ev.RTWDate, 111),'/','-'),					-- Return to work Date',
			Case Ev.RTWDateTypeCode
				When 'C' Then 'Confirmed'
				When 'P' Then 'Projected'
				When 'V' Then 'Verified'
			End,																	-- Return to work Status',
			Lv1.HoursPerWeekScheduledOffQuantity,									-- Reduced Scheduled Hours Indicator',
			Ev.LastWorkDate,														-- Last Day Worked',
			Replace (Convert (Char(10),LvAE.CreateDate,111),'/','-'),				-- Date of the Approval Decision',
			Replace (Convert (Char(10),Ev.RequestDate,111),'/','-'),				-- Leave Requested Date',
			Case EV.OpenLeaveIndicatorCode
				When 'O' Then 'Open'
				When 'C' Then 'Closed'
				Else Ev.OpenLeaveIndicatorCode
			End,																	-- Leave Status',
			LvAE.BeginDate,															-- FMLA Initial Start Date',
			LvAppr.BeginDate,														-- FMLA new period Start Date if there is a gap in approved period',
			LvAL.EndDate,															-- FMLA Approved Through Date for a period',
			Lv1.BeginDate,															-- Start Date for each leave period',
			Lv1.EndDate,															-- End Date for each leave period',
			Lv1.CurrentStatus,														-- Leave Period Status',
			Lv2.BeginDate,															-- Start Date for each leave period',
			Lv2.EndDate,															-- End Date for each leave period',
			Lv2.CurrentStatus,														-- Leave Period Status',
			Lv3.BeginDate,															-- Start Date for each leave period',
			Lv3.EndDate,															-- End Date for each leave period',
			Lv3.CurrentStatus,														-- Leave Period Status',
			Lv4.BeginDate,															-- Start Date for each leave period',
			Lv4.EndDate,															-- End Date for each leave period',
			Lv4.CurrentStatus,														-- Leave Period Status',
			Case TCS.EarningTypeCode
				When 'H' Then 'Hourly'
				When 'S' Then 'Salary'
			End,																	-- Salary or hourly indicator',
			'',																		-- Payroll Action needed',
			Replace (Convert (Char(10),@RunDate, 111),'/','-'),						-- Run Date Date',
			Ev.EventId,																-- Leave Number
			Replace (Convert (Char(10),R8.ProfessionalExperienceDate, 111),'/','-'),			-- Employee Termination Date
			Case
				When RSN.ShortDescription = 'EXTENDED PERSONAL'  And CL1.LongDescription Is Not Null Then LTrim (IsNull (CL1.LongDescription + ' ','') + 'Personal')
				Else CL1.LongDescription
			End,
			Case
				When RSN.ShortDescription = 'EXTENDED PERSONAL'  And CL2.LongDescription Is Not Null Then LTrim (IsNull (CL2.LongDescription + ' ','') + 'Personal')
				Else CL2.LongDescription
			End,
			Case
				When RSN.ShortDescription = 'EXTENDED PERSONAL'  And CL3.LongDescription Is Not Null Then LTrim (IsNull (CL3.LongDescription + ' ','') + 'Personal')
				Else CL3.LongDescription
			End,
			Case
				When RSN.ShortDescription = 'EXTENDED PERSONAL'  And CL4.LongDescription Is Not Null Then LTrim (IsNull (CL4.LongDescription + ' ','') + 'Personal')
				Else CL4.LongDescription
			End,
			Case
				When RSN.ShortDescription = 'EXTENDED PERSONAL'  And CL1.LongDescription Is Not Null Then LTrim (IsNull (CL1.LongDescription + ' ','') + 'Personal')
				Else CL1.LongDescription
			End,
--			CL1.LongDescription,													-- Classification
--			CL2.LongDescription,													-- Classification
--			CL3.LongDescription,													-- Classification
--			CL4.LongDescription,													-- Classification
--			CL1.LongDescription,													-- Most Recent Classification
			IsNull (TCS.EmployeeId,EmployeeIdentifier),								-- PulseID
			Null,																	-- Paid Parental or Caregiver Indicator
			EMat.EventId,
			Case When RSN.ReportDescription In ('MATERNITY','NEWBORN/MOTHER','PREGNANCY-RELATED') Then 'Yes' Else 'No' End,	-- Maternity Indicator
			Replace (Convert (Char(10),RL.BeginDate, 111),'/','-'),					-- Reduced Start Date
			Replace (Convert (Char(10),RL.EndDate, 111),'/','-'),					-- Reduced End Date
			Replace (Convert (Char(10),FL.BeginDate, 111),'/','-')					-- Future Leave start date
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaves Lv1
			On	Lv1.EventId = Ev.EventId
			And Lv1.Latest = 1
		Left Join #TmpLeaves Lv2
			On	Lv2.EventId = Ev.EventId
			And Lv2.Latest = 2
		Left Join #TmpLeaves Lv3
			On	Lv3.EventId = Ev.EventId
			And Lv3.Latest = 3
		Left Join #TmpLeaves Lv4
			On	Lv4.EventId = Ev.EventId
			And Lv4.Latest = 4
		Left Join #TmpLeaves LvAE
			On	LvAE.EventId = Ev.EventId
			And LvAE.ApprovedEarliest= 1
		Left Join #TmpLeaves LvAL
			On	LvAL.EventId = Ev.EventId
			And LvAL.ApprovedLatest= 1
		Left Join #TmpApprovedLeaves LvAppr
			On	LvAppr.EventId = Ev.EventId
			And LvAppr.Latest = 1
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Left Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Join (Select TaxPayerId, Max (EmployeeId) As EmployeeId, Max (EmployStatusCode) As EmployStatusCode, Max (EarningTypeCode) As EarningTypeCode From tcsIndividualInfo Where mapJobId = @intJobID Group By TaxPayerId) TCS
			On	TCS.TaxpayerID = Emp.TaxPayerId
		Left Outer Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.mapjobid = @intJobID
			And CS.ClaimID = STD.ClaimID
			And Convert(VarChar, CS.BeginRowDate,112)<= @RunDate
			And Convert(VarChar, CS.EndRowDate,112)>= @RunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate) From DataIOClaimStatus CS2
									Where CS2.mapjobid = @intJobID
									And CS2.ClaimID = CS.ClaimID
									And Convert(VarChar, CS2.BeginRowDate,112)<= @RunDate
									And Convert(VarChar, CS2.EndRowDate,112)>= @RunDate)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = LvAl.ClassificationID
		Left Outer Join DataIOFMLRefLeaveClassification CL1
			On	CL1.mapJobId = Ev.mapJobId
			And CL1.ClassificationID = Lv1.ClassificationID
		Left Outer Join DataIOFMLRefLeaveClassification CL2
			On	CL2.mapJobId = Ev.mapJobId
			And CL2.ClassificationID = Lv2.ClassificationID
		Left Outer Join DataIOFMLRefLeaveClassification CL3
			On	CL3.mapJobId = Ev.mapJobId
			And CL3.ClassificationID = Lv3.ClassificationID
		Left Outer Join DataIOFMLRefLeaveClassification CL4
			On	CL4.mapJobId = Ev.mapJobId
			And CL4.ClassificationID = Lv4.ClassificationID
		Left Join (Select mapJobId, EmployeePartyId, LastWorkDate, Max (EventId) As EventId From DataIOFMLEvent 
					Where ReasonForLeaveID In (33,9865)
					Group By mapJobId, EmployeePartyId, LastWorkDate) EMat
			On EMat.mapJobID = Ev.mapJobID
			And EMat.EmployeePartyID = Ev.EmployeePartyID
			And EMat.LastWorkDate = Ev.LastWorkDate
			And Ev.ReasonForLeaveID In (34,9866)
/*
		Left Join DataIOFMLEventProtectionEligibility PE
			On PE.mapJobID = Ev.mapJobID
			And PE.EventID = Ev.EventID
			And PE.EligibilityIndicatorCode	= 'Y'
			And PE.ProtectionTypeID In (5,6,7,8,9)
*/
		Left Join #TmpLTDClaims LTD
			On LTD.SSN = Emp.TaxPayerID
			And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7
		Left Join DataIOGenericFMLA D
			On D.mapJobId = Ev.mapJobId
			And D.mapRecordType = 'CLM'
			And D.Field70 = Emp.TaxpayerId
			And D.Field39 = 'LTD'
		Left Join #TmpRedLeaves RL
			On RL.EventID = Ev.EventID
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Outer Join #TmpFutureLeaves FL
			On FL.EventId = Ev.EventId
		Where	Ev.mapJobID = @intJobID
			And (   STD.EventID Is Null
				 or (    CS.ClaimStatusEventCode = 'CL'
					 And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And Not (	 CL.LongDescription = ''
					 And EV.OpenLeaveIndicatorCode = 'C'
					 And Convert (VarChar,Cast (LvAE.BeginDate As Datetime),112) < '20141031')
			And Emp.FirstName <> 'Test'
			And Not (LTD.SSN Is Null And CL1.LongDescription Like '%LTD%')

			And D.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		LTD Dates Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'LTD Dates Detail Mapping'

		Select
			CL.ClaimId,
			CL.SubscriberID,
			CLI.LastWorkDate,
			CLI.DisabilityBeginDate
		Into #TMPSTDClaims
		From DataIOClaim CL
		Left Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Where	CL.mapJobID = @intJobID
			And CL.AdminAreaCode In ('SIS','STD')

		Select
			CD.ClaimID,
			Sum (DateDiff (dd,BeginDate,EndDate)+1) As LengthDays
		Into #TMPNPPDays
		From DataIOClaimPaymentDetail CD
		Inner Join DataIOClaim CL
			On	CL.ClaimID = CD.ClaimID
			And CL.mapJobID = CD.mapJobID
		Where	CD.mapJobID = @intJobID
			And CD.ComponentCode = 'NPP'
		Group By CD.ClaimID	

		Select CPD.ClaimID,
				Min (CPD.BeginDate) As BeginDate,
				Max (CPD.EndDate) As EndDate
		Into #TmpState
		From DataIOClaimPaymentDetail CPD
		Inner Join basComponentRefTable CRef
			On	CPD.ComponentCode = CRef.ComponentCode
			And CPD.mapJobID = CRef.mapJobID
		Where
				CPD.mapJobID = @intJobID
			And CRef.ComponentCategoryCode = 'OFF'
			And CPD.ComponentCode In ('EST','SD','ESTSD','WC','ESTWC')
		Group By CPD.ClaimID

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
			Field9)
		Select Distinct
			@intJobID,																																												-- mapJobID
			@intJobRunLogID,																																										-- mapJobRunLogID
			0,																																														-- mapDirectionFlag
			@intSystemID,																																											-- mapSystemID
			@intClientID,																																											-- mapClientID
			'LTD',																																													-- mapRecordType
			NULL,																																													-- mapActionCode
			NULL,																																													-- mapErrorCode
			CL.ClaimId,																																												-- KeyField1
			CL.ClaimID,																																												-- KeyField2
			CL.ClaimID,																																												-- KeyField3
			RTrim (Me.NameFirst) + ' ' + RTrim (Me.NameLast),																																		-- EmployeeName
			Replace (Convert (Varchar,CLSTD.DisabilityBeginDate,111),'/','-'),																														-- FirstDaySTD
			Replace (Convert (Varchar,Cast (LvStart.BeginDate As Date),111),'/','-'),																												-- FirstDayFMLA
			Replace (Convert (Varchar,dbo.mapMinDate (State.BeginDate,State2.BeginDate),111),'/','-'),																								-- FirstDayStateLeave
			Replace (Convert (Varchar,Cast (LvEnd.EndDate As Date),111),'/','-'),																													-- LastDayFMLA
			Replace (Convert (Varchar,dbo.mapMaxDate (State.EndDate,State2.EndDate),111),'/','-'),																									-- LastDayStateLeave
			Replace (Convert (Varchar,IsNull (STD.UserMaximumDurationDate,STD.PlanMaximumDurationDate),111),'/','-'),																				-- LastDaySTD
			Replace (Convert (VarChar(10),IsNull (DateAdd (Day, 1,LTDC.UserEliminationPeriodEndDate), DateAdd (Day, 1, LTDC.PlanEliminationPeriodEndDate)), 111),'/','-'),							-- FirstDayLTD
			Replace (Convert (Varchar,DateAdd (dd,364 + IsNull (LTDNPP.LengthDays,0) + IsNull (STDNPP.LengthDays,0),IsNull (CLSTD.DisabilityBeginDate,CLI.DisabilityBeginDate)),111),'/','-')		-- OneYearAnniversary
		From DataIOClaim CL
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CSCurr
			On	CSCurr.ClaimID = CL.ClaimID
			And CSCurr.Latest =1
		Left Join #TMPSTDClaims CLSTD
			On	CLSTD.SubScriberId = Cl.SubscriberID
			And Abs (DateDiff (dd,CLSTD.LastWorkDate,CLI.LastWorkDate)) <= 7
			And CLSTD.DisabilityBeginDate = (Select max (CLSTD2.DisabilityBeginDate)
										From #TMPSTDClaims CLSTD2
										Where	CLSTD2.SubScriberId = Cl.SubscriberID
											And Abs (DateDiff (dd,CLSTD2.LastWorkDate,CLI.LastWorkDate)) <= 7)
		Left Join DataIOSTDClaimCoverage STD          
			On	CL.SubscriberID = STD.SubscriberID          
			And CLSTD.ClaimID = STD.ClaimID          
			And CL.mapJobID = STD.mapJobID 
		Left Join DataIOFMLEventSTDClaim ESTD
			On	ESTD.mapJobId = CL.mapJobId
			And	ESTD.ClaimID = CLSTD.ClaimID        
		Left Join #TMPNPPDays LTDNPP
			On	LTDNPP.ClaimID = CL.ClaimID
		Left Join #TMPNPPDays STDNPP
			On	STDNPP.ClaimID = CLSTD.ClaimID
		Left Join DataIOFMLLeave LvStart
			On	LvStart.mapJobID = Cl.mapJobID
			And LvStart.EventID = ESTD.EventID
			And	LvStart.PeriodID = (Select Min (Lv2.PeriodID) From DataIOFMLLeave Lv2 Where Lv2.mapJobID = LvStart.mapJobID And Lv2.EventID = LvStart.EventID And Lv2.CurrentStatus = 'Approved')
		Left Join DataIOFMLLeave LvEnd
			On	LvEnd.mapJobID = Cl.mapJobID
			And LvEnd.EventID = ESTD.EventID
			And	LvEnd.PeriodID = (Select Max (Lv2.PeriodID) From DataIOFMLLeave Lv2 Where Lv2.mapJobID = LvEnd.mapJobID And Lv2.EventID = LvEnd.EventID And Lv2.CurrentStatus = 'Approved')
		Left Join #TmpState State
			On State.ClaimID = CLSTD.ClaimID
		Left Join #TmpState State2
			On State2.ClaimID = CL.ClaimID
		Left Outer Join DataIOLTDClaimCoverage LTDC
			On	LTDC.mapJobId = Cl.mapJobId
			And LTDC.ClaimId = Cl.ClaimID
		Where	CL.mapJobID = @intJobID
			And CL.AdminAreaCode = 'LTD'
			And (   CSCurr.ClaimStatusEventCode = 'CL' And CSCurr.ClaimStatusTypeCode = 'PAYINP'
				 or CSCurr.ClaimStatusEventCode = 'OP')
			And (LVStart.EventId Is Not Null or (Select Count (*) From DataIOFMLEventSTDClaim ESTD2 Where ESTD2.mapJobId = CL.mapJobId And ESTD2.ClaimID = CLSTD.ClaimID) <=1)
			And DateAdd (dd,IsNull (LTDNPP.LengthDays,0) + IsNull (STDNPP.LengthDays,0),IsNull (CLSTD.DisabilityBeginDate,CLI.DisabilityBeginDate)) < dateadd (month,-10,@RunDate) 
--			And (   DateAdd (dd,IsNull (LTDNPP.LengthDays,0) + IsNull (STDNPP.LengthDays,0),CLSTD.DisabilityBeginDate) < dateadd (month,-10,@RunDate) 
--				 or clstd.claimid Is Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		--Get the SP Name From the SysObjects Table
		Set @varStoredProc = OBJECT_NAME(@@PROCID)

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

Exec DBA.STAGETODBO
Go