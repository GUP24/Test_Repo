
CREATE PROCEDURE stage.[stp_SavePersonCoverage]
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
	@intCode smallint OUTPUT,
	@intAppPerrecordID 	int OUTPUT,
	@datEffDate	smalldatetime OUTPUT,
	@intPerCovID int OUTPUT,
	@intEffEventID int OUTPUT,
	@dtEffEventDate smalldatetime OUTPUT

/******************************************************************************************
PROCEDURE NAME:	stp_SavePersonCoverage
AUTHOR:		yogesh
DATE CREATED:	10/22/2004
DESCRIPTION:	Save/Updates AppPersonCoverage and PendingPersCoverage tables
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
2/2/2005	Carlis		Added Functionality for eeApprovalFlag of "Pending Payment"
2/17/2005	Subhash		EOI Rewrite on Dependency Election.
2/18/2005	yogesh		Added fixes for TD 3084 -- if EOIRequiredFlag = true and ApprovedOptionsID is null then let the EOI election go in as approved
						Added fixes for TD 3228 -- if any election is being saved then delete any previous EOI pending election
4/13/2005	yogesh		Release 6.6 -- Project 66-09-- TD 2180 : In case the product/option is grandfathered or the product supports frozen costs and if the 
						current election requires EOI, ensure that costs get carry forwarded from the current election.
5/5/2005	yogesh			added code for the new ID generation, project 66-16		
8/31/2006	Subhash		Added fix for TD 5890
4/2/2009	Subhash		passed Effective date is considered for HSA product (type=14)
********************************************************************************************/

AS

/** Test Code Declaration 
Declare	@EffectiveDate smalldatetime  ,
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
		@PersonsCoverageID = 1617431,
		@EventsID = 29,
		@EventDate = '1/11/2005',
		@EmployersID = 1,
		@ProductsID = 3,
		@OptionsID = 6,
		@PCPName1 = '',
		@PCPName2 = '',
		@EmptyFlag = 0,
		@TaxFlag = 0,
		@EOIRequiredFlag = 'False',
		@CoverageLevelsID = -1,
		@Volume = 300000,
		@PayPeriodCostPre = 0,
		@GoalAmount =0,
		@Rate = 1000,
		@Premium = 78.78,
		@MonthlyCostPre = 0,
		@ApprovalFlag = 'Pending',
		@ProofDocument = 'Document',
		@ProofRequiredDate = '1/21/2005',
		@AuditLogonID = 3,
		@PayPeriodCostPost = 34.34,
		@MonthlyCostPost = 68.68,
		@EstPatient1 = 0,
		@EstPatient2 = 0,
		@VolumeAge = 0,
		@OriginalVolume = null,
		@RatePer = .7896,
		@LevelString = '',
		@ApprovedOptionsID = 6,
		@ApprovedVolume = 150000,
		@ApprovedCoverageLevelsID  =  0


**/
-- Variable Declaration

	Declare @iPersCovIdForPendRec int

	Declare @FormulaValuesID int, @Credits decimal(18,4),@CreditProcessFlag tinyint,@CrRetVal int

-- AppPersonCoverage Record Variables
DECLARE	@AppPersonRecordID_APC int,@PersonsCoverageID_APC int,@PersonsID_APC int,@ProductsID_APC int,
			@OptionsID_APC int,@EmployersID_APC int,@eeCoverageLevelsID_APC int,@CoverageBeginDate_APC smalldatetime,
			@CoverageChangeDate_APC	smalldatetime,@CoverageEndDate_APC smalldatetime,@ProductStartDate_APC smalldatetime,
			@CarrierStartDate_APC smalldatetime,@CarrierTerminationDate_APC smalldatetime,@ProdOptCovTerminationDate_APC smalldatetime,
			@CoverageCostChangeDate_APC smalldatetime,@PseudoSSN_APC varchar(15),@eeElectionTypeID_APC int,@eeEventID_APC int,
			@EventDate_APC smalldatetime,@PCPName1_APC varchar(100),@PCPName2_APC varchar(100),@GoalAmount_APC	decimal(18,2),
			@PayPeriodCostPre_APC decimal(18,2),@PayPeriodCostPost_APC decimal(18,2),@MonthlyCostPre_APC decimal(18,2),
			@MonthlyCostPost_APC decimal(18,2),@MonthlyPremium_APC decimal(18,2),@Volume_APC decimal(18,2),@EmployerKey_APC	varchar(30),
			@eeApprovalFlagID_APC int,@ApprovedBy_APC varchar(50),@ApprovalDate_APC smalldatetime,@RejectionReason_APC varchar(255),
			@ProofDocument_APC varchar(100),@ProofSubmissionDate_APC smalldatetime,@ProofRequiredDate_APC smalldatetime,
			@Rate_APC decimal(18,4),@PendingFlag_APC tinyint,@SaveOrder_APC int,@TaxFlag_APC tinyint,@DataChangeDate_APC smalldatetime,
			@AuditLogonID_APC	int,@EstPatient1_APC tinyint,@EstPatient2_APC tinyint,@RatePer_APC decimal(18,2),@VolumeAge_APC int,
 			@OriginalVolume_APC decimal(18,8)
 	
-- PendingPersCoverage Table Variables
DECLARE 	@PendingPersRecordID_PPC int,@PersonsCoverageID_PPC int,@PersonsID_PPC int,@ProductsID_PPC int,@OptionsID_PPC int,
			@EmployersID_PPC	int,@eeCoverageLevelsID_PPC int,@CoverageBeginDate_PPC smalldatetime,@CoverageChangeDate_PPC smalldatetime,
			@CoverageEndDate_PPC smalldatetime,@ProductStartDate_PPC smalldatetime,@CarrierStartDate_PPC smalldatetime,
			@CarrierTerminationDate_PPC smalldatetime,@ProdOptCovTerminationDate_PPC smalldatetime,@CoverageCostChangeDate_PPC smalldatetime,
			@PseudoSSN_PPC varchar(15),@eeElectionTypeID_PPC int,@eeEventID_PPC int,@EventDate_PPC smalldatetime,@PCPName1_PPC varchar(100),
			@PCPName2_PPC varchar(100),@PayPeriodCostPre_PPC	decimal(18,2),@PayPeriodCostPost_PPC decimal(18,2),@GoalAmount_PPC decimal(18,2),
			@MonthlyCostPre_PPC decimal(18,2),@MonthlyCostPost_PPC decimal(18,2),@MonthlyPremium_PPC decimal(18,2),@Volume_PPC decimal(18,2),
			@EmployerKey_PPC varchar(30),@eeApprovalFlagID_PPC int,@ApprovedBy_PPC varchar(50),@ApprovalDate_PPC smalldatetime,
			@RejectionReason_PPC varchar(255),@ProofDocument_PPC varchar(100),@ProofSubmissionDate_PPC smalldatetime,@ProofRequiredDate_PPC smalldatetime,
			@Rate_PPC decimal(18,4),@ProcessFlag_PPC smallint,@TaxFlag_PPC tinyint,@AppPersonRecordID_PPC	int,@DataChangeDate_PPC smalldatetime,
			@AuditLogonID_PPC int,@EstPatient1_PPC tinyint,@EstPatient2_PPC tinyint,@RatePer_PPC decimal(18,2),@VolumeAge_PPC int,@OriginalVolume_PPC decimal(18,8),
			@AssignmentDate_PPC smalldatetime

Declare		@intEOIProcFlag_P int,@OptFlag int,--@datEffDate smalldatetime,
			@intEOIStepLimitProcFlag_P int,@ClassDate smalldatetime,@inteeProdTypeId_P int,@HireDate smalldatetime,@csrPerBenefit cursor, @EmployerKey varchar(30),
			@strPCPName1_csr varchar(100),@strPCPName2_csr varchar(100),@fltPayPeriodCost_csr decimal(18,4),@fltGoalAmount_csr decimal(18,4),@intNumPaychecksRem int,
			@fltGoalAmount decimal(18,4),@intAppPersRecID_crs int,@EOILevelFlag int,@datCoveBegindate_csr smalldatetime,@OptionsID_csr int,@NewLevelVolume decimal(18,8),
			@fltPayCost decimal(18,4),@fltMonCost decimal(18,4),@fltPremium decimal(18,4),@fltRate decimal(18,4),@fltRatePer decimal(18,4),@datCoveChangeDate_csr smalldatetime,
			@AppLevelFlag int, @fltNewVolume decimal(18,4),@intEstPat1_csr int,@intEstPat2_csr int,@AssignmentDate_csr smalldatetime,@fltVolume_Csr decimal(18,4),
			@blnEOIFlag int,@AssignmentDate smalldatetime,@blnApprovedFlag_APC varchar(10),@PseudoSSN_csr varchar(15),@intExtCarrierID int,@intNewCarrierID int,
			@ProductStartDate_csr smalldatetime,@CarrierStartDate_csr smalldatetime,@BillingCode_csr varchar(30),@PriorCoverageMonth_csr int,@intPendPerRecID_PPC int,
			@nullstr varchar(10),@AddPendDepEOIRecord int,@CED smalldatetime,@intNumPayChecks int,@fltMonthlyCost decimal(18,4),@intAppPerRecID_APC int,
			@intCoverageLevelID_csr int, @fltVolume_PC decimal(18,4), @intOptionsID_PC int
			
			
Declare 	@DepProdFlag int, @bDepProductFlag int, @fCoverageAmount decimal(18,2), @DepEOIFlag int

Declare		@GrandFatherProductFlag tinyint,@GrandFatherOptionFlag tinyint,@FrozenCostFlag tinyint,@CvgEndDate_PC smalldatetime, @AmountEntryType int, @EvtOpenCount int
-- End Variable Declaration

-- Variable Initialization
	Set @CreditProcessFlag = 0
	Set @nullstr = Null
-- End Variable Initialization

SET NOCOUNT ON

BEGIN	

	-- TD 3084 -- if EOI is true but no approved then set EOI Required to false
		if @EOIRequiredFlag = 'True' and @ApprovedOptionsID < 0
			Set @EOIRequiredFlag = 'False'
	
	Select 	@intEOIProcFlag_P = EOIProcessFlag,@intEOIStepLimitProcFlag_P  = EOIStepLimitProcessFlag,  
			@inteeProdTypeId_P  = eeProductTypeID,@GrandFatherProductFlag = GrandFatherProductFlag,
			@FrozenCostFlag =FrozenCostFlag, @AmountEntryType = AmountEntryType
	From Products
	Where ProductsID = @ProductsID


	-- TD 3228 -- Delete any existing EOI Record
	-- TD 5890 -- Missing Where Clause included for Multi Level Product
	if @inteeProdTypeId_P = 11
		Delete PendingPersLevelCoverage 
		from PendingPersLevelCoverage pplc 
		inner join PendingPersCoverage ppc on pplc.PersonsID = ppc.PersonsID and pplc.PendingPersRecordID = ppc.PendingPersRecordID
		where pplc.PersonsID = @PersonsID


	Delete from PendingPersCoverage where PersonsID = @PersonsID and ProductsID = @ProductsID
			
	Select @ClassDate = ClassDate, @HireDate = HireDate 
	from Persons 
	where PersonsID = @PersonsID
	
	Select @OptFlag = OptOutFlag, @GrandFatherOptionFlag = GrandFatherOptionFlag
	from Options 
	where 	OptionsID = @OptionsID and 
			EmployersID = @EmployersID and 
			ProductsID = @ProductsID
	
	-- Calculate EffectiveDate
--	EXEC stp_GetEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, @EffectiveDate, @datEffDate OUTPUT

	If @EventsID = 1 And @ClassDate <> @HireDate 
	And (Select count(*) from EventTracker where PersonsID = @PersonsID And eeEventsID = 22 And StatusFlag <> 0) > 0 
	begin
		set @EventsID = 22
		set @EventDate = @ClassDate
	end

	-- set the variables for dependent coverage record
	set @intEffEventID = @EventsID
	set @dtEffEventDate = @EventDate

	-- Calculate EffectiveDate
	if (@inteeProdTypeId_P = 9 or @inteeProdTypeId_P = 14)
		set @datEffDate = @EffectiveDate
	else
		EXEC stp_GetEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, @EffectiveDate, @datEffDate OUTPUT, @OptionsID

	--Calculate Person Coverage ID
	--EXEC stp_PersonCoverageID @PersonsID, @ProductsID, @EmployersID, @intPerCovID OUTPUT
	Exec stp_S_NewID 2,1,@PersonsID,@ProductsID,@EmployersID,0,0,@AuditLogonID,@intPerCovID output	
	
	--Fine current person coverage
	EXEC Stp_GetCurrentYearPersonBenefit_CYSave @PersonsID, @ProductsID, @EmployersID, @datEffDate, @csrResults = @csrPerBenefit OUTPUT
	
	FETCH NEXT FROM @csrPerBenefit intO @strPCPName1_csr, @strPCPName2_csr, @fltPayPeriodCost_csr, @fltGoalAmount_csr, @datCoveBegindate_csr, 
				@datCoveChangeDate_csr, @fltVolume_Csr, @OptionsID_csr, @PseudoSSN_csr, @ProductStartDate_csr, 
				@CarrierStartDate_csr, @intEstPat1_csr, @intEstPat2_csr, @BillingCode_csr,  @PriorCoverageMonth_csr,
				@AssignmentDate_csr, @intAppPersRecID_crs,@intCoverageLevelID_csr

	CLOSE @csrPerBenefit
	DEALLOCATE @csrPerBenefit
	
	--Find employer Key if any
	Select @EmployerKey = employerKey, @fltVolume_PC = Volume, @intOptionsID_PC = OptionsID,@CvgEndDate_PC = CoverageEndDate
	from PersonCoverage 
	where	PersonsID = @PersonsID and 
			ProductsID = @ProductsID and 
			EmployersID = @EmployersID 
			
	
	if @EmployerKey is null 
		Select @EmployerKey = employerKey 
		from AppPersonCoverage 
		where	PersonsID = @PersonsID and 
				ProductsID = @ProductsID and 
				EmployersID = @EmployersID 
				
	--Initialize Cost to zero if null
	If @fltPayPeriodCost_csr IS NUlL
		Set  @fltPayPeriodCost_csr = 0

	If @fltGoalAmount_csr IS NULL
		Set  @fltGoalAmount_csr = 0

	If @PayPeriodCostPost IS NULL
		Set  @PayPeriodCostPost = 0

	If @PayPeriodCostPre IS NULL
		Set  @PayPeriodCostPre = 0
		
	if @inteeProdTypeId_P = 11 and Len(@LevelString) = 0 and @OptFlag = 0
		Begin
			Set @intCode = 1
			return
		End

	--Calculate Goal amount if Product Type = 7
	IF @inteeProdTypeId_P = 7
		BEGIN
			If @AmountEntryType = 3 And @OptFlag = 0
				Set @fltGoalAmount = @GoalAmount
			Else If @AmountEntryType = 3 And @OptFlag = 1 And @EventsID in (1,34) -- NH, Optout
				Set @fltGoalAmount = 0
			Else
				Begin
					EXEC stp_NumberOfPayChecksRemaining @PersonsID, @ProductsID, @EmployersID, @datEffDate, @intNumPaychecksRem OUTPUT
		
					If @TaxFlag in (0,2)
						Set @fltGoalAmount = (@fltGoalAmount_csr - @fltPayPeriodCost_csr * @intNumPaychecksRem) + CONVERT(decimal(18,4), @PayPeriodCostPost) * @intNumPaychecksRem
					Else if @TaxFlag = 1
						Set @fltGoalAmount = (@fltGoalAmount_csr - @fltPayPeriodCost_csr * @intNumPaychecksRem) + CONVERT(decimal(18,4),@PayPeriodCostPre) * @intNumPaychecksRem
					Else If @TaxFlag = 3
						Set @fltGoalAmount = 0
					If (@AmountEntryType = 3 And @OptFlag = 1 And @fltGoalAmount < 1)
						Set @fltGoalAmount = 0
				End

			If @fltGoalAmount IS NULL
				Set  @fltGoalAmount = 0
		END
	ELSE
		Set  @fltGoalAmount = 0

	-- For ProductType11, Multi-level check for EOI requirement
	If @inteeProdTypeId_P = 11 and @intEOIProcFlag_P <> 0 -- product should be configured to support EOI at the level
		Begin
			if @intPerCovID > 0  	
				Begin
					if @OptFlag = 1
						Set @EOIRequiredFlag = 'False'
					Else
						Begin
							exec dbo.stp_GetPersonLevelEOI @intPerCovID, @intAppPersRecID_crs, @OptionsID_csr, @PersonsID, @EmployersID,
							@OptionsID, @ProductsID, @Volume, @LevelString, @EOILevelFlag output, @AppLevelFlag output, @NewLevelVolume output, @intCode output

							If @intCode = 1
								return
							Else -- set variables
								Begin
									If @EOILevelFlag = 1
										Begin
											Set @EOIRequiredFlag = 'True'
											Set @EmptyFlag = 1
										End
									Else
										Begin
											Set @EOIRequiredFlag = 'False'
											Set @EmptyFlag = 0
										End
								End
						End
				End
			else
				Begin
					Set @intCode = 1
					return
				end
		End
	
	IF @EOIRequiredFlag = 'True'
		Begin	

			Set @PersonsCoverageID_APC = @intPerCovID
			Set @PersonsID_APC=  @PersonsID
			Set @ProductsID_APC = @ProductsID
			Set @EmployersID_APC=  @EmployersID
			if @inteeProdTypeId_P = 11
				begin
					Set @OptionsID_APC = @OptionsID
					Set @Volume_APC = isnull(@NewLevelVolume,0)
					Set @VolumeAge_APC = 0
				end
			Else
				begin
					Set @OptionsID_APC = @ApprovedOptionsID
					Set @Volume_APC = isnull(@ApprovedVolume,0)
					Set @VolumeAge_APC = isnull(@VolumeAge,0)
				end
			
			Set @DataChangeDate_APC = getdate()
			If  exists (Select * from Options Where OptionsID = @OptionsID_APC and OptOutFlag = 1) OR (@ApprovedCoverageLevelsID < 1) or (@ApprovedCoverageLevelsID is null) 
				Set @eeCoverageLevelsID_APC = 0
			Else
				Set @eeCoverageLevelsID_APC = @ApprovedCoverageLevelsID

			If @inteeProdTypeId_P in (3,4,5) 
				begin
					If @ApprovedOptionsID <= 0
						begin
							set @Volume_APC = @Volume
							set @OptionsID_APC = @OptionsID
							set @eeCoverageLevelsID_APC = @CoverageLevelsID
						end

					Select @DepProdFlag = DependencyProductFlag from Options where Employersid = @EmployersID_APC and Productsid = @ProductsID_APC and Optionsid = @OptionsID_APC
					If @DepProdFlag = 3 OR @DepProdFlag = 1
					begin		
						exec Stp_CheckDependencyProductEligibility_ForSave @EmployersID_APC, @PersonsID_APC, @ProductsID_APC, 
									@OptionsID_APC, @eeCoverageLevelsID_APC, @Volume, @EventDate, @EventsID, 
									@Volume_APC, 0, @bDepProductFlag output, @Volume_APC output, @DepEOIFlag output

						If @bDepProductFlag > 0 
						Begin
							If @Volume_APC <= 0
								begin
									Select @OptionsID_APC = OptionsID From Options Where EmployersID = @EmployersID_APC And ProductsID = @ProductsID_APC And OptOutFlag = 1
								end
						End
					end
				end	
			If @inteeProdTypeId_P = 11 -- For Multi-level
				Set @Volume_APC = @NewLevelVolume
			Else
				Set @LevelString = ''
			
			-- TD 2180 if grandfathered or frozen costs and current option is same as approved option for EOI then use costs from current option
			if (@GrandFatherOptionFlag = 1 OR @GrandFatherProductFlag = 1 OR @FrozenCostFlag = 1) and (@OptionsID_csr = @OptionsID_APC)
				Begin
					if @intOptionsID_PC > 0 and (@intOptionsID_PC = @OptionsID_APC) and (@CvgEndDate_PC is null OR @CvgEndDate_PC > convert(varchar(10),getdate(),101))
						Select	@fltPayCost  = Case When (@TaxFlag in (0,2)) Then PayPeriodCostPost Else PayPeriodCostPre End,
								@fltMonCost = Case When (@TaxFlag in (0,2)) Then MonthlyCostPost Else MonthlyCostPre End,
								@fltPremium  = MonthlyPremium,
								@fltRate  = Rate,
								@fltRatePer  = RatePer,
								@fltNewVolume  = Volume
						from PersonCoverage 
						Where 	PersonsID = @PersonsID and
								ProductsID = @ProductsID and 
								OptionsID = @OptionsID_APC and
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
								OptionsID = @OptionsID_APC and
								EmployersID = @EmployersID
				End
			Else
				Begin
					EXEC stp_CalculateCosts @PersonsID_APC, @EmployersID_APC, @ProductsID_APC, @OptionsID_APC, @EventsID, 
								@EventDate, @datEffDate, 0, @eeCoverageLevelsID_APC, 1, @Volume_APC, 
								@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
								@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT, @LevelString,@VolumeAge_APC output,@OriginalVolume_APC output
				End

			-- if volume is age reduced then it should use the calculated volume, this is the GI being reduced for the save
			if (@inteeProdTypeId_P in (3,4,5)) and @VolumeAge_APC > 0
				begin
					exec stp_GetGuaranteedIssueAmount @EmployersID_APC,@ProductsID_APC, @OptionsID_APC,@PersonsID_APC,@EventsID,0,@OriginalVolume_APC output,
					null,null,0,@eeCoverageLevelsID_APC,0		
					EXEC stp_CalculateCosts @PersonsID_APC, @EmployersID_APC, @ProductsID_APC, @OptionsID_APC, @EventsID, 
								@EventDate, @datEffDate, 0, @eeCoverageLevelsID_APC, 1, @OriginalVolume_APC, 
								@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
								@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT
				end

			IF @TaxFlag in (0,2)
				BEGIN
					Set @PayPeriodCostPost_APC = isnull(@fltPayCost,0)
					Set @PayPeriodCostPre_APC = 0
					Set @MonthlyCostPost_APC = isnull(@fltMonCost,0)
					Set @MonthlyCostPre_APC = 0			
				END
			ELSE IF @TaxFlag = 1
				BEGIN
					Set @PayPeriodCostPost_APC = 0
					Set @PayPeriodCostPre_APC = isnull(@fltPayCost,0)
					Set @MonthlyCostPost_APC = 0
					Set @MonthlyCostPre_APC = isnull(@fltMonCost,0)
				END

			Set @MonthlyPremium_APC = isnull(@fltPremium,0)
			Set @Rate_APC = isnull(@fltRate,0)
			Set @RatePer_APC = isnull(@fltRatePer,0)
			Set @GoalAmount_APC = 0
			
			If @OptionsID_csr = @OptionsID_APC
				Begin
					Set @PCPName1_APC = @strPCPName1_csr
					Set @PCPName2_APC = @strPCPName2_csr
					Set	@EstPatient1_APC = @intEstPat1_csr		
					Set	@EstPatient2_APC = @intEstPat2_csr		

					Set @CoverageBeginDate_APC = @datCoveBegindate_csr
					
					If @intCoverageLevelID_csr = @eeCoverageLevelsID_APC And @fltVolume_Csr = @Volume_APC
							BEGIN
	    							Set @CoverageChangeDate_APC = @datCoveChangeDate_csr
								Set @AssignmentDate = @AssignmentDate_csr
							END
    					ELSE
							BEGIN
      								Set @CoverageChangeDate_APC = @datEffDate
								Set @AssignmentDate = Getdate()
    							END
					
		  		End  
  			Else
				BEGIN
					Set @AssignmentDate = Getdate()
					Set @PCPName1_APC = @PCPName1
					Set @PCPName2_APC = @PCPName2
					Set @EstPatient1_APC = @EstPatient1
					Set @EstPatient2_APC = @EstPatient2
					Set @CoverageBeginDate_APC = convert(varchar(10),@datEffDate,101)
					Set @CoverageChangeDate_APC = convert(varchar(10),@datEffDate,101)
				END

			Set @CoverageEndDate_APC = Null
			Set @eeElectionTypeID_APC = 1
			Set @eeEventID_APC = @EventsID
			Set @EventDate_APC = @EventDate

			If @ApprovalFlag = "Approved"
  				Begin
					Set @eeApprovalFlagID_APC = 1
					Set @ApprovedBy_APC = @AuditLogonID
					Set @ApprovalDate_APC = GetDate()
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = ''
					Set @ProofSubmissionDate_APC = Null
					Set @ProofRequiredDate_APC = Null
					Set @blnApprovedFlag_APC = 'True'
  				End
			Else If @ApprovalFlag = "Pending Payment"
  				Begin
					If @fltVolume_PC = @ApprovedVolume AND @intOptionsID_PC = @ApprovedOptionsID
						Begin
							Set @eeApprovalFlagID_APC = 1
							Set @ApprovedBy_APC = @AuditLogonID
							Set @ApprovalDate_APC = GetDate()
						End
					Else
						Begin
							Set @eeApprovalFlagID_APC = 3
							Set @ApprovedBy_APC = Null
							Set @ApprovalDate_APC = Null
						End
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = ''
					Set @ProofSubmissionDate_APC = Null
					Set @ProofRequiredDate_APC = Null
					Set @blnApprovedFlag_APC = 'True'
  				End
  			Else 
  				Begin
					Set @eeApprovalFlagID_APC = 2
					Set @ApprovedBy_APC = NULL
					Set @ApprovalDate_APC = Null
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = @ProofDocument
					Set @ProofSubmissionDate_APC = Null
					If @ProofRequiredDate = ''
						Set @ProofRequiredDate_APC = Null
					Else
						Set @ProofRequiredDate_APC = CONVERT(smalldatetime,@ProofRequiredDate)

					Set @blnApprovedFlag_APC = 'FALSE'
  				End

			Set @PendingFlag_APC = 1
			Set @TaxFlag_APC = @TaxFlag
			Set @AuditLogonID_APC = Cast(@AuditLogonID as Int)
			Select @SaveOrder_APC =  ISNULL(MAX(SaveOrder)+1, 1)  
				from AppPersonCoverage 
				where	PersonsID =  @PersonsID_APC AND
						ProductsID = @ProductsID_APC AND 
						EmployersID = @EmployersID_APC
			--Select 'SaveOrder',@SaveOrder_APC
			if (@OptionsID_csr is null) or (@OptionsID_csr < 1)
				Set @intExtCarrierID = 0
			Else
				Select @intExtCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID_csr

			Select @intNewCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID
			
			if @intExtCarrierID <> 0 
				Begin
					IF @intExtCarrierID = @intNewCarrierID
						Begin
							Set @PseudoSSN_APC = @PseudoSSN_csr
							Set @PseudoSSN_PPC = @PseudoSSN_csr
							Set @ProductStartDate_APC  = @ProductStartDate_csr
							Set @CarrierStartDate_APC = @CarrierStartDate_csr
							Set @CoverageCostChangeDate_APC = @CoverageChangedate_APC
							Set @ProductStartDate_PPC  = @ProductStartDate_csr
							Set @CarrierStartDate_PPC = @CarrierStartDate_csr
							Set @CoverageCostChangeDate_PPC = @CoverageChangedate_APC
						End
					ELSE
						Begin
							Set @PseudoSSN_APC = NULL
							Set @PseudoSSN_PPC = null
							Set @ProductStartDate_APC  = @ProductStartDate_csr
							Set @CarrierStartDate_APC = @CoverageChangedate_APC
							Set @CoverageCostChangeDate_APC = @CoverageChangedate_APC
							Set @ProductStartDate_PPC  = @ProductStartDate_csr
							Set @CarrierStartDate_PPC = @CoverageChangedate_APC
							Set @CoverageCostChangeDate_PPC = @CoverageChangedate_APC
						End
				End
			Else
				Begin
					Set @PseudoSSN_APC = NULL
					Set @PseudoSSN_PPC = null
					Set @ProductStartDate_APC  = @CoverageBegindate_APC
					Set @CarrierStartDate_APC = @CoverageBegindate_APC
					Set @CoverageCostChangeDate_APC = @CoverageBegindate_APC
					Set @ProductStartDate_PPC  = @CoverageBegindate_APC
					Set @CarrierStartDate_PPC = @CoverageBegindate_APC
					Set @CoverageCostChangeDate_PPC = @CoverageBegindate_APC
				End

			--Select @AssignmentDate = getdate()
			Select 	@AppPersonRecordID_APC = AppPersonRecordID		
				from 	AppPersonCoverage 
				where	PersonsID = @PersonsID_APC AND
						ProductsID = @ProductsID_APC AND 
						eeEventID = @eeEventID_APC AND
						Datediff(Day, CoverageChangeDate,@CoverageChangeDate_APC) = 0 and
						eeApprovalflagID = @eeApprovalFlagID_APC



			If @CoverageBeginDate_APC IS NULL
				Begin
					Set @CoverageBeginDate_APC = @datEffDate
					Set @CoverageChangeDate_APC = @datEffDate			
				End

			-- Calculate Flex Credits for this record.
			if Exists (select * from products where productsID = @ProductsID_APC and EarnCreditsFlag = 1)
				BEGIN
					Exec stp_CostCalculation @ProductsID_APC,@OptionsID_APC,@eeCoverageLevelsID_APC,@PersonsID_APC,@EmployersID_APC,@FormulaValuesID Output, ''
					Select @Credits = Credits from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID
				END
 
			If @inteeProdTypeId_P = 11 And @AppLevelFlag = 0 -- For Multi-level when @AppLevelFlag = 0: skip AppPersonRecord insert
				GOTO PPCInsert

			if @inteeProdTypeId_P in (3,4,5) and @VolumeAge_APC = 0
					Set @OriginalVolume_APC = 0

			If @AppPersonRecordID_APC = -1 OR @AppPersonRecordID_APC IS NULL
				BEGIN
					--Select @AppPersonRecordID_APC = ISNULL(MAX(AppPersonRecordId)+1, 1) from AppPersonCoverage
					
					Exec stp_S_NewID 3,1,@PersonsID,@ProductsID,@EmployersID,0,0,@AuditLogonID,@AppPersonRecordID_APC output	
					
					Set @intAppPerrecordID = @AppPersonRecordID_APC				
					
					INSERT intO AppPersonCoverage 
					(AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
					CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,
					CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,
					PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
					AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
					MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,
					ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,
					TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
					AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge)

					VALUES
					(@AppPersonRecordID_APC,@PersonsCoverageID_APC,@PersonsID_APC,@ProductsID_APC,@OptionsID_APC,@EmployersID_APC,
					@eeCoverageLevelsID_APC,CONVERT(smalldatetime, @CoverageBeginDate_APC),CONVERT(smalldatetime, @CoverageChangeDate_APC),
					CONVERT(smalldatetime, @CoverageEndDate_APC),Null,CONVERT(smalldatetime, @ProductStartDate_APC),CONVERT(smalldatetime, @CarrierStartDate_APC),
					CONVERT(smalldatetime, @CarrierTerminationDate_APC),CONVERT(smalldatetime, @ProdOptCovTerminationDate_APC),CONVERT(smallDATETIME, @CoverageCostChangeDate_APC),
					@PseudoSSN_APC,	@eeElectionTypeID_APC,@eeEventID_APC,CONVERT(smalldatetime,@EventDate_APC),@PCPName1_APC,@PCPName2_APC,
					@EstPatient1_APC,@EstPatient2_APC,@AssignmentDate,@GoalAmount_APC,@PayPeriodCostPre_APC,@PayPeriodCostPost_APC,@MonthlyCostPre_APC,
					@MonthlyCostPost_APC,@MonthlyPremium_APC,@Volume_APC,@EmployerKey_APC,@eeApprovalFlagID_APC,@ApprovedBy_APC,CONVERT(smallDATETIME, @ApprovalDate_APC),
					@RejectionReason_APC,@ProofDocument_APC,@ProofSubmissionDate_APC,CONVERT(smallDATETIME,@ProofRequiredDate_APC),@Rate_APC,
					@RatePer_APC,@PendingFlag_APC,@SaveOrder_APC,@TaxFlag,@BillingCode_csr,null,null,@PriorCoverageMonth_csr,CONVERT(smallDATETIME,@DataChangeDate_APC),
					@AuditLogonID_APC,NULL,NULL,@Credits,@OriginalVolume_APC,@VolumeAge_apc)

					Set @intCode = @@ERROR
					Set @CreditProcessFlag = 1 -- Credits
				END
			Else
				BEGIN

					If @inteeProdTypeId_P = 11 -- Multi-level cleanup
						Begin
							Delete PendingPersLevelCoverage FROM PendingPersLevelCoverage pplc INNER JOIN
								PendingPersCoverage ppc ON pplc.PendingPersRecordID = ppc.PendingPersRecordID
							Where ppc.AppPersonRecordID = @AppPersonRecordID_APC
						End

					Delete from PendingPersCoverage where AppPersonRecordID = @AppPersonRecordID_APC		
		
					UPDATE AppPersonCoverage
					SET 	PersonsCoverageID = @PersonsCoverageID_APC,
						PersonsID = @PersonsID_APC, 
						ProductsID =  @ProductsID_APC,
						OptionsID = @OptionsID_APC,
						EmployersID = @EmployersID_APC,
						eeCoverageLevelsID = @eeCoverageLevelsID_APC,
						CoverageBeginDate = CONVERT(smallDATETIME, @CoverageBeginDate_APC),
						CoverageChangeDate = CONVERT(smallDATETIME, @CoverageChangeDate_APC),
						CoverageEndDate = CONVERT(smallDATETIME, @CoverageEndDate_APC),
						TerminationAssignmentDate = Null,
						ProductStartDate = CONVERT(smallDATETIME, @ProductStartDate_APC),
						CarrierStartDate = CONVERT(smallDATETIME, @CarrierStartDate_APC),
						CarrierTerminationDate = CONVERT(smallDATETIME, @CarrierTerminationDate_APC),
						ProdOptCovTerminationDate = CONVERT(smallDATETIME, @ProdOptCovTerminationDate_APC),
						CoverageCostChangeDate = CONVERT(smallDATETIME, @CoverageCostChangeDate_APC),
						PseudoSSN = @PseudoSSN_APC,
						eeElectionTypeID = @eeElectionTypeID_APC,
						eeEventID = @eeEventID_APC,
						EventDate = CONVERT(smallDATETIME, @EventDate_APC),
						PCPName1 = @PCPName1_APC,
						PCPName2 = @PCPName2_APC,
						EstPCP1Patient = @EstPatient1_APC,
						EstPCP2Patient = @EstPatient2_APC,
						Assignmentdate = @Assignmentdate,
						GoalAmount = @GoalAmount_APC,
						PayPeriodCostPre = @PayPeriodCostPre_APC,
						PayPeriodCostPost = @PayPeriodCostPost_APC,
						MonthlyCostPre = @MonthlyCostPre_APC,
						MonthlyCostPost = @MonthlyCostPost_APC,
						MonthlyPremium = @MonthlyPremium_APC,
						Volume = @Volume_APC,
						EmployerKey = @EmployerKey_APC,
						eeApprovalFlagID = @eeApprovalFlagID_APC,
						ApprovedBy = @ApprovedBy_APC,
						ApprovalDate = CONVERT(smallDATETIME,@ApprovalDate_APC),
						RejectionReason = @RejectionReason_APC,
						ProofDocument = @ProofDocument_APC,
						ProofSubmissionDate = CONVERT(smallDATETIME,@ProofSubmissionDate_APC),
						ProofRequiredDate = CONVERT(smallDATETIME,@ProofRequiredDate_APC),
						Rate = @Rate_APC,
						RatePer = @RatePer_APC,
						PendingFlag = @PendingFlag_APC,
						SaveOrder = @SaveOrder_APC,
						TaxFlag = @TaxFlag_APC,
						DataChangeDate = CONVERT(smallDATETIME,@DataChangeDate_APC),
						AuditLogonID = @AuditLogonID_APC,
						Credits = @Credits,
						VolumeAge = @VolumeAge_APC,
						OriginalVolume = @OriginalVolume_APC
					WHERE AppPersonRecordID = @AppPersonRecordID_APC

					Set @intCode = @@ERROR	
					Set @intAppPerrecordID = @AppPersonRecordID_APC
					Set @CreditProcessFlag = 2 -- Credits information
				END
PPCInsert:
			if @intCode = 0
				Begin
					Set @intCode = 1
					Set @AppPersonRecordID_PPC = @AppPersonRecordID_APC
					Set @PersonsCoverageID_PPC = @intPerCovID
					Set @PersonsID_PPC = @PersonsID
					Set @EmployersID_PPC = @EmployersID
					Set @ProductsID_PPC = @ProductsID
					Set @OptionsID_PPC = @OptionsID
					if (@CoverageLevelsID < 1) or (@CoverageLevelsID is null)
						Set @eeCoverageLevelsID_PPC = 0
					Else
						Set @eeCoverageLevelsID_PPC = @CoverageLevelsID
					Set @Rate_PPC = @Rate
					Set @RatePer_PPC = @RatePer
					Set @TaxFlag_PPC = @TaxFlag
					Set @EmployerKey_PPC = @EmployerKey
					Set @DataChangeDate_PPC = getdate()							
					If @OptionsID_PPC = @OptionsID_csr
						begin
							Set @PCPName1_PPC = @strPCPName1_csr
							Set @PCPName2_PPC = @strPCPName2_csr
							Set @EstPatient1_PPC = @intEstPat1_csr		
							Set @EstPatient2_PPC = @intEstPat2_csr		
							Set @CoverageBeginDate_PPC = @datCoveBeginDate_csr
							
							if @intCoverageLevelID_csr = @eeCoverageLevelsID_PPC And @fltVolume_Csr = @Volume
								BEGIN
								Set @CoverageChangeDate_PPC = @datCoveChangeDate_csr
								Set @AssignmentDate_PPC = @AssignmentDate_csr 
								END
							ELSE
								BEGIN
								Set @CoverageChangeDate_PPC = @datEffDate
								Set @AssignmentDate_PPC = GetDate()
								END
						end
					Else
						begin
							Set @AssignmentDate_PPC = GetDate()
							Set @PCPName1_PPC = @PCPName1
							Set @PCPName2_PPc = @PCPName2
							Set @EstPatient1_PPC = @EstPatient1
							Set @EstPatient2_PPC = @EstPatient2
							Set @CoverageBeginDate_PPC = convert(varchar(10),@datEffDate,101)
							Set @CoverageChangeDate_PPC = convert(varchar(10),@datEffDate,101)
						end

					Set @CoverageEndDate_PPC = Null
					Set @eeElectionTypeID_PPC = 1
					Set @eeEventID_PPC = @EventsID
					Set @EventDate_PPC = @EventDate

					If @TaxFlag in (0,2) -- Post
						BEGIN
							Set @PayPeriodCostPost_PPC = @PayPeriodCostPost
							Set @PayPeriodCostPre_PPC = 0
							Set @MonthlyCostPost_PPC = @MonthlyCostPost
							Set @MonthlyCostPre_PPC = 0			
						END
					Else if @TaxFlag = 1 -- Pre
						BEGIN
							Set @PayPeriodCostPost_PPC = 0
							Set @PayPeriodCostPre_PPC = @PayPeriodCostPre
							Set @MonthlyCostPost_PPC = 0
							Set @MonthlyCostPre_PPC = @MonthlyCostPre
						END
					Else If @TaxFlag = 3 -- Both
						BEGIN
							Set @PayPeriodCostPost_PPC = @PayPeriodCostPost
							Set @PayPeriodCostPre_PPC = @PayPeriodCostPre
							Set @MonthlyCostPost_PPC = @MonthlyCostPost
							Set @MonthlyCostPre_PPC = @MonthlyCostPre
						END
						
			        	Set @MonthlyPremium_PPC = @Premium --Case When (@Premium = '') then @nullstr else isnull(@Premium,0) End
        				Set @Volume_PPC = @Volume
						--Select 'here',@GoalAmount
        				Set @GoalAmount_PPC = @GoalAmount --Case When (@GoalAmount  = '') Then @nullstr Else isnull(@GoalAmount,0) End
        				
					If @ApprovalFlag = "Pending Payment"
						Set @eeApprovalFlagID_PPC = 3
					Else
						Set @eeApprovalFlagID_PPC = 2

       	 				Set @ApprovedBy_PPC = -1
        				Set @ApprovalDate_PPC = Null
					Set @RejectionReason_PPC = ''
					Set @ProofDocument_PPC = 'Evidence of Insurability'
					Set @ProofSubmissionDate_PPC = Null
					Set @ProofRequiredDate_PPC = CONVERT(smallDATETIME, @EventDate) + 30 
        				Set @AuditLogonID_PPC = @AuditLogonID
        				
					If @blnApprovedFlag_APC = 'True'
            					Set @ProcessFlag_PPC = 1
			        	Else
			            		Set @ProcessFlag_PPC = 0

					If Exists (Select * From PendingPersCoverage WHERE PersonsID = @PersonsId_PPC
							AND ProductsID = @ProductsID_PPC AND EmployersID = @EmployersID_PPC
							AND eeEventID = @eeEventID_PPC AND DATEDIFF(DAY, @EventDate_PPC, EventDate) = 0 
							AND @inteeProdTypeId_P in (3,4,5))
						Begin
							Delete From PendingPersCoverage WHERE PersonsID = @PersonsId_PPC
								AND ProductsID = @ProductsID_PPC AND EmployersID = @EmployersID_PPC
								AND eeEventID = @eeEventID_PPC AND DATEDIFF(DAY, @EventDate_pPC, EventDate) = 0
								AND @inteeProdTypeId_P in (3,4,5)

							Set @intPendPerRecID_PPC = NULL
						End
					Else
						Begin
							SELECT @intPendPerRecID_PPC = PendingPersRecordID
							FROM PendingPersCoverage
							WHERE PersonsID = @PersonsId_PPC
							AND ProductsID = @ProductsID_PPC
							AND EmployersID = @EmployersID_PPC
							AND eeEventID = @eeEventID_PPC
							AND DATEDIFF(DAY, @EventDate_pPC, EventDate) = 0
						End

					Set @PendingPersRecordID_PPC = @intPendPerRecID_PPC
					IF @CoverageBeginDate_PPC IS NULL
						BEGIN
							Set @CoverageBeginDate_PPC = @datEffDate
							Set @CoverageChangeDate_PPC = @datEffDate			
						END

					if @inteeProdTypeId_P in (3,4,5)
						Begin
							Set @VolumeAge_PPC = @VolumeAge
							--Select 'Here'
							Set @OriginalVolume_PPC = isnull(@OriginalVolume,0)

							-- Dependency product check: if required an additional pending record, insert a new record for dependency product EOI
							Set @AddPendDepEOIRecord = 0

							Select @DepProdFlag = DependencyProductFlag from Options where Employersid = @EmployersID_PPC and Productsid = @ProductsID_PPC and Optionsid = @OptionsID_PPC
							If @DepProdFlag = 3 OR @DepProdFlag = 1
								begin
									If @ApprovedOptionsID <= 0
										begin
											set @ApprovedVolume = @Volume
											--set @OptionsID_APC = @OptionsID
											--set @eeCoverageLevelsID_APC = @CoverageLevelsID
										end		
									exec Stp_CheckDependencyProductEligibility_ForSave @EmployersID_PPC, @PersonsID_PPC, 
										@ProductsID_PPC, @OptionsID_PPC, @eeCoverageLevelsID_PPC, @Volume_PPC, 
										@EventDate_PPC, @eeEventID_PPC, @ApprovedVolume, 0, @bDepProductFlag output, 
										@fCoverageAmount output, @DepEOIFlag output
	
									If @bDepProductFlag > 0 OR @DepEOIFlag > 0
										Begin
											If @bDepProductFlag = 2
											begin
												Set @ProofDocument_PPC = 'Pending Dependency EOI'
												Set @eeElectionTypeID_PPC = 16
											end
											Else if @bDepProductFlag = 1
											begin
												Set @AddPendDepEOIRecord = 1
												set @fCoverageAmount = @ApprovedVolume
												Set @eeElectionTypeID_PPC = 16
											end
											Else if @DepEOIFlag = 1
											begin
												Set @AddPendDepEOIRecord = 1
												Set @eeElectionTypeID_PPC = 16
											end
										End
								end --end DepProdFlag
						End -- End ptype in 3,4,5
					Else
						Begin
							Set @VolumeAge_PPC = 0
							Set @OriginalVolume_PPC = Null
						End

					-- insert new record for dependency EOI if necessary, calculate costs for product GI amount
					If @AddPendDepEOIRecord = 1
						Begin
							If @DepEOIFlag = 0
								begin
									Declare @LevelString1 varchar(100), @PayPeriodCostPre_DPPC decimal(18,2),@PayPeriodCostPost_DPPC decimal(18,2), @MonthlyCostPre_DPPC decimal(18,2),@MonthlyCostPost_DPPC decimal(18,2), @PendingPersRecordID_DPPC int
									Set @LevelString1 = ''
									EXEC stp_CalculateCosts @PersonsID_PPC, @EmployersID_PPC, @ProductsID_PPC, @OptionsID_PPC, @eeEventID_PPC, 
											@EventDate_PPC, @datEffDate, 0, @eeCoverageLevelsID_PPC, 1, @ApprovedVolume, 
											@fltPayCost OUTPUT, @fltMonCost OUTPUT, @fltPremium OUTPUT, @fltRate OUTPUT,
											@fltRatePer OUTPUT, @fltNewVolume OUTPUT, @blnEOIFlag OUTPUT, @LevelString1
		
									IF @fltPayCost IS NULL
										SELECT @fltPayCost = 0
									IF @fltMonCost IS NULL
										SELECT @fltMonCost = 0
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
									ELSE --@TaxFlag = 3 --both
									BEGIN
										SELECT @PayPeriodCostPost_DPPC = @fltPayCost
										SELECT @PayPeriodCostPre_DPPC = @fltPayCost
										SELECT @MonthlyCostPost_DPPC = @fltMonCost
										SELECT @MonthlyCostPre_DPPC = @fltMonCost
									END
								end

							Else if @DepEOIFlag = 1
								begin
									IF @TaxFlag in (0,2)
									BEGIN
										SELECT @PayPeriodCostPost_DPPC = @PayPeriodCostPost_PPC
										SELECT @PayPeriodCostPre_DPPC = 0
										SELECT @MonthlyCostPost_DPPC = @MonthlyCostPost_PPC
										SELECT @MonthlyCostPre_DPPC = 0			
									END
									ELSE IF @TaxFlag = 1
									BEGIN
										SELECT @PayPeriodCostPost_DPPC = 0
										SELECT @PayPeriodCostPre_DPPC = @PayPeriodCostPre_PPC
										SELECT @MonthlyCostPost_DPPC = 0
										SELECT @MonthlyCostPre_DPPC = @MonthlyCostPre_PPC
									END
									ELSE --@TaxFlag = 3 --both
									BEGIN
										SELECT @PayPeriodCostPost_DPPC = @PayPeriodCostPost_PPC
										SELECT @PayPeriodCostPre_DPPC = @PayPeriodCostPre_PPC
										SELECT @MonthlyCostPost_DPPC = @MonthlyCostPost_PPC
										SELECT @MonthlyCostPre_DPPC = @MonthlyCostPre_PPC
									END

									SET @fltPremium = @MonthlyPremium_PPC
									SET @fCoverageAmount = @Volume_PPC
									SET @fltRate = @Rate_PPC
									SET @fltRatePer = @RatePer_PPC
								end

							--SELECT @PendingPersRecordID_DPPC = (SELECT ISNULL(MAX(PendingPersRecordID) +1 ,1 ) MaxVal FROM PendingPersCoverage)
							
							Exec stp_S_NewID 4,1,0,0,0,0,0,@AuditLogonID,@PendingPersRecordID_DPPC output					
							
							Select @ProofDocument_PPC = 'Pending Dependency EOI'

							INSERT intO PendingPersCoverage
							(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
							CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,
							CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
							eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
							PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,
							Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,
							ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,
							ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
							AuditLogonID,OriginalVolume,VolumeAge)

							VALUES
							(@PendingPersRecordID_DPPC,@PersonsCoverageID_PPC,@PersonsID_PPC,@ProductsID_PPC,@OptionsID_PPC,@EmployersID_PPC,@eeCoverageLevelsID_PPC,
							CONVERT(smallDATETIME, @CoverageBeginDate_PPC),CONVERT(smallDATETIME, @CoverageChangeDate_PPC),CONVERT(smallDATETIME, @CoverageEndDate_PPC),
							Null,CONVERT(smallDATETIME, @ProductStartDate_PPC),	CONVERT(smallDATETIME, @CarrierStartDate_PPC),CONVERT(smallDATETIME, @CarrierTerminationDate_PPC),
							CONVERT(smallDATETIME, @ProdOptCovTerminationDate_PPC),CONVERT(smallDATETIME, @CoverageCostChangeDate_PPC),@PseudoSSN_PPC,@eeElectionTypeID_PPC,
							@eeEventID_PPC,CONVERT(smallDATETIME, @EventDate_PPC),@PCPName1_PPC,@PCPName2_PPC,@EstPatient1_PPC,@EstPatient2_PPC,@AssignmentDate_PPC,
							@PayPeriodCostPre_DPPC,@PayPeriodCostPost_DPPC,@GoalAmount_PPC,@MonthlyCostPre_DPPC,@MonthlyCostPost_DPPC,@fltPremium,@fCoverageAmount,@EmployerKey_PPC,
							@eeApprovalFlagID_PPC,@ApprovedBy_PPC,CONVERT(smallDATETIME, @ApprovalDate_PPC),@RejectionReason_PPC,@ProofDocument_PPC,CONVERT(smallDATETIME, @ProofSubmissionDate_PPC),
							CONVERT(smallDATETIME, @ProofRequiredDate_PPC),@fltRate,@fltRatePer,@ProcessFlag_PPC,@TaxFlag_PPC,@BillingCode_csr,Null,Null,
							@AppPersonRecordID_PPC,@PriorCoverageMonth_csr,CONVERT(smallDATETIME, @DataChangeDate_PPC),	@AuditLogonID_PPC,@OriginalVolume_PPC,@VolumeAge_PPC)

							SELECT @intCode = @@ERROR
							SELECT @ProofDocument_PPC = 'Evidence of Insurability'
							Set @eeElectionTypeID_PPC = 1
						End -- end of adding new record for Pending Dependency EOI
			

						If @PendingPersRecordID_PPC = -1 OR @PendingPersRecordID_PPC IS NULL
							BEGIN
								--SELECT @PendingPersRecordID_PPC = ISNULL(MAX(PendingPersRecordID) +1 ,1 ) FROM PendingPersCoverage
								Exec stp_S_NewID 4,1,0,0,0,0,0,@AuditLogonID,@PendingPersRecordID_PPC output					
								
								INSERT intO PendingPersCoverage
								(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
								CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,
								CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
								eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,
								PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,
								Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,
								ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,
								ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
								AuditLogonID,OriginalVolume,VolumeAge)

								VALUES
								(@PendingPersRecordID_PPC,@PersonsCoverageID_PPC,@PersonsID_PPC,@ProductsID_PPC,@OptionsID_PPC,@EmployersID_PPC,@eeCoverageLevelsID_PPC,
								CONVERT(smallDATETIME, @CoverageBeginDate_PPC),CONVERT(smallDATETIME, @CoverageChangeDate_PPC),CONVERT(smallDATETIME, @CoverageEndDate_PPC),
								Null,CONVERT(smallDATETIME, @ProductStartDate_PPC),	CONVERT(smallDATETIME, @CarrierStartDate_PPC),CONVERT(smallDATETIME, @CarrierTerminationDate_PPC),
								CONVERT(smallDATETIME, @ProdOptCovTerminationDate_PPC),CONVERT(smallDATETIME, @CoverageCostChangeDate_PPC),@PseudoSSN_PPC,@eeElectionTypeID_PPC,
								@eeEventID_PPC,CONVERT(smallDATETIME, @EventDate_PPC),@PCPName1_PPC,@PCPName2_PPC,@EstPatient1_PPC,@EstPatient2_PPC,@AssignmentDate_PPC,
								@PayPeriodCostPre_PPC,@PayPeriodCostPost_PPC,@GoalAmount_PPC,@MonthlyCostPre_PPC,@MonthlyCostPost_PPC,@MonthlyPremium_PPC,@Volume_PPC,@EmployerKey_PPC,
								@eeApprovalFlagID_PPC,@ApprovedBy_PPC,CONVERT(smallDATETIME, @ApprovalDate_PPC),@RejectionReason_PPC,@ProofDocument_PPC,CONVERT(smallDATETIME, @ProofSubmissionDate_PPC),
								CONVERT(smallDATETIME, @ProofRequiredDate_PPC),@Rate_PPC,@RatePer_PPC,@ProcessFlag_PPC,@TaxFlag_PPC,@BillingCode_csr,Null,Null,
								@AppPersonRecordID_PPC,@PriorCoverageMonth_csr,CONVERT(smallDATETIME, @DataChangeDate_PPC),	@AuditLogonID_PPC,@OriginalVolume_PPC,@VolumeAge_PPC)

								Set @intCode = @@ERROR
							END
						ELSE
							BEGIN
								--Select 'Up'
								UPDATE PendingPersCoverage
								SET 	PersonsCoverageID = @PersonsCoverageID_PPC,
									PersonsID = @PersonsID_PPC,
									ProductsID = @ProductsID_PPC,
									OptionsID = @OptionsID_PPC,
									EmployersID = @EmployersID_PPC,
									eeCoverageLevelsID = @eeCoverageLevelsID_PPC,
									CoverageBeginDate = CONVERT(smallDATETIME,@CoverageBeginDate_PPC),
									CoverageChangeDate = CONVERT(smallDATETIME,@CoverageChangeDate_PPC),
									CoverageEndDate = CONVERT(smallDATETIME,@CoverageEndDate_PPC),
									TerminationAssignmentDate = Null,
									ProductStartDate = CONVERT(smallDATETIME,@ProductStartDate_PPC),
									CarrierStartDate = CONVERT(smallDATETIME,@CarrierStartDate_PPC),
									CarrierTerminationDate = CONVERT(smallDATETIME,@CarrierTerminationDate_PPC),
									ProdOptCovTerminationDate = CONVERT(smallDATETIME,@ProdOptCovTerminationDate_PPC),
									CoverageCostChangeDate = CONVERT(smallDATETIME,@CoverageCostChangeDate_PPC),
									PseudoSSN = @PseudoSSN_PPC,
									eeElectionTypeID = @eeElectionTypeID_PPC,
									eeEventID = @eeEventID_PPC,
									EventDate = CONVERT(smallDATETIME,@EventDate_PPC),
									PCPName1 = @PCPName1_PPC,
									PCPName2 = @PCPName2_PPC,
									EstPCP1Patient = @EstPatient1_PPC,
									EstPCP2Patient = @EstPatient2_PPC,
									AssignmentDate = @AssignmentDate_PPC,
									PayPeriodCostPre = @PayPeriodCostPre_PPC,
									PayPeriodCostPost = @PayPeriodCostPost_PPC,
									GoalAmount = @GoalAmount_PPC,
									MonthlyCostPre = @MonthlyCostPre_PPC,
									MonthlyCostPost = @MonthlyCostPost_PPC,
									MonthlyPremium = @MonthlyPremium_PPC,
									Volume = @Volume_PPC,
									EmployerKey = @EmployerKey_PPC,
									eeApprovalFlagID = @eeApprovalFlagID_PPC,
									ApprovedBy = @ApprovedBy_PPC,
									ApprovalDate = CONVERT(smallDATETIME,@ApprovalDate_PPC),
									RejectionReason = @RejectionReason_PPC,
									ProofDocument = @ProofDocument_PPC,
									ProofSubmissionDate = CONVERT(smallDATETIME,@ProofSubmissionDate_PPC),
									ProofRequiredDate = CONVERT(smallDATETIME,@ProofRequiredDate_PPC),
									Rate = @Rate_PPC,
									RatePer = @RatePer_PPC,
									ProcessFlag = @ProcessFlag_PPC,
									TaxFlag = @TaxFlag_PPC,
									AppPersonRecordID = @AppPersonRecordID_PPC,
									DataChangeDate = CONVERT(smallDATETIME,@DataChangeDate_PPC),
									AuditLogonID = @AuditLogonID_PPC,
									VolumeAge = @VolumeAge_PPC,
									OriginalVolume = @OriginalVolume_PPC
								WHERE PendingPersRecordID = @PendingPersRecordID_PPC
								
								Set @intCode = @@ERROR
							END
				end -- end @intCode
		end -- end @EOIRequiredFlag
	Else
		Begin
			--	if a (new hire) or any person comes and changes his EOI election to non eoi election the eoi election in the pending table should be deleted.
			--	exec stp_IsNewHire @PersonsID1, @isNewHire Output
			--	if @inteeProdTypeId_P in (3,4,5) and  @isNewHire = 1 and (Select count(*) from PendingPersCoverage Where personsID = @PersonsID1 and ProductsID = @ProductsID1) > 0 

			Set @PersonsCoverageID_APC = @intPerCovID
			Set @PersonsID_APC = @PersonsID
			Set @EmployersID_APC = @EmployersID
			Set @ProductsID_APC = @ProductsID
			Set @OptionsID_APC = @OptionsID
			Set @DataChangeDate_APC = getdate()
			If @CoverageLevelsID < 1 or @CoverageLevelsID is null
				Set @eeCoverageLevelsID_APC = 0
			Else
    				Set @eeCoverageLevelsID_APC = @CoverageLevelsID
	
			Select @CED = CoverageEndDate from PersonCoverage where PersonsCoverageID = @intPerCovID
			Set @EmployerKey_APC = @EmployerKey
			Set @Volume_APC = isnull(@Volume,0)
			Set @TaxFlag_APC = @TaxFlag
			
			-- TD 2180 if grandfathered or frozen costs and current option is same as approved option for EOI then use costs from current option
			if (@GrandFatherOptionFlag = 1 OR @GrandFatherProductFlag = 1 OR @FrozenCostFlag = 1) and (@OptionsID_csr = @OptionsID_APC)
				Begin
					if @intOptionsID_PC > 0 and (@intOptionsID_PC = @OptionsID_APC) and (@CvgEndDate_PC is null OR @CvgEndDate_PC > convert(varchar(10),getdate(),101))
						Select	@PayPeriodCostPost = PayPeriodCostPost, 
							@PayPeriodCostPre = PayPeriodCostPre ,
							@MonthlyCostPost = MonthlyCostPost,
							@MonthlyCostPost = MonthlyCostPre,
							@MonthlyPremium_APC  = MonthlyPremium,
							@Rate_APC  = Rate,
							@RatePer_APC  = RatePer,
							@Volume_APC  = Volume
						from PersonCoverage 
						Where 	PersonsID = @PersonsID and
								ProductsID = @ProductsID and 
								OptionsID = @OptionsID_APC and
								EmployersID = @EmployersID
					Else
						Select	@PayPeriodCostPost = PayPeriodCostPost, 
							@PayPeriodCostPre = PayPeriodCostPre ,
							@MonthlyCostPost = MonthlyCostPost,
							@MonthlyCostPost = MonthlyCostPre,
							@fltPremium  = MonthlyPremium,
							@Rate_APC  = Rate,
							@RatePer_APC  = RatePer,
							@Volume_APC  = Volume
						from AppPersonCoverage 
						Where 	PersonsID = @PersonsID and
								ProductsID = @ProductsID and 
								OptionsID = @OptionsID_APC and
								EmployersID = @EmployersID
				End
			Else
				Begin
					Set @Rate_APC = @Rate
					Set @RatePer_APC = @RatePer
					Set @MonthlyPremium_APC = @Premium --Case When (@Premium = '') Then @nullstr Else isnull(@Premium,0) End
				End
			
			If @OptionsID_csr = @OptionsID_APC  And @CED Is NULL And @inteeProdTypeId_P != 9
				BEGIN
					Set @PCPName1_APC = @strPCPName1_csr
					Set @PCPName2_APC = @strPCPName2_csr
					Set @EstPatient1_APC = @intEstPat1_csr
					Set @EstPatient2_APC = @intEstPat2_csr
					Set @CoverageBeginDate_APC = @datCoveBeginDate_csr
					
        				if @intCoverageLevelID_csr = @eeCoverageLevelsID_APC And @fltVolume_Csr = @Volume_APC
						BEGIN
							Set @CoverageChangeDate_APC = @datCoveChangeDate_csr
							Set @AssignmentDate = @AssignmentDate_csr
						END
					ELSE
						BEGIN
							Set @CoverageChangeDate_APC = @datEffDate
							Set @AssignmentDate = getdate()
						END
    				END
			Else
				BEGIN
					--Select 'Efft', convert(varchar(10),@datEffDate,101)
					Set @PCPName1_APC = @PCPName1
					Set @PCPName2_APC = @PCPName2
					Set @EstPatient1_APC = @EstPatient1
					Set @EstPatient2_APC = @EstPatient2
					Set @CoverageBeginDate_APC = convert(varchar(10),@datEffDate,101)
					Set @CoverageChangeDate_APC = convert(varchar(10),@datEffDate,101)
					Set @AssignmentDate = Getdate()
				END

			Set @CoverageEndDate_APC = Null
			Set @eeElectionTypeID_APC = 1
			Set @eeEventID_APC = @EventsID
			Set @EventDate_APC = @EventDate

			IF @TaxFlag in (0,2)
				BEGIN
					Set @PayPeriodCostPost_APC = @PayPeriodCostPost
					Set @PayPeriodCostPre_APC = 0
					Set @MonthlyCostPost_APC = @MonthlyCostPost
					Set @MonthlyCostPre_APC = 0			
				END
			ELSE IF @TaxFlag = 1
				BEGIN
					Set @PayPeriodCostPost_APC = 0
					Set @PayPeriodCostPre_APC = @PayPeriodCostPre
					Set @MonthlyCostPost_APC = 0
					Set @MonthlyCostPre_APC = @MonthlyCostPre
				END
			ELSE IF @TaxFlag = 3
				BEGIN
					Set @PayPeriodCostPost_APC = @PayPeriodCostPost
					Set @PayPeriodCostPre_APC = @PayPeriodCostPre
					Set @MonthlyCostPost_APC = @MonthlyCostPost
					Set @MonthlyCostPre_APC = @MonthlyCostPre
				END

    			
			If @inteeProdTypeId_P = 7
				BEGIN
					Set @Volume_APC = @fltGoalAmount
					Set @GoalAmount_APC = @fltGoalAmount
					If @OptFlag = 1
						begin
							Set @PayPeriodCostPost_APC = 0
							Set @PayPeriodCostPre_APC = 0
						end

					Select @intNumPayChecks  = NbOfPaychecks
						from Persons p INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID and p.EmployersID = pc.EmployersID
					Where p.PersonsID = @PersonsID and p.EmployersID = @EmployersID
					
		
					If @TaxFlag in (0,2)
						BEGIN
							Set @fltMonthlyCost = (@PayPeriodCostPost_APC * @intNumPayChecks) / 12
							Set @MonthlyCostPost_APC = @fltMonthlyCost
							Set @MonthlyCostPre_APC = 0
						END
					Else If @TaxFlag = 1
						BEGIN
							Set @fltMonthlyCost = (@PayPeriodCostPre_APC * @intNumPayChecks) / 12
							Set @MonthlyCostPost_APC = 0
							Set @MonthlyCostPre_APC = @fltMonthlyCost
						END
					ELSE IF @TaxFlag = 3
						BEGIN
							Set @MonthlyCostPost_APC = (@PayPeriodCostPost_APC * @intNumPayChecks) / 12
							Set @MonthlyCostPre_APC = (@PayPeriodCostPre_APC * @intNumPayChecks) / 12
						END
    				END
			ELSE
				BEGIN
					Set @Volume_APC = @Volume
					Set @GoalAmount_APC = 0
				END

			Set @MonthlyCostPre_APC = isnull(@MonthlyCostPre_APC,0)		
			Set @GoalAmount_APC = isnull(@GoalAmount_APC,0)

			If @ApprovalFlag = "Approved"
				BEGIN
					Set @eeApprovalFlagID_APC = 1
					Set @ApprovedBy_APC = Cast(@AuditLogonID as int)
					Set @ApprovalDate_APC = convert(smalldatetime,GetDate())
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = ''
					Set @ProofSubmissionDate_APC = Null
					Set @ProofRequiredDate_APC = Null
				END
			Else If @ApprovalFlag = "Pending Payment"
  				Begin
					If @fltVolume_PC = @Volume AND @intOptionsID_PC = @OptionsID
						BEGIN
							Set @eeApprovalFlagID_APC = 1
							Set @ApprovedBy_APC = Cast(@AuditLogonID as int)
							Set @ApprovalDate_APC = convert(smalldatetime,GetDate())
						END
					Else
						BEGIN
							Set @eeApprovalFlagID_APC = 3
							Set @ApprovedBy_APC = -1
							Set @ApprovalDate_APC = Null
						END
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = ''
					Set @ProofSubmissionDate_APC = Null
					Set @ProofRequiredDate_APC = Null
  				End
    			Else
				BEGIN
					Set @eeApprovalFlagID_APC = 2
					Set @ApprovedBy_APC = -1
					Set @ApprovalDate_APC = Null
					Set @RejectionReason_APC = ''
					Set @ProofDocument_APC = @ProofDocument
					Set @ProofSubmissionDate_APC = Null
					--SELECT @ProofRequiredDate_APC = @ProofRequiredDate1
					If @ProofRequiredDate = ''
						Set @ProofRequiredDate_APC = Null
					Else
						Set @ProofRequiredDate_APC = CONVERT(smalldatetime,@ProofRequiredDate)
				END

    			Set @PendingFlag_APC = 0    	
			Set @AuditLogonID_APC = @AuditLogonID

    			Select @SaveOrder_APC = ISNULL(MAX(SaveOrder)+1, 1)
    				from AppPersonCoverage 
    				WHERE PersonsID =  @PersonsID_APC
					AND ProductsID = @ProductsID_APC AND EmployersID = @EmployersID_APC

			if (@OptionsID_csr is null) or (@OptionsID_csr < 1)
				Set @intExtCarrierID = 0
			Else
				Select @intExtCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID_csr
		
			Select @intNewCarrierID = CarriersID FROM Options WHERE OptionsID = @OptionsID

			if @intExtCarrierID <> 0 
				Begin
					IF @intExtCarrierID = @intNewCarrierID
						Begin
							Set @PseudoSSN_APC = @PseudoSSN_csr
							Set @PseudoSSN_PPC = @PseudoSSN_csr
							Set @ProductStartDate_APC  = @ProductStartDate_csr
							Set @CarrierStartDate_APC = @CarrierStartDate_csr
							Set @CoverageCostChangeDate_APC = @CoverageChangedate_APC
							Set @ProductStartDate_PPC  = @ProductStartDate_csr
							Set @CarrierStartDate_PPC = @CarrierStartDate_csr
							Set @CoverageCostChangeDate_PPC = @CoverageChangedate_APC
						End
					ELSE
						Begin
							Set @PseudoSSN_APC = NULL
							Set @PseudoSSN_PPC = null
							Set @ProductStartDate_APC  = @ProductStartDate_csr
							Set @CarrierStartDate_APC = @CoverageChangedate_APC
							Set @CoverageCostChangeDate_APC = @CoverageChangedate_APC
							Set @ProductStartDate_PPC  = @ProductStartDate_csr
							Set @CarrierStartDate_PPC = @CoverageChangedate_APC
							Set @CoverageCostChangeDate_PPC = @CoverageChangedate_APC
						End
				End
			Else
				Begin
					Set @PseudoSSN_APC = NULL
					Set @PseudoSSN_PPC = null
					Set @ProductStartDate_APC  = @CoverageBegindate_APC
					Set @CarrierStartDate_APC = @CoverageBegindate_APC
					Set @CoverageCostChangeDate_APC = @CoverageBegindate_APC
					Set @ProductStartDate_PPC  = @CoverageBegindate_APC
					Set @CarrierStartDate_PPC = @CoverageBegindate_APC
					Set @CoverageCostChangeDate_PPC = @CoverageBegindate_APC
				End

			If @ApprovalFlag = "Pending Payment"
				select @intAppPerRecID_APC =  AppPersonRecordID 
					FROM AppPersonCoverage 
						WHERE PersonsID = @PersonsId_APC
								AND ProductsID = @ProductsID_APC
			Else
				select @intAppPerRecID_APC =  AppPersonRecordID 
					FROM AppPersonCoverage 
						WHERE PersonsID = @PersonsId_APC
								AND ProductsID = @ProductsID_APC
								AND eeApprovalflagID = @eeApprovalflagID_APC
								AND eeEventID = @eeEventID_APC 
								AND DATEDIFF(DAY, @coverageChangeDate_APC, CoverageChangeDate) = 0


			If @intAppPerRecID_APC is Null -- No app rec present, hold personscoverageid for pending record deletion
				begin
					SELECT @iPersCovIdForPendRec = PersonsCoverageID 
						FROM PersonCoverage 
							WHERE PersonsID = @PersonsId_APC
									AND ProductsID = @ProductsID_APC
									AND eeEventID = @eeEventID_APC 
									And DATEDIFF(DAY, @coverageChangeDate_APC, CoverageChangeDate) = 0
				end
				
			Set @AppPersonRecordID_APC = @intAppPerRecID_APC
			IF @CoverageBeginDate_APC IS NULL
				BEGIN
					Set @CoverageBeginDate_APC = @datEffDate
					Set @CoverageChangeDate_APC = @datEffDate			
				END

			-- Calculate Flex Credits for this record.
			if exists (Select * from products where productsid = @ProductsID_APC and EarnCreditsFlag = 1)
				BEGIN
					Exec stp_CostCalculation @ProductsID_APC,@OptionsID_APC,@eeCoverageLevelsID_APC,@PersonsID_APC,@EmployersID_APC,@FormulaValuesID Output, ''
					Select @Credits = Credits from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID
				END

			if @inteeProdTypeId_P in (3,4,5)
				BEGIN
					Set @VolumeAge_APC = convert(int,isnull(@VolumeAge,0))
					If @VolumeAge_APC > 0
						Set @OriginalVolume_APC = @OriginalVolume
				END
			Else
				BEGIN
					Set @OriginalVolume_APC = Null
					Set @VolumeAge_APC = 0
				END
				
			If @inteeProdTypeId_P = 11 and @OptFlag = 0
				Set @AppLevelFlag = 1

			-- Pending Record cleanup, delete any pending record with the same event and effective date
			If @AppPersonRecordID_APC > 0
				begin
					If @inteeProdTypeId_P = 11 -- Multi-level cleanup
						Delete PendingPersLevelCoverage 
							from PendingPersLevelCoverage pplc 
									INNER JOIN PendingPersCoverage ppc ON pplc.PendingPersRecordID = ppc.PendingPersRecordID
						Where ppc.AppPersonRecordID = @AppPersonRecordID_APC

					Delete from PendingPersCoverage where AppPersonRecordID = @AppPersonRecordID_APC
				End
			Else
				begin
					If @inteeProdTypeId_P = 11 -- Multi-level cleanup
						Delete PendingPersLevelCoverage
							from PendingPersLevelCoverage pplc 
								INNER JOIN PendingPersCoverage ppc ON pplc.PendingPersRecordID = ppc.PendingPersRecordID
						where ppc.PersonsCoverageID = @iPersCovIdForPendRec

					Delete from PendingPersCoverage where PersonsCoverageID = @iPersCovIdForPendRec
				End

			If @AppPersonRecordID_APC = -1 OR @AppPersonRecordID_APC IS NULL
				Begin

					--Select @AppPersonRecordID_APC = ISNULL(MAX(AppPersonRecordId)+1, 1) from AppPersonCoverage
					Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@AppPersonRecordID_APC output
					
					Set @intAppPerrecordID = @AppPersonRecordID_APC
					
					INSERT intO AppPersonCoverage 
						(AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,
						CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,
						CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,
						PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
						AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
						MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,
						ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,
						TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge)
					VALUES
						(@AppPersonRecordID_APC,@PersonsCoverageID_APC,@PersonsID_APC,@ProductsID_APC,@OptionsID_APC,@EmployersID_APC,
						@eeCoverageLevelsID_APC,	@CoverageBeginDate_APC,CONVERT(smallDATETIME, @CoverageChangeDate_APC),
						CONVERT(smallDATETIME, @CoverageEndDate_APC),Null,CONVERT(smallDATETIME, @ProductStartDate_APC),CONVERT(smallDATETIME, @CarrierStartDate_APC),
						CONVERT(smallDATETIME, @CarrierTerminationDate_APC),CONVERT(smallDATETIME, @ProdOptCovTerminationDate_APC),CONVERT(smallDATETIME, @CoverageCostChangeDate_APC),
						@PseudoSSN_APC,	@eeElectionTypeID_APC,@eeEventID_APC,CONVERT(smallDATETIME,@EventDate_APC),@PCPName1_APC,@PCPName2_APC,
						@EstPatient1_APC,@EstPatient2_APC,@AssignmentDate,@GoalAmount_APC,@PayPeriodCostPre_APC,@PayPeriodCostPost_APC,@MonthlyCostPre_APC,
						@MonthlyCostPost_APC,@MonthlyPremium_APC,@Volume_APC,@EmployerKey_APC,@eeApprovalFlagID_APC,@ApprovedBy_APC,CONVERT(smallDATETIME, @ApprovalDate_APC),
						@RejectionReason_APC,@ProofDocument_APC,@ProofSubmissionDate_APC,CONVERT(smallDATETIME,@ProofRequiredDate_APC),@Rate_APC,
						@RatePer_APC,@PendingFlag_APC,@SaveOrder_APC,@TaxFlag,@BillingCode_csr,null,null,@PriorCoverageMonth_csr,CONVERT(smallDATETIME,@DataChangeDate_APC),
						@AuditLogonID_APC,NULL,NULL,@Credits,@OriginalVolume_APC,ISNULL(@VolumeAge_APC,0))

					Set @intCode = @@ERROR
					Set @CreditProcessFlag = 1 -- Credits
				End
			Else
				Begin
					UPDATE AppPersonCoverage
						SET 	PersonsCoverageID = @PersonsCoverageID_APC,
								PersonsID = @PersonsID_APC,
								ProductsID =  @ProductsID_APC,
								OptionsID = @OptionsID_APC,
								EmployersID = @EmployersID_APC,
								eeCoverageLevelsID = @eeCoverageLevelsID_APC,
								CoverageBeginDate = @CoverageBeginDate_APC,
								CoverageChangeDate = CONVERT(smallDATETIME,@CoverageChangeDate_APC),
								CoverageEndDate = CONVERT(smallDATETIME,@CoverageEndDate_APC),
								TerminationAssignmentDate = Null,
								ProductStartDate = CONVERT(smallDATETIME,@ProductStartDate_APC),
								CarrierStartDate = CONVERT(smallDATETIME,@CarrierStartDate_APC),
								CarrierTerminationDate = CONVERT(smallDATETIME,@CarrierTerminationDate_APC),
								ProdOptCovTerminationDate = CONVERT(smallDATETIME,@ProdOptCovTerminationDate_APC),
								CoverageCostChangeDate = CONVERT(smallDATETIME,@CoverageCostChangeDate_APC),
								PseudoSSN = @PseudoSSN_APC,
								eeElectionTypeID = @eeElectionTypeID_APC,
								eeEventID = @eeEventID_APC,
								EventDate = CONVERT(smallDATETIME,@EventDate_APC),
								PCPName1 = @PCPName1_APC,
								PCPName2 = @PCPName2_APC,
								AssignmentDate = @AssignmentDate,
								EstPCP1Patient = @EstPatient1_APC,
								EstPCP2Patient = @EstPatient2_APC,
								GoalAmount = @GoalAmount_APC,
								PayPeriodCostPre = @PayPeriodCostPre_APC,
								PayPeriodCostPost = @PayPeriodCostPost_APC,
								MonthlyCostPre = @MonthlyCostPre_APC,
								MonthlyCostPost = @MonthlyCostPost_APC,
								MonthlyPremium = @MonthlyPremium_APC,
								Volume = @Volume_APC,
								EmployerKey = @EmployerKey_APC,
								eeApprovalFlagID = @eeApprovalFlagID_APC,
								ApprovedBy = @ApprovedBy_APC,
								ApprovalDate = CONVERT(smallDATETIME,@ApprovalDate_APC),
								RejectionReason = @RejectionReason_APC,
								ProofDocument = @ProofDocument_APC,
								ProofSubmissionDate = CONVERT(smallDATETIME,@ProofSubmissionDate_APC),
								ProofRequiredDate = CONVERT(smallDATETIME,@ProofRequiredDate_APC),
								Rate = @Rate_APC,
								RatePer = @RatePer_APC,
								PendingFlag = @PendingFlag_APC,
								SaveOrder = @SaveOrder_APC,
								TaxFlag = @TaxFlag,
								DataChangeDate = CONVERT(smallDATETIME,@DataChangeDate_APC),
								AuditLogonID = @AuditLogonID_APC,
								Credits = @Credits,
								VolumeAge = ISNULL(@VolumeAge_APC,0),
								OriginalVolume = @OriginalVolume_APC
					Where AppPersonRecordID = @AppPersonRecordID_APC

					Set @intAppPerrecordID = @AppPersonRecordID_APC
					Set @intCode = @@ERROR	
					Set @CreditProcessFlag = 2 -- Credits
				
				End
		End

--Select @intCode

	if @intCode = 0 and @inteeProdTypeID_P = 11 
		begin
			if @intPerCovID > 0  	
				Begin
					if @OptFlag = 1
						Begin
							Delete from AppPersonsLevelCoverage Where PersonsCoverageID = @intPerCovID
							Delete from AppPersonCoverage Where PersonsCoverageID = @intPerCovID and OptionsID <> @OptionsID -- keep optout record
							Delete from PendingPersLevelCoverage Where PersonsCoverageID = @intPerCovID
							Delete from PendingPersCoverage Where PersonsCoverageID = @intPerCovID
							Set @intCode = @@ERROR
						End
					Else
						Begin
							--For EOI
							If @AppLevelFlag = 1
								Begin
									exec dbo.stp_SavePersonLevel @intPerCovID, @intAppPerrecordID, @PersonsID, @EmployersID,
									@OptionsID, @ProductsID, @AuditLogonID, @Volume_APC, @LevelString, @intCode output
								End
							If @EOILevelFlag = 1
								Begin
									exec dbo.stp_SavePersonLevelForEOI @intPerCovID, @PendingPersRecordID_PPC, @PersonsID, @EmployersID,
									@OptionsID, @ProductsID, @AuditLogonID, @Volume, @LevelString, @intCode output
								End
						End
				End
			else
				Begin
					Set @intCode = 1
				end
		end

-- Credits Processing Begin
	if exists ( Select * 
	 			from Employers e 
	 				INNER JOIN products p ON e.EmployersID = p.EmployersID 
	  			where 	productsID = @ProductsID_APC and 
	  					e.FlexCreditUsageFlag > 1 and 
	  					e.FlexUpdateFlag > 0 
	  					and  (EarnCreditsFlag = 1 OR AllocateCreditsFlag = 1) and @CreditProcessFlag > 0)
	 	Begin
			if convert(varchar(10),@CoverageChangeDate_APC,101) <= CONVERT(varchar(10),getdate(),101) and @eeApprovalFlagID_APC  = 1
				Exec stp_ProcessCredits  @PersonsCoverageID_APC,3,0,@CrRetVal output
			Else
				BEGIN
					if @CreditProcessFlag = 1
						Exec stp_ProcessCredits @intAppPerrecordID,0,0,@CrRetVal output
					Else if @CreditProcessFlag = 2
						Exec stp_ProcessCredits @intAppPerrecordID,1,0,@CrRetVal output
				END
	 	End

-- Credit Processing End

END

GO
SET QUOTED_IDENTIFIER OFF 
SET ANSI_NULLS  ON 
GO