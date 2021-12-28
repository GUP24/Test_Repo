
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.Stp_I_ContinueMyBenefitsByProduct
(	@iPersonsID int,    
	@iProductsID int,
	@iAuditLogonID int,
	@iEventID int,
	@iProcessFlag tinyint,
	@vchrTransactionName  varchar(50) = '',
	@ReturnVal tinyint output
)

AS

/**********************************************************************************************************************************************
	--ProcedureName	: Stp_I_ContinueMyBenefitsByProduct
		-- Purpose		:  This procedures is used to copy the ee's CY election into AE tables or use defaults , based on the
							configuration. This procedure is a part of CMB functionality.
							The iProcessFlag indicates which process is calling this procedure 0 -- CMB , 1-- AE Defaults,
							2 -- AE Automatic
		-- Notes			: Spec 56-01
		-- Created By	: yogesh
		-- Created On	: 7/26/2004

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}
10/12/2004		yogesh				if the option is being replaced in CMB then it should not trasnfer PCP information from
									CY as that may not be valid.TD 1798
11/19/2004		yogesh			TD2238, Negative Option fix	
12/21/2004		Carlis Knight		TD 2608 - For defaults and automatics, do an update if record already exists								
12/21/2004		Carlis Knight		TD 2611 - Use calculated dates for defaults instead of product plan start date
2/10/2005		yogesh				TD 2744, 401K benefits are not being assigned correctly by Default OR CMB process.
3/14/2005		subhash			TD 3464/3465 Apprd volume to consider Salary Corridor for EOI Process: OBGOCAA & DOCAA
3/16/2005		yogesh				TD3531 When the CY Approve Volume is equal to times the salary and equal to GI, if the ee has a salary increase given that
													salary corridor is configured give the ee the new volume
3/17/2005		yogesh				TD 3541 , Greater of GI or Current as Approved, when Current Approved Volume is less than GI and NY volume is greater than
													GI and is greater than CY Volume + Salary Corridor, this process should give CY Volume + Salary Corridor as approved and
													NY Volume as pending.
4/28/2005		yogesh				changed the stored procedure to work with new fields defined in the DependentCoverage table -- 6.6/ 66-01													
5/5/2005		yogesh				added code for the new ID generation, project 66-16
5/10/2005		Carlis			TD 3923 - Automatic, salary based, use defaults - volume not calculated.
7/24/2006		Subhash			TD 6094 - No cost calculation for Unadministrated product
3/7/2008		Subhash			TD 6393 - Minimum volume Check included for Volume type-Salary Multiple Products.
5/14/2008		Leland			TD 8518 - Added logic to include FlatAmount value for product type 3,4.  Also adjusted check for NYVolume to include volumes that are >= instead of >
10/13/2008		Leland			TD 8518 - Added logic to include FlatAmount value for product type 3,4.  Also adjusted check for NYVolume to include volumes that are >= instead of >
3/20/2009		Carlis			Release 9.05 - Added functionality for HSA product
1/6/2010		Subhash			QC 10074 - For HSA, ee CY contribution is comapred to NY Annual Max
1/19/2010		Subhash			Release 10.02 - Grace period enhancement changes included for non-automatic benefits processing
3/30/2010		Subhash			Release 10.05 - QC 10505 FSA rounding applied for NY pay costs
**********************************************************************************************************************************************/

--Begin Test Code 
/*
declare	@iPersonsID int,    
		@iProductsID int,
		@iAuditLogonID int,
		@iEventID int,
		@iProcessFlag tinyint,
		@vchrTransactionName  varchar(50),
		@ReturnVal tinyint 

Select 	@iPersonsID  = 211146,    
		@iProductsID  = 2633,
		@iAuditLogonID  = -2,
		@iEventID  = 2,
		@iProcessFlag  = 0
*/
-- End Test Code

--Begin Variable Declaration
Declare	@iNoofPayChecks int, @dtPlanStartDate smalldatetime, @iProductTypeID int, @iEmployersID int,
		@tiProductTerminationAppFlag tinyint,@tiAgeReductionTimingFlag tinyint, @dtProductTerminationDate smalldatetime,
		@tiGrandFatherProductFlag tinyint,@dGI decimal(18,4),@dCYSalary decimal(18,4),@dNYSalary decimal(18,4),
		@iClassID int,@dSalaryCorridor decimal(18,4),@tiOEDefaultCoverageFlag tinyint, @dMaximumVolume decimal(18,4),
		@iOptionsID int,@iNegOptionsID int,@iReplaceOptionsID int,@iCoverageLevelsID int,@dtCoverageBeginDate smalldatetime,
		@dtCoverageChangeDate smalldatetime,@dtProductStartDate smalldatetime,@dtCarrierStartDate smalldatetime,@dtCoverageCostChangeDate smalldatetime,
		@dtCarrierTerminationDate smalldatetime,@dtProdOptCovTerminationDate smalldatetime,@iCYOptionsID int,@sPCPName1 varchar(50),@sPCPName2 varchar(50),
		@iEstPCP1Patient int,@iEstPCP2Patient int,@dPayPeriodCostPre decimal(18,4), @dPayPeriodCostPost decimal(18,4), @dMonthlyCostPre decimal(18,4), 
		@dMonthlyCostPost decimal(18,4), @dGoalAmount decimal(18,4),@dVolume decimal(18,4),@dPremium decimal(18,4), @dRate decimal(18,4),@dRatePer decimal(18,4),
		@dtAssignmentDate smalldatetime,@iTaxFlag int,@sBillingCode varchar(50),@iPriorCoverageMonth int,@iVolumeAge int, @dOriginalVolume decimal(18,4),
		@tiOptionTerminationAppFlag tinyint,@dtOptionTerminationDate smalldatetime,@tiGrandFatherOptionFlag tinyint,@IsEligible tinyint, @dtEventDate smalldatetime,
		@iSalaryMultiple decimal(18,8),@dNYVolume decimal(18,4), @dApprovedVolume decimal(18,4), @dEOIVolume decimal(18,4),
		@tiOptOutFlag tinyint,@tiGrandFatherFlag tinyint,@iCoverageID int,@iProcessRecord int,@dMonthlyCost decimal(18,4),
		@dPayPeriodCost decimal(18,4),@iPersonsCoverageID int,@iDepCoverageID int,@iDependentCoveragesID int,
		@sEmployerKey varchar(30),@tiFrozenCostFlag tinyint,@iCYCarriersID int,@tiEOIProcessFlag tinyint,
		@iCarriersID int,@TableFlag tinyint,@dEOIPayPeriodCost decimal(18,4), @dEOIMonthlyCost decimal(18,4),
		@dEOIRate decimal(18,4),@dEOIRatePer decimal(18,4),@vchrLevelString varchar(50),@dEOIPremium decimal(18,4),
		@tiEOIFlag tinyint,@iEOIVolumeAge int,@dEOIOriginalVolume decimal(18,4),@iElectionTypeID int,
		@tiIsAutomatic tinyint,@dMaxSalary decimal (18,4),@iRoundingSalaryRuleID int, @iRoundingVolumeRuleID int,
		@iCYRoundingSalaryRuleID int,@iCYPersonsCoverageID int,@tiCreditCostFlag tinyint,@iExistingCoverageID int,
		@iDependentsID int, @iExistingDepCoverageID int, @dtCalculatedDate smalldatetime, @dtHireDate smalldatetime, @MinimumVolume decimal(18,2),
		@dFlatAmount decimal(18,4), @tiVolumeReductionFlag tinyint, @dtHSAEffectiveDate smalldatetime, @intHSAOptionEligibleFlag int, @iRoundingCostRuleID int
			

-- Declaring a Table Variable

Declare @tblDefaultCoverage TABLE (DefaultOptionsID int,DefaultCoverageID int NULL,DefaultCoverageAmount decimal(18,4) Null,ProcessOrder int identity(1,1))

Declare @tblDependentCoverage TABLE (DependentCoverageID int,DependentsID int,ProcessOrder int identity(1,1))

Declare @j int, @i int

Declare @DebugFlag tinyint

Declare @dtToday smalldatetime,@nullstr varchar(10)

Declare @iCheckPendEOIRecForDel int, @iCYRoundingVolumeRuleID int, @dCYVolume decimal(18,2)
Declare @cydPremium decimal(18,2)
Declare @dNYMaxMonthHSAamount decimal(18,2), @dNYEmployerHSAcontribution decimal(18,2), @dNYMaxAnnualContribution decimal(18,2), @CalendarYear int
Declare @UseGracePeriodRule tinyint, @GracePeriodWaitingRuleID int, @datTempEffDate smalldatetime, @GracePeriod int
--End Variable Declaration


--Grace period rule: Wait to process non-automatic benefits till the Grace period waiting rule passes
if (@iProcessFlag = 1)
begin
	select @UseGracePeriodRule= ee.UseGracePeriodRule, @GracePeriodWaitingRuleID = ee.GracePeriodWaitingRuleID,
	@GracePeriod = GracePeriod, @dtHireDate = p.hiredate
	from persons p 
		inner join employersevents ee on p.employersid = ee.employersid and ee.eeEventsID = 1
	Where p.personsid = @iPersonsID

	if (@UseGracePeriodRule = 1)
	begin
		EXEC stp_CalculateBeginandChangeDate @GracePeriodWaitingRuleID, @dtHireDate, @datTempEffDate OUTPUT
		if Datediff(day,dateadd(day,@GracePeriod,@datTempEffDate), getdate()) <= 0 -- EE is still a New Hire 
		begin
			set @ReturnVal = 2 -- NY default not processed due to EE being still a New hire
			goto Final
		end
	end
end

-- Begin Variable Initialization
	Set @dtEventDate = convert(varchar(10),getdate(),101)
	Set @ReturnVal = 0
	if @iProcessFlag = 0
		Set @iElectionTypeID = 1		-- eeCampus
	Else
		Set @iElectionTypeID = 14	-- AE Defaults\ AE Automatic

	Set @DebugFlag = 0		-- 1 to test, 0 for release
	Set @tiGrandFatherFlag = 0
	Set @dtToday = convert(varchar(10),getdate(),101)
	Set @nullstr = Null
-- End Variable Initialization

BEGIN
	SET NOCOUNT ON
	-- Delete all current records from NextYear tables before proceeding for this product.

	SELECT @dtPlanStartDate = nyp.ProductPlanStartDate, @dSalaryCorridor = nyp.SalaryCorridor,
			@iProductTypeID = nyp.eeProductTypeID,@dMaximumVolume = nyp.MaximumVolume, @MinimumVolume = nyp.MinimumVolume, 
			@iEmployersID = nyp.EmployersID,@tiAgeReductionTimingFlag = nyp.AgeReductionTimingFlag,
			@tiProductTerminationAppFlag = nyp.ProductTerminationAppFlag,@dtProductTerminationDate = nyp.ProductTerminationDate,
			@tiGrandFatherProductFlag = nyp.GrandFatherProductFlag,@dGI = nyp.GuaranteedIssue,@tiFrozenCostFlag  = nyp.FrozenCostFlag,
			@tiEOIProcessFlag  = nyp.EOIProcessFlag,@tiOEDefaultCoverageFlag  = OEDefaultCoverageFlag,@tiIsAutomatic  =  IsAutomatic,
			@iTaxFlag = nyp.TaxBasis,@iRoundingSalaryRuleID = nyp.RoundingSalaryRuleID,@iRoundingVolumeRuleID = RoundingVolumeRuleID,
			@tiVolumeReductionFlag = nyp.VolumeReductionFlag, @iRoundingCostRuleID = nyp.RoundingCostRuleID
	FROM NextYearProducts nyp
			LEFT OUTER JOIN OEDefaults oed ON  oed.ProductsID = nyp.ProductsID
	WHERE nyp.ProductsID = @iProductsID

	if @@Error != 0
		Goto error_handler
	
	if @iProcessFlag = 0   --CMB Function
		BEGIN
			if @DebugFlag = 0
				BEGIN
					-- (if Product is default) or (if product is automatic with CY elections) delete NY elections
					if (@tiIsAutomatic = 0) OR (@tiIsAutomatic = 1 and 
							(Select count(*) from
								(Select PersonsCoverageID from AppPersonCoverage where personsid = @iPersonsID and ProductsID = @iProductsID and eeApprovalFlagID = 1 and CoverageEndDate is null
								UNION
								Select PersonsCoverageID from PersonCoverage Where PersonsID = @iPersonsID and ProductsID = @iProductsID and CoverageEndDate is null) as tbl) > 0)
					Delete NextYearBenCvgPer from NextYearBenCvgPer nybcp
									INNER JOIN NextYearPersonCoverage nypc ON nybcp.PersonsID = nypc.PersonsID and nybcp.ProductsID = nypc.ProductsID
									Where nypc.PersonsID = @iPersonsID and nypc.ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler
					Delete NextYearDependentCoverage from NextYearDependentCoverage nydc 
									INNER JOIN NextYearPersonCoverage nypc ON nydc.PersonsCoverageID = nypc.PersonsCoverageID
									Where nypc.PersonsID = @iPersonsID and nypc.ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler

					Delete NextYearPersonsLevelCoverage from NextYearPersonsLevelCoverage nyplc
									INNER JOIN NextYearPersonCoverage nypc ON nyplc.PersonsCoverageID = nypc.PersonsCoverageID
									Where nypc.PersonsID = @iPersonsID and nypc.ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler

					Delete from NextYearPersonCoverage 	Where PersonsID = @iPersonsID and ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler

					Delete NextYearPendingPersLevelCoverage from NextYearPendingPersLevelCoverage nypplc
									INNER JOIN NextYearPendingPersCoverage nypc ON nypplc.PersonsCoverageID = nypc.PersonsCoverageID
									Where nypc.PersonsID = @iPersonsID and nypc.ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler

					Delete from NextYearPendingPersCoverage Where PersonsID = @iPersonsID and ProductsID = @iProductsID
					if @@Error != 0
						goto error_handler

					--PersonsHSAContribution record deleted down in the logic
				END
			else
				print 'Deleting Records from the NextYearTables'
		END
	else
		Select 	@iExistingCoverageID = PersonsCoverageID 
		From	NextYearPersonCoverage
		Where	PersonsID = @iPersonsID AND ProductsID = @iProductsID

	if (@iExistingCoverageID is not Null and @iProcessFlag != 0)
		BEGIN
			Delete 	NextYearBenCvgPer 
			Where	PersonsID = @iPersonsID AND ProductsID = @iProductsID

			Delete 	NextYearPendingPersCoverage
			Where	PersonsID = @iPersonsID AND ProductsID = @iProductsID

			Delete 	NextYearPersonsLevelCoverage 
			Where	PersonsCoverageID = @iExistingCoverageID
		END

	/** Salary Corridor Evaluation **/
	-- CY Salary
	-- NY Salary
	-- If CMB use the Original Select  else use the separate select for CY and NY Salary -- TD 2502 -- yogesh -- Carlis has worked on this. 	
	if @iProcessFlag = 0
		Begin
			Select @iNoOfPayChecks = NbOfPayChecks,@iClassID  =eeClassID,
				@dNYSalary = case nyp.SalaryTypesID when 1 then nysl.Salary1Value when 2 then nysl.Salary2Value
													when 3 then nysl.Salary3Value when 4 then nysl.Salary4Value
													when 5 then nysl.Salary5Value when 6 then nysl.Salary6Value
													 when 7 then nysl.Salary7Value end ,
				@dCYSalary = case pr.SalaryTypesID	when 1 then psv.Salary1Value	when 2 then psv.Salary2Value
													when 3 then psv.Salary3Value when 4 then psv.Salary4Value
													when 5 then psv.Salary5Value when 6 then psv.Salary6Value
													when 7 then psv.Salary7Value end,
				@dMaxSalary = Case When (nyp.ApplyMaxSalaryFlag = 1) then nyp.MaxSalary Else 0 ENd
				from Persons p 	
					INNER JOIN NextYearSalaries nysl ON nysl.PersonsID = p.PersonsID 
					INNER JOIN NextYearPayCycle nypc On nysl.PayCycleID = nypc.PayCycleID
					INNER JOIN NextYearProducts nyp ON nyp.EmployersID = nysl.EmployersID and nyp.ProductsID = @iProductsID
					INNER JOIN PersonSalaryValue psv ON p.PersonsID = psv.PersonsID
					INNER JOIN Products pr On psv.EmployersID = pr.EmployersID and pr.ProductsID = @iProductsID
				Where p.PersonsID = @iPersonsID

			if @@Error != 0
				Goto error_handler
		End
	Else 
		Begin
			Select @iNoOfPayChecks = NbOfPayChecks,@iClassID  =eeClassID,
				@dNYSalary = case nyp.SalaryTypesID when 1 then nysl.Salary1Value 
													when 2 then nysl.Salary2Value
													when 3 then nysl.Salary3Value
													when 4 then nysl.Salary4Value
													when 5 then nysl.Salary5Value
													when 6 then nysl.Salary6Value
													when 7 then nysl.Salary7Value end ,
				@dMaxSalary = Case When (nyp.ApplyMaxSalaryFlag = 1) then nyp.MaxSalary Else 0 ENd
			from Persons p 
				INNER JOIN NextYearSalaries nysl ON nysl.PersonsID = p.PersonsID 
				INNER JOIN NextYearPayCycle nypc On nysl.PayCycleID = nypc.PayCycleID
				INNER JOIN NextYearProducts nyp ON nyp.EmployersID = nysl.EmployersID and nyp.ProductsID = @iProductsID
			Where p.PersonsID = @iPersonsID

			if @@Error != 0
				Goto error_handler

			Select @dCYSalary = case pr.SalaryTypesID   when 1 then psv.Salary1Value
													when 2 then psv.Salary2Value
													when 3 then psv.Salary3Value
													when 4 then psv.Salary4Value
													when 5 then psv.Salary5Value
													when 6 then psv.Salary6Value
													when 7 then psv.Salary7Value end
			from Persons p 
				INNER JOIN PersonSalaryValue psv ON p.PersonsID = psv.PersonsID
				INNER JOIN Products pr On psv.EmployersID = pr.EmployersID and pr.ProductsID = @iProductsID
			Where p.PersonsID = @iPersonsID

			if @@Error != 0
				Goto error_handler
		End
	
	-- if NY Salary exceeds the Max Salary configured then it should use the Max and not the NY.
	if @dMaxSalary > 0 and (@dNYSalary > @dMaxSalary)
		Set @dNYSalary = @dMaxSalary
		
	if @DebugFlag = 1
		Select 'Person CY Salary\NY Salary', @dCYSalary,@dNYSalary

	If (@iProcessFlag = 0 and @tiOEDefaultCoverageFlag in (1,2)) OR (@iProcessFlag  in (1,2) and @tiOEDefaultCoverageFlag in (0,1))
		BEGIN
DefaultProcessing:		
			-- Evaluate Eligilibity for Default product Coverage and return one option and coverage for the benefit
			if (@iProductTypeID = 14)
			begin
				Insert into @tblDefaultCoverage(DefaultOptionsID,DefaultCoverageID,DefaultCoverageAmount)
				 select DefaultOptionsID,DefaultCoverageLevelsID,DefaultCoverageAmount 
					from NextYearDefaultProductCoverage nydpc
							INNER JOIN NextYearDependencyProducts nydp ON  nydp.PrimaryProductID = nydpc.ProductsID
							INNER JOIN NextYearClassesOptions nyclo ON nydp.DependencyOptionsID = nyclo.OptionsID and 
																		nydp.DependencyProductID = nyclo.ProductsID and 
																		nyclo.eeClassID = @iClassID
				Where nydpc.ProductsID = @iProductsID order by ProcessOrder
		
				if @@Error != 0
					Goto error_handler
			end
			else
			begin
				Insert into @tblDefaultCoverage(DefaultOptionsID,DefaultCoverageID,DefaultCoverageAmount)
				select DefaultOptionsID,DefaultCoverageLevelsID,DefaultCoverageAmount 
					from NextYearDefaultProductCoverage nydpc 
							INNER JOIN NextYearClassesOptions nyclo ON nydpc.DefaultOptionsID = nyclo.OptionsID and 
																		nydpc.ProductsID = nyclo.ProductsID and 
																		nyclo.eeClassID = @iClassID
				Where nydpc.ProductsID = @iProductsID order by ProcessOrder
		
				if @@Error != 0
					Goto error_handler
			end
			
			Select @i = count(*) from @tblDefaultCoverage
	
			if @@Error != 0
				Goto error_handler
			
			if @i > 0
				BEGIN
					Set @j = 1
					While @j <= @i
						BEGIN
							Set @IsEligible = 0
							Select 	@iOptionsID = DefaultOptionsID,@iCoverageLevelsID = DefaultCoverageID,
									@dVolume = DefaultCoverageAmount
							from @tblDefaultCoverage Where ProcessOrder = @j
							
							if (@iProductTypeID = 14)
							begin
								Exec stp_GetHSAEffectiveDate @iPersonsID, @iEmployersID, @iProductsID, @iEventID, @dtEventDate, 1, null, @dtHSAEffectiveDate OUTPUT
								if @dtHSAEffectiveDate < @dtPlanStartDate
									set @dtHSAEffectiveDate = @dtPlanStartDate
								Exec stp_CheckHSAoptoutEligibility @iPersonsID, @iEmployersID, @iProductsID, @dtHSAEffectiveDate, 1, @intHSAOptionEligibleFlag OUTPUT
								If @intHSAOptionEligibleFlag = 1
								Begin
									SET @dtProductStartDate = @dtHSAEffectiveDate
									SET @IsEligible = 1
								End
								Else -- not eligble, return; (Only optout option configuration for ny defaults and only one CY option)
									return
							end
							else
								Exec stp_CheckProdOptionEligibility @iPersonsID,@iProductsID,@iOptionsID,@iClassID,@iEmployersID,@iEventID,@dtEventDate,1,@IsEligible OUTPUT

							if @IsEligible = 1 
								Goto EndResult
							Set @j = @j + 1
						END
				END
			Else	-- if configured to use defaults but defaults are not configured exit the process
				return

EndResult:			
			if @DebugFlag = 1
				Select 'Using Defaults to process the election -- Option to Use = '+ltrim(@iOptionsID)+' and is it eligible = '+ltrim(@IsEligible)
			if @IsEligible = 0 -- no options elgible
				return
		END
	Else If (@iProcessFlag  = 0 and @tiOEDefaultCoverageFlag in (0,3)) OR (@iProcessFlag in (1,2) and @tiOEDefaultCoverageFlag in (2,3)) -- Use CY record
		BEGIN
			if exists (Select * from AppPersonCoverage where PersonsID = @iPersonsID and ProductsID = @iProductsID and eeApprovalFlagID = 1 and DATEDIFF(DAY, CoverageChangeDate , @dtPlanStartdate) > 0 
					AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtPlanStartdate, CoverageEndDate ) > 0)) 
				BEGIN
				-- Get All Data from AppPersonCoverage Table
					Select  top 1	@iCoverageID = apc.AppPersonRecordID,@iOptionsID = apc.OptionsID, @iCoverageLevelsID = apc.eeCoverageLevelsID, @dtCoverageBeginDate = apc.CoverageBeginDate,
							@dtCoverageChangeDate = apc.CoverageChangeDate, @dtProductStartDate = apc.ProductStartDate,@dtCarrierStartDate = apc.CarrierStartDate,
							@dtCarrierTerminationDate = apc.CarrierTerminationDate,@dtProdOptCovTerminationDate = apc.ProdOptCovTerminationDate,
							@dtCoverageCostChangeDate = apc.CoverageCostChangeDate,@sPCPName1 = apc.PCPName1,@sPCPName2 = apc.PCPName2,
							@iEstPCP1Patient = apc.EstPCP1Patient,@iEstPCP2Patient = apc.EstPCP2Patient,@dPayPeriodCostPre = apc.PayPeriodCostPre, 
							@dPayPeriodCostPost = apc.PayPeriodCostPost,@dMonthlyCostPre = apc.MonthlyCostPre,@dMonthlyCostPost = apc.MonthlyCostPost, 
							@dPremium = apc.MonthlyPremium,@dRate = apc.Rate,@dRatePer = apc.RatePer,@dVolume = apc.Volume,@dGoalAmount = apc.GoalAmount,
							@dtAssignmentDate = apc.AssignmentDate,@iTaxFlag = apc.TaxFlag,@sBillingCode = apc.BillingCode,@iPriorCoverageMonth  = apc.PriorCoverageMonth ,
							@iVolumeAge = apc.VolumeAge,@dOriginalVolume = apc.OriginalVolume,@sEmployerKey = apc.EmployerKey,
							@iCYCarriersID = o.CarriersID,@iCYPersonsCoverageID = PersonsCoverageID
					FROM AppPersonCoverage apc 
								INNER JOIN Options o ON o.OptionsID = apc.OptionsID
					Where apc.PersonsID = @iPersonsID and apc.ProductsID = @iProductsID and DATEDIFF(DAY, CoverageChangeDate , @dtPlanStartdate) > 0 
					AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtPlanStartdate, CoverageEndDate ) > 0) order by SaveOrder Desc
					if @@Error != 0
						Goto error_handler
					
					Set @iProcessRecord = 1
					Set @cydPremium = @dPremium
				END
			Else
				BEGIN
					If exists (Select * from PersonCoverage Where PersonsID = @iPersonsID and ProductsID = @iProductsID and DATEDIFF(DAY, CoverageChangeDate , @dtPlanStartdate) > 0 
							AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtPlanStartdate, CoverageEndDate ) > 0))
						BEGIN
							Select 	@iCoverageID = apc.PersonsCoverageID,@iOptionsID = apc.OptionsID, @iCoverageLevelsID = apc.eeCoverageLevelsID, @dtCoverageBeginDate = apc.CoverageBeginDate,
									@dtCoverageChangeDate = apc.CoverageChangeDate, @dtProductStartDate = apc.ProductStartDate,@dtCarrierStartDate = apc.CarrierStartDate,
									@dtCarrierTerminationDate = apc.CarrierTerminationDate,@dtProdOptCovTerminationDate = apc.ProdOptCovTerminationDate,
									@dtCoverageCostChangeDate = apc.CoverageCostChangeDate,@sPCPName1 = apc.PCPName1,@sPCPName2 = apc.PCPName2,
									@iEstPCP1Patient = apc.EstPCP1Patient,@iEstPCP2Patient = apc.EstPCP2Patient,@dPayPeriodCostPre = apc.PayPeriodCostPre, 
									@dPayPeriodCostPost = apc.PayPeriodCostPost,@dMonthlyCostPre = apc.MonthlyCostPre,@dMonthlyCostPost = apc.MonthlyCostPost, 
									@dPremium = apc.MonthlyPremium,@dRate = apc.Rate,@dRatePer = apc.RatePer,@dVolume = apc.Volume,@dGoalAmount = apc.GoalAmount,
									@dtAssignmentDate = apc.AssignmentDate,@iTaxFlag = apc.TaxFlag,@sBillingCode = apc.BillingCode,@iPriorCoverageMonth  = apc.PriorCoverageMonth ,
									@iVolumeAge = apc.VolumeAge,@dOriginalVolume = apc.OriginalVolume,@sEmployerKey = apc.EmployerKey,
									@iCYCarriersID = o.CarriersID
							FROM PersonCoverage apc
									INNER JOIN Options o ON o.OptionsID = apc.OptionsID						
							Where apc.PersonsID = @iPersonsID and apc.ProductsID = @iProductsID and DATEDIFF(DAY, CoverageChangeDate , @dtPlanStartdate) > 0 
							AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtPlanStartdate, CoverageEndDate ) > 0)
							
							if @@Error != 0
								Goto error_handler

							Set @iProcessRecord = 2
							Set @cydPremium = @dPremium
							
						END
					Else
						BEGIN
						-- if defaults or automatic is being processed then go use the defaults else return
							If (@iProcessFlag in (1,2))
								goto DefaultProcessing
							else
								return
						-- End No Processing , if no CY record is present.
						-- go to next product
						END
				END
			if @DebugFlag = 1
				Select 'Using CY to process the election -- Option to Use = ',@iOptionsID,@dVolume
		END
	Else
		BEGIN
			return
			-- No Processing
			
		END

	if @DebugFlag = 1
		Select 'iProcess', @iProcessRecord

	Set @iCYOptionsID = @iOptionsID							
	
	-- Check for Negatives and Replacements
	if exists (Select * from NextYearEmpNegOptions Where ProductsID = @iProductsID and NegativeOptionsID = @iOptionsID)
		BEGIN
			Select @iNegOptionsID = nyeno.OptionsID
				from NextYearEmpNegOptions nyeno
				Where nyeno.ProductsID = @iProductsID and nyeno.NegativeOptionsID = @iOptionsID

			Set @iCYOptionsID = @iOptionsID					
			Set @iOptionsID = @iNegOptionsID
			if @DebugFlag = 1
				Select 'Using Neg Option to process the election -- Option to Use = ',@iOptionsID,@iCYOptionsID
		END
	Else
		BEGIN
			if exists (Select *  from OEDefaultReplaceOptions Where ProductsID = @iProductsID and OptionsID = @iOptionsID)
				BEGIN
					Select @iReplaceOptionsID = ReplaceOptionsID  
						from OEDefaultReplaceOptions oedro
					Where oedro.ProductsID = @iProductsID and oedro.OptionsID = @iOptionsID
					Set @iCYOptionsID = @iOptionsID
					Set @iOptionsID = @iReplaceOptionsID
					-- PCP should not be carried over.
					Set @sPCPName1 = Null
					Set @sPCPName2 = Null
					Set @iEstPCP1Patient = 0
					Set @iEstPCP2Patient =0
					if @DebugFlag = 1
						Select 'Using Replacement Option to process the election -- Option to Use = ',@iOptionsID,@iCYOptionsID
				END
		END
			
	-- Once Option to use is determined get configuration for the Option			
	Select 	@tiOptionTerminationAppFlag = OptionTerminationAppFlag, @dtOptionTerminationDate = OptionTerminationDate,
			@tiGrandFatherOptionFlag = GrandFatherOptionFlag,@iSalaryMultiple = SalaryMultiple,@dFlatAmount = FlatAmount,@tiOptOutFlag = OptOutFlag,
			@iCarriersID  = CarriersID,@tiCreditCostFlag = CreditCostFlag
	from NextYearOptions 
	Where OptionsID = @iOptionsID
	
	-- if Product or Option is grandfathered then election is grandfathered			
	if (@tiGrandFatherProductFlag = 1) OR 	(@tiGrandFatherOptionFlag = 1)
		Set @tiGrandFatherFlag = 1

	if @DebugFlag = 1
		Select ' Is Option\Product grandfathered ',@tiGrandFatherFlag
	
	-- Check Product Option Eligibility only if using CY election, for defaults the processing is already done.
	if @iProcessRecord in (1,2)
		BEGIN
			if (@iProductTypeID != 14)
				Exec stp_CheckProdOptionEligibility @iPersonsID,@iProductsID,@iOptionsID,@iClassID,@iEmployersID,@iEventID,@dtEventDate,1,@IsEligible OUTPUT
			else 
			begin
				if exists (SELECT * FROM NextYearDependencyProducts dp INNER JOIN NextYearPersonCoverage pc ON dp.DependencyOptionsID = pc.OptionsID WHERE	dp.PrimaryProductID = @iProductsID AND pc.PersonsID = @iPersonsID) 
						and @tiOptOutFlag = 0 
					BEGIN
						SET @IsEligible = 1 --***need check here?****
						goto StandardProcessing
					END
				else if @tiOptOutFlag  = 1 -- if optout
					BEGIN
						Exec stp_CheckHSAoptoutEligibility @iPersonsID, @iEmployersID, @iProductsID, @dtCoverageChangeDate, 1, @IsEligible OUTPUT
						If @IsEligible = 1
							goto StandardProcessing
						Else -- not eligble, return;
							return
					END
				else
					SET @IsEligible = 0
			end

			if @DebugFlag = 1
				Select 'Product Option Eligibility',  @IsEligible		
			if @IsEligible = 0 -- the option under consideration is not eligible so don't do anything for the transfer., goto next product
				begin
					if (@iNegOptionsID > 0)-- TD 2238, negative option.
						Set @iOptionsID = @iCYOptionsID
					Else
						return
				end
		END
	
	-- The Following processing is not allowed
	if (@tiFrozenCostFlag = 1 and (@iReplaceOptionsID > 0 OR @iNegOptionsID > 0))
		BEGIN
			If @DebugFlag = 1
				print ' Frozen Cost and Replacement\Negative Option cannot be configured together'
			--return
			-- Continue Processing with Replacement having precedence over frozen costs
		END

	if @DebugFlag = 1
		Select ' Product and Option is eligible'
			
	-- if product\option is grandfathered or frozen costs are enabled or election is age reduced, go to standard processing
	if @DebugFlag = 1
		Select ' Should we skip processing logic because election is grandfathered\frozen\age reduced',@tiGrandFatherFlag,@tiFrozenCostFlag,@iVolumeAge

	-- Replacement will precede any other processing
	if  Not  (@iReplaceOptionsID > 0 OR @iNegOptionsID > 0)
		Begin
			if @tiGrandFatherFlag = 1 OR @tiFrozenCostFlag = 1 OR (@iVolumeAge > 0 /* AND @tiVolumeReductionFlag = 1*/) 
				goto StandardProcessing
		End	
	-- figure out appoved and EOI volume for NY  , ProductType 3,4, and 5 			
	if @tiOptOutFlag = 0 -- NOTHING TO BE DONE IF OPTOUT
		BEGIN
			if (@iProductTypeID in (3,4) and (@iVolumeAge = 0 or @iVolumeAge is null)) --OR (@iProductTypeID = 11) multi level volume based level
				BEGIN
					--if @iSalaryMultiple > 0
					--	begin
					Select @iCYRoundingSalaryRuleID = RoundingSalaryRuleID, @iCYRoundingVolumeRuleID = RoundingVolumeRuleID from Products Where ProductsID = @iProductsID
	
					exec Stp_RoundingValue @dNYSalary,@iRoundingSalaryRuleID,@dNYSalary output
					exec Stp_RoundingValue @dCYSalary,@iCYRoundingSalaryRuleID,@dCYSalary output
					Set @dNYVolume = @iSalaryMultiple * @dNYSalary
					exec Stp_RoundingValue @dNYVolume,@iRoundingVolumeRuleID,@dNYVolume output
					Set @dCYVolume = @iSalaryMultiple * @dCYSalary
					exec Stp_RoundingValue @dCYVolume,@iCYRoundingVolumeRuleID,@dCYVolume output
					Set @dNYVolume = @dNYVolume + @dFlatAmount
	
					if (@iProcessRecord is null) and (@dVolume = 0) 
						BEGIN
							Set @dVolume = @dNYVolume
							Set @dCYVolume = @dNYVolume
						END
	
					if @dCYVolume != @dVolume
						Set @dSalaryCOrridor = 0 -- Do not apply salary corridor for Volume Calculations
	
					exec dbo.Stp_GetGuaranteedIssueAmount @iEmployersID, @iProductsID, @iOptionsID, @iPersonsID, @iEventID, 1, @dGI output,
						null,null,0,@iCoverageLevelsID,0
						
					if @DebugFlag = 1
						Select ' Salary Based --CY Volume : NY Volume : GI : Salary Corridor : EOI Process',@dVolume,@dNYVolume,@dGI,@dSalaryCorridor,@tiEOIProcessFlag
					-- Got NY Volume , CY Volume, GI and EOI Process  
					if (@dNYSalary != @dCYSalary) AND (@iProcessRecord > 0)
						BEGIN
							if @tiEOIProcessFlag = 1 OR @tiEOIProcessFlag = 2
								BEGIN
									exec dbo.Stp_S_ProcessSalaryCorridor @iPersonsID, @iProductsID, @iOptionsID, @dVolume, @iOptionsID, @dNYVolume, @dGI, @dSalaryCOrridor, 
										@dtCoverageChangeDate, 1, @dApprovedVolume OUTPUT, @dEOIVolume OUTPUT, @iCheckPendEOIRecForDel OUTPUT
	
									IF @dEOIVolume = 0
										Set @dEOIVolume = NULL
								END
							else if @tiEOIProcessFlag = 3
								BEGIN
									if (@dNYVolume >= @dVolume)
										BEGIN
											if (@dVolume = @dGI) -- Case 1
												begin
													if (@dCYVolume = @dVolume) and (@dSalaryCorridor >= (@dNYVolume - @dCYVolume))-- TD 3531
														begin
															Set @dApprovedVolume = @dNYVolume
															Set @dEOIVolume = Null
														end
													else
														begin
															Set @dApprovedVolume = @dGI
															Set @dEOIVolume = @dNYVolume
														end
												end
											else if (@dVolume < @dGI)  
												begin
													if (@dNYVolume <= @dGI) -- Case 2
														begin
															Set @dApprovedVolume = @dNYVolume
															Set @dEOIVolume = Null
														end
													Else if (@dNYVolume > @dGI) -- Case 6
														begin
															-- first evaluate whether Salary Corridor can be applied to this case
															if @dNYVolume <= (@dVolume + @dSalaryCorridor) -- This Case was discussed with Sid
																begin
																	Set @dApprovedVolume = @dNYVolume
																	Set @dEOIVolume = Null
																end
															else
																begin
																	Set @dApprovedVolume =  @dVolume + @dSalaryCorridor -- TD 3541
																	Set @dEOIVolume = @dNYVolume
																end		
														end
												end
											else
												begin
													-- Check Whether Salary Corridor can be applied or not
													if (@dNYVolume <= (@dVolume + @dSalaryCorridor))	-- Case 3
														begin
															Set @dApprovedVolume = @dNYVolume
															Set @dEOIVolume = Null
														end
													Else if (@dNYVolume > (@dVolume + @dSalaryCorridor)) -- Case 4
														begin
															Set @dApprovedVolume = @dVolume + @dSalaryCorridor
															Set @dEOIVolume = @dNYVolume
														end
												end
										END
									else if (@dNYVolume < @dVolume)
										BEGIN
											if (@dNYVolume > @dGI) -- Need to confirm this case
												begin
													Set @dApprovedVolume = @dGI
													Set @dEOIVolume = @dNYVolume
												end
											else
												begin
													Set @dApprovedVolume = @dNYVolume
													Set @dEOIVolume = 0
												end
										END
								END
	
							else --eoi process = 0
								BEGIN
									Set @dApprovedVolume = @dNYVolume
									Set @dEOIVolume = Null
								END
						END
					else
						BEGIN
							if (@tiEOIProcessFlag = 3) AND (@iProcessRecord > 0)
								BEGIN
									if (@dNYVolume > @dGI)
										begin
											if (@dNYVolume != @dVolume)
												begin
													if (@dVolume > @dGI)
														begin
															Set @dApprovedVolume = @dVolume
															Set @dEOIVolume = @dNYVolume
														end
													Else
														begin
															Set @dApprovedVolume = @dGI
															Set @dEOIVolume = @dNYVolume
														end			
												end
											Else
												begin
													Set @dApprovedVolume = @dVolume
													Set @dEOIVolume = Null
												end
										end
									else if (@dNYVolume = @dGI)
										begin
											Set @dApprovedVolume = @dGI
											Set @dEOIVolume = Null
										end
									else if (@dNYVolume < @dGI)
										begin
											Set @dApprovedVolume = @dNYVolume
											Set @dEOIVolume = Null
										end
								END
							else
								BEGIN
									Set @dApprovedVolume = @dVolume
									Set @dEOIVolume = Null	
								END
						END
	
						--Minimum Volume Check
						If @dApprovedVolume < IsNull(@MinimumVolume,0)
							Set @dApprovedVolume = @MinimumVolume

					if @DebugFlag = 1
						Select ' Salary Based -- Approved Volume : EOI Volume ',@dApprovedVolume,@dEOIVolume

					exec Stp_RoundingValue @dApprovedVolume,@iRoundingVolumeRuleID,@dApprovedVolume output						
					if @dEOIVolume is not null and @dEOIVolume > 0
						exec Stp_RoundingValue @dEOIVolume,@iRoundingVolumeRuleID,@dEOIVolume output						

				END
			Else if @iProductTypeID = 5
				BEGIN
					if @dVolume > @dMaximumVolume -- the volume to be used cannot be greater than the max volume. -- this
						Set @dVolume  = @dMaximumVolume -- also work similar to the FSA where is CY Volume exceeds NY Max, give NY Max
					Set @dApprovedVolume = @dVolume
					Set @dEOIVolume = null
					exec Stp_RoundingValue @dApprovedVolume,@iRoundingVolumeRuleID,@dApprovedVolume output
					if @DebugFlag = 1
						Select ' Incremental Based -- Approved Volume : EOI Volume ',@dApprovedVolume,@dEOIVolume
					
				END
			Else If @iProductTypeID = 7 -- FSA needs to be recalculated
				BEGIN
					If (@dGoalAmount > @dMaximumVolume) -- goal amount cannot be greater than the max allowed.												
						Set @dGoalAmount = @dMaximumVolume -- if exceeds max allowed then give max TD 1529 SId's comments

					Set @dApprovedVolume = @dGoalAmount
					Set @dPayPeriodCost = @dGoalAmount/@iNoofPayChecks

					if @iRoundingCostRuleID is null
						set @iRoundingCostRuleID = 6 -- if not configured, round up a cent, which is Config default
					if @iRoundingCostRuleID = 30
						begin
							If @dPayPeriodCost > 0 And @iNoofPayChecks > 0 And (@dPayPeriodCost * @iNoofPayChecks) < @MinimumVolume
								exec Stp_RoundingValue @dPayPeriodCost, 6 , @dPayPeriodCost output --Round Up

							If @dPayPeriodCost > 0 And @iNoofPayChecks > 0 And (@dPayPeriodCost * @iNoofPayChecks) > @dMaximumVolume
								exec Stp_RoundingValue @dPayPeriodCost, 7 , @dPayPeriodCost output --Round down
						end
					else
							exec Stp_RoundingValue @dPayPeriodCost,@iRoundingCostRuleID,@dPayPeriodCost output

					Set @dMonthlyCost = (@dPayPeriodCost * @iNoofPayChecks)/12

					if @DebugFlag = 1
						Select ' FSA -- Goal Amount : Pay Cost ',@dGoalAmount,@dPayPeriodCost
				END
			Else If @iProductTypeID = 11 --Multi Level type of Product
				BEGIN
					Set @dApprovedVolume = @dVolume
					Set @dEOIVolume = null
				END
			Else if @iProductTypeID = 6 -- Incremental Coverage Percent type of Product 401K type of benefits
				BEGIN
					Set @dApprovedVolume = @dVolume 
					Set @dEOIVolume = null
				END
		END		

StandardProcessing:	
	-- Calculate Costs for Approved and EOI volume
	if (@iProductTypeID != 7) and (@tiOptOutFlag = 0 OR (@tiOptOutFlag = 1 and @tiCreditCostFlag = 1))
		BEGIN
			if ((@tiGrandFatherFlag  = 1)  OR (@tiFrozenCostFlag = 1) OR (@iVolumeAge > 0/* AND @tiVolumeReductionFlag = 1*/)) and (@iProcessRecord > 0) 
						and (@iReplaceOptionsID is NULL and @iNegOptionsID is NULL)
				Begin
					Set @dPayPeriodCost = Case when (@iTaxFlag in (0,2)) then @dPayPeriodCostPost
												when (@iTaxFlag = 1) then @dPayPeriodCostPre 
												else 0 end
					Set @dMonthlyCost = Case when (@iTaxFlag in (0,2)) then @dMonthlyCostPost
												when (@iTaxFlag = 1) then @dMonthlyCostPre 
												else 0 end
					Set @dApprovedVolume = @dVolume
					Set @dEOIVolume = Null
					if @DebugFlag = 1
						Select ' As Product\Option is grandfathered\frozen\reduced using old costs and Volume'
					
				End
			Else
				Begin
					if (@iProcessRecord > 0 and @iProductTypeID = 11)
						begin
							--Select 'Process Record', @iProcessRecord,@iCoverageID
							If @iProcessRecord = 1
								begin
									exec Stp_GetStringForOptionsLevels @iPersonsID, @iEmployersID, @iCoverageID, @iCYPersonsCoverageID, 0, 2, @vchrLevelString output
								end
							else
								begin
									exec Stp_GetStringForOptionsLevels @iPersonsID, @iEmployersID, 0, @iCoverageID, 0, 1, @vchrLevelString output	
								end

							if @DebugFlag = 1
								Select ' Getting String for Multi Level',@vchrLevelString
						end
						
						if (@iProductTypeID = 9) -- for unadministrated product, do not calculate costs, set CY values
						begin
							Set @dApprovedVolume = @dVolume
							if @iTaxFlag = 1
							begin
								Set @dPayPeriodCost = @dPayPeriodCostPre
								Set @dMonthlyCost = @dMonthlyCostPre
							end
							else
							begin
								Set @dPayPeriodCost = @dPayPeriodCostPost
								Set @dMonthlyCost = @dMonthlyCostPost
							end
						end
						else
						begin
							--select @iPersonsID,@iEmployersID,@iProductsID,@iOptionsID,1,@iCoverageLevelsID,2,@iEventID,@dtToday,@dtPlanStartDate,@dApprovedVolume
							exec stp_CalculateCosts @iPersonsID,@iEmployersID,@iProductsID,@iOptionsID,@iEventID,@dtToday,@dtPlanStartDate,1,@iCoverageLevelsID,2,@dApprovedVolume,
							@dPayPeriodCost Output,@dMonthlyCost Output,@dPremium Output,@dRate Output,@dRatePer output,@dApprovedVolume Output,
							@tiEOIFlag Output,@vchrLevelString,@iVolumeAge Output,@dOriginalVolume Output
		
							if @dEOIVolume > 0
								exec stp_CalculateCosts @iPersonsID,@iEmployersID,@iProductsID,@iOptionsID,@iEventID,@dtToday,@dtPlanStartDate,1,@iCoverageLevelsID,2,@dEOIVolume,
								@dEOIPayPeriodCost Output,@dEOIMonthlyCost Output,@dEOIPremium Output,@dEOIRate Output,@dEOIRatePer output,@dEOIVolume Output,
								@tiEOIFlag Output,@vchrLevelString,@iEOIVolumeAge Output,@dEOIOriginalVolume Output
						end
				End

				if @DebugFlag = 1
					Select ' Cost for Approved Election', @dPayPeriodCost ,@dMonthlyCost ,@dPremium ,@dRate ,@dRatePer ,
					@dApprovedVolume ,	@tiEOIFlag, @iVolumeAge ,@dOriginalVolume


				if @DebugFlag = 1
					Select ' Cost for Pending Election',@dEOIPayPeriodCost ,@dEOIMonthlyCost ,@dEOIPremium ,@dEOIRate,
					@dEOIRatePer ,@dEOIVolume ,@tiEOIFlag ,@iEOIVolumeAge ,@dEOIOriginalVolume 
		END

-- Do Date Changes
		if @iProcessRecord > 0 -- if using CY record to process election
			BEGIN

				-- Change the CoverageChangeDate only for product type 7 or if CYOption != NYOption OR if CYVolume != NYVolume (TD1363)
				if (@iProductTypeID = 7) OR  (@iOptionsID != @iCYOptionsID) OR (@dApprovedVolume != @dVolume)
					begin
						Set @dtCoverageChangeDate = @dtPlanStartDate
						Set @dtAssignmentDate = getdate()	
					end 

				if @DebugFlag = 1
					Select ' Coverage Change Date',@dtCoverageChangeDate,@dtAssignmentDate


				if (@iOptionsID != @iCYOptionsID) -- If Option different then change the dates
					Set @dtCoverageBeginDate = @dtPlanStartDate


				if (@iCYCarriersID != @iCarriersID)  -- if Carrier changing then change the dates
					Set @dtCarrierStartDate = @dtPlanStartDate

				if 	(@dPayPeriodCost != Case	when (@iTaxFlag in (0,2)) then @dPayPeriodCostPost
												when (@iTaxFlag = 1) then @dPayPeriodCostPre 
												else 0 end) OR 
					(@dMonthlyCost != Case	when (@iTaxFlag in (0,2)) then @dMonthlyCostPost
											when (@iTaxFlag = 1) then @dMonthlyCostPre 
											else 0 end)	OR
					(@cydPremium != @dPremium) OR
					(@iProductTypeID = 7) OR
					(@dtCoverageChangeDate= @dtPlanStartDate)	-- if Cost Changing then change the date or if product type = 7							
					Set @dtCoverageCostChangeDate = @dtPlanStartDate
			END
		Else -- Changed to calculate the date to allow for new hires
			BEGIN
				If (@iProductTypeID = 14)
					set @dtCalculatedDate = @dtHSAEffectiveDate
				else
				begin
					Select @dtHireDate = HireDate From Persons Where PersonsID = @iPersonsID
					exec stp_GetNextYearEffectiveDate @iPersonsID,
										@iEmployersID,
										@iProductsID,
										@iEventID,
										@dtHireDate,
										null,
										@dtCalculatedDate output,
										@iOptionsID
				end

				Set @dtCoverageChangeDate = @dtCalculatedDate
				Set @dtAssignmentDate = getdate()
				Set @dtCoverageBeginDate = @dtCalculatedDate
				Set @dtCoverageCostChangeDate = @dtCalculatedDate
				Set @dtCarrierStartDate = @dtCalculatedDate
				Set @dtProductStartDate = @dtCalculatedDate
			END
			
		if @DebugFlag = 1
			Select ' Effective Dates -- CoverageBeginDate:CoverageChangeDate:CarrierStartDate:CoverageCostChangeDate:AssignmentDate',
			@dtCoverageBeginDate,@dtCoverageChangeDate,@dtCarrierStartDate,@dtCoverageCostChangeDate ,@dtAssignmentDate

	Exec stp_S_NewID 5,1,@iPersonsID,@iProductsID,@iEmployersID,0,0,@iAuditLogonID,@iPersonsCoverageID output
	
	if @DebugFlag = 1
		Select ' New PersonCoverageID = ',@iPersonsCoverageID
	
	if (@iProductTypeID = 14)
		BEGIN
			if (@tiOptOutFlag = 0)
				BEGIN
					--Check ee CY contribution is within the allowed NY MAX amount. If not, take out the NY ER contribution portion from ee contribution for NY. QC#10074
					select @dNYMaxMonthHSAamount = IsNull(nyocl.MaxMonthHSAAmount, 0), @dNYEmployerHSAcontribution = IsNull(nyocl.EmployerHSAContribution, 0) 
					from nextyearoptionscvglevels nyocl
						inner join nextyearoptions nyo on nyocl.optionsid = nyo.optionsid
						inner join nextyeardependencyproducts nydp on nydp.dependencyproductid = nyo.productsid and nydp.dependencyoptionsid = nyo.optionsid
						inner join nextyearpersoncoverage nypc on nypc.productsid = nydp.dependencyproductid and nyocl.eeCoverageLevelsID = nypc.eeCoverageLevelsID
					where nypc.personsid = @iPersonsID
							and nydp.PrimaryOptionsID = @iOptionsID 
							and nydp.PrimaryProductID = @iProductsID
							
					set @dNYMaxAnnualContribution = @dNYMaxMonthHSAamount*12 + @dNYEmployerHSAcontribution

					If (@dNYMaxAnnualContribution <= @dVolume + @dNYEmployerHSAcontribution)
					begin
						set @dVolume = @dNYMaxAnnualContribution - @dNYEmployerHSAcontribution
					end

					SET @dPayPeriodCost = @dVolume / @iNoOfPayChecks
					SET @dApprovedVolume = @dVolume
					SET @dMonthlyCost = @dVolume / 12

					--If the CMB, delete NY person HSA contribution record
					If @iProcessFlag = 0
						begin
							if (@dtCoverageChangeDate < @dtPlanStartDate)
								set @CalendarYear = DatePart(year,@dtPlanStartDate)
							else
								set @CalendarYear = DatePart(year, @dtCoverageChangeDate)

							Delete from PersonsHSAContribution where PersonsID = @iPersonsID and productsid = @iProductsID and CalendarYear = @CalendarYear
						end
					EXEC stp_M_ContinueMyHSAContribution
						@iPersonsID, 
						@iOptionsID, 
						@dtCoverageChangeDate, 
						@dPayPeriodCost, 
						@iAuditLogonID
				END
			else
				BEGIN
					SET @dPayPeriodCost = 0
					SET @dApprovedVolume = 0
					SET @dMonthlyCost = 0
				END
		END

	if @DebugFlag = 1
		Select ' ValuesBefore Insert ',
			@iPersonsCoverageID,@iPersonsID,@iProductsID,@iOptionsID,@iEmployersID,@iCoverageLevelsID,
			@dtCoverageBeginDate,@dtCoverageChangeDate,null,@dtProductStartDate,
			@dtCarrierStartDate,@dtCarrierTerminationDate,
			@dtProdOptCovTerminationDate,@dtCoverageCostChangeDate,Null,1,@iEventID,
			convert(varchar(10),@dtEventDate,101),@sPCPName1,@sPCPName2,isnull(@iEstPCP1Patient,0),isnull(@iEstPCP2Patient,0),@dtAssignmentDate,
			Case when (@iTaxFlag = 1) then isnull(@dPayPeriodCost,0)	else 0 end,
			Case when (@iTaxFlag in (0,2)) then isnull(@dPayPeriodCost,0) 	else 0 end,
			isnull(@dGoalAmount,0),
			Case when (@iTaxFlag = 1) then isnull(@dMonthlyCost,0) else 0 end,
			Case when (@iTaxFlag in (0,2)) then isnull(@dMonthlyCost,0) else 0 end,
			isnull(@dPremium,0),
			isnull(@dApprovedVolume,0),
			isnull(@dRate,0),
			isnull(@dRatePer,0),
			@sEmployerKey,@iTaxFlag,@sBillingCode,0,getdate(),0,Null,@iPriorCoverageMonth,@iAuditLogonID,isnull(@iVolumeAge,0),@dOriginalVolume
	
	if @DebugFlag = 0
		if (@iExistingCoverageID is not Null and @iProcessFlag != 0)
			-- Update Existing NextYearPersonCoverage Record
			Update 	NextYearPersonCoverage
			Set	OptionsID=@iOptionsID,eeCoverageLevelsID=@iCoverageLevelsID, 
				CoverageBeginDate=@dtCoverageBeginDate,CoverageChangeDate=@dtCoverageChangeDate,
				CoverageEndDate=null,ProductStartDate=@dtProductStartDate,
				CarrierStartDate=@dtCarrierStartDate,CarrierTerminationDate=@dtCarrierTerminationDate,
				ProdOptCovTerminationDate=@dtProdOptCovTerminationDate,
				CoverageCostChangeDate=@dtCoverageCostChangeDate,PseudoSSN=Null, 
				eeElectionTypeID=@iElectionTypeID,eeEventID=@iEventID,
				EventDate=convert(varchar(10),@dtEventDate,101),PCPName1=@sPCPName1,
				PCPName2=@sPCPName2,EstPCP1Patient=isnull(@iEstPCP1Patient,0),
				EstPCP2Patient=isnull(@iEstPCP2Patient,0),AssignmentDate=@dtAssignmentDate,
				PayPeriodCostPre=Case when (@iTaxFlag = 1) then isnull(@dPayPeriodCost,0)else 0 end,
				PayPeriodCostPost=Case when (@iTaxFlag in (0,2)) then isnull(@dPayPeriodCost,0)else 0 end,
				GoalAmount=isnull(@dGoalAmount,0),
				MonthlyCostPre=Case when (@iTaxFlag = 1) then isnull(@dMonthlyCost,0) else 0 end,
				MonthlyCostPost=Case when (@iTaxFlag in (0,2)) then isnull(@dMonthlyCost,0) else 0 end,
				MonthlyPremium=isnull(@dPremium,0),Volume=isnull(@dApprovedVolume,0),
				Rate=isnull(@dRate,0),RatePer=isnull(@dRatePer,0),EmployerKey=@sEmployerKey,
				TaxFlag=@iTaxFlag,BillingCode=@sBillingCode,ConfirmationFlag=0,
				ConfirmationDateTime=getdate(),ReasonID=0,ReasonText=Null,
				PriorCoverageMonth=@iPriorCoverageMonth,AuditLogonID=@iAuditLogonID,
				VolumeAge=isnull(@iVolumeAge,0),OriginalVolume=@dOriginalVolume
			Where	PersonsCoverageID=@iExistingCoverageID

		else
			-- Insert NextYearPersonCoverage Record	
			Insert into NextYearPersonCoverage 
				(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID, 
				CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,
				CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN, 
				eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient, 
				AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,
				MonthlyCostPost,MonthlyPremium,Volume,Rate,RatePer,EmployerKey,TaxFlag,BillingCode, 
				ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,AuditLogonID,
				VolumeAge,OriginalVolume)
			Values	(@iPersonsCoverageID,@iPersonsID,@iProductsID,@iOptionsID,@iEmployersID,@iCoverageLevelsID,
				@dtCoverageBeginDate,@dtCoverageChangeDate,null,@dtProductStartDate,@dtCarrierStartDate,
				@dtCarrierTerminationDate,@dtProdOptCovTerminationDate,@dtCoverageCostChangeDate,Null,
				@iElectionTypeID,@iEventID,convert(varchar(10),@dtEventDate,101),@sPCPName1,@sPCPName2,
				isnull(@iEstPCP1Patient,0),isnull(@iEstPCP2Patient,0),@dtAssignmentDate,
				Case when (@iTaxFlag = 1) then isnull(@dPayPeriodCost,0)	else 0 end,
				Case when (@iTaxFlag in (0,2)) then isnull(@dPayPeriodCost,0) 	else 0 end,
				isnull(@dGoalAmount,0),
				Case when (@iTaxFlag = 1) then isnull(@dMonthlyCost,0) else 0 end,
				Case when (@iTaxFlag in (0,2)) then isnull(@dMonthlyCost,0) else 0 end,
				isnull(@dPremium,0),isnull(@dApprovedVolume,0),isnull(@dRate,0),isnull(@dRatePer,0),
				@sEmployerKey,@iTaxFlag,@sBillingCode,0,getdate(),0,Null,@iPriorCoverageMonth,
				@iAuditLogonID,isnull(@iVolumeAge,0),@dOriginalVolume)
	
	if @@Error != 0
		Goto error_handler
	
-- Insert into NextYearPersonLevelCoverage for multi level	
	if (@iProductTypeID = 11) and @tiOptOutFlag = 0
		BEGIN
			if @DebugFlag = 0
				BEGIN
					if @iProcessRecord = 1
						Insert into NextYearPersonsLevelCoverage (PersonsCoverageID,EmployersID,PersonsID,OptionsLevelsID,LevelFlag,
						LevelAmount,EmployerKey,AuditLogonID)
						Select 	@iPersonsCoverageID,EmployersID,PersonsID,OptionsLevelsID,
								LevelFlag,LevelAmount,EmployerKey,@iAuditLogonID
						From AppPersonsLevelCoverage Where PersonsID = @iPersonsID and AppPersonCoverageID = @iCoverageID
					Else If @iProcessRecord = 2
						Insert into NextYearPersonsLevelCoverage (PersonsCoverageID,EmployersID,PersonsID,OptionsLevelsID,LevelFlag,
						LevelAmount,EmployerKey,AuditLogonID)
						Select 	@iPersonsCoverageID,EmployersID,PersonsID,OptionsLevelsID,
								LevelFlag,LevelAmount,EmployerKey,@iAuditLogonID
						From PersonsLevelCoverage Where PersonsID = @iPersonsID and PersonsCoverageID = @iCoverageID
				END
			Else
				Select 'Inserting Rows in the NextYearPersonsLevelCoverage'
			
			if @@Error != 0
				Goto error_handler
		END
		
	-- insert any dependent coverage record
	if @iProcessRecord  in (1,2) -- Indicates that the CY record is being used to create the NY record.
		BEGIN

			if @iProcessRecord = 1 -- Get Dependents from AppDependentCoverage
				BEGIN
					if exists (Select * from AppDependentCoverage Where AppPersonRecordID = @iCoverageID)
						BEGIN
							Insert into @tblDependentCoverage(DependentCoverageID,DependentsID)
								Select AppDepRecordID,DependentsID from AppDependentCoverage where 
								AppPersonRecordID = @iCoverageID AND CoverageEndDate is null 
							if @@Error != 0
								Goto error_handler
						END
					Else 
						Goto DependentsEnd
				END
			Else If @iProcessRecord = 2 -- Get Dependents from DependentCoverage
				BEGIN
					if exists (Select * from DependentCoverage Where PersonsCoverageID = @iCoverageID)
						BEGIN
							Insert into @tblDependentCoverage(DependentCoverageID,DependentsID)
									Select DependentCoveragesID,DependentsID from DependentCoverage where 
									PersonsCoverageID = @iCoverageID and CoverageEndDate is null			
							if @@Error != 0
								Goto error_handler
						END	
					Else
						Goto DependentsEnd
				END

			Select @i = count(*) from @tblDependentCoverage 
			Set @j = 1
			
			if @i > 0
				BEGIN
					While @j <= @i
						BEGIN
							Set @iExistingDepCoverageID = Null
							Select @iDepCoverageID = DependentCoverageID,@iDependentsID = DependentsID from @tblDependentCoverage Where ProcessOrder = @j

							if (@iExistingCoverageID is not Null and @iProcessFlag != 0)
								Select 	@iExistingDepCoverageID = DependentCoveragesID
								From	NextYearDependentCoverage
								Where	DependentsID = @iDependentsID AND PersonsCoverageID = @iExistingCoverageID
							else
								Exec stp_S_NewID 9,1,0,0,0,@iDependentsID,@iPersonsCoverageID,@iAuditLogonID,@iDependentCoveragesID output
							
							if @DebugFlag = 0
								BEGIN
									if @iProcessRecord = 1
										if @iExistingDepCoverageID is Null
											Insert into NextYearDependentCoverage (
												DependentCoveragesID, DependentsID, EmployersID, PersonsCoverageID, ProductStartDate, CoverageBeginDate, CoverageChangeDate,
												CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
												AssignmentDate, OverageCoverageFlag, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, AuditLogonID,
												ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)									
											Select 	@iDependentCoveragesID,DependentsID,EmployersID,@iPersonsCoverageID,ProductStartDate,
												Case when (@dtCoverageBeginDate > CoverageBeginDate) then convert(varchar(10),@dtCoverageBeginDate,101) Else CoverageBeginDate End,
												Case when (@dtCoverageChangeDate > CoverageChangeDate) then convert(varchar(10),@dtCoverageChangeDate,101) Else CoverageChangeDate End,
												CoverageEndDate,PseudoSSN,1,@iEventID,@dtEventDate,
												Case When (@iReplaceOptionsID > 0) then @nullstr Else  PCPName1 End,
												Case When (@iReplaceOptionsID > 0) then @nullstr Else  PCPName2 End,
												Case When (@iReplaceOptionsID > 0) then 0 Else  EstPCP1Patient End,
												Case When (@iReplaceOptionsID > 0) then 0 Else  EstPCP2Patient End,
												Case when (@dtAssignmentDate > AssignmentDate) then @dtAssignmentDate Else AssignmentDate End,
												OverageCoverageFlag,PriorCoverageMonth,0,null,EmployerKey,@iAuditLogonID,
												@iProductsID,@iOptionsID,@iCoverageLevelsID,
												Case 	When (@iCYCarriersID != @iCarriersID) then @dtCarrierStartDate 
														Else CarrierStartDate 
														End,
												Null,
												Null
											From 	AppDependentCoverage 
											Where  	AppDepRecordID = @iDepCoverageID
										else
											UPDATE 	nydc
											Set	ProductStartDate = adc.ProductStartDate, 
												CoverageBeginDate = Case when (@dtCoverageBeginDate > adc.CoverageBeginDate)then convert(varchar(10),@dtCoverageBeginDate,101) Else adc.CoverageBeginDate End, 
												CoverageChangeDate = Case when (@dtCoverageChangeDate > adc.CoverageChangeDate)then convert(varchar(10),@dtCoverageChangeDate,101) Else adc.CoverageChangeDate End,
												CoverageEndDate = adc.CoverageEndDate, 
												PseudoSSN = adc.PseudoSSN, 
												eeElectionTypeID = @iElectionTypeID, 
												eeEventID = @iEventID, 
												EventDate = @dtEventDate, 
												PCPName1 = Case When (@iReplaceOptionsID > 0) then @nullstr Else  adc.PCPName1 End, 
												PCPName2 = Case When (@iReplaceOptionsID > 0) then @nullstr Else  adc.PCPName2 End, 
												EstPCP1Patient = Case When (@iReplaceOptionsID > 0) then 0 Else  adc.EstPCP1Patient End, 
												EstPCP2Patient = Case When (@iReplaceOptionsID > 0) then 0 Else  adc.EstPCP2Patient End, 
												AssignmentDate = Case when (@dtAssignmentDate > adc.AssignmentDate) then @dtAssignmentDate Else adc.AssignmentDate End, 
												OverageCoverageFlag = adc.OverageCoverageFlag, 
												PriorCoverageMonth = adc.PriorCoverageMonth, 
												ReasonID = 0, 
												ReasonText = null, 
												EmployerKey = adc.EmployerKey, 
												AuditLogonID = @iAuditLogonID,
												ProductsID = @iProductsID,
												OptionsID = @iOptionsID,
												eeCoverageLevelsID = @iCoverageLevelsID,
												CarrierStartDate =  	Case 	When (@iCYCarriersID != @iCarriersID) then @dtCarrierStartDate 
																			Else adc.CarrierStartDate 
																	End,
												CarrierTerminationDate = Null,
												ProdOptCovTerminationDate = Null
											From 	NextYearDependentCoverage nydc, AppDependentCoverage adc								
											Where  	nydc.DependentCoveragesID = @iExistingDepCoverageID AND adc.AppDepRecordID = @iDepCoverageID
									Else
										if @iExistingDepCoverageID is Null
											Insert into NextYearDependentCoverage (
												DependentCoveragesID, DependentsID, EmployersID, PersonsCoverageID, ProductStartDate, CoverageBeginDate, CoverageChangeDate,
												CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
												AssignmentDate, OverageCoverageFlag, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, AuditLogonID,
												ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)									
											Select 	@iDependentCoveragesID,DependentsID,EmployersID,@iPersonsCoverageID,ProductStartDate,
												Case when (@dtCoverageBeginDate > CoverageBeginDate) then convert(varchar(10),@dtCoverageBeginDate,101) Else CoverageBeginDate End,
												Case when (@dtCoverageChangeDate > CoverageChangeDate) then convert(varchar(10),@dtCoverageChangeDate,101)Else CoverageChangeDate End,
												CoverageEndDate,PseudoSSN,1,@iEventID,@dtEventDate,
												Case When (@iReplaceOptionsID > 0) then @nullstr Else  PCPName1 End,
												Case When (@iReplaceOptionsID > 0) then @nullstr Else  PCPName2 End,
												Case When (@iReplaceOptionsID > 0) then 0 Else  EstPCP1Patient End,
												Case When (@iReplaceOptionsID > 0) then 0 Else  EstPCP2Patient End,
												Case when (@dtAssignmentDate > AssignmentDate) then @dtAssignmentDate Else AssignmentDate End,
												OverageCoverageFlag,PriorCoverageMonth,0,null,EmployerKey,@iAuditLogonID ,
												@iProductsID,@iOptionsID,@iCoverageLevelsID,
												Case 	When (@iCYCarriersID != @iCarriersID) then @dtCarrierStartDate 
														Else CarrierStartDate 
												End,
												Null,
												Null
											From	DependentCoverage 
											Where DependentCoveragesID = @iDepCoverageID
										else
											UPDATE 	nydc
											Set	ProductStartDate = adc.ProductStartDate, 
												CoverageBeginDate = Case when (@dtCoverageBeginDate > adc.CoverageBeginDate)then convert(varchar(10),@dtCoverageBeginDate,101) Else adc.CoverageBeginDate End, 
												CoverageChangeDate = Case when (@dtCoverageChangeDate > adc.CoverageChangeDate)then convert(varchar(10),@dtCoverageChangeDate,101) Else adc.CoverageChangeDate End,
												CoverageEndDate = adc.CoverageEndDate, 
												PseudoSSN = adc.PseudoSSN, 
												eeElectionTypeID = @iElectionTypeID, 
												eeEventID = @iEventID, 
												EventDate = @dtEventDate, 
												PCPName1 = Case When (@iReplaceOptionsID > 0) then @nullstr Else  adc.PCPName1 End, 
												PCPName2 = Case When (@iReplaceOptionsID > 0) then @nullstr Else  adc.PCPName2 End, 
												EstPCP1Patient = Case When (@iReplaceOptionsID > 0) then 0 Else  adc.EstPCP1Patient End, 
												EstPCP2Patient = Case When (@iReplaceOptionsID > 0) then 0 Else  adc.EstPCP2Patient End, 
												AssignmentDate = Case when (@dtAssignmentDate > adc.AssignmentDate) then @dtAssignmentDate Else adc.AssignmentDate End, 
												OverageCoverageFlag = adc.OverageCoverageFlag, 
												PriorCoverageMonth = adc.PriorCoverageMonth, 
												ReasonID = 0, 
												ReasonText = null, 
												EmployerKey = adc.EmployerKey, 
												AuditLogonID = @iAuditLogonID,
												ProductsID = @iProductsID,
												OptionsID = @iOptionsID,
												eeCoverageLevelsID = @iCoverageLevelsID,
												CarrierStartDate =  	Case 	When (@iCYCarriersID != @iCarriersID) then @dtCarrierStartDate 
																			Else adc.CarrierStartDate 
																	End,
												CarrierTerminationDate = Null,
												ProdOptCovTerminationDate = Null
											From 	NextYearDependentCoverage nydc, DependentCoverage adc								
											Where  	nydc.DependentCoveragesID = @iExistingDepCoverageID AND adc.DependentCoveragesID = @iDepCoverageID

										if @@Error != 0
											Goto error_handler
											
								END
							else
								BEGIN
									Select ' Inserting into DependentCoverage'
									Select @iDependentCoveragesID,DependentsID,EmployersID,@iPersonsCoverageID,ProductStartDate,
									Case when (@dtCoverageBeginDate > CoverageBeginDate) then @dtCoverageBeginDate Else CoverageBeginDate End,
									Case when (@dtCoverageChangeDate > CoverageChangeDate) then @dtCoverageChangeDate Else CoverageChangeDate End,
									CoverageEndDate,PseudoSSN,1,@iEventID,@dtEventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
									Case when (@dtAssignmentDate > AssignmentDate) then @dtAssignmentDate Else AssignmentDate End,
									OverageCoverageFlag,PriorCoverageMonth,0,null,EmployerKey,@iAuditLogonID from 
									DependentCoverage Where DependentCoveragesID = @iDepCoverageID
								END
		
							Set @j = @j + 1	
						END
				END

DependentsEnd:			
	-- insert any bencoveragepercent records
			-- Beneficiary Move
			If Exists (Select * from BeneficiaryCoveragePercents Where PersonsID = @iPersonsID and ProductsID = @iProductsID)
				BEGIN
					if @DebugFlag = 0
						BEGIN
							Insert into NextYearBenCvgPer
								(PersonsID,DependentsID,ProductsID,EmployersID,IsPrimary,Percentage,AssignmentDate,Employerkey,AuditLogonID)
							Select 	PersonsID,DependentsID,ProductsID,EmployersID,IsPrimary,Percentage,
								Case when (@dtAssignmentDate > AssignmentDate) then @dtAssignmentDate Else AssignmentDate End,
								EmployerKey,@iAuditLogonID
							From 	BeneficiaryCoveragePercents bcp 
							Where 	PersonsID = @iPersonsID 
								AND ProductsID = @iProductsID 
								AND NOT EXISTS (
									Select 	* 
									From 	NextYearBenCvgPer 
									Where 	PersonsID = bcp.PersonsID 
										AND ProductsID = bcp.ProductsID 
										AND DependentsID = bcp.DependentsID)
						END
					Else
						Select 'Inserting into BeneficiaryCoveragePercent'
					 
					if @@Error != 0
						Goto error_handler
					 
				END
		END
	
---------------------------------------- START OF PENDING EOI RECORD FOR ANY SALARY BASED PRODUCT------------------------------------------------	
	
	-- in case of any EOI Insert NextYearPendingPersCoverage record
	
	if @dEOIVolume > 0 
		BEGIN
			if @DebugFlag = 0
				Insert into NextYearPendingPersCoverage 
					(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
					EstPCP2Patient, AssignmentDate,
					PayPeriodCostPre, 
					PayPeriodCostPost,
					GoalAmount,
					MonthlyCostPre,
					MonthlyCostPost,
					MonthlyPremium,
					Volume,
					Rate,
					RatePer,
					EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,ProofRequiredDate,ProofSubmissionDate,
					ProofDocument,RejectionReason,TaxFlag, BillingCode, ConfirmationFlag, 
					ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
				Values (@iPersonsCoverageID,@iPersonsID,@iProductsID,@iOptionsID,@iEmployersID,@iCoverageLevelsID,
					@dtCoverageBeginDate,@dtCoverageChangeDate,null,@dtProductStartDate,@dtCarrierStartDate,
					@dtCarrierTerminationDate,@dtProdOptCovTerminationDate,@dtCoverageCostChangeDate,Null,1,
					@iEventID,@dtEventDate,@sPCPName1,@sPCPName2,isnull(@iEstPCP1Patient,0),isnull(@iEstPCP2Patient,0),@dtAssignmentDate,
					Case when (@iTaxFlag = 1) then isnull(@dEOIPayPeriodCost,0)	else 0 end,
					Case when (@iTaxFlag in (0,2)) then isnull(@dEOIPayPeriodCost,0) 	else 0 end,
					isnull(@dGoalAmount,0),
					Case when (@iTaxFlag = 1) then isnull(@dEOIMonthlyCost,0) else 0 end,
					Case when (@iTaxFlag in (0,2)) then isnull(@dEOIMonthlyCost,0) else 0 end,
					isnull(@dEOIPremium,0),
					isnull(@dEOIVolume,0),
					isnull(@dEOIRate,0),
					isnull(@dEOIRatePer,0),
					@sEmployerKey,2,-1,Null,Null,Null,
					'Evidence of Insurability',Null,@iTaxFlag,@sBillingCode,0,
					getdate(),0,Null,@iPriorCoverageMonth,@iAuditLogonID,isnull(@iEOIVolumeAge,0),@dEOIOriginalVolume)
			Else
				Select ' Inserting into Pending Table',
						@iPersonsCoverageID,@iPersonsID,@iProductsID,@iOptionsID,@iEmployersID,@iCoverageLevelsID,
						@dtCoverageBeginDate,@dtCoverageChangeDate,null,@dtProductStartDate,@dtCarrierStartDate,
						@dtCarrierTerminationDate,@dtProdOptCovTerminationDate,@dtCoverageCostChangeDate,Null,1,
						@iEventID,@dtEventDate,@sPCPName1,@sPCPName2,@iEstPCP1Patient,@iEstPCP2Patient,@dtAssignmentDate,
						Case when (@iTaxFlag = 1) then @dEOIPayPeriodCost	else 0 end,
						Case when (@iTaxFlag in (0,2)) then @dEOIPayPeriodCost 	else 0 end,
						0,
						Case when (@iTaxFlag = 1) then @dEOIMonthlyCost else 0 end,
						Case when (@iTaxFlag in (0,2)) then @dEOIMonthlyCost else 0 end,
						@dEOIPremium,
						@dEOIVolume,
						@dEOIRate,
						@dEOIRatePer,
						@sEmployerKey,2,-1,Null,Null,Null,
						'Evidence of Insurability',Null,@iTaxFlag,@sBillingCode,0,
						getdate(),0,Null,@iPriorCoverageMonth,@iAuditLogonID,isnull(@iEOIVolumeAge,0),@dEOIOriginalVolume				
		END
	-- Done
	Set @ReturnVal = 1
	goto Final

error_handler:
	-- Handle errors and exit safely
	if @DebugFlag = 1
		print 'Error Occured, Please check'
	if @vchrTransactionName is NOT NULL and @@TranCount > 0 and len(@vchrTransactionName) != 0
		ROLLBACK TRANSACTION @vchrTransactionName
		
Final:
if @DebugFlag = 1
	print 'Completed Processing Record '
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO