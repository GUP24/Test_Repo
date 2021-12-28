Create Procedure stage.sp_get_SI_ReportData_STDetailFunding  
(  
 @intSiReportAuditLogID int  
)  
  
As Begin

/*************************************************************************
Purpose : Returns Data for an STFunding SI Report
Inputs : mapSiReportAuditLogID
Returns : 
Created : 02/22/2013
History : 
*************************************************************************/

Declare @varMessage varchar(255)  
Declare @varSPName varchar(50)  

Declare @intSiReportConfigID int
Declare @intBASReportID int
Declare @dtBASRunDate date
Declare @varPayGroupFilter varchar(max)
Declare @varPegChoiceFilter varchar(200)
Declare @varDivisionFilter varchar(max)
Declare @varReportGroupFilter varchar(200)
Declare @varReportLocationFilter varchar(200)
Declare @varNoteCodeFilter varchar(100)
Declare @varTakeovers varchar(20)  

Declare @bitAllPayGroups bit
Declare @bitAllDivisions bit
Declare @bitAllPegChoices bit
Declare @bitAllReportGroups bit
Declare @bitAllReportLocations bit

Declare @varNoFilterDisplay varchar(3) = 'All'

Begin Try
  
	/*************************************************************************
	 Get mapSiReportConfigID And Filters
	*************************************************************************/
	Select
		@intSiReportConfigID = AL.mapSiReportConfigID,
		@varPayGroupFilter = RC.PayGroupFilter,
		@varDivisionFilter = RC.DivisionFilter,
		@varPegChoiceFilter = RC.PegChoiceFilter,
		@varReportGroupFilter = RC.ReportGroupFilter,
		@varReportLocationFilter = RC.ReportLocationFilter,
		@varNoteCodeFilter = RC.NoteCodeFilter,
		@intBASReportID = RC.BASReportID,
		@dtBASRunDate = RC.BASRunDate,
		@varTakeovers = RC.Takeovers  

	From mapSiReportAuditLog AL
	Inner Join mapSiReportConfig RC
		On AL.mapSiReportConfigID = RC.mapSiReportConfigID
	Where AL.mapSiReportAuditLogID = @intSiReportAuditLogID

	/*************************************************************************  
	 Handle Filters With Dashes  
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
	Set @varTakeovers =	Case
							When @varTakeovers = 'Include' Then 'Y,N'
							When @varTakeovers = 'Exclude' Then 'N'
							When @varTakeovers = 'Only' Then 'Y'
						End  

	/*************************************************************************
	 Get Report Data And Filters
	*************************************************************************/
	Select
		Filters.PayGroupFilter,
		Filters.DivisionFilter,
		Filters.PegChoiceFilter,
		Filters.ReportGroupFilter,
		Filters.ReportLocationFilter,
		Case When Filters.DivisionFilter = 'ALL' Then 'ALL' Else RTrim(CS.DivisionName) End as DivisionName,
		RTrim(CS.ProductDescription) as ProductDescription,
		RTrim(CS.ReportLocation) as ReportLocation,
		RTrim(CS.ReportGroup) as ReportGroup,
		RTrim(CS.PayGroupDescription) as PayGroupDescription,
		RTrim(CS.EligibilityDescription) as EligibilityDescription,
		RTrim(CS.ClaimStatus) as ClaimStatus,
		RTrim(CS.ReportLocationCode) as ReportLocationCode,
		RTrim(CS.ReportGroupCode) as ReportGroupCode,
		Case PS.PaymentMethod
			When 'EFT' Then RTrim (CS.EligibilityDescription) + '(EFT)'
			Else RTrim (CS.EligibilityDescription) + '(Check)'
		End As PaymentMethod,
		Sum (PS.PaymentAmount) As AmountPayable,
		Sum (PD.FederalTax) As FederalTax,
		Sum (PD.StateTax) As StateTax,
		Sum (PD.SocialSecurity) As SocialSecurity,
		Sum (PD.Medicare) As Medicare,
		Sum (PD.OtherDeductions) As OtherDeductions,
		Sum (PD.EmployerSocialSecurity) As EmployerSocialSecurity,
		Sum (PD.EmployerMedicare) As EmployerMedicare
	From mapSiReportConfig RC 
	Inner Join ociClaimSummary CS 
		On	RC.BASReportID = CS.ReportID 
		And RC.BASRunDate = CS.RunDate 
	Inner Join ociPaymentSummary PS
		On	PS.ClaimID = CS.ClaimID
		And	PS.ReportID = CS.ReportID 
		And	PS.RunDate = CS.RunDate 
	Inner Join (Select
					PD.ClaimID,
					PD.PaymentID,
					PD.ReportID,
					PD.RunDate,
					Sum (Case When PD.ComponentCode = 'FIT' Then PD.ComponentAmount Else 0 End) As FederalTax,
					Sum (Case When PD.ComponentCode = 'SIT' Then PD.ComponentAmount Else 0 End) As StateTax,
					Sum (Case When PD.ComponentCode = 'SSTX' Then PD.ComponentAmount Else 0 End) As SocialSecurity,
					Sum (Case When PD.ComponentCode = 'MDTX' Then PD.ComponentAmount Else 0 End) As Medicare,
					Sum (Case When PD.ComponentType = 'DST' And PD.ComponentCode Not In ('FIT','SIT','SSTX','MDTX') Then PD.ComponentAmount Else 0 End) As OtherDeductions,
					Sum (Case When PD.ComponentCode = 'SSTX' Then PD.ComponentAmount Else 0 End) As EmployerSocialSecurity,
--					Sum (Case When PD.ComponentCode = 'SSTXER' Then PD.ComponentAmount Else 0 End) As EmployerSocialSecurity,
					Sum (Case When PD.ComponentCode = 'MDTX' Then PD.ComponentAmount Else 0 End) As EmployerMedicare
				From ociPaymentDetail PD
				Group By
					PD.ClaimID,
					PD.PaymentID,
					PD.ReportID,
					PD.RunDate) PD
		On	PD.ClaimID = PS.ClaimID
		And	PD.PaymentID = PS.PaymentID
		And	PD.ReportID = PS.ReportID 
		And	PD.RunDate = PS.RunDate 
	 Inner Join 
	 ( 
		Select * From 
			( 
				Select items as PayGroupFilter 
				From Split ((Select @varPayGroupFilter Where @bitAllPayGroups = 0), ',') 
				Union 
				Select Distinct PayGroup 
				From ociClaimSummary 
				Where ReportID = @intBASReportID 
				And RunDate = @dtBASRunDate 
				And @bitAllPayGroups = 1 
			) PayGroup 
		Cross Join 
			( 
				Select items as DivisionFilter 
				From SPLIT((Select @varDivisionFilter Where @bitAllDivisions = 0), ',') 
				Union 
				Select Distinct DivisionNumber 
				From ociClaimSummary 
				Where ReportID = @intBASReportID 
				And RunDate = @dtBASRunDate 
				And @bitAllDivisions = 1 
			) Division 
		Cross Join 
			( 
				Select items as PegChoiceFilter 
				From SPLIT((Select @varPegChoiceFilter Where @bitAllPegChoices = 0), ',') 
				Union 
				Select Distinct ProductEligibilityGroup + ' ' + Choice 
				From ociClaimSummary 
				Where ReportID = @intBASReportID 
				And RunDate = @dtBASRunDate 
				And @bitAllPegChoices = 1 
			) PegChoice 
		Cross Join 
			( 
				Select items as ReportGroupFilter 
				From SPLIT((Select @varReportGroupFilter Where @bitAllReportGroups = 0), ',') 
				Union 
				Select Distinct ReportGroupCode 
				From ociClaimSummary 
				Where ReportID = @intBASReportID 
				And RunDate = @dtBASRunDate 
				And @bitAllReportGroups = 1 
			) ReportGroup 
		Cross Join 
			( 
				Select items as ReportLocationFilter 
				From SPLIT((Select @varReportLocationFilter Where @bitAllReportLocations = 0), ',') 
				Union 
				Select Distinct ReportLocationCode 
				From ociClaimSummary 
				Where ReportID = @intBASReportID 
				And RunDate = @dtBASRunDate 
				And @bitAllReportLocations = 1 
			) ReportLocation
		) Filters 
		On	(CS.PayGroup = Filters.PayGroupFilter OR Filters.PayGroupFilter = @varNoFilterDisplay) 
		And (CS.DivisionNumber = Filters.DivisionFilter OR Filters.DivisionFilter = @varNoFilterDisplay) 
		And (CS.ProductEligibilityGroup + ' ' + CS.Choice = Filters.PegChoiceFilter OR Filters.PegChoiceFilter = @varNoFilterDisplay) 
		And (CS.ReportGroupCode = Filters.ReportGroupFilter OR Filters.ReportGroupFilter = @varNoFilterDisplay) 
		And (CS.ReportLocationCode = Filters.ReportLocationFilter OR Filters.ReportLocationFilter = @varNoFilterDisplay) 
	Where	RC.mapSiReportConfigID = @intSiReportConfigID 
		And CS.TakeoverIndicator In (Select * From Split(@varTakeovers,','))  
	Group By
		Case When Filters.DivisionFilter = 'ALL' Then 'ALL' Else RTrim(CS.DivisionName) End,
		RTrim(CS.ProductDescription),
		RTrim(CS.ReportLocation),
		RTrim(CS.ReportGroup),
		RTrim(CS.PayGroupDescription),
		RTrim(CS.EligibilityDescription),
		RTrim(CS.ClaimStatus),
		Filters.PayGroupFilter,
		Filters.DivisionFilter,
		Filters.PegChoiceFilter,
		Filters.ReportGroupFilter,
		Filters.ReportLocationFilter,
		CS.ReportLocationCode,
		CS.ReportGroupCode,
		Case PS.PaymentMethod
			When 'EFT' Then RTrim (CS.EligibilityDescription) + '(EFT)'
			Else RTrim (CS.EligibilityDescription) + '(Check)'
		End
	Order By
		Filters.PayGroupFilter,
		Filters.DivisionFilter,
		Filters.PegChoiceFilter,
		Filters.ReportGroupFilter,
		Filters.ReportLocationFilter,
		CS.ReportLocationCode,
		CS.ReportGroupCode,
		Case PS.PaymentMethod
			When 'EFT' Then RTrim (CS.EligibilityDescription) + '(EFT)'
			Else RTrim (CS.EligibilityDescription) + '(Check)'
		End

	End Try
	
	Begin Catch
  
		--Get the SP Name  
		SELECT @varSPName = OBJECT_NAME(@@PROCID)  
	   
		-- Store the Error Message in the var  
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
	   
		--This will Raise the Error with the SP Name :: Error Message Set Above  
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	  
		RAISERROR(@varMessage, 16, 1)  
	  
	End Catch
  
End

go
dba.stagetodbo
go
