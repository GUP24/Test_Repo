Create Procedure stage.sp_TCS_JobLogic_Unum_Payroll_Weekly_Fineos (	@intClientID as int,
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

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate VarChar (8)
	Declare @key varchar(30)
	Declare @intArchiveLoadLogID int
	Declare @count int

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


	Set @varStoredProc = object_name(@@procid)

	Begin Try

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

		Set @varLogMsg = @varLogMsg + ' - ' +@RunDate

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Get Last Load Loag Id
		*************************************************************************/
		Exec sp_mapGetDBRegValue	@intClientID,
									@intJobID,
									'RestoreArchiveFromLoadLogID',
									@vcRegValue OUTPUT

		Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)

		/****************************************
		Building Temp Tables #CompleteDates
		****************************************/
		Set @varLogMsg = 'Building Temp Tables #CompleteDates'

		Create Table #CompleteDates
		(
			DateID int identity(1,1),
			BeginDate datetime,
			EndDate datetime
		)

		Declare @OriginalIndex int = 1
		Declare @OriginalMaxInt int = 520
		Declare @OriginalIndexBeginDate datetime
		Declare @OriginalIndexEndDate datetime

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

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
		/****************************************
		Building Temp Tables #TmpEmpID
		****************************************/
		Set @varLogMsg = 'Building Temp Tables #TmpEmpID'

		Select Distinct	EmployeeTaxpayerID,
						EmployeeID
		Into #TmpEmpID
		From ArchiveUnumTCSDemoHistory
		Where	mapArchiveIsCurrent = 1
			And	CustomerNumber = (Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
		/******************************************************************
		Build Temp Tables #TmpCLD
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #TmpCLD'

		Create Table #TmpCLD
		(
			IdentityID int identity(1,1),
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			ExtractDate varchar(10),
			BeginDate varchar(10),
			EndDate varchar(10),
			NonPayablePeriodBeginDate varchar(10),
			NonPayablePeriodEndDate varchar(10),
			PerAmount decimal(15,2),
			GrossWeeklyBenefit decimal(15,2)
		)

		Insert Into #TmpCLD
		Select Distinct
			CP.ClaimID,
			Max (CP.CClaimPaymentID),
			Max (CP.IClaimPaymentID),
			Convert(VarChar(10),Max (Cast (CP.CreateDate as Date)),112),
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112),
			Null,
			Null,
			Sum (Case
				When CP.PaymentName = 'Offset Recovery' Then CP.Amount
				When CP.PaymentName Not in ('Auto Gross Entitlement','Minimum Threshold Adjustment', 'Benefit Payment') Then CP.Amount
				Else 0
			End),																																-- PerAmount
			Sum (Case
				When CP.PaymentName in ('Auto Gross Entitlement','Minimum Threshold Adjustment', 'Benefit Payment') Then CP.Amount
				Else 0
			End)																																--GrossWeeklyBenefit
		From FineosClaimPayment CP                    
		Where CP.mapJobID = @intJobID
			
		Group By
			CP.ClaimID,
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112)
		Having
			 Sum (CP.Amount) <> 0
		Order By
			ClaimId,
			Convert(VarChar(10),CP.BeginDate,112)
/*
		Select Distinct
			CP.ClaimID,
			Max (CP.CClaimPaymentID),
			Max (CP.IClaimPaymentID),
			Convert(VarChar(10),Max (Cast (CP.CreateDate as Date)),112),
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112),
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.EndDate,112)
			End,
			Sum (Case
				When CP.PaymentCategory In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.NetAmount
				Else 0
			End),																																-- PerAmount
			Sum (Case
				When CP.PaymentCategory Not In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.NetAmount
				Else 0
			End)																																--GrossWeeklyBenefit
		 From FineosClaimPayment CP                    
		 Where CP.mapJobID = @intJobID
		--	And claimid = 'NTN-3806-GDC-01-01'
		Group By
			CP.ClaimID,
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112),
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.EndDate,112)
			End
		Having
			 Sum (CP.NetAmount) <> 0
		Order By
			ClaimId,
			Convert(VarChar(10),CP.BeginDate,112)
*/
/*
		Insert Into #TmpCLD
		Select Distinct
			CP.ClaimID,
			Max (CP.CClaimPaymentID),
			Max (CP.IClaimPaymentID),
			Convert(VarChar(10),Cast (CP.CreateDate as Date),112),
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112),
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.EndDate,112)
			End,
			Sum (Case					 -- PerAmount
				When CP.PaymentCategory In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.Amount
				Else 0
			End),
			Sum (Case					 --GrossWeeklyBenefit                                          
				When CP.PaymentCategory Not In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.Amount
				Else 0
			End)
		 From FineosClaimPayment CP                    
		 Where CP.mapJobID = @intJobID      
			 And CP.Amount <> 0                  
		Group By 
			CP.ClaimID,
			Convert(VarChar(10),Cast (CP.CreateDate as Date),112),
			Convert(VarChar(10),CP.BeginDate,112),
			Convert(VarChar(10),CP.EndDate,112),
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.EndDate,112)
			End
*/
/*
Select Distinct
	CP.ClaimID,
	CP.CClaimPaymentID,
	CP.IClaimPaymentID,
	Convert(VarChar(10),Cast (CP.CreateDate as Date),112),
	Convert(VarChar(10),CP.BeginDate,112),
	Convert(VarChar(10),CP.EndDate,112),
	Case
		When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.BeginDate,112)
	End,
	Case
		When CP.PaymentCategory In ('NPP') Then Convert(varchar(10),CP.EndDate,112)
	End,
	Case					 -- PerAmount
		When CP.PaymentCategory In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.Amount
		Else 0
	End,
	Case					 --GrossWeeklyBenefit                                          
		When CP.PaymentCategory Not In ('Minimum Adjustment Benefit','Residual Basic Benefit') Then CP.Amount
		Else 0
	End
 From FineosClaimPayment CP                    
 Where CP.mapJobID = @intJobID      
	 And CP.Amount <> 0  
*/
/*
		Select Distinct
			CP.ClaimID,
			CP.CClaimPaymentID,
			CP.IClaimPaymentID,
			Convert(VarChar(10),Cast (CP.CreateDate as Date),112),
			Case
				When CP.PaymentCategory in ('OVPR') Then Convert(VarChar(10),CP.PaymentStartDate,112)
				Else Convert(VarChar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory in ('OVPR') Then Convert(VarChar(10),CP.PaymentEndDate,112)
				Else Convert(VarChar(10),CP.EndDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') And CP.PaymentStartDate <= CP.BeginDate and CP.PaymentEndDate >= CP.EndDate Then Convert(varchar(10),CP.BeginDate,112)
			End,
			Case
				When CP.PaymentCategory In ('NPP') And CP.PaymentStartDate <= CP.BeginDate and CP.PaymentEndDate >= CP.EndDate Then Convert(varchar(10),CP.EndDate,112)
			End,
			Case
				When CP.PaymentCategory In ('Minimum Adjustment Benefit','Residual Basic Benefit') And CP.PaymentStartDate <= CP.BeginDate and CP.PaymentEndDate >= CP.EndDate Then CP.Amount
			Else 0
			End,
			Case
				When CP.PaymentCategory Not In ('Minimum Adjustment Benefit','Residual Basic Benefit') And CP.PaymentStartDate <= CP.BeginDate and CP.PaymentEndDate >= CP.EndDate Then CP.Amount
			Else 0
			End
		From FineosClaimPayment CP
		Where	CP.mapJobID = @intJobID
			And CP.Amount <> 0
*/
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #tmpCLDPart2
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #tmpCLDPart2'

		Create Table #tmpCLDPart2
		(
			IdentityID int identity(1,1),
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			Per bit,
			OriginalPerIdentityID int,
			ExtractDate varchar(10),
			BeginDate varchar(10),
			EndDate varchar(10),
			NonPayablePeriodBeginDate varchar(10),
			NonPayablePeriodEndDate varchar(10),
			PerAmount decimal(15,2),
			GrossWeeklyBenefit decimal(15,2)
		)

		Insert into #tmpCLDPart2
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				Convert(bit,1) as Per,
				Null as OriginalPerIdentityID,
				ExtractDate,
				BeginDate,
				EndDate,
				NonPayablePeriodBeginDate,
				NonPayablePeriodEndDate,
				Convert (Decimal(15,2),Sum(PerAmount)) as PerAmount,
				Convert (Decimal(15,2),Sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
		From #TmpCLD
		Where	NonPayablePeriodBeginDate is not Null
			And PerAmount != 0
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				ExtractDate,
				BeginDate,
				EndDate,
				NonPayablePeriodBeginDate,
				NonPayablePeriodEndDate
		Having sum(PerAmount) != 0
		Order By ClaimID, BeginDate Asc

		Set @count = @@RowCount

		Insert Into #tmpCLDPart2
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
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
			and GrossWeeklyBenefit != 0
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				ExtractDate,
				BeginDate,
				EndDate,
				NonPayablePeriodBeginDate,
				NonPayablePeriodEndDate
		Having sum(PerAmount) = 0

		Set @count = @count + @@RowCount

		Insert into #tmpCLDPart2
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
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
		Where Not Exists (Select *
							From #tmpCLDPart2
							Where	#tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
								And #tmpCLDPart2.CClaimPaymentID = #tmpCLD.CClaimPaymentID
								And #tmpCLDPart2.IClaimPaymentID = #tmpCLD.IClaimPaymentID
								And #tmpCLDPart2.Per = 1)
				And PerAmount != 0
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				ExtractDate,
				BeginDate,
				EndDate
		Having sum(PerAmount) != 0

		Set @count = @count + @@RowCount

		Insert into #tmpCLDPart2
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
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
		Where Not exists (Select *
							From #tmpCLDPart2
							Where	#tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
								and #tmpCLDPart2.CClaimPaymentID = #tmpCLD.CClaimPaymentID
								and #tmpCLDPart2.IClaimPaymentID = #tmpCLD.IClaimPaymentID
								and #tmpCLDPart2.Per = 0)
			And GrossWeeklyBenefit != 0
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				ExtractDate,
				BeginDate,
				EndDate
		Having sum(PerAmount) = 0

		Set @count = @count + @@RowCount

		Update #tmpCLDPart2
			Set	OriginalPerIdentityID = #TmpCLD.IdentityID
		From #TmpCLD
		Where	#TmpCLD.ClaimID = #tmpCLDPart2.ClaimID
			and #tmpCLD.CClaimPaymentID = #tmpCLDPart2.CClaimPaymentID
			and #tmpCLD.IClaimPaymentID = #tmpCLDPart2.IClaimPaymentID
			and #TmpCLD.BeginDate = #tmpCLDPart2.BeginDate
			and #TmpCLD.EndDate = #tmpCLDPart2.EndDate
			and #TmpCLD.PerAmount != 0
			and #tmpCLDPart2.Per = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@Count As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #Dates'

		Create Table #Dates
		(
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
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
		Select Distinct	ClaimID,
						CClaimPaymentID,
						IClaimPaymentID,
						Per,
						OriginalPerIdentityID,
						BeginDate,
						EndDate,
						PerAmount,
						GrossWeeklyBenefit
		From #tmpCLDPart2

		Declare @ClaimID VarChar (90)
		Declare @CClaimPaymentID int
		Declare @IClaimPaymentID int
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
		Fetch Next From ClaimIDCur Into @ClaimID, @CClaimPaymentID, @IClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, @PerAmount, @GrossWeeklyBenefit

		While(@@FETCH_STATUS = 0)
		Begin
			Select @RangeBeginDate = Convert(VarChar(10),@BeginDate ,112)
			Select @RangeEndDate = Convert(VarChar(10),@EndDate,112)
			Select @IndexBeginDate = Convert(VarChar(10),@BeginDate,112)
			Select @IndexEndDate = Convert(VarChar(10),@EndDate,112)

			Declare @MaxInt int = datediff(ww,@RangeBeginDate, @RangeEndDate) + 1
			Declare @Index int = @MaxInt

			while (@Index >= 1)
			begin

				Select @CalcBeginDate = Case
											When @Index = 1 Then @RangeBeginDate -- start Date of Payment
											When @Index = @MaxInt and DATEPART(DW, @RangeEndDate) = 1 Then @RangeEndDate
											When @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1 Then DATEADD(wk, DATEDIFF(wk, 7, @RangeEndDate), 6)
											Else dateAdd(day,-7,@IndexBeginDate)
										End

				Select @CalcEndDate =	Case
											When @Index = @MaxInt Then @RangeEndDate -- end Date of Payment
											Else dateAdd(day,-1,@IndexBeginDate)
										End

				Select @IndexBeginDate = @CalcBeginDate
				Select @IndexEndDate = @CalcEndDate

				Insert into #Dates
				Select	@ClaimID as ClaimID,
						@CClaimPaymentID as CClaimPaymentID,
						@IClaimPaymentID as IClaimPaymentID,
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

			Update #Dates
				Set NonPayableBeginDate = #tmpCLD.NonPayablePeriodBeginDate,
					NonPayableEndDate = #Dates.EndDate
			From #tmpCLD
			Where	#Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.CClaimPaymentID = #tmpCLD.CClaimPaymentID
				and #Dates.IClaimPaymentID = #tmpCLD.IClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not Null
				and #tmpCLD.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodBeginDate <= #Dates.EndDate
				and #tmpCLD.NonPayablePeriodEndDate > #Dates.EndDate

			Update #Dates
				Set NonPayableBeginDate = #Dates.BeginDate,
					NonPayableEndDate = #tmpCLD.NonPayablePeriodEndDate
			From #tmpCLD
			Where	#Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.CClaimPaymentID = #tmpCLD.CClaimPaymentID
				and #Dates.IClaimPaymentID = #tmpCLD.IClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not Null
				and #tmpCLD.NonPayablePeriodBeginDate < #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLD.NonPayablePeriodEndDate >= #Dates.BeginDate

			Update #Dates
				Set NonPayableBeginDate = #Dates.BeginDate,
					NonPayableEndDate = #Dates.EndDate
			From #tmpCLD
			Where #Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.CClaimPaymentID = #tmpCLD.CClaimPaymentID
				and #Dates.IClaimPaymentID = #tmpCLD.IClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not Null
				and #tmpCLD.NonPayablePeriodBeginDate < #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodEndDate > #Dates.EndDate

			Update #Dates
				Set NonPayableBeginDate = #tmpCLD.NonPayablePeriodBeginDate,
					NonPayableEndDate = #tmpCLD.NonPayablePeriodEndDate
			From #tmpCLD
			Where	#Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.CClaimPaymentID = #tmpCLD.CClaimPaymentID
				and #Dates.IClaimPaymentID = #tmpCLD.IClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not Null
				and #tmpCLD.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodEndDate <= #Dates.EndDate

			Update #Dates
				Set NonPayableDaysInIndexWeek = (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) -(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) -(Case When DATENAME(dw, NonPayableBeginDate) = 'Sunday' Then 1 Else 0 END) -(Case When DATENAME(dw, NonPayableEndDate) = 'Saturday' Then 1 Else 0 End)
			Where NonPayableBeginDate is not Null

			Fetch Next From ClaimIDCur into @ClaimID, @CClaimPaymentID, @IClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, @PerAmount, @GrossWeeklyBenefit
		End
		Close ClaimIDCur
		Deallocate ClaimIDCur


		Update #Dates
			Set DaysInIndexWeek = (DATEDIFF(dd, BeginDate, EndDate) + 1) -(DATEDIFF(wk, BeginDate, EndDate) * 2) -(Case When DATENAME(dw, BeginDate) = 'Sunday' Then 1 Else 0 END) -(Case When DATENAME(dw, EndDate) = 'Saturday' Then 1 Else 0 END)


		Update #Dates
			Set DaysInIndexWeek = DaysInIndexWeek - NonPayableDaysInIndexWeek

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #ClaimIDsWithTotalDays
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #ClaimIDsWithTotalDays'

		Create Table #ClaimIDsWithTotalDays
		(
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			Per bit,
			GrossWeeklyBenefit decimal(15,2),
			PerAmount decimal(15,2),
			OriginalPerIdentityID int,
			TotalDays int
		)

		Insert into #ClaimIDsWithTotalDays
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				Per,
				GrossWeeklyBenefit,
				PerAmount,
				OriginalPerIdentityID,
				Sum(DaysInIndexWeek)
		From #Dates
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				Per,
				GrossWeeklyBenefit,
				PerAmount,
				OriginalPerIdentityID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update #Dates
			Set TotalDays = #ClaimIDsWithTotalDays.TotalDays
		From #ClaimIDsWithTotalDays
		Where	#Dates.ClaimID = #ClaimIDsWithTotalDays.ClaimID
			and #Dates.CClaimPaymentID = #ClaimIDsWithTotalDays.CClaimPaymentID
			and #Dates.IClaimPaymentID = #ClaimIDsWithTotalDays.IClaimPaymentID
			and #Dates.Per = #ClaimIDsWithTotalDays.Per
			and #Dates.GrossWeeklyBenefit = #ClaimIDsWithTotalDays.GrossWeeklyBenefit
			and #Dates.PerAmount = #ClaimIDsWithTotalDays.PerAmount
			and IsNull(#Dates.OriginalPerIdentityID,-1) = IsNull(#ClaimIDsWithTotalDays.OriginalPerIdentityID,-1)


		Update #Dates
			Set TotalDays = 1
		Where TotalDays = 0

		Update #Dates
			Set DaysInIndexWeek = 1
		Where DaysInIndexWeek = 0

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #ClaimsWithAmounts
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #ClaimsWithAmounts'

		Create Table #ClaimsWithAmounts
		(
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			WeekNumber int,
			Per bit,
			OriginalPerIdentityID int,
			BeginDate date,
			EndDate date,
			OriginalPerAmount decimal(15,2),
			OriginalGrossWeeklyBenefit decimal(15,2),
			AllocatedPerAmount decimal(15,2),
			AllocatedGrossWeeklyBenefit decimal(15,2)
		)

		Insert into #ClaimsWithAmounts
		Select	CLD.ClaimID,
				CLD.CClaimPaymentID,
				CLD.IClaimPaymentID,
				CLD.WeekNumber,
				Per,
				CLD.OriginalPerIdentityID,
				CLD.BeginDate,
				CLD.EndDate,
				CLD.PerAmount,
				CLD.GrossWeeklyBenefit,
				Convert (decimal(15,2),CLD.PerAmount * DaysInIndexWeek / TotalDays),
				Convert (decimal(15,2),CLD.GrossWeeklyBenefit * DaysInIndexWeek / TotalDays)
		From #Dates CLD
--		Where CLD.GrossWeeklyBenefit <> 0
Where CLD.GrossWeeklyBenefit <> 0 or CLD.PerAmount <> 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #ClaimsTotalsWithAmounts
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #ClaimsTotalsWithAmounts'

		Create Table #ClaimsTotalsWithAmounts
		(
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			Per bit,
			OriginalPerIdentityID int,
			OriginalPerAmount decimal(15,2),
			OriginalGrossWeeklyBenefit decimal(15,2),
			AllocatedPerAmount decimal(15,2),
			AllocatedGrossWeeklyBenefit decimal(15,2)
		)

		Insert into #ClaimsTotalsWithAmounts
		Select ClaimID,
			CClaimPaymentID,
			IClaimPaymentID,
			Per,
			OriginalPerIdentityID,
			OriginalPerAmount,
			OriginalGrossWeeklyBenefit,
			Convert(decimal(15,2),sum(AllocatedPerAmount)) as AllocatedPerAmount,
			Convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit
		From #ClaimsWithAmounts
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				Per,
				OriginalPerIdentityID,
				OriginalPerAmount,
				OriginalGrossWeeklyBenefit

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update #ClaimsWithAmounts
			Set AllocatedPerAmount = #ClaimsWithAmounts.AllocatedPerAmount + #ClaimsTotalsWithAmounts.OriginalPerAmount - #ClaimsTotalsWithAmounts.AllocatedPerAmount
		From #ClaimsTotalsWithAmounts
		Where	#ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
			and #ClaimsWithAmounts.CClaimPaymentID = #ClaimsTotalsWithAmounts.CClaimPaymentID
			and #ClaimsWithAmounts.IClaimPaymentID = #ClaimsTotalsWithAmounts.IClaimPaymentID
			and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
			and IsNull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = IsNull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
			and #ClaimsTotalsWithAmounts.OriginalPerAmount != #ClaimsTotalsWithAmounts.AllocatedPerAmount
			and WeekNumber = (	Select min(WeekNumber)
								From #ClaimsWithAmounts c2
								Where	#ClaimsWithAmounts.ClaimID = c2.ClaimID
									and #ClaimsWithAmounts.CClaimPaymentID = c2.CClaimPaymentID
									and #ClaimsWithAmounts.IClaimPaymentID = c2.IClaimPaymentID
									and #ClaimsWithAmounts.Per = c2.Per
									and IsNull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = IsNull(c2.OriginalPerIdentityID,-1)
									and #ClaimsWithAmounts.AllocatedPerAmount != 0)

		Update #ClaimsWithAmounts
			Set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
		From #ClaimsTotalsWithAmounts
		Where	#ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
			and #ClaimsWithAmounts.CClaimPaymentID = #ClaimsTotalsWithAmounts.CClaimPaymentID
			and #ClaimsWithAmounts.IClaimPaymentID = #ClaimsTotalsWithAmounts.IClaimPaymentID
			and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
			and IsNull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = IsNull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
			and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
			and WeekNumber = (	Select min(WeekNumber)
								From #ClaimsWithAmounts c2
								Where #ClaimsWithAmounts.ClaimID = c2.ClaimID
								and #ClaimsWithAmounts.CClaimPaymentID = c2.CClaimPaymentID
								and #ClaimsWithAmounts.IClaimPaymentID = c2.IClaimPaymentID
								and #ClaimsWithAmounts.Per = c2.Per
								and IsNull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = IsNull(c2.OriginalPerIdentityID,-1)
								and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #GroupedClaimsWithAmounts
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #GroupedClaimsWithAmounts'

		Create Table #GroupedClaimsWithAmounts
		(
			GroupID int identity(1,1),
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			BeginDate date,
			EndDate date,
			AllocatedAmount decimal(15,2)
		)

		Insert into #GroupedClaimsWithAmounts
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				BeginDate,
				EndDate,
				Convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit))
				+ Convert(decimal(15,2),sum(AllocatedPerAmount))
		From #ClaimsWithAmounts
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				BeginDate,
				EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************
		Build Temp Tables #SummaryGroupedClaimsWithAmounts
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #SummaryGroupedClaimsWithAmounts'

		Create Table #SummaryGroupedClaimsWithAmounts
		(
			SummaryID int identity(1,1),
			OriginalOutsideGroupID int,
			OriginalInsideGroupID int,
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			BeginDate date,
			EndDate date,
			AllocatedAmount decimal(15,2)
		)

		Declare @RowsAffected int = 1

		While (@RowsAffected > 0)
		Begin

			Insert into #SummaryGroupedClaimsWithAmounts
			Select top 1 outside.GroupID,
						inside.GroupID,
						outside.ClaimID,
						outside.CClaimPaymentID,
						outside.IClaimPaymentID,
						outside.BeginDate,
						outside.EndDate,
						inside.AllocatedAmount + outside.AllocatedAmount
			From #GroupedClaimsWithAmounts outside
			Inner Join #GroupedClaimsWithAmounts inside
				on	outside.ClaimID = inside.ClaimID
				and outside.CClaimPaymentID = inside.CClaimPaymentID
				and outside.IClaimPaymentID = inside.IClaimPaymentID
				and outside.BeginDate <= inside.BeginDate
				and outside.EndDate >= inside.EndDate
				and outside.GroupID != inside.GroupID
			Where	inside.AllocatedAmount + outside.AllocatedAmount != 0
				and inside.AllocatedAmount != 0
				and outside.AllocatedAmount != 0
				and not exists (Select *
								From #SummaryGroupedClaimsWithAmounts sumGrp
								Where inside.ClaimID = sumGrp.ClaimID
								and inside.CClaimPaymentID = sumGrp.CClaimPaymentID
								and inside.IClaimPaymentID = sumGrp.IClaimPaymentID
								and (inside.GroupID = sumGrp.OriginalInsideGroupID
								or inside.GroupID = sumGrp.OriginalOutsideGroupID
								or outside.GroupID = sumGrp.OriginalInsideGroupID
								or outside.GroupID = sumGrp.OriginalOutsideGroupID))

			Select @RowsAffected = @@rowcount
		end

		Insert into #SummaryGroupedClaimsWithAmounts
		Select -1,
				-1,
				ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				BeginDate,
				EndDate,
				AllocatedAmount
		From #GroupedClaimsWithAmounts
		Where	Not Exists (Select *
							From #SummaryGroupedClaimsWithAmounts
							Where #SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID = #GroupedClaimsWithAmounts.GroupID)
			and Not Exists (Select *
							From #SummaryGroupedClaimsWithAmounts
							Where #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID = #GroupedClaimsWithAmounts.GroupID)
							and AllocatedAmount != 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/*
		/******************************************************************
		Build Temp Tables #CheckDetails
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #CheckDetails'

		Create Table #CheckDetails
		(
			CheckID int identity(1,1),
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			DateID int,
			SummaryID int,
			BeginDate datetime,
			EndDate datetime,
			AllocatedAmount decimal(15,2)
		)

		Insert into #CheckDetails
		Select	sum1.ClaimID,
				sum1.CClaimPaymentID,
				sum1.IClaimPaymentID,
				DateID,
				sum1.SummaryID,
				sum1.BeginDate,
				sum1.EndDate,
				sum1.AllocatedAmount
		From #SummaryGroupedClaimsWithAmounts sum1
		Inner Join #SummaryGroupedClaimsWithAmounts sum2
			on	sum1.ClaimID = sum2.ClaimID
			and sum1.CClaimPaymentID = sum2.CClaimPaymentID
			and sum1.IClaimPaymentID = sum2.IClaimPaymentID
			and sum1.SummaryID != sum2.SummaryID
		Inner Join #CompleteDates compDates
			on	sum1.BeginDate >= compDates.BeginDate
			and sum1.EndDate <= compDates.EndDate
			and sum2.BeginDate >= compDates.BeginDate
			and sum2.EndDate <= compDates.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Temp Tables #CheckSummary
		*******************************************************************/
		Set @varLogMsg = 'Build Temp Tables #CheckSummary'

		Create Table #CheckSummary
		(
			CheckSummaryID int identity(1,1),
			ClaimID VarChar (90),
			CClaimPaymentID int,
			IClaimPaymentID int,
			DateID int,
			BeginDate datetime,
			EndDate datetime,
			AllocatedAmount decimal(15,2)
		)

		Insert into #CheckSummary
		Select	ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				DateID,
				min(BeginDate),
				max(EndDate),
				Convert(decimal(15,2),sum(AllocatedAmount))
		From #CheckDetails
		Group By ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				DateID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Delete
		From #SummaryGroupedClaimsWithAmounts
		Where Exists (Select *
		From #CheckDetails
		Where #SummaryGroupedClaimsWithAmounts.SummaryID = #CheckDetails.SummaryID)

		Insert into #SummaryGroupedClaimsWithAmounts
		Select	-1,
				-1,
				ClaimID,
				CClaimPaymentID,
				IClaimPaymentID,
				BeginDate,
				EndDate,
				AllocatedAmount
		From #CheckSummary

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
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
			Field3,
			Field4)
		Select Distinct
			@intJobID,									-- mapJobID
			@intJobRunLogID,							-- mapJobRunLogID
			0,											-- mapDirectionFlag
			@intSystemID,								-- mapSystemID
			@intClientID,								-- mapClientID
			'HD',										-- mapRecordType
			Null,										-- mapActionCode
			Null,										-- mapErrorCode
			@key,										-- KeyField1
			@key,										-- KeyField2
			@key,										-- KeyField3
			'01',										-- Field1
			'STD Claims',								-- Field2
			Convert(char(8),@RunDate,112),				-- Field3
			Null										-- Field4

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Detail Mapping - Payments
		*******************************************************************/
		Set @varLogMsg = 'Detail Mapping - Payments'

		Select Distinct
			CP.ClaimID,
			CP.IClaimPaymentId,
			GCWA.BeginDate,
			GCWA.EndDate,
			CP.EEID,
--			EID.EmployeeID,
			CP.LastName,
			CP.FirstName,
			CP.EarningCode,
			GCWA.AllocatedAmount
		Into #TmpDataioGeneric
		From FineosClaimPayment CP                        
		Inner Join #SummaryGroupedClaimsWithAmounts GCWA    
			On	GCWA.ClaimID = CP.ClaimID     
			and GCWA.CClaimPaymentID = CP.CClaimPaymentID       
			and GCWA.IClaimPaymentID = CP.IClaimPaymentID       
--		Left Join #tmpEmpID EID    
--			On EID.EmployeeTaxPayerID = REPLACE(CP.TaxpayerId,'-','')                 
		 Where CP.mapJobID = @intJobID          
			And CP.Amount <> 0                      
--			And CP.EEID Is Not Null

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
			@intJobID,              -- mapJobID                      
			@intJobRunLogID,            -- mapJobRunLogID          
			0,                -- mapDirectionFlag                      
			@intSystemID,             -- mapSystemID                      
			@intClientID,             -- mapClientID                                 
			'DT',               -- mapRecordType                                   
			NULL,               -- mapActionCode                      
			NULL,               -- mapErrorCode                
			T.ClaimID,     -- KeyField1                  
			T.ClaimID,			-- KeyField2                  
			convert(varchar(10),T.BeginDate,112) + '-' + convert(varchar(10),T.EndDate,112),      -- KeyField3                   
			'05',               -- RecordType (field1)                      
			RTRIM(T.EEID) AS EEID,         -- EmployeeID (field2)          
			RTRIM(T.LastName) + ', ' + RTRIM(T.FirstName),    -- Claimant Name(field3)                      
			T.EarningCode,
			CASE  
				WHEN Sum (T.AllocatedAmount) >= 0 THEN RIGHT('00000000000' + Convert(varchar,(replace(Sum (T.AllocatedAmount),'.',''))),11)  
				ELSE RIGHT('000000000000' + Convert(varchar,replace((replace(Sum (T.AllocatedAmount),'.','')),'-','')),11)
			END,                                   
			Case
				When Sum (T.AllocatedAmount) < 0 Then '-'                               
				Else '+'
			END,             -- Amount Sign (field6)            
			Convert( char(8),T.BeginDate,112) AS BeginDate,    -- Begin Date (field7)          
			Convert(char(8),T.EndDate,112) as EndDate,     -- End Date (field8)    
			T.ClaimID,
			null             -- End Date (field8)          
		From #TmpDataioGeneric T
		Group By
			ClaimID,
			BeginDate,
			EndDate,
			EEID,
			LastName,
			FirstName,
			EarningCode

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Detail Mapping - Remove 0 amount records
		*******************************************************************/
		Set @varLogMsg = 'Detail Mapping - Remove 0 amount records'

		Update DI
			Set mapErrorCode = 99
		From DataIOGenericBAS DI
		Where	DI.Field5 = '00000000000'
			And DI.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Trailer Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Trailer Record Mapping'
		Set @key = 'T'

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
			@intJobID,																																										-- mapJobID
			@intJobRunLogID,																																								-- mapJobRunLogID
			0,																																												-- mapDirectionFlag
			@intSystemID,																																									-- mapSystemID
			@intClientID,																																									-- mapClientID
			'TR',																																											-- mapRecordType
			Null,																																											-- mapActionCode
			Null,																																											-- mapErrorCode
			@key,																																											-- KeyField1
			@key,																																											-- KeyField2
			@key,																																											-- KeyField3
			'99',																																											-- RecordType
			Right ('0000000000' + Convert(varchar,Count(*)),10),																															-- File Count
			Right ('000000000000000' + (REPLACE(Convert(varchar,Cast (SUM(cast(Field5 as decimal(18,2)) * Case When Field6 = '-' Then -1.00 Else 1.00 end )/100 As money)),'.','')),15),	-- Amount              
			Null
		From DataIOGenericBAS
		Where	(  mapJobID = @intJobID or mapJobId = 5088)
			And mapClientID = @intClientID
			And mapRecordType = 'DT'
			And mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		Drop Table #Dates
		Drop Table #TmpCLD
		Drop Table #ClaimIDsWithTotalDays
		Drop Table #ClaimsWithAmounts
		Drop Table #ClaimsTotalsWithAmounts
		Drop Table #tmpCLDPart2
		Drop Table #GroupedClaimsWithAmounts
		Drop Table #SummaryGroupedClaimsWithAmounts
--		Drop Table #TmpEmpID
		Drop Table #CompleteDates
--		Drop Table #CheckDetails
--		Drop Table #CheckSummary

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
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