
CREATE PROCEDURE [stage].[stp_SaveNYPersonCoverage]
(
	@EffectiveDate smalldatetime  = Null,
	@PersonsID int,
	@PersonsCoverageID int = Null,
	@EventsID int,
	@EventDate smalldatetime,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@PCPName1 varchar(100)  = Null,
	@PCPName2 varchar(100) = Null,
	@EmptyFlag tinyint,
	@TaxFlag tinyint,
	@EOIRequiredFlag varchar(5),
	@CoverageLevelsID int = 0,
	@Volume decimal (18,4),
	@PayPeriodCostPre decimal(18,4),
	@GoalAmount decimal(18,4),
	@Rate decimal(18,4),
	@Premium decimal(8,4),
	@MonthlyCostPre decimal(18,4),
	@ApprovalFlag varchar(20) ,
	@ProofDocument varchar(100) = Null,
	@ProofRequiredDate smalldatetime = Null,
	@AuditLogonID int,
	@PayPeriodCostPost decimal(18,4),
	@MonthlyCostPost decimal(18,4),
	@EstPatient1 int = 0,
	@EstPatient2 int = 0,
	@VolumeAge int = 0,
	@OriginalVolume decimal(18,4)  = Null,
	@RatePer decimal(18,4) = 0,
	@LevelString varchar(100) = Null,
	@ApprovedOptionsID int = 0,
	@ApprovedVolume decimal(18,4)  = Null,
	@ApprovedCoverageLevelsID int = 0,
	@ApprovedLevelString varchar(100) = Null,
	@intCode		SMALLint OUTPUT,
	@datEffDate		smalldatetime OUTPUT,
	@intPerCovID		int OUTPUT
	
)
/******************************************************************************************
PROCEDURE NAME:	stp_SavePersonCoverage
AUTHOR:		yogesh
DATE CREATED:	1/17/2005
DESCRIPTION:	Save/Updates AppPersonCoverage and PendingPersCoverage tables
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
2/17/2005	Subhash		EOI Rewrite on Dependency Election.
4/13/2005	yogesh			Release 6.6 -- Project 66-09-- TD 2180 : In case the product/option is grandfathered or the product supports frozen costs and if the 
							current election requires EOI, ensure that costs get carry forwarded from the current election.
5/5/2005	yogesh			added code for the new ID generation, project 66-16						
4/2/2009	Subhash		passed Effective date is considered for HSA product (type=14)
********************************************************************************************/

AS

/**Declare	@EffectiveDate smalldatetime  ,
		@PersonsID int,
		@PersonsCoverageID int ,
		@EventsID int,
		@EventDate smalldatetime,
		@EmployersID int,
		@ProductsID int,
		@OptionsID int,
		@PCPName1 varchar(100) ,
		@PCPName2 varchar(100) ,
		@EmptyFlag tinyint,
		@TaxFlag tinyint,
		@EOIRequiredFlag varchar(5),
		@CoverageLevelsID int ,
		@Volume decimal (18,2),
		@PayPeriodCostPre decimal(18,2),
		@GoalAmount decimal(18,2),
		@Rate decimal(18,2),
		@Premium decimal(8,2),
		@MonthlyCostPre decimal(18,2),
		@ApprovalFlag varchar(20) ,
		@ProofDocument varchar(100) ,
		@ProofRequiredDate smalldatetime ,
		@AuditLogonID int,
		@PayPeriodCostPost decimal(18,2),
		@MonthlyCostPost decimal(18,2),
		@EstPatient1 int ,
		@EstPatient2 int ,
		@VolumeAge int ,
		@OriginalVolume decimal(18,2) ,
		@RatePer decimal(18,2),
		@LevelString varchar(100),
		@ApprovedOptionsID int ,
		@ApprovedVolume decimal(18,2),
		@ApprovedCoverageLevelsID int ,
		@intCode smallint ,
		@intAppPerrecordID int ,
		@datEffDate	smalldatetime ,
		@intPerCovID int


Select  	@EffectiveDate = '',
		@PersonsID = 214170,
		@PersonsCoverageID = 0,
		@EventsID = 2,
		@EventDate = '1/18/2005',
		@EmployersID = 1,
		@ProductsID = 3,
		@OptionsID = 6,
		@PCPName1 = '',
		@PCPName2 = '',
		@EmptyFlag = 0,
		@TaxFlag = 0,
		@EOIRequiredFlag = 'True',
		@CoverageLevelsID = -1,
		@Volume = 300000,
		@PayPeriodCostPre = 0,
		@GoalAmount =0,
		@Rate = 1000,
		@Premium = 78.78,
		@MonthlyCostPre = 0,
		@ApprovalFlag = 'Approved',
		@ProofDocument = 'Evidence of Insurability',
		@ProofRequiredDate = '1/31/2005',
		@AuditLogonID = 3,
		@PayPeriodCostPost = 34.34,
		@MonthlyCostPost = 68.68,
		@EstPatient1 = 0,
		@EstPatient2 = 0,
		@VolumeAge = 0,
		@OriginalVolume = null,
		@RatePer = .7896,
		@LevelString = '',
		@ApprovedOptionsID = 4,
		@ApprovedVolume = 100000,
		@ApprovedCoverageLevelsID  =  0
**/


-- Variable Declaration


SET NOCOUNT ON

-- VARIABLE DECLARATION START
---NextYearPersonCoverage Table Variables
DECLARE	@PersonsCoverageID_NYPC int,@PersonsID_NYPC int,@ProductsID_NYPC	int,@OptionsID_NYPC int,@EmployersID_NYPC int,
			@eeCoverageLevelsID_NYPC int,@CoverageBeginDate_NYPC smalldatetime,@CoverageChangeDate_NYPC smalldatetime,
			@CoverageEndDate_NYPC smalldatetime,@ProductStartDate_NYPC smalldatetime,@CarrierStartDate_NYPC smalldatetime,
			@CarrierTerminationDate_NYPC smalldatetime,@ProdOptCovTerminationDate_NYPC smalldatetime,
			@CoverageCostChangeDate_NYPC smalldatetime,@PseudoSSN_NYPC varchar(15),@eeElectionTypeID_NYPC int,
			@eeEventID_NYPC int,@EventDate_NYPC smalldatetime,@PCPName1_NYPC varchar(100),@PCPName2_NYPC varchar(100),
			@PayPeriodCostPre_NYPC decimal(18,4),@PayPeriodCostPost_NYPC decimal(18,4),@GoalAmount_NYPC decimal(18,4),
			@MonthlyCostPre_NYPC decimal(18,4),@MonthlyCostPost_NYPC decimal(18,4),@MonthlyPremium_NYPC decimal(18,4),
			@Volume_NYPC decimal(18,4),@EmployerKey_NYPC varchar(30),@Rate_NYPC decimal(18,4),@TaxFlag_NYPC int,
			@ConfirmationFlag_NYPC tinyint,@ConfirmationDateTime_NYPC smalldatetime,@DataChangeDate_NYPC smalldatetime,
			@AuditLogonID_NYPC int,@EstPCP1_NYPC tinyint,@EstPCP2_NYPC tinyint,@RatePer_NYPC decimal(18,4),
			@VolumeAge_NYPC int,@OriginalVolume_NYPC decimal(18,4),@AssignmentDate_NYPC smalldatetime
			

---NextYearPendingPersCoverage Table Variables
DECLARE	@PersonsCoverageID_NYPPC int,@PersonsID_NYPPC int,@ProductsID_NYPPC int,@OptionsID_NYPPC int,@EmployersID_NYPPC int,
			@eeCoverageLevelsID_NYPPC int,@CoverageBeginDate_NYPPC smalldatetime,@CoverageChangeDate_NYPPC smalldatetime,
			@CoverageEndDate_NYPPC smalldatetime,@ProductStartDate_NYPPC smalldatetime,@CarrierStartDate_NYPPC smalldatetime,
			@CarrierTerminationDate_NYPPC smalldatetime,@ProdOptCovTerminationDate_NYPPC smalldatetime,@CoverageCostChangeDate_NYPPC smalldatetime,
			@PseudoSSN_NYPPC varchar(15),@eeElectionTypeID_NYPPC int,@eeEventID_NYPPC int,@EventDate_NYPPC	smalldatetime,
			@PCPName1_NYPPC varchar(100),@PCPName2_NYPPC varchar(100),@PayPeriodCostPre_NYPPC decimal(18,4),
			@PayPeriodCostPost_NYPPC decimal(18,4),@GoalAmount_NYPPC decimal(18,4),@MonthlyCostPre_NYPPC decimal(18,4),
			@MonthlyCostPost_NYPPC decimal(18,4),@MonthlyPremium_NYPPC decimal(18,4),@Volume_NYPPC decimal(18,4),@EmployerKey_NYPPC varchar(30),
			@eeApprovalFlagID_NYPPC int,@ApprovedBy_NYPPC varchar(50),@ApprovalDate_NYPPC smalldatetime,@RejectionReason_NYPPC varchar(255),
			@ProofDocument_NYPPC varchar(100),@ProofSubmissionDate_NYPPC smalldatetime,@ProofRequiredDate_NYPPC smalldatetime,
			@Rate_NYPPC decimal(18,4),@TaxFlag_NYPPC tinyint,@ConfirmationFlag_NYPPC tinyint,@ConfirmationDateTime_NYPPC smalldatetime,
			@DataChangeDate_NYPPC smalldatetime,@AuditLogonID_NYPPC int,@EstPCP1_NYPPC tinyint,@EstPCP2_NYPPC tinyint,
			@RatePer_NYPPC decimal(18,4),@Contribution Decimal(18,2),@VolumeAge_NYPPC int,@OriginalVolume_NYPPC decimal(18,4),
			@AssignmentDate_NYPPC smalldatetime
--Local Variables
DECLARE	@intEOIProcFlag	tinyint,@intEOISLProcFlag tinyint,@csrPerBenefit CURSOR,@strPCPName1_csr varchar(100),@strPCPName2_csr varchar(100),
			@fltPayPeriodCost_csr decimal(18,4),@fltGoalAmount_csr decimal(18,4),@datCoveBegindate_csr smalldatetime,
			@datCoveChangeDate_csr smalldatetime,@inteeProdTypeID smallint,@fltPayCost decimal(18,4),@fltMonCost decimal(18,4),
			@fltPremium decimal(18,4),@fltRate decimal(18,4),@fltRatePer decimal(18,4),@fltNewVolume decimal(18,4),@fltCost decimal(18,4),
			@intRowCount_NYPC tinyint,@intRowCount_NYPPC tinyint,@fltSalCorridor decimal(18,4),@intNumPaychecks smallint,
			@fltGoalAmount decimal(18,4),@intExtCarrierID int,@intNewCarrierId int,@EmployerKey varchar(30),@OptionsID_csr int, 
			@PseudoSSN_csr varchar(15),@fltVolume_csr decimal(18,4),@ProductStartDate_csr smalldatetime,@EstPCP1_csr tinyint,
			@EstPCP2_csr tinyint,@CarrierStartDate_csr smalldatetime,@BillingCode_csr varchar(30),@PriorCoverageMonth_csr int,
			@AssignmentDate_csr smalldatetime,@OptFlag int,@intAppPersRecID_crs int,
			@LevelString1 varchar(100),@EOILevelFlag int,@NewLevelVolume decimal(18,2),@AppLevelFlag int,@intCoverageLevelsID_csr int

	
DECLARE 	@fCoverageAmount decimal(18,8),@AddPendDepEOIRecord int, @PayPeriodCostPost_DPPC decimal(18,4), @PayPeriodCostPre_DPPC decimal(18,4),
			@MonthlyCostPost_DPPC decimal(18,4), @MonthlyCostPre_DPPC decimal(18,4), @ProofDocument_DPPC varchar(100), @PendingPersRecordID_DPPC int,
			@DepProdFlag int, @bDepProductFlag int, @DepEOIFlag int
			
DECLARE 	@eeElectionTypeID_DPPC int, @ClassDate smalldatetime

DECLARE 	@CreditProcessFlag tinyint, @FormulaValuesID int, @Credits decimal(18,4), @CrRetVal int

DECLARE	@datHireDate smalldatetime,@datPPSDate_P smalldatetime

DECLARE @Nullstr varchar(50)

DECLARE @blnEOIFlag tinyint,@ApprovedOriginalVolume decimal(18,4)

DECLARE	@GrandFatherProductFlag tinyint,@GrandFatherOptionFlag tinyint,@FrozenCostFlag tinyint,@CvgEndDate_PC smalldatetime,
			@OptionsID_PC int, @AmountEntryType int
Declare @cydPayPeriodCost decimal(18,2), @cydMonthlyCost decimal(18,2), @cydPremium decimal(18,2)

-- VARIABLE DECLARATION END

-- VARIABLE INITIALIZATION START
Set @Nullstr = NULL
Set @CreditProcessFlag = 0
Set @ConfirmationFlag_NYPPC = 0
Set @ConfirmationFlag_NYPC = 0
-- VARIABLE INITIALIZATION END

IF @PersonsID > 0
BEGIN
--	EXEC stp_GetNextYearEffectiveDate @PersonsID1, @ProductsID1, @EmployersID1, @EventsID1, @EventDate1, @EffectiveDate1, @datEffDate OUTPUT

	/** DELETE DATA FROM NEXTYEAR TABLES BEFORE WORKING ON A NEW RECORD **/
	DELETE NextYearDependentCoverage 
	FROM NextYearDependentCoverage NYDC INNER JOIN NextYearPersonCoverage NYPC ON NYDC.PersonsCoverageID = NYPC.PersonsCoverageID 
	WHERE NYPC.PersonsID = @PersonsID And NYPC.ProductsID = @ProductsID
	
	-- Beneficiary Coverage Percents
	--SELECT * FROM NextYearBenCvgPer
	DELETE FROM NextYearBenCvgPer
	WHERE PersonsID = @PersonsID And ProductsID = @ProductsID
	
	--Pending persons level coverage:
	--select * from nextyearpendingperslevelcoverage
	DELETE NextYearPendingPersLevelCoverage 
	FROM NextYearPendingPersLevelCoverage NYPPLC INNER JOIN NextYearPendingPersCoverage NYPPC ON NYPPLC.PersonsCoverageID = NYPPC.PersonsCoverageID 
	WHERE NYPPC.PersonsID = @PersonsID And NYPPC.ProductsID = @ProductsID
	
	--Pending persons coverage:
	--select * from nextyearpendingperscoverage
	DELETE FROM NextYearPendingPersCoverage
	WHERE PersonsID = @PersonsID And ProductsID = @ProductsID
	
	--persons level coverage:
	--select * from nextyearpersonslevelcoverage
	DELETE NextYearPersonsLevelCoverage
	FROM NextYearPersonsLevelCoverage NYPLC 
		INNER JOIN NextYearPersonCoverage NYPC ON NYPLC.PersonsCoverageID = NYPC.PersonsCoverageID 
	WHERE NYPC.PersonsID = @PersonsID And NYPC.ProductsID = @ProductsID
	--persons coverage:
	--select * from nextyearpersoncoverage
	DELETE FROM NextYearPersonCoverage
	WHERE PersonsID = @PersonsID And ProductsID = @ProductsID


	SELECT	@datHireDate = HireDate, @ClassDate = ClassDate,@intNumPayChecks  = nypc.NbOfPayChecks
	FROM	Persons p
			INNER JOIN NextYearSalaries nysl ON nysl.PersonsID = p.PersonsID
			INNER JOIN NextYearPayCycle nypc ON nysl.PayCycleID = nypc.PayCycleID
	WHERE	p.PersonsID = @PersonsID

	SELECT	@datPPSDate_P = ProductPlanStartDate,@fltSalCorridor = SalaryCorridor,@intEOIProcFlag	= EOIProcessFlag,
				@intEOISLProcFlag = EOIStepLimitProcessFlag,@inteeProdTypeID = eeProductTypeID,
				@GrandFatherProductFlag  =GrandFatherProductFlag,@FrozenCostFlag = FrozenCostFlag, @AmountEntryType = AmountEntryType
	FROM	NextYearProducts
	WHERE 	ProductsId = @ProductsID

	Select 	@OptFlag = OptOutFlag,@GrandFatherOptionFlag = GrandFatherOptionFlag
	from 	NextYearOptions 
	where 	OptionsID = @OptionsID and EmployersID = @EmployersID and ProductsID = @ProductsID

	-- Calculate Effective date
	if (@inteeProdTypeID =9 or @inteeProdTypeID = 14)
		set @datEffDate = @EffectiveDate
	else
		EXEC stp_GetNextYearEffectiveDate @PersonsID,  @EmployersID, @ProductsID, 1, @datHireDate, @EffectiveDate, @datEffDate OUTPUT, @OptionsID

		


	IF DATEDIFF(DAY, @datPPSDate_P, @datEffDate) > 0
		Set @datEffDate = @datEffDate
	ELSE
		Set @datEffDate = @datPPSDate_P

	--Select @datEffDate
	--Check current year Benefit
	EXEC Stp_GetCurrentYearPersonBenefit_CYSave @PersonsID, @ProductsID, @EmployersID, @datEffDate, @csrResults = @csrPerBenefit OUTPUT
	FETCH NEXT FROM @csrPerBenefit into 	@strPCPName1_csr, @strPCPName2_csr, @fltPayPeriodCost_csr, @fltGoalAmount_csr, @datCoveBegindate_csr, 
											@datCoveChangeDate_csr, @fltVolume_csr, @OptionsID_csr, @PseudoSSN_csr, @ProductStartDate_csr,
											@CarrierStartDate_csr, @EstPCP1_csr, @EstPCP2_csr, @BillingCode_csr, @PriorCoverageMonth_csr,
											@AssignmentDate_csr, @intAppPersRecID_crs,@intCoverageLevelsID_csr
	CLOSE @csrPerBenefit
	DEALLOCATE @csrPerBenefit

	-- Get Employer Key
	Select 	@EmployerKey = employerKey,@OptionsID_PC = OptionsID,@CvgEndDate_PC = CoverageEndDate
	from 	PersonCoverage 
	where 	PersonsID = @PersonsID and ProductsID = @ProductsID and EmployersID = @EmployersID
	
	if @EmployerKey is null 
		Select 	@EmployerKey = employerKey 
		from 	AppPersonCoverage 
		where 	PersonsID = @PersonsID and ProductsID = @ProductsID and EmployersID = @EmployersID

	--Initialize Cost to zero if null
	If @fltPayPeriodCost_csr IS NUlL
		Set  @fltPayPeriodCost_csr = 0

	If @fltGoalAmount_csr IS NULL
		Set  @fltGoalAmount_csr = 0

	If @PayPeriodCostPost IS NULL
		Set  @PayPeriodCostPost = 0

	If @PayPeriodCostPre IS NULL
		Set  @PayPeriodCostPre = 0
		

	If @inteeProdTypeID = 7
		BEGIN
			If @AmountEntryType = 3 And @OptFlag = 0
				Set @fltGoalAmount = @GoalAmount
			Else If @AmountEntryType = 3 And @OptFlag = 1
				Set @fltGoalAmount = 0
			Else
				Begin
					IF @TaxFlag IN (0 ,2)
						Set @Contribution = @PayPeriodCostPost
					ELSE IF @TaxFlag = 1
						Set @Contribution = @PayPeriodCostPre
					ELSE IF @TaxFlag = 3
						Set @Contribution = 0
		
					exec dbo.Stp_CalculateNextYearGoalAmount @PersonsID ,@EmployersID ,@ProductsID , @EventsID ,@EffectiveDate, @Contribution, @fltGoalAmount output, @OptionsID
				End
		
			IF @fltGoalAmount IS NULL
				SET  @fltGoalAmount = 0
		END
	ELSE
		BEGIN
       			SET @fltGoalAmount = 0
        	END

	SET @intCode = 1

	-- For ProductType11, Multi-level check for EOI requirement
	If @inteeProdTypeID = 11 and @intEOIProcFlag <> 0 -- product should be configured to support EOI at the level
		Begin
	
			if @OptFlag = 1
				Set @EOIRequiredFlag = 'False'
			Else
				Begin
					exec dbo.stp_GetNYPersonLevelEOI @PersonsCoverageID_NYPC, @intAppPersRecID_crs, @OptionsID_csr, @PersonsID, @EmployersID,
					@OptionsID, @ProductsID, @Volume, @LevelString, @EOILevelFlag output, @AppLevelFlag output, @NewLevelVolume output, @intCode output
	
					If @intCode = 1
						return
					Else -- set variables
						Begin
							If @EOILevelFlag = 1
								Set @EOIRequiredFlag = 'True'
							Else
								Set @EOIRequiredFlag = 'False'
						End
				End
		End
	Else if @inteeProdTypeID = 11 and @intEOIProcFlag = 0
		Begin
			Set @EOIRequiredFlag = 'False'
			Set @EOILevelFlag = 0
		End
--	Select 'Here', @EOIRequiredFlag,@intEOIProcFlag,@intEOISLProcFlag
	IF @EOIRequiredFlag = 'True' AND (@intEOIProcFlag > 0 OR @intEOISLProcFlag > 0)
	BEGIN
		Set @PersonsID_NYPC = @PersonsID
        	Set @ProductsID_NYPC = @ProductsID
       	 	Set @EmployersID_NYPC = @EmployersID
        	Set @eeElectionTypeID_NYPC = 1
		Set @TaxFlag_NYPC = @TaxFlag
		Set @EmployerKey_NYPC = @EmployerKey
		Set @OptionsID_NYPC = @ApprovedOptionsID
		Set @eeCoverageLevelsID_NYPC = isnull(@ApprovedCoverageLevelsID,0)
		Set @Volume_NYPC = @ApprovedVolume
		Set @PersonsCoverageID_NYPC = 0
		Set @DataChangeDate_NYPC = getdate()

		if @ApprovedCoverageLevelsID < 0 OR @ApprovedCoverageLevelsID is null
			Set @eeCoverageLevelsID_NYPC = 0
		else
			Set @eeCoverageLevelsID_NYPC = isnull(@ApprovedCoverageLevelsID,0)

		If @inteeProdTypeID in (3,4,5) 
			begin
				If @ApprovedOptionsID <= 0
					begin
						set @Volume_NYPC = @Volume
						set @OptionsID_NYPC = @OptionsID
						set @eeCoverageLevelsID_NYPC = @CoverageLevelsID
					end

				Select @DepProdFlag = DependencyProductFlag from NextYearOptions where Employersid = @EmployersID_NYPC and Productsid = @ProductsID_NYPC and Optionsid = @OptionsID_NYPC
				If @DepProdFlag = 3 OR @DepProdFlag = 1
				begin		
					exec Stp_CheckDependencyProductEligibility_ForSave @EmployersID_NYPC, @PersonsID_NYPC, @ProductsID_NYPC, 
								@OptionsID_NYPC, @eeCoverageLevelsID_NYPC, @Volume, @EventDate, @EventsID, 
								@Volume_NYPC, 1, @bDepProductFlag output, @Volume_NYPC output, @DepEOIFlag output

					If @bDepProductFlag > 0 
					Begin
						If @Volume_NYPC <= 0
							begin
								Select @OptionsID_NYPC = OptionsID From Options Where EmployersID = @EmployersID_NYPC And ProductsID = @ProductsID_NYPC And OptOutFlag = 1
							end
					End
				end
			end	

		IF @OptionsID_csr = @OptionsID_NYPC
			BEGIN
            			Set @CoverageBeginDate_NYPC = @datCoveBegindate_csr
            			
            			IF @intCoverageLevelsID_csr = @eeCoverageLevelsID_NYPC
					BEGIN
                				Set @CoverageChangeDate_NYPC = @datCoveChangeDate_csr
						Set @AssignmentDate_NYPC = @AssignmentDate_csr

						If @inteeProdTypeID in (3,5) And @Volume_NYPC <> @fltVolume_csr --TD #1365
							Begin
								Set @CoverageChangeDate_NYPC = @datEffDate
								Set @AssignmentDate_NYPC = getdate()
							End
					END
            			ELSE
					BEGIN
                				Set @CoverageChangeDate_NYPC = @datEffDate
						Set @AssignmentDate_NYPC = getdate()
            				END
        		END
		ELSE
			BEGIN
            			Set @CoverageBeginDate_NYPC = @datEffDate
            			Set @CoverageChangeDate_NYPC = @datEffDate
				Set @AssignmentDate_NYPC = getdate()
        		END

		IF @inteeProdTypeID = 7		
			BEGIN
				Set @CoverageBeginDate_NYPC = @datEffDate
				Set @CoverageChangeDate_NYPC = @datEffDate
				Set @AssignmentDate_NYPC = getdate()	
			END

		Set @CoverageEndDate_NYPC = Null
        	Set @PCPName1_NYPC = @PCPName1
        	Set @PCPName2_NYPC = @PCPName2
		Set @EstPCP1_NYPC = @EstPatient1
		Set @EstPCP2_NYPC = @EstPatient2
        	Set @eeEventID_NYPC = @EventsID
        	Set @EventDate_NYPC = @EventDate
        	Set @AuditLogonID_NYPC = @AuditLogonID

		IF @inteeProdTypeID = 7			
			Set @Volume_NYPC = @fltGoalAmount
--		ELSE --TD #3380
--			Set @Volume_NYPC = @ApprovedVolume

		If @inteeProdTypeID = 11 -- For Multi-level
			Begin
				Set @LevelString1 = @LevelString
				Set @Volume_NYPC = @NewLevelVolume
			End
		Else
			Set @LevelString1 = ''
		
		-- TD 2180 -- if product/Option is grandfathered OR product supports frozen costs, use costs from the current election.
		if (@GrandFatherProductFlag = 1 OR @GrandFatherOptionFlag = 1 OR @FrozenCostFlag = 1) and (@OptionsID_csr = @OptionsID_NYPC)
			Begin
				if @OptionsID_PC > 0 and (@OptionsID_PC = @OptionsID_NYPC) and (@CvgEndDate_PC is null OR @CvgEndDate_PC > convert(varchar(10),getdate(),101))
					Select	@fltPayCost  = Case When (@TaxFlag in (0,2)) Then PayPeriodCostPost Else PayPeriodCostPre End,
							@fltMonCost = Case When (@TaxFlag in (0,2)) Then MonthlyCostPost Else MonthlyCostPre End,
							@fltPremium  = MonthlyPremium,
							@fltRate  = Rate,
							@fltRatePer  = RatePer,
							@fltNewVolume  = Volume
					from PersonCoverage 
					Where 	PersonsID = @PersonsID and
							ProductsID = @ProductsID and 
							OptionsID = @OptionsID_NYPC and
							EmployersID = @EmployersID
				Else
					Select	@fltPayCost  = Case When (@TaxFlag in (0,2)) Then PayPeriodCostPost Else PayPeriodCostPre End,
							@fltMonCost = Case When (@TaxFlag in (0,2)) Then MonthlyCostPost Else MonthlyCostPre End,
							@fltPremium  = MonthlyPremium,
							@fltRate  = Rate,
							@fltRatePer  = RatePer,
							@fltNewVolume  = Volume
					from AppPersonCoverage 
					Where 	PersonsID = @PersonsID and
							ProductsID = @ProductsID and 
							OptionsID = @OptionsID_NYPC and
							EmployersID = @EmployersID
			End
		Else
			Begin
				If @inteeProdTypeID = 11 And @AppLevelFlag = 1 -- For Multi-level, calculate costs for new approved volume
					Begin
						Set @LevelString1 = @LevelString
						Set @Volume_NYPC = @NewLevelVolume
						Set @OptionsID_NYPC = @OptionsID
						EXEC stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID_NYPC, @EventsID, 
							@EventDate, @datEffDate, 1, @EECoverageLevelsID_NYPC, 1, @Volume_NYPC, 
							@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
							@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT, @LevelString1            		
					End
				Else
					begin
						EXEC stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @ApprovedOptionsID, @EventsID, 
												@EventDate, @datEffDate, 1, @ApprovedCoverageLevelsID, 1, @Volume_NYPC, 
												@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
												@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT, @LevelString1,
												@VolumeAge output,@OriginalVolume output
						Set @ApprovedOriginalVolume = @OriginalVolume
					end
			End

		-- if volume is age reduced then it should use the calculated volume, this is the GI being reduced for the save
		if (@inteeProdTypeID in (3,4,5)) and @VolumeAge > 0
			begin
				exec stp_GetGuaranteedIssueAmount @EmployersID,@ProductsID, @ApprovedOptionsID,@PersonsID,@EventsID,1,@OriginalVolume output,
				null,null,0,@eeCoverageLevelsID_NYPC,0		
				EXEC stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @ApprovedOptionsID, @EventsID, 
						@EventDate, @datEffDate, 1, @ApprovedCoverageLevelsID, 1, @ApprovedOriginalVolume, 
						@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
						@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT
			end

		IF @fltPayCost IS NULL
			Set @fltPayCost = 0
		IF @fltMonCost IS NULL
			Set @fltMonCost = 0
		IF @fltPremium IS NULL
			Set @fltPremium = 0
		IF @fltRate IS NULL
			Set @fltRate = 0		
		IF @fltRatePer IS NULL
			Set @fltRatePer = 0
		IF @fltNewVolume IS NULL
			Set @fltNewVolume = 0		

		IF @TaxFlag in (0,2)
			BEGIN
				Set @PayPeriodCostPost_NYPC = @fltPayCost
				Set @PayPeriodCostPre_NYPC = 0
				Set @MonthlyCostPost_NYPC = @fltMonCost
				Set @MonthlyCostPre_NYPC = 0
			END
		ELSE IF @TaxFlag = 1
			BEGIN
				Set @PayPeriodCostPost_NYPC = 0
				Set @PayPeriodCostPre_NYPC = @fltPayCost
				Set @MonthlyCostPost_NYPC = 0
				Set @MonthlyCostPre_NYPC = @fltMonCost
			END

		Set @MonthlyPremium_NYPC = @fltPremium
		Set @Rate_NYPC = @fltRate
		Set @RatePer_NYPC = @fltRatePer
		Set @GoalAmount_NYPC = @fltGoalAmount
		Set @Volume_NYPC = @fltNewVolume
		
	
		if (@OptionsID_csr is null) or (@OptionsID_csr < 1)
			Set @intExtCarrierID = 0
		Else
			Select @intExtCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID_csr
			
		SELECT @intNewCarrierId = CarriersID FROM NextYearOptions WHERE OptionsID = @OptionsID_NYPC

		if @intExtCarrierID <> 0 
			Begin
			IF @intExtCarrierID = @intNewCarrierId
				Begin
				Set @PseudoSSN_NYPC = @PseudoSSN_csr
				Set @PseudoSSN_NYPPC = @PseudoSSN_csr
				Set @ProductStartDate_NYPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPC = @CarrierStartDate_csr
				--Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
				Set @ProductStartDate_NYPPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPPC = @CarrierStartDate_csr
				--Set @CoverageCostChangeDate_NyPPC = @CoverageChangedate_NYPC
				End
			ELSE
				Begin
				Set @PseudoSSN_NYPC = NULL
	 			Set @PseudoSSN_NYPPC = null
				Set @ProductStartDate_NYPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPC = @CoverageChangedate_NYPC
				--Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
				Set @ProductStartDate_NYPPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPPC = @CoverageChangedate_NYPC
				--Set @CoverageCostChangeDate_NYPPC = @CoverageChangedate_NYPC
				End

			--set coverage cost change date
			If @intAppPersRecID_crs > 1
				select @cydPayPeriodCost = Case When TaxFlag in (0,2) then PayPeriodCostPost
								When TaxFlag = 1 then PayPeriodCostPre
								Else 0 End,
					@cydMonthlyCost = Case When TaxFlag in (0,2) then MonthlyCostPost
								When TaxFlag = 1 then MonthlyCostPre
								Else 0 End,
					@cydPremium = MonthlyPremium
				from AppPersonCoverage
				Where AppPersonRecordID = @intAppPersRecID_crs
			else
				select @cydPayPeriodCost = Case When TaxFlag in (0,2) then PayPeriodCostPost
								When TaxFlag = 1 then PayPeriodCostPre
								Else 0 End,
					@cydMonthlyCost = Case When TaxFlag in (0,2) then MonthlyCostPost
								When TaxFlag = 1 then MonthlyCostPre
								Else 0 End,
					@cydPremium = MonthlyPremium
				from PersonCoverage
				Where PersonsID = @PersonsID and ProductsID = @ProductsID

			if (@cydPayPeriodCost != Case When @TaxFlag in (0,2) then @PayPeriodCostPost_NYPC
							When @TaxFlag = 1 then @PayPeriodCostPre_NYPC
							Else 0 end OR 
				@cydMonthlyCost != Case When @TaxFlag in (0,2) then @MonthlyCostPost_NYPC
							When @TaxFlag = 1 then @PayPeriodCostPre_NYPC
							Else 0 end OR 
				@cydPremium != @Premium OR
				@inteeProdTypeID = 7)
				begin
					Set @CoverageCostChangeDate_NYPC = @datEffDate
					Set @CoverageCostChangeDate_NYPPC = @datEffDate
				end
			else
				begin
					Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
					Set @CoverageCostChangeDate_NYPPC = @CoverageChangedate_NYPC
				end
			-- end coverage cost change date
			End
		Else
			Begin
			Set @PseudoSSN_NYPC = NULL
			Set @PseudoSSN_NYPPC = null
			Set @ProductStartDate_NYPC  = @CoverageBegindate_NYPC
			Set @CarrierStartDate_NYPC = @CoverageBegindate_NYPC
			Set @CoverageCostChangeDate_NYPC = @CoverageBegindate_NYPC
			Set @ProductStartDate_NYPPC  = @CoverageBegindate_NYPC
			Set @CarrierStartDate_NyPPC = @CoverageBegindate_NYPC
			Set @CoverageCostChangeDate_NYPPC = @CoverageBegindate_NYPC
			End

		If @inteeProdTypeID = 11 
		Begin
			If (Select count(*) From NextYearPersonCoverage Where PersonsID = @PersonsID And ProductsID= @ProductsID And EmployersID = @EmployersID) > 0
				Select @intPerCovID = PersonsCoverageID From NextYearPersonCoverage Where PersonsID = @PersonsID And ProductsID= @ProductsID And EmployersID = @EmployersID
			Else
				Select @intPerCovID = PersonsCoverageID From NextYearPendingPersCoverage Where PersonsID = @PersonsID And ProductsID= @ProductsID And EmployersID = @EmployersID

			If @AppLevelFlag = 0 --No Next Year Approved record, insert into NY Pending
				GOTO NYPPC
		End

		-- Flex Start
		if Exists (Select * from nextyearproducts where productsid = @ProductsID_NYPC and EarnCreditsFlag = 1)
			BEGIN		
				exec stp_NextYearCostCalculation @ProductsID_NYPC,@OptionsID_NYPC,@eeCoverageLevelsID_NYPC,@PersonsID_NYPC,@EmployersID_NYPC,
												@FormulaValuesID output, ''
				Select @Credits = Credits from NextYearFormulaValCosts Where FormulaValuesID = @FormulaValuesID
				Set @CreditProcessFlag = 1 -- Flex
			END
		-- Flex End

		if @inteeProdTypeID in (3,4,5)
			BEGIN
				Set @VolumeAge_NYPC = convert(int,isnull(@VolumeAge,0))
				if @VolumeAge_NYPC > 0
					Set @OriginalVolume_NYPC = @ApprovedOriginalVolume
				Else
					Set @OriginalVolume_NYPC = Null					
			END
		Else
			BEGIN
				Set @VolumeAge_NYPC = 0
				Set @OriginalVolume_NYPC = Null
			END
			
		
		IF (@PersonsCoverageID_NYPC = -1 OR @PersonsCoverageID_NYPC = 0)
			BEGIN

				/**IF (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage) > 
					(SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
					SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage)
				ELSE
					SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
				**/
				Exec stp_S_NewID 5,1,@PersonsID_NYPC,@ProductsID_NYPC,@EmployersID_NYPC,0,0,@AuditLogonID_NYPC,@PersonsCoverageID_NYPC output
				
				Set @intPerCovID = @PersonsCoverageID_NYPC 

				INSERT intO NextYearPersonCoverage 
				(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
				CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
				ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,
				CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
				PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
				PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
				MonthlyPremium,Volume,EmployerKey,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
				ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
				AuditLogonID,Credits,OriginalVolume,VolumeAge)			

				VALUES
				(@PersonsCoverageID_NYPC,@PersonsID_NYPC,@ProductsID_NYPC,@OptionsID_NYPC,@EmployersID_NYPC,@eeCoverageLevelsID_NYPC,
				CONVERT(smalldatetime, @CoverageBeginDate_NYPC),CONVERT(smalldatetime, @CoverageChangeDate_NYPC),CONVERT(smalldatetime, @CoverageEndDate_NYPC),
				Null,CONVERT(smalldatetime, @ProductStartDate_NYPC),CONVERT(smalldatetime, @CarrierStartDate_NYPC),CONVERT(smalldatetime, @CarrierTerminationDate_NYPC),
				CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPC),CONVERT(smalldatetime, @CoverageCostChangeDate_NYPC),@PseudoSSN_NYPC,@eeElectionTypeID_NYPC,
				@eeEventID_NYPC,CONVERT(smalldatetime, @EventDate_NYPC),@PCPName1_NYPC,@PCPName2_NYPC,@EstPCP1_NYPC,@EstPCP2_NYPC,@AssignmentDate_NYPC,
				@PayPeriodCostPre_NYPC,@PayPeriodCostPost_NYPC,@GoalAmount_NYPC,@MonthlyCostPre_NYPC,@MonthlyCostPost_NYPC,@MonthlyPremium_NYPC,@Volume_NYPC,
				@EmployerKey_NYPC,@Rate_NYPC,@RatePer_NYPC,@TaxFlag,@BillingCode_csr,@ConfirmationFlag_NYPC,CONVERT(smalldatetime, @ConfirmationDateTime_NYPC),Null,
				Null,@PriorCoverageMonth_csr,CONVERT(smalldatetime, @DataChangeDate_NYPC),@AuditLogonID_NYPC,@Credits,@OriginalVolume_NYPC,@VolumeAge_NYPC)

				SELECT @intCode = @@ERROR	

			END
		ELSE
			BEGIN
				Set @intPerCovID = @PersonsCoverageID_NYPC 

				UPDATE NextYearPersonCoverage
				SET	PersonsID = @PersonsID_NYPC,
					ProductsID = @ProductsID_NYPC,
					OptionsID = @OptionsID_NYPC,
					EmployersID = @EmployersID_NYPC,
					eeCoverageLevelsID = @eeCoverageLevelsID_NYPC,
					CoverageBeginDate = CONVERT(smalldatetime, @CoverageBeginDate_NYPC),
					CoverageChangeDate = CONVERT(smalldatetime, @CoverageChangeDate_NYPC),
					CoverageEndDate = CONVERT(smalldatetime, @CoverageEndDate_NYPC),
					TerminationAssignmentDate = Null,
					ProductStartDate = CONVERT(smalldatetime, @ProductStartDate_NYPC),
					CarrierStartDate = CONVERT(smalldatetime, @CarrierStartDate_NYPC),
					CarrierTerminationDate = CONVERT(smalldatetime, @CarrierTerminationDate_NYPC),
					ProdOptCovTerminationDate = CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPC),
					CoverageCostChangeDate = CONVERT(smalldatetime, @CoverageCostChangeDate_NYPC),
					PseudoSSN = @PseudoSSN_NYPC,
					eeElectionTypeID = @eeElectionTypeID_NYPC,
					eeEventID = @eeEventID_NYPC,
					EventDate = CONVERT(smalldatetime, @EventDate_NYPC),
					PCPName1 = @PCPName1_NYPC,
					PCPName2 = @PCPName2_NYPC,
					EstPCP1Patient = @EstPCP1_NYPC,
					EstPCP2Patient = @EstPCP2_NYPC,
					AssignmentDate = @AssignmentDate_NYPC,
					PayPeriodCostPre = @PayPeriodCostPre_NYPC,
					PayPeriodCostPost = @PayPeriodCostPost_NYPC,
					GoalAmount = @GoalAmount_NYPC,
					MonthlyCostPre = @MonthlyCostPre_NYPC,
					MonthlyCostPost = @MonthlyCostPost_NYPC,
					MonthlyPremium = @MonthlyPremium_NYPC,
					Volume = @Volume_NYPC,
					EmployerKey = @EmployerKey_NYPC,
					Rate = @Rate_NYPC,
					RatePer = @RatePer_NYPC,
					TaxFlag = @TaxFlag,
					ConfirmationFlag = @ConfirmationFlag_NYPC,
					ConfirmationDateTime = CONVERT(smalldatetime, @ConfirmationDateTime_NYPC),
					DataChangeDate = CONVERT(smalldatetime, @DataChangeDate_NYPC),
					AuditLogonID = @AuditLogonID_NYPC,
					Credits = @Credits,
					VolumeAge = @VolumeAge_NYPC,
					OriginalVolume = @OriginalVolume_NYPC
				WHERE PersonsCoverageID = @PersonsCoverageID_NYPC

				Select @intCode = @@ERROR
			END

		NYPPC:
		IF @intCode = 0
			BEGIN
				Set @PersonsCoverageID_NYPPC = @PersonsCoverageID_NYPC
				
				If (Not(@PersonsCoverageID_NYPPC >0) And @inteeProdTypeID = 11)
					Set @PersonsCoverageID_NYPPC = @intPerCovID

				if (@PersonsCoverageID_NYPPC <= 0) OR @PersonsCoverageID_NYPPC IS null
					begin
						/**IF (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage) > 
							(SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
							SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage)
						ELSE
							SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
						**/
						
						Exec stp_S_NewID 5,1,@PersonsID,@ProductsID,@EmployersID,0,0,@AuditLogonID,@PersonsCoverageID_NYPC output
						
						Set @intPerCovID = @PersonsCoverageID_NYPC 
						Set @PersonsCoverageID_NYPPC = @intPerCovID
					end

				Set @PersonsID_NYPPC = @PersonsID
				Set @ProductsID_NYPPC = @ProductsID
				Set @EmployersID_NYPPC = @EmployersID
				Set @eeElectionTypeID_NYPPC = 1
				Set @TaxFlag_NYPPC = @TaxFlag
				Set @EmployerKey_NYPPC = @EmployerKey
				Set @OptionsID_NYPPC = @OptionsID
				Set @eeCoverageLevelsID_NYPPC = isnull(@CoverageLevelsID,0)
				Set @DataChangeDate_NYPPC = getdate()

				if @CoverageLevelsID < 0 OR @CoverageLevelsID is null
					Set @eeCoverageLevelsID_NYPPC = 0
				else
					Set @eeCoverageLevelsID_NYPPC = isnull(@CoverageLevelsID,0)
	
				
				IF @OptionsID_csr = @OptionsID_NYPPC
					BEGIN
						Set @CoverageBeginDate_NYPPC = @datCoveBegindate_csr
						IF @intCoverageLevelsID_csr = @eeCoverageLevelsID_NYPPC
							BEGIN
								Set @CoverageChangeDate_NYPPC = @datCoveChangeDate_csr
								Set @AssignmentDate_NYPPC = @AssignmentDate_csr

								If @inteeProdTypeID in (3,5) And @Volume <> @fltVolume_csr --TD #1365
									Begin
										Set @CoverageChangeDate_NYPPC = @datEffDate
										Set @AssignmentDate_NYPPC = getdate()
									End
							END
						ELSE
							BEGIN
								Set @CoverageChangeDate_NYPPC = @datEffDate
								Set @AssignmentDate_NYPPC = getdate()
							END
					END
				ELSE
					BEGIN
						Set @CoverageBeginDate_NYPPC = @datEffDate
						Set @CoverageChangeDate_NYPPC = @datEffDate
						Set @AssignmentDate_NYPPC = getdate()
					END

				IF @inteeProdTypeID = 7		
				BEGIN
					Set @CoverageBeginDate_NYPPC = @datEffDate
					Set	@CoverageChangeDate_NYPPC = @datEffDate
					Set	@AssignmentDate_NYPPC = getdate()
				END	

				Set @CoverageEndDate_NYPPC = Null
				Set @PCPName1_NYPPC = @PCPName1
				Set @PCPName2_NYPPC = @PCPName2
				Set @EstPCP1_NYPPC = @EstPatient1
				Set @EstPCP2_NYPPC = @EstPatient2
				Set @eeEventID_NYPPC = @EventsID
				Set @EventDate_NYPPC = @EventDate
				Set @AuditLogonID_NYPPC = @AuditLogonID
			

				IF @inteeProdTypeID = 7			
					Set @Volume_NYPPC = @fltGoalAmount
				ELSE
					Set @Volume_NYPPC = @Volume

				IF @TaxFlag in (0, 2)
					BEGIN
						Set @PayPeriodCostPost_NYPPC = @PayPeriodCostPost
						Set @PayPeriodCostPre_NYPPC = 0			
						Set @MonthlyCostPost_NYPPC = @MonthlyCostPost				
						Set @MonthlyCostPre_NYPPC = 0
					END
				ELSE IF @TaxFlag = 1
					BEGIN
						Set @PayPeriodCostPost_NYPPC = 0
						Set @PayPeriodCostPre_NYPPC = @PayPeriodCostPre
						Set @MonthlyCostPost_NYPPC = 0
						Set @MonthlyCostPre_NYPPC = @MonthlyCostPre
					END
				ELSE IF @TaxFlag = 3
					BEGIN
						Set @PayPeriodCostPost_NYPPC = @PayPeriodCostPost
						Set @PayPeriodCostPre_NYPPC = @PayPeriodCostPre
						Set @MonthlyCostPost_NYPPC = @MonthlyCostPost				
						Set @MonthlyCostPre_NYPPC = @MonthlyCostPre
					END

				Set @MonthlyPremium_NYPPC = @Premium
				Set @Rate_NYPPC = @Rate
				Set @RatePer_NYPPC = @RatePer
				Set @GoalAmount_NYPPC = @GoalAmount
				Set @eeApprovalFlagID_NYPPC = 2
				Set @ApprovedBy_NYPPC = -1
				Set @ApprovalDate_NYPPC = Null
				Set @RejectionReason_NYPPC = ''
				Set @ProofDocument_NYPPC = 'Evidence of Insurability'
				Set @ProofRequiredDate_NYPPC = @datPPSDate_P
				Set @ProofSubmissionDate_NYPPC = Null
				IF @CoverageBeginDate_NYPPC IS NULL
					BEGIN
						Set @CoverageBeginDate_NYPPC = @datEffDate
						Set @CoverageChangeDate_NYPPC = @datEffDate
					END

				Set @ProductStartDate_NYPPC = @ProductStartDate_NYPC
				Set	@CarrierStartDate_NYPPC = @CarrierStartDate_NYPC
				Set	@CarrierTerminationDate_NYPPC = @CarrierTerminationDate_NYPC
				Set	@ProdOptCovTerminationDate_NYPPC = @ProdOptCovTerminationDate_NYPC
				Set	@CoverageCostChangeDate_NYPPC = @CoverageCostChangeDate_NYPC 

	--			Set @intPerCovID = @PersonsCoverageID_NYPPC

				If @inteeProdTypeID in (3,4,5)
					BEGIN
						Set @VolumeAge_NYPPC = convert(int,isnull(@VolumeAge,0))
						If @VolumeAge_NYPPC > 0
							Set @OriginalVolume_NYPPC = @OriginalVolume

						-- Dependency product check: if required an additional pending record, insert a new record for dependency product EOI
						Set @AddPendDepEOIRecord = 0
						Select @DepProdFlag = DependencyProductFlag from NextYearOptions where Employersid = @EmployersID_NYPPC and Productsid = @ProductsID_NYPPC and Optionsid = @OptionsID_NYPPC
						If @DepProdFlag = 3 OR @DepProdFlag = 1
							begin	
								If @ApprovedOptionsID <=0
									Begin
										set @ApprovedVolume = @Volume
									End
								exec Stp_CheckDependencyProductEligibility_ForSave @EmployersID_NYPPC, @PersonsID_NYPPC, 
									@ProductsID_NYPPC, @OptionsID_NYPPC, @eeCoverageLevelsID_NYPPC, @Volume_NYPPC, 
									@EventDate_NYPPC, @eeEventID_NYPPC, @ApprovedVolume, 1, @bDepProductFlag output, 
									@fCoverageAmount output, @DepEOIFlag output
								If @bDepProductFlag > 0 OR @DepEOIFlag > 0
								Begin
									If @bDepProductFlag = 2
									begin
										Set @ProofDocument_NYPPC = 'Pending Dependency EOI'
										Set @eeElectionTypeID_NYPPC = 16
									end
									Else if @bDepProductFlag = 1
									begin
										Set @AddPendDepEOIRecord = 1
										Set @eeElectionTypeID_DPPC = 16
										set @fCoverageAmount = @ApprovedVolume 
									end
									Else if @DepEOIFlag = 1
									begin
										Set @AddPendDepEOIRecord = 1
										Set @eeElectionTypeID_DPPC = 16
									end
								End
							end -- end @DepProdFlag
					END -- end @inteeProdTypeID in (3,4,5)
				Else
					BEGIN
						Set @VolumeAge_NYPPC = 0
						Set @OriginalVolume_NYPPC = Null
					END

				-- insert new record for dependency EOI, calculate costs for product GI amount
				If @AddPendDepEOIRecord = 1
				Begin
					set @ProofDocument_DPPC = 'Pending Dependency EOI'
					If @DepEOIFlag = 0
						begin
							EXEC stp_CalculateCosts @PersonsID_NYPPC, @EmployersID_NYPPC, @ProductsID_NYPPC, @OptionsID_NYPPC, @eeEventID_NYPPC, 
									@EventDate_NYPPC, @datEffDate, 1, @eeCoverageLevelsID_NYPPC, 1, @fCoverageAmount, 
									@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
									@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT, @LevelString1
		
							IF @fltPayCost IS NULL
								Set @fltPayCost = 0
							IF @fltMonCost IS NULL
								Set @fltMonCost = 0
							IF @fltPremium IS NULL
								SELECT @fltPremium = 0
							IF @fltRate IS NULL
								SELECT @fltRate = 0
							IF @fltRatePer IS NULL
								SELECT @fltRatePer = 0
		
							IF @TaxFlag in (0,2)
							BEGIN
								SELECT @PayPeriodCostPost_DPPC = @fltPayCost
								SELECT @PayPeriodCostPre_DPPC = 0
								SELECT @MonthlyCostPost_DPPC = @fltMonCost
								SELECT @MonthlyCostPre_DPPC = 0			
							END
							ELSE IF @TaxFlag = 1
							BEGIN
								SELECT @PayPeriodCostPost_DPPC = 0
								SELECT @PayPeriodCostPre_DPPC = @fltPayCost
								SELECT @MonthlyCostPost_DPPC = 0
								SELECT @MonthlyCostPre_DPPC = @fltMonCost
							END
						end

					Else if @DepEOIFlag = 1
						begin
							IF @TaxFlag in (0,2)
							BEGIN
								SELECT @PayPeriodCostPost_DPPC = @PayPeriodCostPost_NYPPC
								SELECT @PayPeriodCostPre_DPPC = 0
								SELECT @MonthlyCostPost_DPPC = @MonthlyCostPost_NYPPC
								SELECT @MonthlyCostPre_DPPC = 0			
							END
							ELSE IF @TaxFlag = 1
							BEGIN
								SELECT @PayPeriodCostPost_DPPC = 0
								SELECT @PayPeriodCostPre_DPPC = @PayPeriodCostPre_NYPPC
								SELECT @MonthlyCostPost_DPPC = 0
								SELECT @MonthlyCostPre_DPPC = @MonthlyCostPre_NYPPC
							END
	
					        	Set @fltPremium = @MonthlyPremium_NYPPC
					        	Set @fltRate = @Rate_NYPPC
					        	Set @fltRatePer = @RatePer_NYPPC
							Set @fCoverageAmount = @Volume_NYPPC
						end

					INSERT intO NextYearPendingPersCoverage
					(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
					CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
					ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,
					CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
					PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
					PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
					MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,
					RejectionReason,ProofDocument,ProofSubmissionDate,ProofRequiredDate,
					Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
					ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
					AuditLogonID,OriginalVolume,VolumeAge)		

					VALUES
					(@PersonsCoverageID_NYPPC,@PersonsID_NYPPC,@ProductsID_NYPPC,@OptionsID_NYPPC,@EmployersID_NYPPC,@eeCoverageLevelsID_NYPPC,
					CONVERT(smalldatetime, @CoverageBeginDate_NYPPC),CONVERT(smalldatetime, @CoverageChangeDate_NYPPC),CONVERT(smalldatetime, @CoverageEndDate_NYPPC),
					Null,CONVERT(smalldatetime, @ProductStartDate_NYPPC),CONVERT(smalldatetime, @CarrierStartDate_NYPPC),CONVERT(smalldatetime, @CarrierTerminationDate_NYPPC),
					CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPPC),CONVERT(smalldatetime, @CoverageCostChangeDate_NYPPC),@PseudoSSN_NYPPC,@eeElectionTypeID_DPPC,
					@eeEventID_NYPPC,CONVERT(smalldatetime, @EventDate_NYPPC),@PCPName1_NYPPC,@PCPName2_NYPPC,@EstPCP1_NYPPC,@EstPCP2_NYPPC,@AssignmentDate_NYPPC,
					@PayPeriodCostPre_DPPC,@PayPeriodCostPost_DPPC, @GoalAmount_NYPPC,@MonthlyCostPre_DPPC,@MonthlyCostPost_DPPC,@fltPremium,
					@fCoverageAmount,@EmployerKey_NYPPC,@eeApprovalFlagID_NYPPC,@ApprovedBy_NYPPC,CONVERT(smalldatetime, @ApprovalDate_NYPPC),@RejectionReason_NYPPC,
					@ProofDocument_DPPC,CONVERT(smalldatetime, @ProofSubmissionDate_NYPPC),CONVERT(smalldatetime, @ProofRequiredDate_NYPPC),
					@fltRate,@fltRatePer,@TaxFlag, @BillingCode_csr,@ConfirmationFlag_NYPPC,@ConfirmationDateTime_NYPPC,Null,Null,@PriorCoverageMonth_csr,
					CONVERT(smalldatetime, @DataChangeDate_NYPPC),@AuditLogonID_NYPPC,@OriginalVolume_NYPPC,@VolumeAge_NYPPC)

					SELECT @intCode = @@ERROR
					SELECT @ProofDocument_NYPPC = 'Evidence of Insurability'
					Set @eeElectionTypeID_NYPPC = 1
				End -- end of @AddPendDepEOIRecord = 1	
			
				IF (@intRowCount_NYPPC = 0 OR @intRowCount_NYPPC is null)
					BEGIN
						INSERT intO NextYearPendingPersCoverage
						(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
						CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
						ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,
						CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
						PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
						PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,
						RejectionReason,ProofDocument,ProofSubmissionDate,ProofRequiredDate,
						Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
						ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						AuditLogonID,VolumeAge,OriginalVolume)		

						VALUES
						(@PersonsCoverageID_NYPPC,@PersonsID_NYPPC,@ProductsID_NYPPC,@OptionsID_NYPPC,@EmployersID_NYPPC,@eeCoverageLevelsID_NYPPC,
						CONVERT(smalldatetime, @CoverageBeginDate_NYPPC),CONVERT(smalldatetime, @CoverageChangeDate_NYPPC),CONVERT(smalldatetime, @CoverageEndDate_NYPPC),
						Null,CONVERT(smalldatetime, @ProductStartDate_NYPPC),CONVERT(smalldatetime, @CarrierStartDate_NYPPC),CONVERT(smalldatetime, @CarrierTerminationDate_NYPPC),
						CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPPC),CONVERT(smalldatetime, @CoverageCostChangeDate_NYPPC),@PseudoSSN_NYPPC,@eeElectionTypeID_NYPPC,
						@eeEventID_NYPPC,CONVERT(smalldatetime, @EventDate_NYPPC),@PCPName1_NYPPC,@PCPName2_NYPPC,@EstPCP1_NYPPC,@EstPCP2_NYPPC,@AssignmentDate_NYPPC,
						@PayPeriodCostPre_NYPPC,@PayPeriodCostPost_NYPPC, @GoalAmount_NYPPC,@MonthlyCostPre_NYPPC,@MonthlyCostPost_NYPPC,@MonthlyPremium_NYPPC,
						@Volume_NYPPC,@EmployerKey_NYPPC,@eeApprovalFlagID_NYPPC,@ApprovedBy_NYPPC,CONVERT(smalldatetime, @ApprovalDate_NYPPC),@RejectionReason_NYPPC,
						@ProofDocument_NYPPC,CONVERT(smalldatetime, @ProofSubmissionDate_NYPPC),CONVERT(smalldatetime, @ProofRequiredDate_NYPPC),
						@Rate_NYPPC,@RatePer_NYPPC,@TaxFlag, @BillingCode_csr,@ConfirmationFlag_NYPPC,@ConfirmationDateTime_NYPPC,Null,Null,@PriorCoverageMonth_csr,
						CONVERT(smalldatetime, @DataChangeDate_NYPPC),@AuditLogonID_NYPPC,@VolumeAge_NYPPC,@OriginalVolume_NYPPC)

						SELECT @intCode = @@ERROR
					END
				ELSE
					BEGIN

						UPDATE NextYearPendingPersCoverage
						SET	PersonsID = @PersonsID_NYPPC,
							ProductsID = @ProductsID_NYPPC,
							OptionsID = @OptionsID_NYPPC,
							EmployersID = @EmployersID_NYPPC,
							eeCoverageLevelsID = @eeCoverageLevelsID_NYPPC,
							CoverageBeginDate = CONVERT(smalldatetime, @CoverageBeginDate_NYPPC),
							CoverageChangeDate = CONVERT(smalldatetime, @CoverageChangeDate_NYPPC),
							CoverageEndDate = CONVERT(smalldatetime, @CoverageEndDate_NYPPC),
							TerminationAssignmentDate = Null,
							ProductStartDate = CONVERT(smalldatetime, @ProductStartDate_NYPPC),
							CarrierStartDate = CONVERT(smalldatetime, @CarrierStartDate_NYPPC),
							CarrierTerminationDate = CONVERT(smalldatetime, @CarrierTerminationDate_NYPPC),
							ProdOptCovTerminationDate = CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPPC),
							CoverageCostChangeDate = CONVERT(smalldatetime, @CoverageCostChangeDate_NYPPC),
							PseudoSSN = @PseudoSSN_NYPPC,
							eeElectionTypeID = @eeElectionTypeID_NYPPC,
							eeEventID = @eeEventID_NYPPC,
							EventDate = CONVERT(smalldatetime, @EventDate_NYPPC),
							PCPName1 = @PCPName1_NYPPC,
							PCPName2 = @PCPName2_NYPPC,
							EstPCP1Patient = @EstPCP1_NYPPC,
							EstPCP2Patient = @EstPCP2_NYPPC,
							AssignmentDate	= @AssignmentDate_NYPPC,
							PayPeriodCostPre = @PayPeriodCostPre_NYPPC,
							PayPeriodCostPost = @PayPeriodCostPost_NYPPC,
							GoalAmount = @GoalAmount_NYPPC,
							MonthlyCostPre = @MonthlyCostPre_NYPPC,
							MonthlyCostPost = @MonthlyCostPost_NYPPC,
							MonthlyPremium = @MonthlyPremium_NYPPC,
							Volume = @Volume_NYPPC,
							EmployerKey = @EmployerKey_NYPPC,
							eeApprovalFlagID = @eeApprovalFlagID_NYPPC,
							ApprovedBy = @ApprovedBy_NYPPC,
							ApprovalDate = CONVERT(smalldatetime, @ApprovalDate_NYPPC),
							RejectionReason = @RejectionReason_NYPPC,
							ProofDocument = @ProofDocument_NYPPC,
							ProofSubmissionDate = CONVERT(smalldatetime, @ProofSubmissionDate_NYPPC),
							ProofRequiredDate = CONVERT(smalldatetime, @ProofRequiredDate_NYPPC),
							Rate = @Rate_NYPPC,
							RatePer = @RatePer_NYPPC,
							TaxFlag = @TaxFlag,
							ConfirmationFlag = @ConfirmationFlag_NYPPC,
							ConfirmationDateTime = CONVERT(smalldatetime, @ConfirmationDateTime_NYPPC),
							DataChangeDate = CONVERT(smalldatetime, @DataChangeDate_NYPPC),
							AuditLogonID = @AuditLogonID_NYPPC,
							VolumeAge = @VolumeAge_NYPPC,
							OriginalVolume = @OriginalVolume_NYPPC
						FROM NextYearPendingPersCoverage 
						WHERE PersonsCoverageID = @PersonsCoverageID_NYPPC

						SELECT @intCode = @@ERROR
					END -- end of @intRowCount_NYPPC
			END -- end of @intCode = 0
	END -- end of @EOIRequiredFlag = True
	ELSE
	BEGIN
		Set @PersonsID_NYPC = @PersonsID
        	Set @ProductsID_NYPC = @ProductsID
       	 	Set @EmployersID_NYPC = @EmployersID
        	Set @eeElectionTypeID_NYPC = 1
		Set @TaxFlag_NYPC = @TaxFlag
		Set @EmployerKey_NYPC = @EmployerKey
		Set @OptionsID_NYPC = @OptionsID
		Set @DataChangeDate_NYPC = getdate()

		if @CoverageLevelsID < 0 OR @CoverageLevelsID is null
			Set @eeCoverageLevelsID_NYPC = 0
		else
			Set @eeCoverageLevelsID_NYPC = isnull(@CoverageLevelsID,0)

		

		IF (@OptionsID_csr = @OptionsID_NYPC and @inteeProdTypeID != 9)
			BEGIN
            			Set @CoverageBeginDate_NYPC = @datCoveBegindate_csr
            			
            			IF (@intCoverageLevelsID_csr = @eeCoverageLevelsID_NYPC)
					BEGIN
						Set @CoverageChangeDate_NYPC = @datCoveChangeDate_csr
						Set @AssignmentDate_NYPC = @AssignmentDate_Csr
					END
            			ELSE
					BEGIN
						Set @CoverageChangeDate_NYPC = @datEffDate
						Set @AssignmentDate_NYPC = getdate()
					END
					
				If @inteeProdTypeID in (3,5) And @Volume <> @fltVolume_csr --TD #1365
					Begin
						Set @CoverageChangeDate_NYPC = @datEffDate
						Set @AssignmentDate_NYPC = getdate()
					End
					
        		END
		ELSE
			BEGIN
				Set @CoverageBeginDate_NYPC = @datEffDate
				Set @CoverageChangeDate_NYPC = @datEffDate
				Set @AssignmentDate_NYPC = getdate()
        		END

		IF @inteeProdTypeID = 7		
			BEGIN
				Set 	@CoverageBeginDate_NYPC = @datEffDate
				Set	@CoverageChangeDate_NYPC = @datEffDate
				Set	@AssignmentDate_NYPC = getdate()
			END		

		Set @CoverageEndDate_NYPC = Null
        	Set @PCPName1_NYPC = @PCPName1
        	Set @PCPName2_NYPC = @PCPName2
		Set @EstPCP1_NYPC = @EstPatient1
		Set @EstPCP2_NYPC = @EstPatient2
        	Set @eeEventID_NYPC = @EventsID
        	Set @EventDate_NYPC = @EventDate
        	Set @AuditLogonID_NYPC = @AuditLogonID

		IF @inteeProdTypeID = 7		
			BEGIN
				If @OptFlag = 1
					begin
						Set @PayPeriodCostPost = 0
						Set @PayPeriodCostPre = 0
					end

				IF @TaxFlag in (0,2)
					BEGIN
						Set @PayPeriodCostPost_NYPC = @PayPeriodCostPost
						Set @PayPeriodCostPre_NYPC = 0
						Set @MonthlyCostPost_NYPC =  (@PayPeriodCostPost * @intNumPaychecks)/12
						Set @MonthlyCostPre_NYPC = 0				
					END		       	
				ELSE IF @TaxFlag = 1
					BEGIN
						Set @PayPeriodCostPost_NYPC = 0
						Set @PayPeriodCostPre_NYPC = @PayPeriodCostPre
						Set @MonthlyCostPost_NYPC = 0
						Set @MonthlyCostPre_NYPC = (@PayPeriodCostPre * @intNumPaychecks)/12
					END
				ELSE IF @TaxFlag = 3
				BEGIN
					Set @PayPeriodCostPost_NYPC = @PayPeriodCostPost
					Set @PayPeriodCostPre_NYPC = @PayPeriodCostPre
					Set @MonthlyCostPost_NYPC = (@PayPeriodCostPost * @intNumPaychecks)/12
					Set @MonthlyCostPre_NYPC = (@PayPeriodCostPre * @intNumPaychecks)/12
				END	
			END
		ELSE
			BEGIN
				IF @TaxFlag in (0,2)
					BEGIN
						Set @PayPeriodCostPost_NYPC = @PayPeriodCostPost
						Set @PayPeriodCostPre_NYPC = 0
						Set @MonthlyCostPost_NYPC = @MonthlyCostPost
						Set @MonthlyCostPre_NYPC = 0				
					END		       	
				ELSE IF @TaxFlag = 1
					BEGIN
						Set @PayPeriodCostPost_NYPC = 0
						Set @PayPeriodCostPre_NYPC = @PayPeriodCostPre
						Set @MonthlyCostPost_NYPC = 0
						Set @MonthlyCostPre_NYPC = @MonthlyCostPre
					END
				ELSE IF @TaxFlag = 3
					BEGIN
						Set @PayPeriodCostPost_NYPC = @PayPeriodCostPost
						Set @PayPeriodCostPre_NYPC = @PayPeriodCostPre
						Set @MonthlyCostPost_NYPC = @MonthlyCostPost
						Set @MonthlyCostPre_NYPC = @MonthlyCostPre
					END	
			END	

        	Set @MonthlyPremium_NYPC = @Premium
        	Set @Rate_NYPC = @Rate
        	Set @RatePer_NYPC = @RatePer
        	Set @GoalAmount_NYPC = @fltGoalAmount

		IF @inteeProdTypeID = 7			
            		Set @Volume_NYPC = @fltGoalAmount
		ELSE
			Set @Volume_NYPC = @Volume

		if (@OptionsID_csr is null) or (@OptionsID_csr < 1)
			Set @intExtCarrierID = 0
		Else
			SELECT @intExtCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID_csr

		SELECT @intNewCarrierId = CarriersID FROM NextYearOptions WHERE OptionsID = @OptionsID

		if @intExtCarrierID <> 0 
			Begin
			IF @intExtCarrierID = @intNewCarrierId
				Begin
				Set @PseudoSSN_NYPC = @PseudoSSN_csr
				Set @PseudoSSN_NYPPC = @PseudoSSN_csr
				Set @ProductStartDate_NYPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPC = @CarrierStartDate_csr
				--Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
				Set @ProductStartDate_NYPPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPPC = @CarrierStartDate_csr
				Set @CoverageCostChangeDate_NyPPC = @CoverageChangedate_NYPC
				End
			ELSE
				Begin
				Set @PseudoSSN_NYPC = NULL
	 			Set @PseudoSSN_NYPPC = null
				Set @ProductStartDate_NYPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPC = @CoverageChangedate_NYPC
				--Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
				Set @ProductStartDate_NYPPC  = @ProductStartDate_csr
				Set @CarrierStartDate_NYPPC = @CoverageChangedate_NYPC
				Set @CoverageCostChangeDate_NYPPC = @CoverageChangedate_NYPC
				End

			--set coverage cost change date
			If @intAppPersRecID_crs > 1
				select @cydPayPeriodCost = Case When TaxFlag in (0,2) then PayPeriodCostPost
								When TaxFlag = 1 then PayPeriodCostPre
								Else 0 End,
					@cydMonthlyCost = Case When TaxFlag in (0,2) then MonthlyCostPost
								When TaxFlag = 1 then MonthlyCostPre
								Else 0 End,
					@cydPremium = MonthlyPremium
				from AppPersonCoverage
				Where AppPersonRecordID = @intAppPersRecID_crs
			else
				select @cydPayPeriodCost = Case When TaxFlag in (0,2) then PayPeriodCostPost
								When TaxFlag = 1 then PayPeriodCostPre
								Else 0 End,
					@cydMonthlyCost = Case When TaxFlag in (0,2) then MonthlyCostPost
								When TaxFlag = 1 then MonthlyCostPre
								Else 0 End,
					@cydPremium = MonthlyPremium
				from PersonCoverage
				Where PersonsID = @PersonsID and ProductsID = @ProductsID

			if (@cydPayPeriodCost != Case When @TaxFlag in (0,2) then @PayPeriodCostPost_NYPC
							When @TaxFlag = 1 then @PayPeriodCostPre_NYPC
							Else 0 end OR 
				@cydMonthlyCost != Case When @TaxFlag in (0,2) then @MonthlyCostPost_NYPC
							When @TaxFlag = 1 then @PayPeriodCostPre_NYPC
							Else 0 end OR 
				@cydPremium != @Premium OR
				@inteeProdTypeID = 7)
				Set @CoverageCostChangeDate_NYPC = @datEffDate
			else
				Set @CoverageCostChangeDate_NYPC = @CoverageChangedate_NYPC
			-- end coverage cost change date

			End
		Else
			Begin
			Set @PseudoSSN_NYPC = NULL
			Set @PseudoSSN_NYPPC = null
			Set @ProductStartDate_NYPC  = @CoverageBegindate_NYPC
			Set @CarrierStartDate_NYPC = @CoverageBegindate_NYPC
			Set @CoverageCostChangeDate_NYPC = @CoverageBegindate_NYPC
			Set @ProductStartDate_NYPPC  = @CoverageBegindate_NYPC
			Set @CarrierStartDate_NYPPC = @CoverageBegindate_NYPC
			Set @CoverageCostChangeDate_NYPPC = @CoverageBegindate_NYPC
			End

		-- Flex Start
		if Exists (Select * from nextyearproducts where productsid = @ProductsID_NYPC and EarnCreditsFlag = 1)
			BEGIN
				exec stp_NextYearCostCalculation @ProductsID_NYPC,@OptionsID_NYPC,@eeCoverageLevelsID_NYPC,@PersonsID_NYPC,@EmployersID_NYPC,
												@FormulaValuesID output, ''
				Select @Credits = Credits from NextYearFormulaValCosts Where FormulaValuesID = @FormulaValuesID
			END
		-- Flex End
	
		IF (@inteeProdTypeID = 3 OR @inteeProdTypeID = 4 OR @inteeProdTypeID = 5)
			BEGIN
				Set @VolumeAge_NYPC = convert(int,isnull(@VolumeAge,0))
				If @VolumeAge_NYPC > 0
					Set @OriginalVolume_NYPC = @OriginalVolume
			END
		Else
			BEGIN
				Set @VolumeAge_NYPC = 0
				Set @OriginalVolume_NYPC = Null
			END

		Set @CreditProcessFlag = 1 -- Flex
		IF (@PersonsCoverageID_NYPC <= 0 OR @PersonsCoverageID_NYPC IS NULL)
		BEGIN

			/**IF (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage) > 
				(SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
				SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPersonCoverage)
			ELSE
				SELECT @PersonsCoverageID_NYPC = (SELECT ISNULL(MAX(PersonsCoverageID)+1, 1) MaxVal FROM NextYearPendingPersCoverage)
			**/
			
			Exec stp_S_NewID 5,1,@PersonsID,@ProductsID,@EmployersID,0,0,@AuditLogonID,@PersonsCoverageID_NYPC output

			SELECT @intPerCovID = @PersonsCoverageID_NYPC 
			
			INSERT intO NextYearPersonCoverage
			(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
			CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
			ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,
			CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
			PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
			PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
			MonthlyPremium,Volume,EmployerKey,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
			ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
			AuditLogonID,Credits,OriginalVolume,VolumeAge)			
			
			VALUES
			(@PersonsCoverageID_NYPC,@PersonsID_NYPC,@ProductsID_NYPC,@OptionsID_NYPC,@EmployersID_NYPC,@eeCoverageLevelsID_NYPC,
			CONVERT(smalldatetime, @CoverageBeginDate_NYPC), CONVERT(smalldatetime, @CoverageChangeDate_NYPC),CONVERT(smalldatetime, @CoverageEndDate_NYPC),
			Null,CONVERT(smalldatetime, @ProductStartDate_NYPC),CONVERT(smalldatetime, @CarrierStartDate_NYPC),CONVERT(smalldatetime, @CarrierTerminationDate_NYPC),
			CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPC),CONVERT(smalldatetime, @CoverageCostChangeDate_NYPC),@PseudoSSN_NYPC,@eeElectionTypeID_NYPC,
			@eeEventID_NYPC,CONVERT(smalldatetime, @EventDate_NYPC),@PCPName1_NYPC,@PCPName2_NYPC,@EstPCP1_NYPC,@EstPCP2_NYPC,@AssignmentDate_NYPC,
			@PayPeriodCostPre_NYPC,@PayPeriodCostPost_NYPC,@GoalAmount_NYPC,@MonthlyCostPre_NYPC,@MonthlyCostPost_NYPC,@MonthlyPremium_NYPC,@Volume_NYPC,
			@EmployerKey_NYPC,@Rate_NYPC,@RatePer_NYPC,@TaxFlag,@BillingCode_csr,@ConfirmationFlag_NYPC,CONVERT(smalldatetime, @ConfirmationDateTime_NYPC),Null,
			Null,@PriorCoverageMonth_csr,CONVERT(smalldatetime, @DataChangeDate_NYPC),@AuditLogonID_NYPC,@Credits,@OriginalVolume_NYPC,@VolumeAge_NYPC)
			SELECT @intCode = @@ERROR	
		END
		ELSE
		BEGIN
			
			SELECT @intPerCovID = @PersonsCoverageID_NYPC 

			UPDATE NextYearPersonCoverage
			SET	PersonsID = @PersonsID_NYPC,
				ProductsID = @ProductsID_NYPC,
				OptionsID = @OptionsID_NYPC,
				EmployersID = @EmployersID_NYPC,
				eeCoverageLevelsID = @eeCoverageLevelsID_NYPC,
				CoverageBeginDate = CONVERT(smalldatetime, @CoverageBeginDate_NYPC),
				CoverageChangeDate = CONVERT(smalldatetime, @CoverageChangeDate_NYPC),
				CoverageEndDate = CONVERT(smalldatetime, @CoverageEndDate_NYPC),
				TerminationAssignmentDate = Null,
				ProductStartDate = CONVERT(smalldatetime, @ProductStartDate_NYPC),
				CarrierStartDate = CONVERT(smalldatetime, @CarrierStartDate_NYPC),
				CarrierTerminationDate = CONVERT(smalldatetime, @CarrierTerminationDate_NYPC),
				ProdOptCovTerminationDate = CONVERT(smalldatetime, @ProdOptCovTerminationDate_NYPC),
				CoverageCostChangeDate = CONVERT(smalldatetime, @CoverageCostChangeDate_NYPC),
				PseudoSSN = @PseudoSSN_NYPC,
				eeElectionTypeID = @eeElectionTypeID_NYPC,
				eeEventID = @eeEventID_NYPC,
				EventDate = CONVERT(smalldatetime, @EventDate_NYPC),
				PCPName1 = @PCPName1_NYPC,
				PCPName2 = @PCPName2_NYPC,
				EstPCP1Patient = @EstPCP1_NYPC,
				EstPCP2Patient = @EstPCP2_NYPC,
				AssignmentDate = @AssignmentDate_NYPC,
				PayPeriodCostPre = @PayPeriodCostPre_NYPC,
				PayPeriodCostPost = @PayPeriodCostPost_NYPC,
				GoalAmount = @GoalAmount_NYPC,
				MonthlyCostPre = @MonthlyCostPre_NYPC,
				MonthlyCostPost = @MonthlyCostPost_NYPC,
				MonthlyPremium = @MonthlyPremium_NYPC,
				Volume = @Volume_NYPC,
				EmployerKey = @EmployerKey_NYPC,
				Rate = @Rate_NYPC,
				RatePer = @RatePer_NYPC,
				TaxFlag = @TaxFlag,
				ConfirmationFlag = @ConfirmationFlag_NYPC,
				ConfirmationDateTime = CONVERT(smalldatetime, @ConfirmationDateTime_NYPC),
				DataChangeDate = CONVERT(smalldatetime, @DataChangeDate_NYPC),
				AuditLogonID = @AuditLogonID_NYPC,
				Credits = @Credits,
				VolumeAge = @VolumeAge_NYPC,
				OriginalVolume = @OriginalVolume_NYPC
			WHERE PersonsCoverageID = @PersonsCoverageID_NYPC

			SELECT @intCode = @@ERROR
		END
	END
END

-- save persons level coverage records
if @intCode = 0 and @inteeProdTypeID = 11 
	begin
	if @intPerCovID > 0  	
		Begin
		if @OptFlag = 1
			Begin
			set @IntCode = 0
			Delete from NextYearPersonsLevelCoverage where PersonsCoverageID = @intPerCovID	
			Delete from NextYearPendingPersLevelCoverage where PersonsCoverageID = @intPerCovID	
			End
		Else
			If @EOILevelFlag = 1
				Begin
				SET @Volume_NYPC = @Volume
				--Select @intPerCovID, @PersonsID1, @EmployersID1, @OptionsID1, @ProductsID1, @AuditLogonID1, @Volume_NYPC, @LevelString 
				exec dbo.stp_SaveNYPersonLevelForEOI @intPerCovID, @PersonsID, @EmployersID,
				@OptionsID, @ProductsID, @AuditLogonID, @Volume_NYPC, @LevelString, @intCode output
				End

			If (@AppLevelFlag = 1 OR  @EOILevelFlag = 0 )
				Begin
				If @AppLevelFlag = 1
					SET @Volume_NYPC = @NewLevelVolume

				--Select @intPerCovID, @PersonsID1, @EmployersID1, @OptionsID1, @ProductsID1, @AuditLogonID1, @Volume_NYPC, @LevelString 
				exec dbo.stp_SaveNYPersonLevel @intPerCovID, @PersonsID, @EmployersID,
				@OptionsID, @ProductsID, @AuditLogonID, @Volume_NYPC, @LevelString, @intCode output
				End
		End
	else
		Begin
			Set @intCode = 1
		end
	End

-- Flex Processing Start
if exists (Select * from Employers e INNER JOIN NextYearProducts p ON e.EmployersID = p.EmployersID
Where e.FlexCreditUsageFlag > 1 and e.FlexUpdateFlag in (1,2,5,7) and e.EmployersID = @EmployersID_NYPC and
p.ProductsID = @ProductsID_NYPC and (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) and @CreditProcessFlag = 1)
	Exec stp_ProcessCredits @PersonsCoverageID_NYPC,3,1,@CrRetVal Output
-- Flex Processing End

GO
SET QUOTED_IDENTIFIER OFF 
SET ANSI_NULLS  ON 
GO
