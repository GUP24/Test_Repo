Create Procedure stage.sp_get_SI_ReportData_PYLIST_Detail_V2 (@intSiReportAuditLogID int)

As Begin

/*************************************************************************
Purpose : Returns Data for an PYLIST Detail Report
Inputs : mapSiReportAuditLogID
Returns :
Created : 03/15/2013
History :

Jeremy Gannaway 07/19/2013 QC# 180209
-Changed @varPayGroupFilter and @varDivisionFilter to be varchar(max)

*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @intSiReportConfigID int
	Declare @intBAsReportID int
	Declare @dtBAsRunDate date
	Declare @varPayGroupFilter varchar(max)
	Declare @varPegChoiceFilter varchar(200)
	Declare @varDivisionFilter varchar(max)
	Declare @varReportGroupFilter varchar(200)
	Declare @varReportLocationFilter varchar(200)
	Declare @varNoteCodeFilter varchar(100)
	Declare @varTakeOvers varchar(20)

	Declare @bitAllPayGroups bit
	Declare @bitAllDivisions bit
	Declare @bitAllPegChoices bit
	Declare @bitAllReportGroups bit
	Declare @bitAllReportLocations bit

	Declare @varNoFilterDisplay varchar(3) = 'All'

	Begin Try

		/*************************************************************************
		Get mapSiReportConfigID and Filters
		*************************************************************************/
		Select
			@intSiReportConfigID = AL.mapSiReportConfigID,
			@varPayGroupFilter = RC.PayGroupFilter,
			@varDivisionFilter = RC.DivisionFilter,
			@varPegChoiceFilter = RC.PegChoiceFilter,
			@varReportGroupFilter = RC.ReportGroupFilter,
			@varReportLocationFilter = RC.ReportLocationFilter,
			@varNoteCodeFilter = RC.NoteCodeFilter,
			@intBAsReportID = RC.BAsReportID,
			@dtBAsRunDate = RC.BAsRunDate,
			@varTakeOvers = RC.TakeOvers
		From mapSiReportAuditLog AL
		Inner Join mapSiReportConfig RC
			On	AL.mapSiReportConfigID = RC.mapSiReportConfigID
		Where	AL.mapSiReportAuditLogID = @intSiReportAuditLogID

		/*************************************************************************
		Handle Filters With DAshes
		*************************************************************************/
		Exec sp_transform_SI_Report_Filters @varPayGroupFilter, @varPayGroupFilter output
		Exec sp_transform_SI_Report_Filters @varDivisionFilter, @varDivisionFilter output


		/*************************************************************************
		Set Filter Variables
		*************************************************************************/
		Set @bitAllPayGroups = Case When @varPayGroupFilter = 'All' Then 1 Else 0 End
		Set @bitAllDivisions = Case When @varDivisionFilter = 'All' Then 1 Else 0 End
		Set @bitAllPegChoices = Case When @varPegChoiceFilter = 'All' Then 1 Else 0 End
		Set @bitAllReportGroups = Case When @varReportGroupFilter = 'All' Then 1 Else 0 End
		Set @bitAllReportLocations = Case When @varReportLocationFilter= 'All' Then 1 Else 0 End

		Set @varPayGroupFilter = Case When @varPayGroupFilter = '' Then @varNoFilterDisplay Else @varPayGroupFilter End
		Set @varDivisionFilter = Case When @varDivisionFilter = '' Then @varNoFilterDisplay Else @varDivisionFilter End
		Set @varPegChoiceFilter = Case When @varPegChoiceFilter = '' Then @varNoFilterDisplay Else @varPegChoiceFilter End
		Set @varReportGroupFilter = Case When @varReportGroupFilter = '' Then @varNoFilterDisplay Else @varReportGroupFilter End
		Set @varReportLocationFilter= Case When @varReportLocationFilter= '' Then @varNoFilterDisplay Else @varReportLocationFilter End

		Set @varTakeOvers = Case
								When @varTakeOvers = 'Include' Then 'Y,N'
								When @varTakeOvers = 'Exclude' Then 'N'
								When @varTakeOvers = 'Only' Then 'Y'
							End

		/*************************************************************************
		Get Report Data and Filters
		*************************************************************************/

		Select
			PD.ReportID,
			PD.RunDate,
			PD.ClaimID,
			PD.PaymentID,
			Rtrim(PD.ComponentCode) As 'ComponentCode',
			PD.ComponentType,
			Rtrim(ComponentDescription) + Case When LEN(JurisdictionCode)>0 Then ' - ' Else '' End + LTRIM(Rtrim(JurisdictionCode)) As 'ComponentDescription',
			PD.ComponentAmount,
			PD.ComponentBeginDate,
			PD.ComponentEndDate,
			Row_Number() Over
				(
				Partition By PD.ClaimID,PD.PaymentID,PD.ComponentType
				Order By PD.ComponentBeginDate
				) As RowNumber
		Into #PaymentComponents
		From ociPaymentDetail PD
		Where
				PD.ReportID = @intBAsReportID
			And	PD.RunDate = @dtBAsRunDate
			And	PD.ComponentType In ('BEN')
			And PD.ComponentAmount<>0


		Insert Into #PaymentComponents
		Select
			PD.ReportID,
			PD.RunDate,
			PD.ClaimID,
			PD.PaymentID,
			Rtrim(PD.ComponentCode) As 'ComponentCode',
			PD.ComponentType,
			Rtrim(ComponentDescription) + Case When LEN(JurisdictionCode)>0 Then ' - ' Else '' End + LTRIM(Rtrim(JurisdictionCode)) As 'ComponentDescription',
			PD.ComponentAmount,
			PD.ComponentBeginDate,
			PD.ComponentEndDate,
			Row_Number() Over
				(
				Partition	By PD.ClaimID,PD.PaymentID,PD.ComponentType
				Order By
				PD.ComponentDescription
				) As RowNumber
		From ociPaymentDetail PD
		Where	PD.ReportID = @intBAsReportID
			And	PD.RunDate = @dtBAsRunDate
			And	PD.ComponentType IN ('OFF','DST')
			And	PD.ComponentAmount<>0

		/* This Temp Table will hold the total number of rows to display per payment */
		Select
			PS.RunDate,
			PS.ReportID,
			PS.ClaimID,
			PS.PaymentID,
			IsNull(cmp.RowNumber,1) As 'RowNumber'
		Into #Payments
		From ociPaymentSummary PS
		Left Join (	Select Distinct
						RowNumber,
						PaymentID
					From #PaymentComponents) cmp On	cmp.PaymentID=PS.PaymentID
					Where	PS.ReportID = @intBAsReportID
						And	PS.RunDate = @dtBAsRunDate
						And (	(PS.GrossBenefitCOveragePeriod <> 0 or PS.PaymentAmount<>0 OR NetPayableAmount <>0)
							or Exists (Select Top 11 * From #PaymentComponents Where PaymentID=PS.PaymentID))

		Select Distinct
			PD.ClaimID,
			PD.PaymentID,
			Sum (Case When PD.ComponentType = 'OFF' And ComponentDescription Like '%Worker%Comp%' Then PD.ComponentAmount Else 0 End) As 'WCOffSet',
			Sum (Case When PD.ComponentType = 'OFF' And (ComponentDescription Like '%social%' or ComponentDescription = 'Estimated SS') Then PD.ComponentAmount Else 0 End) As 'SSOffSet',
			Sum (Case When PD.ComponentType = 'OFF' And ComponentDescription Like '%state%' Then PD.ComponentAmount Else 0 End) As 'StateOffSet',
			Sum (Case When PD.ComponentType = 'OFF'
						And ComponentDescription Not Like '%Worker%Comp%'
						And ComponentDescription Not Like '%social%' 
						And ComponentDescription <> 'Estimated SS'
						And ComponentDescription Not Like '%state%' Then PD.ComponentAmount Else 0 End) As 'AllOtherOffSets',
			Sum (Case When PD.ComponentType = 'OFF' Then PD.ComponentAmount Else 0 End) As 'TotalOffSets',
			Sum (Case When PD.ComponentType = 'DST' And ComponentDescription = 'Overpayment Reduction' Then PD.ComponentAmount Else 0 End) As 'OverpaymentReduction'
		Into #OffSets
		From ociPaymentDetail PD
		Where
				PD.ReportID = @intBAsReportID
			And	PD.RunDate = @dtBAsRunDate
			And	PD.ComponentType In ('OFF','DST')
			And PD.ComponentAmount <> 0
		Group By PD.ClaimId,
				PD.PaymentID

		Select Distinct
			PD.ClaimID,
			Max (PD.JurisdictionCode) As 'WorkState'
		Into #WorkState
		From ociPaymentDetail PD
		Where
				PD.ReportID = @intBAsReportID
			And	PD.RunDate = @dtBAsRunDate
		Group By PD.ClaimId

		Select Distinct
			P.RowNumber,
			DENSE_RANK() Over
				(
				Order By
				Filters.PayGroupFilter ,
				Filters.DivisionFilter,
				Filters.PegChoiceFilter ,
				Filters.ReportGroupFilter,
				Filters.ReportLocationFilter
				) As 'ReportGroupNumber',
			Filters.PayGroupFilter,
			Filters.DivisionFilter,
			Filters.PegChoiceFilter,
			Filters.ReportGroupFilter,
			Filters.ReportLocationFilter,
			CS.LastName,
			CS.FirstName,
			Case
				When PS.PayeeType='TRD' Then Rtrim(PS.AlternatePayeeLastName) + ', ' + Rtrim(PS.AlternatePayeeFirstName) + '*'
				Else Rtrim(CS.LAstName) + ', ' + Rtrim(CS.FirstName)
			End As 'Claimant Name',
			Case
				When PS.PayeeType!='TRD' Then Rtrim(PS.AlternatePayeeLastName) + Case When Len (PS.AlternatePayeeLAstName) > 0 Then ', ' End + Rtrim(PS.AlternatePayeeFirstName)
				Else Null
			End As 'Alternate Payee',
			Case RC.SSNDisplay
				When 'Full' Then Rtrim(TaxID)
				When 'Partial' Then RIGHT(Rtrim(TaxID), 4)
				Else ''
			End As 'Tax ID',
			TaxID As 'FullTaxID',
			CS.EmployeeID As 'Employee ID',
			IsNull(CONVERT(VARCHAR, DisabilityDate, 101), '') + Rtrim(DisabilityDateIndicator) As 'Disability_Date',
			IsNull(CONVERT(VARCHAR, BenefitBeginDate, 101), '') + Rtrim(BenefitBeginDateIndicator) As 'Benefit_Begin_Date',
			IsNull(CONVERT(VARCHAR, CertifiedThruDate, 101), '') + Rtrim(CertifiedThruDateIndicator) As 'Certified_Thru_Date',
			RIGHT('0000000000' + CAsT(PS.DisplayCheckNumber As VARCHAR),10) + Case When PS.PaymentMethod='EFT' Then '(EFT)' Else '(Check)' End As 'Check_Number',
			PS.ScheduleStartDate As 'Payment_Start_Date',
			PS.ScheduleEndDate As 'Payment_End_Date',
			PS.GrossBenefitCOveragePeriod As 'Gross_Benefit_For_Period',
			PS.PaymentAmount As 'Payment_Amount',
			PS.NetPayableAmount As 'Net_Payable_Amount',
			PD_BEN.ComponentAmount As 'Gross_Benefit',
			PD_BEN.ComponentBeginDate As 'Tier_Start_Date',
			PD_BEN.ComponentEndDate As 'Tier_End_Date',
--			Rtrim(PD_OFF.ComponentDescription) As 'OffSet_Description',
--			PD_OFF.ComponentCode As 'OffSet_Component_Code',
--			PD_OFF.ComponentAmount As 'OffSet_Amount',
--			PD_OFF.ComponentBeginDate As 'OffSet_Begin_Date',
--			PD_OFF.ComponentEndDate As 'OffSet_End_Date',
--			Rtrim(PD_DED.ComponentDescription) As 'Deduction_Code',
--			PD_DED.ComponentCode As 'Deduction_Component_Code',
--			PD_DED.ComponentAmount As 'Deduction_Amount',
--			PD_DED.ComponentBeginDate As Deduction_Begin_date,
--			PD_DED.ComponentEndDate As Deduction_End_date,
			Rtrim(CS.PayGroupDescription) As PayGroupDescription,
			Rtrim(CS.DivisionName) As DivisionName,
			Rtrim(CS.EligibilityDescription) As EligibilityDescription,
			Rtrim(CS.ReportGroup) As ReportGroup,
			Rtrim(CS.ReportLocation) As ReportLocation,
			Rtrim(CS.ProductDescription) As ProductDescription,
			CS.ClaimID,
			PS.PaymentID,
			PS.PreviousOverpaymentAmount As 'PreviousOverpaymentBalance',
			PS.OverpaymentRecOveryAmount As 'CurrentRecOveryAmount',
			PS.RepaymentAmount As 'CurrentRepaymentAmount',
			PS.OverpaymentBalance As 'CurrentOverpaymentBalance',
			PS.PayeeType,
			PS.PaymentMethod,
			PS_Primary.PaymentMethod As 'PrimaryPaymentMethod',
			Case When (PS_Primary.PaymentID IS Not Null) Then 1 Else 0 End As 'PrimaryPaymentExists',
			RR.PolicyNumber As 'Policy#',
			CS.DivisionNumber As 'Division#',
			CS.ProductEligibilityGroup As 'EligibilityGroup',
			CS.Choice As 'Choice',
			CS.LastWorkDate As 'LastDayWorked',
			RR.CheckDate As 'PaymentDate',
			CS.ClaimStatus As 'Status',
Null As 'StatusReason',
			IsNull (OS.WCOffSet,0.00) As 'WCOffSet',
			IsNull (OS.SSOffSet,0.00)  As 'SSOffSet',
			IsNull (OS.StateOffSet,0.00)  As 'StateOffSet',
			WS.WorkState As 'WorkState',
			IsNull (OS.AllOtherOffSets,0.00)  As 'AllOtherOffSets',
			IsNull (OS.TotalOffSets,0.00)  As 'TotalOffSets',
			IsNull (OS.OverpaymentReduction,0.00)  As 'OverpaymentReduction'
		From #Payments P
		Inner Join mapSiReportConfig RC
			On	P.RunDate=RC.BAsRunDate
			And	P.ReportID = RC.BAsReportID
		Inner Join ociClaimSummary CS
			On	p.ReportID= CS.ReportID
			And	p.RunDate = CS.RunDate
			And	p.ClaimID=cs.ClaimID
		Inner Join ociPaymentSummary PS
			On	CS.ClaimID= PS.ClaimID
			And	CS.ReportID = PS.ReportID
			And	CS.RunDate = PS.RunDate
			And	PS.PaymentID=P.PaymentID
		Left Join ociPaymentSummary PS_Primary
			On	CS.ClaimID= PS_Primary.ClaimID
			And	CS.RunDate = PS_Primary.RunDate
			And	PS_Primary.PayeeType!='TRD'
		Left Join #PaymentComponents PD_BEN
			On	PD_BEN.ClaimID=PS.ClaimID
			And	PD_BEN.PaymentID = PS.PaymentID
			And	PD_BEN.ComponentType='BEN'
			And	PD_BEN.RowNumber=P.RowNumber
		Left Join #PaymentComponents PD_OFF
			On	PD_OFF.ClaimID=PS.ClaimID
			And	PD_OFF.PaymentID = PS.PaymentID
			And	PD_OFF.ComponentType='OFF'
			And	PD_OFF.RowNumber=P.RowNumber
		Left Join #PaymentComponents PD_DED
			On	PD_DED.ClaimID=PS.ClaimID
			And	PD_DED.PaymentID = PS.PaymentID
			And	PD_DED.ComponentType='DST'
			And	PD_DED.RowNumber=P.RowNumber
		Left Join ociReportRequest RR
			On	RR.ReportID = CS.ReportID
			And	RR. RunDate = CS.RunDate
		Left Join #OffSets OS
			On	OS.ClaimId = P.ClaimId
			And	OS.PaymentID = P.PaymentID
		Left Join #WorkState WS
			On	WS.ClaimId = P.ClaimId
		Inner Join (Select *
					From (	Select Items As PayGroupFilter
							From Split ((Select @varPayGroupFilter Where @bitAllPayGroups = 0), ',')
							Union
							Select Distinct PayGroup
							From ociClaimSummary
							Where	ReportID = @intBAsReportID
								And	RunDate = @dtBAsRunDate
								And	@bitAllPayGroups = 1) PayGroup
					Cross Join (	Select Items As DivisionFilter
									From Split ((Select @varDivisionFilter Where @bitAllDivisions = 0), ',')
								Union
									Select Distinct DivisionNumber
									From ociClaimSummary
									Where	ReportID = @intBAsReportID
										And	RunDate = @dtBAsRunDate
										And	@bitAllDivisions = 1) Division
					Cross Join (	Select items As PegChoiceFilter
									From Split((Select @varPegChoiceFilter Where @bitAllPegChoices = 0), ',')
								Union
									Select Distinct ProductEligibilityGroup + ' ' + Choice
									From ociClaimSummary
									Where	ReportID = @intBAsReportID
										And	RunDate = @dtBAsRunDate
										And	@bitAllPegChoices = 1) PegChoice
					Cross Join (	Select items As ReportGroupFilter
									From Split((Select @varReportGroupFilter Where @bitAllReportGroups = 0), ',') 
								Union
									Select Distinct ReportGroupCode
									From ociClaimSummary
									Where	ReportID = @intBAsReportID
									And	RunDate = @dtBAsRunDate
									And	@bitAllReportGroups = 1) ReportGroup
					Cross Join (	Select items As ReportLocationFilter
									From Split((Select @varReportLocationFilter Where @bitAllReportLocations = 0), ',')
								Union
									Select Distinct ReportLocationCode
									From ociClaimSummary
									Where	ReportID = @intBAsReportID
										And	RunDate = @dtBAsRunDate
										And	@bitAllReportLocations = 1) ReportLocation) Filters
			On	(CS.PayGroup = Filters.PayGroupFilter OR Filters.PayGroupFilter = @varNoFilterDisplay)
				And	(CS.DivisionNumber = Filters.DivisionFilter OR Filters.DivisionFilter = @varNoFilterDisplay)
				And	(CS.ProductEligibilityGroup + ' ' + CS.Choice = Filters.PegChoiceFilter OR Filters.PegChoiceFilter = @varNoFilterDisplay)
				And	(CS.ReportGroupCode = Filters.ReportGroupFilter OR Filters.ReportGroupFilter = @varNoFilterDisplay)
				And	(CS.ReportLocationCode = Filters.ReportLocationFilter OR Filters.ReportLocationFilter = @varNoFilterDisplay)
		Where	RC.mapSiReportConfigID = @intSiReportConfigID
			And	CS.TakeOverIndicator In (Select * From Split(@varTakeOvers,','))
		Order By CS.LAstName ,CS.FirstName

	End Try

	Begin Catch
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + CAst(ERROR_NUMBER() As varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + CAst(ERROR_LINE() As varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		RaisError(@varMessage, 16, 1)

	End Catch
End
Go

Exec dba.stagetodbo
Go


