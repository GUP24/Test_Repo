Create Procedure stage.sp_TCS_JobLogic_Unum_Payroll_WeeklyV2 (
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
	Purpose : This Proc will run job-specific logic for Unum Group Payroll

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Ray Shannon 02-March-2017

	History :

	Notes : (Copy of sp_TCS_JobLogic_Unum_Payroll_Weekly)

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @RowCount int

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate VarChar (8)
	Declare @key varchar(30)
	Declare @intArchiveLoadLogID int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 20015
	Set @intJobID = 1766
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/

	Begin Try
		Set @varStoredProc = object_name(@@procid)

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
			Set @runDate = Convert (VarChar(8),GetDate(),112)
		End
		Else
		Begin
			Set @runDate = Convert (VarChar(8),Cast (@vcRegValue As DateTime),112)
		End

		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + @RunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Get Last Load Loag Id
		*************************************************************************/
		Set @varLogMsg = 'Get Last Load Loag Id'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT

		Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intArchiveLoadLogID As Varchar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create #CompleteDates
		*************************************************************************/
		Set @varLogMsg = 'Create #CompleteDates'

		Declare @OriginalIndex int = 1
		Declare @OriginalMaxInt int = 520
		Declare @OriginalIndexBeginDate datetime
		Declare @OriginalIndexEndDate datetime

		Create Table #CompleteDates
		(
			DateID int identity(1,1),
			BeginDate datetime,
			EndDate datetime
		)

		Select @OriginalIndexEndDate = dateadd(day,14 ,DATEADD(DAY, -3, @runDate))
		Select @OriginalIndexBeginDate = DATEADD(DAY, -6, @OriginalIndexEndDate)

		While (@OriginalIndex <= @OriginalMaxInt)
		Begin
			Insert Into #CompleteDates
			Select	@OriginalIndexBeginDate,
					@OriginalIndexEndDate

			Select @OriginalIndexBeginDate = dateadd(dd,-7,@OriginalIndexBeginDate)
			Select @OriginalIndexEndDate = dateadd(dd,-7,@OriginalIndexEndDate)

			Select @OriginalIndex = @OriginalIndex + 1
		End

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Get Employee Ids
		*************************************************************************/
		Set @varLogMsg = 'Get Employee Ids'

		Select Distinct
			EmployeeTaxpayerID,
			EmployeeID
		Into #TmpEmpID
		From ArchiveUnumTCSDemoHistory
		Where mapArchiveIsCurrent = 1
			And CustomerNumber = (Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build #TmpCLD
		*************************************************************************/
		Set @varLogMsg = 'Build #TmpCLD'

		Create Table #TmpCLD (
			IdentityID int identity(1,1),
			ClaimID int,
			ClaimPaymentID int,
			ExtractDate varchar(10),
			BeginDate varchar(10),
			EndDate varchar(10),
			NonPayablePeriodBeginDate varchar(10),
			NonPayablePeriodEndDate varchar(10),
			PerAmount decimal(15,2),
			GrossWeeklyBenefit decimal(15,2))

		Insert Into #TmpCLD
		Select Distinct
			C.ClaimID,
			CP.ClaimPaymentID,
			Convert(VarChar(10),
			Cast(CP.ExtractDate as DATE),112) AS EXTRACTDATE,
			Convert(VarChar(10),
			Case
				When COMPRef.ComponentCode in ('OVPR') Then CP.PaymentPeriodBeginDate
				Else CPD.BeginDate
			End,112) as BeginDATE,
			Convert(VarChar(10),
			Case
				When COMPRef.ComponentCode in ('OVPR') Then CP.PaymentPeriodEndDate
				Else CPD.EndDate
			End,112) AS EndDATE,
			Convert(varchar(10),Case When COMPRef.ComponentCode in ('NPP') And CP.PaymentPeriodBeginDate <= CPD.BeginDate And CP.PaymentPeriodEndDate >= CPD.EndDate Then Convert(varchar(10),CPD.BeginDate,112) End),		--NonPayablePeriodBeginDate
			Convert(varchar(10),Case When COMPRef.ComponentCode in ('NPP') And CP.PaymentPeriodBeginDate <= CPD.BeginDate And CP.PaymentPeriodEndDate >= CPD.EndDate Then Convert(varchar(10),CPD.EndDate,112) End),		--NonPayablePeriodEndDate
			Case
				When COMPRef.ComponentCode in ('OVPR') Then CPD.ComponentAmount
				When COMPRef.ComponentCategoryCode in ('OFF','RED') And CP.PaymentPeriodBeginDate <= CPD.BeginDate And CP.PaymentPeriodEndDate >= CPD.EndDate Then CPD.ComponentAmount
				Else 0
			End,						 -- PerAmount
			Case 
				When COMPRef.ComponentCategoryCode='BEN' And CP.PaymentPeriodBeginDate <= CPD.BeginDate And CP.PaymentPeriodEndDate >= CPD.EndDate Then CPD.ComponentAmount
				Else 0
			End						--GrossWeeklyBenefit
		From DataIOClaimPayment CP
		Inner Join DataIOClaim C
			On	CP.ClaimID = C.ClaimID
			And CP.SubscriberID = C.SubscriberID
			And CP.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	CP.SubscriberID = ME.SubscriberID
			And CP.mapJobID = ME.mapJobID
		Inner Join DataIOIndividualAgreement IA
			On	C.SubscriberID = IA.SubscriberID
			And C.ClaimID = IA.ClaimID
			And C.mapJobID = IA.mapJobID
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOClaimPaymentDetail CPD
			ON	CP.SubscriberID = CPD.SubscriberID
			And CP.ClaimID = CPD.ClaimID
			And CP.ClaimPaymentID = CPD.ClaimPaymentID
			And CP.mapJobID = CPD.mapJobID
		Inner Join basComponentRefTable COMPRef
			ON	CPD.ComponentCode = COMPRef.ComponentCode
			And CPD.mapJobID = COMPRef .mapJobID
		Left Join DataIOIndividualPlan IP
			On	IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Where	CP.mapJobID = @intJobID
			And CP.ServiceTypeCode in ('PYL')
			And CP.ClaimPaymentAmount <> 0
			And IA.PolicyId in ( '00599955')
			And IA.PayGroupID = '004'
		Order BY C.ClaimID, BeginDate asc

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create #tmpCLDPart2
		*************************************************************************/
		Set @varLogMsg = 'Create #tmpCLDPart2'

		Create Table #tmpCLDPart2 (
			IdentityID int identity(1,1),
			ClaimID int,
			ClaimPaymentID int,
			Per bit,
			OriginalPerIdentityID int,
			ExtractDate varchar(10),
			BeginDate varchar(10),
			EndDate varchar(10),
			NonPayablePeriodBeginDate varchar(10),
			NonPayablePeriodEndDate varchar(10),
			PerAmount decimal(15,2),
			GrossWeeklyBenefit decimal(15,2))

		Insert Into #tmpCLDPart2
		Select
			ClaimID,
			ClaimPaymentID,
			Convert(bit,1) as Per,
			Null as OriginalPerIdentityID,
			ExtractDate,
			BeginDate,
			EndDate,
			NonPayablePeriodBeginDate,
			NonPayablePeriodEndDate,
			Convert(decimal(15,2),sum(PerAmount)) as PerAmount,
			Convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
		From #TmpCLD
		Where	NonPayablePeriodBeginDate is not Null
			And PerAmount != 0
		Group By ClaimID,
				ClaimPaymentID,
				ExtractDate,
				BeginDate,
				EndDate,
				NonPayablePeriodBeginDate,
				NonPayablePeriodEndDate
		Having Sum(PerAmount) != 0
		Order By
			ClaimID,
			BeginDate Asc

		Set @RowCount = @@RowCount

		Insert Into #tmpCLDPart2
		Select
			ClaimID,
			ClaimPaymentID,
			0 as Per,
			Null as OriginalPerIdentityID,
			ExtractDate,
			BeginDate,
			EndDate,
			NonPayablePeriodBeginDate,
			NonPayablePeriodEndDate,
			Convert(decimal(15,2),sum(PerAmount)) as PerAmount,
			Convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
		From #TmpCLD
		Where	NonPayablePeriodBeginDate is not Null
			And GrossWeeklyBenefit != 0
		Group By
			ClaimID,
			ClaimPaymentID,
			ExtractDate,
			BeginDate,
			EndDate,
			NonPayablePeriodBeginDate,
			NonPayablePeriodEndDate
		Having sum(PerAmount) = 0
		Order By
			ClaimID,
			ClaimPaymentID,
			BeginDate Asc

		Set @RowCount = @RowCount + @@RowCount

		Insert Into #tmpCLDPart2
		Select ClaimID,
			ClaimPaymentID,
			1 as Per,
			Null as OriginalPerIdentityID,
			ExtractDate,
			BeginDate,
			EndDate,
			Convert(varchar(10),Null) as NonPayablePeriodBeginDate,
			Convert(varchar(10),Null) as NonPayablePeriodEndDate,
			Convert(decimal(15,2),sum(PerAmount)) as PerAmount,
			Convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
		From #tmpCLD
		Where not exists (Select *
							From #tmpCLDPart2
							Where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
							And #tmpCLDPart2.ClaimPaymentID = #tmpCLD.ClaimPaymentID
							And #tmpCLDPart2.Per = 1)
			And PerAmount != 0
		Group By
			ClaimID,
			ClaimPaymentID,
			ExtractDate,
			BeginDate,
			EndDate
		Having sum(PerAmount) != 0

		Set @RowCount = @RowCount + @@RowCount

		Insert Into #tmpCLDPart2
		Select
			ClaimID,
			ClaimPaymentID,
			0 as Per,
			Null as OriginalPerIdentityID,
			ExtractDate,
			BeginDate,
			EndDate,
			Convert(varchar(10),Null) as NonPayablePeriodBeginDate,
			Convert(varchar(10),Null) as NonPayablePeriodEndDate,
			Convert(decimal(15,2),sum(PerAmount)) as PerAmount,
			Convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
		From #tmpCLD
		Where Not Exists (	Select *
							From #tmpCLDPart2
							Where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
							And #tmpCLDPart2.ClaimPaymentID = #tmpCLD.ClaimPaymentID
							And #tmpCLDPart2.Per = 0)
			And GrossWeeklyBenefit != 0
		Group By
			ClaimID,
			ClaimPaymentID,
			ExtractDate,
			BeginDate,
			EndDate
		Having sum(PerAmount) = 0

		Set @RowCount = @RowCount + @@RowCount

		Update #tmpCLDPart2
			Set OriginalPerIdentityID = #TmpCLD.IdentityID
		From #TmpCLD
		Where	#TmpCLD.ClaimID = #tmpCLDPart2.ClaimID
			And #tmpCLD.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			And #TmpCLD.BeginDate = #tmpCLDPart2.BeginDate
			And #TmpCLD.EndDate = #tmpCLDPart2.EndDate
			And #TmpCLD.PerAmount != 0
			And #tmpCLDPart2.Per = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create Dates table
		*************************************************************************/
		Set @varLogMsg = 'Create Dates table'

		Create Table #Dates
		(
			ClaimID int,
			ClaimPaymentID int,
			Per bit,
			OriginalPerIdentityID int,
			WeekNumber int,
			BeginDate date,
			EndDate date,
			NonPayableBeginDate date,
			NonPayableEndDate date,
			DaysInIndexWeek int,
			NonPayableDaysInIndexWeek int,
			TotalDays int,
			PerAmount decimal(15,2),
			GrossWeeklyBenefit decimal(15,2)
		)


		Declare ClaimIDCur Cursor For
		Select Distinct
			ClaimID,
			ClaimPaymentID,
			Per,
			OriginalPerIdentityID,
			BeginDate,
			EndDate,
			PerAmount,
			GrossWeeklyBenefit
		From #tmpCLDPart2

		Declare @ClaimID int
		Declare @ClaimPaymentID int
		Declare @BeginDate Date
		Declare @EndDate Date
		Declare @PerAmount decimal(15,2)
		Declare @GrossWeeklyBenefit decimal(15,2)
		Declare @Per bit
		Declare @OriginalPerIdentityID int
		Declare @RangeBeginDate date
		Declare @RangeEndDate date
		Declare @IndexBeginDate date
		Declare @IndexEndDate date
		Declare @CalcBeginDate date
		Declare @CalcEndDate date


		Open ClaimIDCur
		Fetch Next From ClaimIDCur
		Into @ClaimID,
			@ClaimPaymentID,
			@Per,
			@OriginalPerIdentityID,
			@BeginDate,
			@EndDate,
			@PerAmount,
			@GrossWeeklyBenefit



		While(@@FETCH_STATUS = 0)
		Begin
			Select @RangeBeginDate = Convert(VarChar(10),@BeginDate ,112)
			Select @RangeEndDate = Convert(VarChar(10),@EndDate,112)
			Select @IndexBeginDate = Convert(VarChar(10),@BeginDate,112)
			Select @IndexEndDate = Convert(VarChar(10),@EndDate,112)

			Declare @MaxInt int = datediff(ww,@RangeBeginDate, @RangeEndDate) + 1
			Declare @Index int = @MaxInt

			While (@Index >= 1)
			Begin

				Select	@CalcBeginDate = Case
											When @Index = 1 Then @RangeBeginDate -- start Date of Payment
											When @Index = @MaxInt And DATEPART(DW, @RangeEndDate) = 1 Then @RangeEndDate
											When @Index = @MaxInt And DATEPART(DW, @RangeEndDate) <> 1 Then DATEADD(wk, DATEDIFF(wk, 7, @RangeEndDate), 6)
											Else dateAdd(day,-7,@IndexBeginDate)
										End,
						@CalcEndDate =	Case
											When @Index = @MaxInt Then @RangeEndDate -- End Date of Payment
											Else dateAdd(day,-1,@IndexBeginDate)
										End,
						@IndexBeginDate = @CalcBeginDate,
						@IndexEndDate = @CalcEndDate

				Insert Into #Dates
				Select
					@ClaimID,
					@ClaimPaymentID,
					@Per,
					@OriginalPerIdentityID,
					@Index,
					@CalcBeginDate,
					@CalcEndDate,
					Null as NonPayableBeginDate,
					Null as NonPayableEndDate,
					0 as DaysInIndexWeek,
					0 as NonPayableDaysInIndexWeek,
					0 as TotalDays,
					@PerAmount,
					@GrossWeeklyBenefit

				Select @Index = @Index - 1

			End

			Update D
				Set NonPayableBeginDate = CLD.NonPayablePeriodBeginDate,
					NonPayableEndDate = D.EndDate
			From #Dates D
			Inner Join #tmpCLD CLD
				On	CLD.ClaimID = D.ClaimID
				And CLD.ClaimPaymentID = D.ClaimPaymentID
				And CLD.NonPayablePeriodBeginDate is not Null
				And CLD.NonPayablePeriodBeginDate >= D.BeginDate
				And CLD.NonPayablePeriodBeginDate <= D.EndDate
				And CLD.NonPayablePeriodEndDate > D.EndDate

			Update D
				Set NonPayableBeginDate = D.BeginDate,
					NonPayableEndDate = CLD.NonPayablePeriodEndDate
			From #Dates D
			Inner Join #tmpCLD CLD
				On	CLD.ClaimID = D.ClaimID
				And CLD.ClaimPaymentID = D.ClaimPaymentID
				And CLD.NonPayablePeriodBeginDate is not Null
				And CLD.NonPayablePeriodBeginDate < D.BeginDate
				And CLD.NonPayablePeriodEndDate <= D.EndDate
				And CLD.NonPayablePeriodEndDate >= D.BeginDate

			Update D
				Set NonPayableBeginDate = D.BeginDate,
					NonPayableEndDate = D.EndDate
			From #Dates D
			Inner Join #tmpCLD CLD
				On	CLD.ClaimID = D.ClaimID
				And CLD.ClaimPaymentID = D.ClaimPaymentID
				And CLD.NonPayablePeriodBeginDate is not Null
				And CLD.NonPayablePeriodBeginDate < D.BeginDate
				And CLD.NonPayablePeriodEndDate > D.EndDate

			Update D
				Set NonPayableBeginDate = CLD.NonPayablePeriodBeginDate,
					NonPayableEndDate = CLD.NonPayablePeriodEndDate
			From #Dates D
			Inner Join #tmpCLD CLD
				On	CLD.ClaimID = D.ClaimID
				And CLD.ClaimPaymentID = D.ClaimPaymentID
				And CLD.NonPayablePeriodBeginDate is not Null
				And CLD.NonPayablePeriodBeginDate >= D.BeginDate
				And CLD.NonPayablePeriodEndDate <= D.EndDate

			Update #Dates
				Set NonPayableDaysInIndexWeek = (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) -(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) - (Case When DATENAME(dw, NonPayableBeginDate) = 'Sunday' Then 1 Else 0 End) -(Case When DATENAME(dw, NonPayableEndDate) = 'Saturday' Then 1 Else 0 End)
			Where NonPayableBeginDate Is Not Null


			Fetch Next From ClaimIDCur Into @ClaimID, @ClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, @PerAmount, @GrossWeeklyBenefit
		End

		Close ClaimIDCur
		Deallocate ClaimIDCur


		Update #Dates
			Set DaysInIndexWeek = (DATEDIFF(dd, BeginDate, EndDate) + 1) -(DATEDIFF(wk, BeginDate, EndDate) * 2) -(Case When DATENAME(dw, BeginDate) = 'Sunday' Then 1 Else 0 End) -(Case When DATENAME(dw, EndDate) = 'Saturday' Then 1 Else 0 End)


		Update #Dates
			Set DaysInIndexWeek = DaysInIndexWeek - NonPayableDaysInIndexWeek

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create ClaimIDsWithTotalDays
		*************************************************************************/
		Set @varLogMsg = 'Create ClaimIDsWithTotalDays'

		Create Table #ClaimIDsWithTotalDays	(
			ClaimID int,
			ClaimPaymentID int,
			Per bit,
			GrossWeeklyBenefit decimal(15,2),
			PerAmount decimal(15,2),
			OriginalPerIdentityID int,
			TotalDays int)

		Insert Into #ClaimIDsWithTotalDays
		Select	ClaimID,
				ClaimPaymentID,
				Per,
				GrossWeeklyBenefit,
				PerAmount,
				OriginalPerIdentityID,
				sum(DaysInIndexWeek)
		From #Dates
		group by
			ClaimID,
			ClaimPaymentID,
			Per,
			GrossWeeklyBenefit,
			PerAmount,
			OriginalPerIdentityID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update D
			Set TotalDays = CD.TotalDays
		From #Dates D
		Inner Join #ClaimIDsWithTotalDays CD
			On	D.ClaimID = CD.ClaimID
			And D.ClaimPaymentID = CD.ClaimPaymentID
			And D.Per = CD.Per
			And D.GrossWeeklyBenefit = CD.GrossWeeklyBenefit
			And D.PerAmount = CD.PerAmount
			And IsNull(D.OriginalPerIdentityID,-1) = IsNull(CD.OriginalPerIdentityID,-1)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create ClaimsWithAmounts
		*************************************************************************/
		Set @varLogMsg = 'Create ClaimsWithAmounts'

		Create Table #ClaimsWithAmounts (
			ClaimID int,
			ClaimPaymentID int,
			WeekNumber int,
			Per bit,
			OriginalPerIdentityID int,
			BeginDate date,
			EndDate date,
			OriginalPerAmount decimal(15,2),
			OriginalGrossWeeklyBenefit decimal(15,2),
			AllocatedPerAmount decimal(15,2),
			AllocatedGrossWeeklyBenefit decimal(15,2))

		Insert Into #ClaimsWithAmounts
		Select	CLD.ClaimID,
				CLD.ClaimPaymentID,
				CLD.WeekNumber,
				Per,
				CLD.OriginalPerIdentityID,
				CLD.BeginDate,
				CLD.EndDate,
				CLD.PerAmount,
				CLD.GrossWeeklyBenefit,
				Convert(decimal(15,2),CLD.PerAmount * DaysInIndexWeek / TotalDays),
				Convert(decimal(15,2),CLD.GrossWeeklyBenefit * DaysInIndexWeek / TotalDays)
		From DataIOClaimPayment CP
		Inner Join #Dates CLD
			On	CLD.ClaimID = CP.ClaimID
			And CLD.ClaimPaymentID = CP.ClaimPaymentID
		Where	CP.mapJobID = @intJobID
			And CP.ServiceTypeCode in ('PYL')
			And CP.ClaimPaymentAmount <> 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create ClaimsTotalsWithAmounts
		*************************************************************************/
		Set @varLogMsg = 'Create ClaimsTotalsWithAmounts'
		Create Table #ClaimsTotalsWithAmounts (
			ClaimID int,
			ClaimPaymentID int,
			Per bit,
			OriginalPerIdentityID int,
			OriginalPerAmount decimal(15,2),
			OriginalGrossWeeklyBenefit decimal(15,2),
			AllocatedPerAmount decimal(15,2),
			AllocatedGrossWeeklyBenefit decimal(15,2))

		Insert Into #ClaimsTotalsWithAmounts
		Select	ClaimID,
				ClaimPaymentID,
				Per,
				OriginalPerIdentityID,
				OriginalPerAmount,
				OriginalGrossWeeklyBenefit,
				Convert(decimal(15,2),sum(AllocatedPerAmount)) as AllocatedPerAmount,
				Convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit
		From #ClaimsWithAmounts
		Group By
			ClaimID,
			ClaimPaymentID,
			Per,
			OriginalPerIdentityID,
			OriginalPerAmount,
			OriginalGrossWeeklyBenefit

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update CA
			Set AllocatedPerAmount = CA.AllocatedPerAmount + CA.OriginalPerAmount - CA.AllocatedPerAmount
		From #ClaimsWithAmounts CA
		Inner Join #ClaimsTotalsWithAmounts CTA
			On	CA.ClaimID = CTA.ClaimID
			And CA.ClaimPaymentID = CTA.ClaimPaymentID
			And CA.Per = CTA.Per
			And IsNull(CA.OriginalPerIdentityID,-1) = IsNull(CTA.OriginalPerIdentityID,-1)
			And CTA.OriginalPerAmount != CTA.AllocatedPerAmount
		Where CA.WeekNumber = (	Select Min(CA2.WeekNumber)
								From #ClaimsWithAmounts CA2
								Where CA.ClaimID = CA2.ClaimID
								And CA.ClaimPaymentID = CA2.ClaimPaymentID
								And CA.Per = CA2.Per
								And IsNull(CA.OriginalPerIdentityID,-1) = IsNull(CA2.OriginalPerIdentityID,-1)
								And CA.AllocatedPerAmount != 0)

		Update CA
			Set AllocatedGrossWeeklyBenefit = CA.AllocatedGrossWeeklyBenefit + CA.OriginalGrossWeeklyBenefit - CA.AllocatedGrossWeeklyBenefit
		From #ClaimsWithAmounts CA
		Inner Join #ClaimsTotalsWithAmounts CTA
			On	CA.ClaimID = CTA.ClaimID
			And CA.ClaimPaymentID = CTA.ClaimPaymentID
			And CA.Per = CTA.Per
			And IsNull (CA.OriginalPerIdentityID,-1) = IsNull (CTA.OriginalPerIdentityID,-1)
			And CTA.OriginalGrossWeeklyBenefit != CTA.AllocatedGrossWeeklyBenefit
		Where WeekNumber = (Select min(WeekNumber)
							From #ClaimsWithAmounts CA2
							Where CA.ClaimID = CA2.ClaimID
								And CA.ClaimPaymentID = CA2.ClaimPaymentID
								And CA.Per = CA2.Per
								And IsNull(CA.OriginalPerIdentityID,-1) = IsNull(CA2.OriginalPerIdentityID,-1)
								And CA.AllocatedGrossWeeklyBenefit != 0)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create GroupedClaimsWithAmounts
		*************************************************************************/
		Set @varLogMsg = 'Create GroupedClaimsWithAmounts'

		Create Table #GroupedClaimsWithAmounts (
			GroupID int identity(1,1),
			ClaimID int,
			ClaimPaymentID int,
			BeginDate date,
			EndDate date,
			AllocatedAmount decimal(15,2))



		Insert Into #GroupedClaimsWithAmounts
		Select	ClaimID,
				ClaimPaymentID,
				BeginDate,
				EndDate,
				Convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) + Convert(decimal(15,2),sum(AllocatedPerAmount))
		From #ClaimsWithAmounts
		Group By
			ClaimID,
			ClaimPaymentID,
			BeginDate,
			EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create SummaryGroupedClaimsWithAmounts
		*************************************************************************/
		Set @varLogMsg = 'Create SummaryGroupedClaimsWithAmounts'

		Declare @RowsAffected int = 1

		Create Table #SummaryGroupedClaimsWithAmounts (
			SummaryID int identity(1,1),
			OriginalOutsideGroupID int,
			OriginalInsideGroupID int,
			ClaimID int,
			ClaimPaymentID int,
			BeginDate date,
			EndDate date,
			AllocatedAmount decimal(15,2))


		While (@RowsAffected > 0)
		Begin

			Insert Into #SummaryGroupedClaimsWithAmounts
			Select top 1
				outside.GroupID,
				inside.GroupID,
				outside.ClaimID,
				outside.ClaimPaymentID,
				outside.BeginDate,
				outside.EndDate,
				inside.AllocatedAmount + outside.AllocatedAmount
			From #GroupedClaimsWithAmounts outside
			Inner Join #GroupedClaimsWithAmounts inside
				on outside.ClaimID = inside.ClaimID
				And outside.ClaimPaymentID = inside.ClaimPaymentID
				And outside.BeginDate <= inside.BeginDate
				And outside.EndDate >= inside.EndDate
				And outside.GroupID != inside.GroupID
			Where inside.AllocatedAmount + outside.AllocatedAmount != 0
			And inside.AllocatedAmount != 0
			And outside.AllocatedAmount != 0
			And not Exists (Select *
							From #SummaryGroupedClaimsWithAmounts sumGrp
							Where	inside.ClaimID = sumGrp.ClaimID
								And inside.ClaimPaymentID = sumGrp.ClaimPaymentID
								And (	inside.GroupID = sumGrp.OriginalInsideGroupID
									or inside.GroupID = sumGrp.OriginalOutsideGroupID
									or outside.GroupID = sumGrp.OriginalInsideGroupID
									or outside.GroupID = sumGrp.OriginalOutsideGroupID))

			Select @RowsAffected = @@rowcount
		End

		Insert Into #SummaryGroupedClaimsWithAmounts
		Select -1,
			-1,
			ClaimID,
			ClaimPaymentID,
			BeginDate,
			EndDate,
			AllocatedAmount
		From #GroupedClaimsWithAmounts CA
		Where	Not Exists (Select * From #SummaryGroupedClaimsWithAmounts GC Where GC.OriginalInsideGroupID = CA.GroupID)
			And Not Exists (Select * From #SummaryGroupedClaimsWithAmounts GC Where GC.OriginalOutsideGroupID = CA.GroupID)
			And AllocatedAmount != 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@rowcount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create ChequeDetails
		*************************************************************************/
		Set @varLogMsg = 'Create ChequeDetails'

		Create Table #ChequeDetails (
			ChequeID int identity(1,1),
			ClaimID int,
			ClaimPaymentID int,
			DateID int,
			SummaryID int,
			BeginDate datetime,
			EndDate datetime,
			AllocatedAmount decimal(15,2))

		Insert Into #ChequeDetails
		Select
			sum1.ClaimID,
			sum1.ClaimPaymentID,
			DateID,
			sum1.SummaryID,
			sum1.BeginDate,
			sum1.EndDate,
			sum1.AllocatedAmount
		From #SummaryGroupedClaimsWithAmounts sum1
		Inner Join #SummaryGroupedClaimsWithAmounts sum2
			On	sum1.ClaimID = sum2.ClaimID
			And sum1.ClaimPaymentID = sum2.ClaimPaymentID
			And sum1.SummaryID != sum2.SummaryID
		Inner Join #CompleteDates compDates
			On	sum1.BeginDate >= compDates.BeginDate
			And sum1.EndDate <= compDates.EndDate
			And sum2.BeginDate >= compDates.BeginDate
			And sum2.EndDate <= compDates.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@rowcount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Create ChequeSummary
		*************************************************************************/
		Set @varLogMsg = 'Create ChequeSummary'

		Create Table #ChequeSummary (
			ChequeSummaryID int identity(1,1),
			ClaimID int,
			ClaimPaymentID int,
			DateID int,
			BeginDate datetime,
			EndDate datetime,
			AllocatedAmount decimal(15,2))

		Insert Into #ChequeSummary
		Select
			ClaimID,
			ClaimPaymentID,
			DateID,
			Min(BeginDate),
			Max(EndDate),
			Convert(decimal(15,2),sum(AllocatedAmount))
		From #ChequeDetails
		Group by
			ClaimID,
			ClaimPaymentID,
			DateID

		Delete
		From #SummaryGroupedClaimsWithAmounts
		Where exists (Select * From #ChequeDetails Where #SummaryGroupedClaimsWithAmounts.SummaryID = #ChequeDetails.SummaryID)

		Insert Into #SummaryGroupedClaimsWithAmounts
		Select 
			1,
			-1,
			ClaimID,
			ClaimPaymentID,
			BeginDate,
			EndDate,
			AllocatedAmount
		From #ChequeSummary

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Header Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Header Record Mapping'

		Select @key = 'HD'

		Insert Into DataIOGenericBAS (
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
			Field3)
		Select Distinct
			@intJobID,																		-- mapJobID
			@intJobRunLogID,																-- mapJobRunLogID
			0,																				-- mapDirectionFlag
			@intSystemID,																	-- mapSystemID
			@intClientID,																	-- mapClientID
			'HD',																			-- mapRecordType
			Null,																			-- mapActionCode
			Null,																			-- mapErrorCode
			@key,																			-- KeyField1
			@key,																			-- KeyField2
			@key,																			-- KeyField3
			'01',																			-- Field1
			'STD Claims',																	-- Field2
			Convert(char(8),@RunDate,112)													-- Field3

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Detail Mapping - Payments
		*******************************************************************/
		Set @varLogMsg = 'Detail Mapping - Payments'

		Insert Into DataIOGenericBAS (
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
			Field10)
		Select Distinct
			@intJobID,																								-- mapJobID
			@intJobRunLogID,																						-- mapJobRunLogID
			0,																										-- mapDirectionFlag
			@intSystemID,																							-- mapSystemID
			@intClientID,																							-- mapClientID
			'DT',																									-- mapRecordType
			Null,																									-- mapActionCode
			Null,																									-- mapErrorCode
			CP.SubscriberID,																						-- KeyField1
			Cast(CP.ClaimID as Varchar),																			-- KeyField2
			Convert(varchar(10),GCWA.BeginDate,112) + '-' + Convert(varchar(10),GCWA.EndDate,112),					-- KeyField3
			'05',																									-- RecordType (field1)
			RTrim(EID.EmployeeID) AS EEID,																			-- EmployeeID (field2)
			RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst),														-- Claimant Name(field3)
			Case
				When CP.PaymentTypeCode = 'RGR' Then 'STD'
				Else 'STDADJ'
			End,																									-- Earning Code (field4)
			Case
				When GCWA.AllocatedAmount >= 0 Then RIGHT('00000000000' + Convert(varchar,(Replace(GCWA.AllocatedAmount,'.',''))),11)
				Else RIGHT('000000000000' + Convert(varchar,Replace((Replace(GCWA.AllocatedAmount,'.','')),'-','')),11)
			End,																									-- Amount
			Case
				When GCWA.AllocatedAmount < 0 Then '-'
				Else '+'
			End,																									-- Amount Sign (field6)
			Convert (char(8),GCWA.BeginDate,112) AS BeginDate,														-- Begin Date (field7)
			Convert (char(8),GCWA.EndDate,112) as EndDate,															-- End Date (field8)
			C.ClaimID,Null																							-- End Date (field8)
		From DataIOClaimPayment CP
		Inner Join DataIOClaim C
			On	CP.ClaimID = C.ClaimID
			And CP.SubscriberID = C.SubscriberID
			And CP.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	CP.SubscriberID = ME.SubscriberID
			And CP.mapJobID = ME.mapJobID
		Inner Join DataIOIndividualAgreement IA
			On	C.SubscriberID = IA.SubscriberID
			And C.ClaimID = IA.ClaimID
			And C.mapJobID = IA.mapJobID
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = C.SubscriberID
		Inner Join DataIOClaimPaymentDetail CPD
			ON	CP.SubscriberID = CPD.SubscriberID
			And CP.ClaimID = CPD.ClaimID
			And CP.mapJobID = CPD.mapJobID
		Inner Join #SummaryGroupedClaimsWithAmounts GCWA
			on	GCWA.ClaimID = CP.ClaimID
			And GCWA.ClaimPaymentID = CP.ClaimPaymentID
		Left Join #tmpEmpID EID
			on	EID.EmployeeTaxPayerID = Replace(ME.SSN,'-','')
		Left Join DataIOIndividualPlan IP
			On	IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Where CP.mapJobID = @intJobID
			And CP.ServiceTypeCode in ('PYL')
			And CP.ClaimPaymentAmount <> 0
			And IA.PolicyId in ( '00599955')
			And IA.PayGroupID = '004'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Remove 0 amount records
		******************************************************************/
		Set @varLogMsg = 'Remove 0 amount records'

		Update DI
			Set mapErrorCode = 99
		From DataIOGenericBAS DI
		Where DI.Field5 = '00000000000'
			And DI.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Trailer Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Trailer Record Mapping'
		Select @key = 'T'

		Insert Into DataIOGenericBAS (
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
			Field4)
		Select Distinct
			@intJobID,																																				-- mapJobID
			@intJobRunLogID,																																		-- mapJobRunLogID
			0,																																						-- mapDirectionFlag
			@intSystemID,																																			-- mapSystemID
			@intClientID,																																			-- mapClientID
			'TR',																																					-- mapRecordType
			Null,																																					-- mapActionCode
			Null,																																					-- mapErrorCode
			@key,																																					-- KeyField1
			@key,																																					-- KeyField2
			@key,																																					-- KeyField3
			'99',																																					-- RecordType
			Right('0000000000' + Convert(varchar,Count(*)),10),																										-- File Count
			Right('000000000000000' + (Replace(Convert(varchar,SUM(Cast(Field5 as decimal(18,2)) * Case When Field6 = '-' Then -1.00 Else 1.00 End )),'.','')),15), -- Amount
			Null
		From DataIOGenericBAS
		Where	mapJobID = @intJobID
			And mapClientID = @intClientID
			And mapRecordType = 'DT'
			And mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		drop Table #Dates
		drop Table #TmpCLD
		drop Table #ClaimIDsWithTotalDays
		drop Table #ClaimsWithAmounts
		drop Table #ClaimsTotalsWithAmounts
		drop Table #tmpCLDPart2
		drop Table #GroupedClaimsWithAmounts
		drop Table #SummaryGroupedClaimsWithAmounts
		drop Table #TmpEmpID
		drop Table #CompleteDates
		drop Table #ChequeDetails
		drop Table #ChequeSummary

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

Exec dba.stagetodbo
Go
