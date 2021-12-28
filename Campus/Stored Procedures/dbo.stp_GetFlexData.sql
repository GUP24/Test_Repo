SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetFlexData]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetFlexData]
GO

Create Procedure dbo.stp_GetFlexData
	@CallID tinyint = 0,
	@NYFlag tinyint = 0,
	@PersonsID int,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int = 0,
	@CoverageLevelsID int = 0,
	@PayPeriodCost decimal(18,4) = 0,
	@MonthlyCost decimal(18,4) = 0

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 1/14/2004 
	Created By		: yogesh
	Description		: This procedure returns the change to the Accumulated Cost due to the change in the enrollment change. This is only for display purposes.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
declare 	@NYFlag tinyint ,
		@PersonsID int,
		@EmployersID int,
		@ProductsID int,
		@OptionsID int,
		@CoverageLevelsID int,
		@PayPeriodCost decimal(18,4),
		@MonthlyCost decimal(18,4),
		@CallID int

Set @CallID = 0
Set 	@NYFlag  = 0
set	@PersonsID  = 215090 
set	@EmployersID = 1
set	@ProductsID = 9
--set	@CurrentOptionsID =
--set	@CurrentCoverageLevelsID =
--set	@NewOptionsID =
--set	@NewCoverageLevelsID =
--set	@NewPayPeriodCost =
--set	@NewMonthlyCost  =
End Test Variable Definition **/


Declare @ShowPremiumCostFlag tinyint, @CalFlag tinyint, @EarnCreditsFlag tinyint, @AllocateCreditsFlag tinyint
Declare @CurrentCredits decimal(18,4), @CurrentFormulaValuesID int, @NewCredits decimal(18,4), @NewFormulaValuesID int
Declare @AnnualFactor int, @NbofPayChecks int, @PayAllocatedCredits decimal(18,4), @MonthlyAllocatedCredits decimal(18,4)
Declare @CurrentOptionsID int, @CurrentCoverageLevelsID int, @PayEarnCredits decimal(18,4), @MonthlyEarnCredits decimal(18,4),@EarnRoundingRuleID int,@ExcessRoundingRuleID int,
		@AnnualCredits decimal(18,4),@EffDate smalldatetime,@ExcessPayCredits decimal(18,4), @ExcessMonthlyCredits decimal(18,4)
Declare 	@AccumulatedCredits decimal(18,4) ,@AllocatedCredits decimal(18,4) ,@RemainingCredits decimal(18,4) ,
		@TAccumulatedCredits decimal(18,4) ,@TAllocatedCredits decimal(18,4) ,@TRemainingCredits decimal(18,4) 

Declare @isNewHire int, @AppPayAllocatedCredits decimal(18,4) , @AppMonthlyAllocatedCredits decimal(18,4)
Set @AccumulatedCredits = 0
Set @AllocatedCredits = 0
Set @RemainingCredits = 0
Set @TAccumulatedCredits = 0
Set @TAllocatedCredits = 0
Set @TRemainingCredits = 0
BEGIN
	
	Select @ShowPremiumCostFlag = ShowPremiumCostFlag from Employers Where EmployersID = @EmployersID
	
	Exec stp_isNewhire @PersonsID , @IsNewHire Output	
	
	If @ShowPremiumCostFlag in (0,2,4)
		Set @CalFlag = 1 --Calculate Per Pay
	Else If @ShowPremiumCostFlag in (1,3,5)
		Set @CalFlag = 2 -- Calculate Monthly
	set @CalFlag = 1	
	If @NYFlag = 0
		BEGIN
			Select @EarnCreditsFlag  = EarnCreditsFlag, @AllocateCreditsFlag  = AllocateCreditsFlag from Products Where ProductsID = @ProductsID

			select @EarnRoundingRuleID = RoundingCostRuleID from products where employersid =@EmployersID and eeproducttypeid = 12
			select @ExcessRoundingRuleID = RoundingCostRuleID from products where employersid =@EmployersID and eeproducttypeid = 12
			
			if exists (Select * from PersonCoverage pc inner join Products p ON p.ProductsID = pc.ProductsID Where eeproducttypeid = 12 and pc.employersid = @employersid and pc.personsid = @personsid)
				Select  @PayEarnCredits = isnull(sum(PayPeriodCostPost + PayPeriodCostPre),0), @MonthlyEarnCredits = isnull(sum(MonthlyCostPost + MonthlyCostPre),0), @AnnualCredits = sum(isnull(GoalAmount,0)) from PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID and pc.EmployersID = p.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and p.eeProductTypeID = 12
			Else if exists (Select * from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID where eeproducttypeid = 12 and apc.employersid = @employersid and apc.personsid = @personsid) and @isNewHire = 1
				Select  @PayEarnCredits = isnull(sum(PayPeriodCostPost + PayPeriodCostPre),0), @MonthlyEarnCredits = isnull(sum(MonthlyCostPost + MonthlyCostPre),0), @AnnualCredits = sum(isnull(GoalAmount,0)) from AppPersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID and pc.EmployersID = p.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and p.eeProductTypeID = 12
				
			
			--Select 'Earn', @PayEarnCredits,@MonthlyEarnCredits,@AnnualCredits
			Set @EffDate = convert(VARCHAR,getdate(),101)
			Select @NbofPayChecks = NbofPayChecks from Persons p INNER JOIN PayCycle pcy ON p.PayCycleID = pcy.PayCycleID Where
			p.PersonsID = @PersonsID and p.EmployersID = @EmployersID
			
			if (@NbOfPayChecks is Null OR @NbofPayChecks = 0) and @CalFlag = 1
				BEGIN
					Set @AccumulatedCredits = 0
					Set @AllocatedCredits = 0
					Set @RemainingCredits = 0
					return
				END
			if @CallID = 0
				Select @PayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@MonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from PersonCoverage pc INNER JOIN Products p 
				ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID --and pc.ProductsID != @ProductsID 
				and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL
			Else
				Select @PayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@MonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from PersonCoverage pc INNER JOIN Products p 
				ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID != @ProductsID 
				and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL

			--select 'Allocate', @PayAllocatedCredits,@MonthlyAllocatedCredits
			if @IsNewHire = 1
				BEGIN
					if @CallID = 0
						Select @AppPayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@AppMonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from AppPersonCoverage pc INNER JOIN Products p 
						ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
						Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID --and pc.ProductsID != @ProductsID 
						and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL
					Else
						Select @AppPayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@AppMonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from AppPersonCoverage pc INNER JOIN Products p 
						ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
						Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID != @ProductsID 
						and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL
					--select @AppPayAllocatedCredits,@AppMonthlyAllocatedCredits
					Set @PayAllocatedCredits = @PayAllocatedCredits + isnull(@AppPayAllocatedCredits,0)
					Set @MonthlyAllocatedCredits = @MonthlyAllocatedCredits + isnull(@AppMonthlyAllocatedCredits,0)
				END

			if @CallID  = 1 -- Confirmation Page
				BEGIN
					If @EarnCreditsFlag = 1
						BEGIN
							Select @CurrentOptionsID = OptionsID, @CurrentCoverageLevelsID = isnull(eeCoverageLevelsID,0) from PersonCoverage 
							Where productsID = @ProductsID and EmployersiD  = @EmployersID and PersonsiD = @personsID
							
							Exec stp_CostCalculation @ProductsID,@CurrentOptionsID,@CurrentCoverageLevelsID,@PersonsID,@EmployersID,@CurrentFormulaValuesID Output,''
							Select @CurrentCredits  = Credits from FormulaValuesCosts Where FormulaValuesID = @CurrentFormulaValuesID

							Exec stp_CostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@NewFormulaValuesID Output,''
							Select @NewCredits  = Credits, @AnnualFactor = AnnualFactor from FormulaValuesCosts Where FormulaValuesID = @NewFormulaValuesID
			--				Select 'new Info', @CurrentCredits,@newCredits,@CurrentFormulaValuesID,@NewFormulaValuesID
							if @AnnualCredits is null
								Set @AnnualCredits = @NewCredits
							Else
								Set @AnnualCredits = isnull(@AnnualCredits,0) - isnull(@CurrentCredits,0) + isnull(@NewCredits,0)

			--				Select 'New Info,Credits', @AnnualCredits

						END

						If @AllocateCreditsFlag = 1
							BEGIN
								Set @PayAllocatedCredits = isnull(@PayAllocatedCredits,0) + @PayPeriodCost
								Set @MonthlyAllocatedCredits = isnull(@MonthlyAllocatedCredits,0) + @MonthlyCost
							END
			--			Select ' New Info Allocate', @PayAllocatedCredits,@MonthlyAllocatedCredits
				END
			Else
				BEGIN
					Select @ExcessPayCredits = sum(PayPeriodCostPost + PayPeriodCostPre), @ExcessMonthlyCredits = sum(MonthlyCostPost + MonthlyCostPre) from PersonCoverage pc INNER JOIN Products p
					ON pc.ProductsID = p.ProductsID Where pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsID and p.eeProducttypeid = 13
					--Select 'Excess', @ExcessPayCredits,@ExcessMonthlyCredits
					if @ExcessPayCredits is NULL or @ExcessMonthlyCredits is NULL
						BEGIN
							Set @ExcessPayCredits = 0
							Set @ExcessMonthlyCredits = 0
						END
				END
		END
	Else
		BEGIN
			Select @EarnCreditsFlag  = EarnCreditsFlag, @AllocateCreditsFlag  = AllocateCreditsFlag from NextYearProducts Where ProductsID = @ProductsID

			select @EarnRoundingRuleID = RoundingCostRuleID from nextyearproducts where employersid =@EmployersID and eeproducttypeid = 12
			select @ExcessRoundingRuleID = RoundingCostRuleID from nextyearproducts where employersid =@EmployersID and eeproducttypeid = 12


			Select  @PayEarnCredits = sum(PayPeriodCostPost + PayPeriodCostPre), @MonthlyEarnCredits = sum(MonthlyCostPost + MonthlyCostPre), @AnnualCredits = sum(isnull(GoalAmount,0)) from NextYearPersonCoverage pc INNER JOIN NextYearProducts p 
			ON pc.ProductsID = p.ProductsID and pc.EmployersID = p.EmployersID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and p.eeProductTypeID = 12

			Select @NbofPayChecks  = NbofPayChecks from NextYearPayCycle nypc INNER JOIN NextYearSalaries nysl ON nypc.PayCycleID = nysl.PayCycleID and 
			nypc.EmployersID = nysl.EmployersID Where nysl.PersonsID = @PersonsID and nysl.EmployersID = @EmployersID
			
			if (@NbOfPayChecks is Null OR @NbofPayChecks = 0) and @CalFlag = 1
				BEGIN
					Set @AccumulatedCredits = 0
					Set @AllocatedCredits = 0
					Set @RemainingCredits = 0
					return
				END

			IF @CallID = 0
				Select @PayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@MonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from NextYearPersonCoverage pc INNER JOIN NextYearProducts p 
				ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID --and pc.ProductsID != @ProductsID 
				and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL
			Else if @CallID = 1
				Select @PayAllocatedCredits = sum(PayPeriodCostPre + PayPeriodCostPost),@MonthlyAllocatedCredits = sum( MonthlyCostPost + MonthlyCostPre) from NextYearPersonCoverage pc INNER JOIN NextYearProducts p 
				ON p.ProductsID = pc.ProductsID and p.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID != @ProductsID 
				and p.eeProductTypeID NOT IN  (12,13) and p.AllocateCreditsFlag = 1 and pc.CoverageEndDate is NULL

			
			if @CallID  = 1 -- Confirmation Page
				BEGIN
					If @EarnCreditsFlag = 1
						BEGIN
							Select @CurrentOptionsID = OptionsID, @CurrentCoverageLevelsID = isnull(eeCoverageLevelsID,0) from NextYearPersonCoverage 
							Where productsID = @ProductsID and EmployersiD  = @EmployersID and PersonsiD = @personsID
							
							Exec stp_NextYearCostCalculation @ProductsID,@CurrentOptionsID,@CurrentCoverageLevelsID,@PersonsID,@EmployersID,@CurrentFormulaValuesID Output,''
							Select @CurrentCredits  = Credits from NextyearFormulaValCosts Where FormulaValuesID = @CurrentFormulaValuesID

							Exec stp_NextyearCostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@NewFormulaValuesID Output,''
							Select @NewCredits  = Credits, @AnnualFactor = AnnualFactor from NextyearFormulaValCosts Where FormulaValuesID = @NewFormulaValuesID

							if @AnnualCredits is null
								Set @AnnualCredits = @NewCredits
							Else
								Set @AnnualCredits = isnull(@AnnualCredits,0) - isnull(@CurrentCredits,0) + isnull(@NewCredits,0)

						END

						If @AllocateCreditsFlag = 1
							BEGIN
								Set @PayAllocatedCredits = isnull(@PayAllocatedCredits,0) + @PayPeriodCost
								Set @MonthlyAllocatedCredits = isnull(@MonthlyAllocatedCredits,0) + @MonthlyCost
							END
				END
			Else
				BEGIN
					Select @ExcessPayCredits = sum(PayPeriodCostPost + PayPeriodCostPre), @ExcessMonthlyCredits = sum(MonthlyCostPost + MonthlyCostPre) from NextYearPersonCoverage pc INNER JOIN NextYearProducts p
					ON pc.ProductsID = p.ProductsID Where pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsID and p.eeProducttypeid = 13
					
					if @ExcessPayCredits is NULL or @ExcessMonthlyCredits is NULL
						BEGIN
							Set @ExcessPayCredits = 0
							Set @ExcessMonthlyCredits = 0
						END
				END
		END
	

	If @CallID = 0
		BEGIN
			If @CalFlag = 1
				BEGIN
					Set @AccumulatedCredits = isnull(@PayEarnCredits,0)
					if isnull(@PayAllocatedCredits,0) > isnull(@PayEarnCredits,0)
						BEGIN
							Set @AllocatedCredits = isnull(@AccumulatedCredits,0)
							Set @RemainingCredits = 0
						END
					Else
						BEGIN
							Set @AllocatedCredits = isnull(@PayAllocatedCredits,0)
							Set @RemainingCredits = isnull(@AccumulatedCredits,0) - isnull(@PayAllocatedCredits,0)
						END
				END
			Else If @CalFlag = 2
				BEGIN
					Set @AccumulatedCredits = isnull(@MonthlyEarnCredits,0)
					if @MonthlyAllocatedCredits > @MonthlyEarnCredits
						BEGIN
							Set @AllocatedCredits = @AccumulatedCredits
							Set @RemainingCredits = 0
						END
					Else
						BEGIN
							Set @AllocatedCredits = @MonthlyAllocatedCredits
							Set @RemainingCredits = @AccumulatedCredits - @MonthlyAllocatedCredits
						END
				END
		END
	Else If @CallID = 1
		BEGIN			
			If @CalFlag = 1
				BEGIN
					Set @AccumulatedCredits = isnull(@AnnualCredits,0) / @NbofPayChecks
					If isnull(@AccumulatedCredits,0) < isnull(@PayAllocatedCredits,0)
						Set @AllocatedCredits  = isnull(@AccumulatedCredits,0)
					Else
						Set @AllocatedCredits = isnull(@PayAllocatedCredits,0)
				END
			Else If @CalFlag = 2
				BEGIN
					Set @AccumulatedCredits = isnull(@AnnualCredits,0) / 12
					If isnull(@AccumulatedCredits,0) < isnull(@MonthlyAllocatedCredits,0)
						Set @AllocatedCredits  = isnull(@AccumulatedCredits,0)
					Else
						Set @AllocatedCredits = isnull(@MonthlyAllocatedCredits,0)
				END

			Set @RemainingCredits = @AccumulatedCredits - @AllocatedCredits
			If @RemainingCredits <= 0
				Set @RemainingCredits = 0
		END
		
Exec stp_RoundingValue  @AccumulatedCredits, @EarnRoundingRuleID,@TAccumulatedCredits output
Exec stp_RoundingValue  @AllocatedCredits, @ExcessRoundingRuleID, @TAllocatedCredits output
Exec stp_RoundingValue @RemainingCredits, @ExcessRoundingRuleID, @TRemainingCredits output

Select @TAccumulatedCredits as AccumulatedCredits,@TAllocatedCredits as AllocatedCredits,@TRemainingCredits as RemainingCredits		
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
