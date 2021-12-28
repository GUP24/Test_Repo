SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CalculateExcessCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CalculateExcessCredits]
GO

Create Procedure dbo.stp_CalculateExcessCredits
	@CallID int,
	@NYFlag tinyint= 0,
	@CoverageID int,
	@ExcessEffDate smalldatetime = NULL,
	@MonthlyExcessCredits decimal(18,4) output,
	@PayExcessCredits decimal(18,4) output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/10/2004
	Created By		: yogesh
	Description		: this procedure calculates the excess credits that may be present.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

Declare	@CallID int,
	@NYFlag tinyint ,
	@CoverageID int ,
	@Credits decimal(18,4) ,
	@NewExcessCredits decimal(18,4)

Set @CallID = 0
Set @NYFlag = 0
Set @CoverageID = 74612
End Test Variable Definition **/

Declare @PersonsID int, @ProductsID int, @EmployersID int, @TotalCost decimal(18,4),@ProductMonthlyCost decimal(18,4),
	@PCMonthlyCost  decimal(18,4), @InitialCredits decimal(18,4), @EffDate smalldatetime,@APCMonthlyCost  decimal(18,4),
	@SaveOrder int,@PCPerPayCost decimal(18,4),@ProductPerPayCost decimal(18,4),@APCPerPayCost decimal(18,4),
	@TotalMonthlyCost decimal(18,4), @TotalMonthlyCredits decimal(18,4), @TotalPayCredits decimal(18,4),
	@TotalPayCost decimal(18,4),@NbofPayChecks int,@PayPeriodCreditsPre decimal(18,4),@PayPeriodCreditsPost decimal(18,4),
	@MonthlyCreditsPre decimal(18,4),@MonthlyCreditsPost decimal(18,4)
BEGIN
	set nocount on
	--Select 'Start Excess Calc'
	If @NYFlag = 0
		BEGIN
			If @CallID in (0,1,4)
				BEGIN
					if @CallID in (0,1)
					BEGIN
						Select @PersonsID = PersonsID, @EmployersID = EmployersID,@ProductsID = ProductsID,@EffDate  = CoverageChangeDate,
							@SaveOrder = SaveOrder,
							@ProductMonthlyCost = Case TaxFlag When 0 Then MonthlyCostPost Else MonthlyCostPre End,
							@ProductPerPayCost = Case TaxFlag When 0 Then PayPeriodCostPost Else PayPeriodCostPre End
						from AppPersonCoverage Where AppPersonRecordID = @CoverageID
						
						Select @APCMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre),@APCPerPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from AppPersonCoverage apc INNER JOIN Products p
						ON p.ProductsID = apc.ProductsID Where apc.PersonsID = @PersonsID and apc.EmployersID = @EmployersID and 
						apc.ProductsID != @ProductsID AND p.eeProductTypeID NOT IN (12,13) and CoverageEndDate is NULL  and p.AllocateCreditsFlag = 1
						and apc.CoverageChangeDate <= @EffDate
	
						Select @PCMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre), @PCPerPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from PersonCoverage pc INNER JOIN Products p
						ON p.ProductsID = pc.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and 
						pc.ProductsID != @ProductsID AND p.eeProductTypeID NOT IN (12,13) and CoverageEndDate is NULL and p.AllocateCreditsFlag = 1 
						AND pc.ProductsID NOT IN 
						(Select DISTINCT apc.ProductsID from AppPersonCoverage apc INNER JOIN Products p
						ON p.ProductsID = apc.ProductsID Where apc.PersonsID = @PersonsID and apc.EmployersID = @EmployersID and 
						apc.ProductsID != @ProductsID AND p.eeProductTypeID NOT IN (12,13) and CoverageEndDate is NULL and p.AllocateCreditsFlag = 1
						and (apc.CoverageChangeDate < @EffDate OR (apc.CoverageChangeDate = @EffDate  and apc.SaveOrder < @SaveOrder)))
	
						--Select 'Cost',@APCMonthlyCost, @ProductMonthlyCost,@PCMonthlyCost
						
						Set @TotalPayCost = isnull(@APCPerPayCost,0) + isnull(@ProductPerPayCost,0) + isnull(@PCPerPayCost,0)
						Set @TotalMonthlyCost = isnull(@APCMonthlyCost,0) + isnull(@ProductMonthlyCost,0) + isnull(@PCMonthlyCost,0)
					END
					Else
						BEGIN	
							
							Select 	@PersonsID = PersonsID, @EmployersID = EmployersID
							from Persons Where PersonsID = @CoverageID
		
							Select @PCMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre), @PCPerPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from PersonCoverage pc INNER JOIN Products p
							ON p.ProductsID = pc.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and 
							p.eeProductTypeID NOT IN (12,13) and (CoverageEndDate is NULL or CoverageEndDate > getdate()) and p.AllocateCreditsFlag = 1 AND 
							PersonsCoverageID NOT IN
							(Select Distinct PersonsCoverageID from AppPersonCoverage apc INNER JOIN Products p ON apc.ProductsID = p.ProductsID Where PersonsID = @PersonsID and 
								p.eeProductTypeID not in (12,13) and eeApprovalFlagID = 1 and p.AllocateCreditsFlag = 1)
							
							Select @APCMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre),@APCPerPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from AppPersonCoverage apc INNER JOIN Products p
							ON p.ProductsID = apc.ProductsID Where apc.PersonsID = @PersonsID and apc.EmployersID = @EmployersID and 
							p.eeProductTypeID NOT IN (12,13) and (CoverageEndDate is NULL OR CoverageEndDate > getdate()) and p.AllocateCreditsFlag = 1
							and apc.CoverageChangeDate <= @ExcessEffDate
							
							--Select 'Cost',@APCMonthlyCost, @PCMonthlyCost							
							Set @TotalMonthlyCost = isnull(@PCMonthlyCost,0) + isnull(@APCMonthlyCost,0)
							Set @TotalPayCost = isnull(@PCPerPayCost,0) + isnull(@APCPerPayCost,0)

							--Select ' Excess Cost(Call4)', @TotalPayCost
						END
		
					--Select 'Total Cost', @TotalCost
					if  exists (Select * from AppPersonCoverage apc INNER JOIN  Products p ON  apc.ProductsID = p.ProductsID
					where PersonsID = @PersonsID and apc.EmployersID = @EmployersID
					 and CoverageChangeDate <= Case @CAllID When 4 then @ExcessEffDate Else @EffDate End and CoverageChangeDate  > getdate() and (CoverageEndDate is NULL or CoverageEndDate > getdate())
					 and p.eeProductTypeID = 12 and eeApprovalFlagID = 1)
						BEGIN
					 	 Select TOP 1 @InitialCredits = Credits, @PayPeriodCreditsPost = PayPeriodCostPost, @PayPeriodCreditsPre =  PayPeriodCostPre, @MonthlyCreditsPost = MonthlyCostPost,@MonthlyCreditsPre = MonthlyCostPre from AppPersonCoverage apc INNER JOIN  Products p ON  apc.ProductsID = p.ProductsID
						 	where PersonsID = @PersonsID and apc.EmployersID = @EmployersID
						 	 and CoverageChangeDate <= Case @CAllID When 4 then @ExcessEffDate Else @EffDate End and CoverageChangeDate  > getdate() and (CoverageEndDate is NULL or CoverageEndDate > getdate())
					 		and p.eeProductTypeID = 12 and eeApprovalFlagID = 1 Order BY CoverageChangeDate Desc

							set @TotalPayCredits = isnull(@PayPeriodCreditsPost,0) + @PayPeriodCreditsPre
							set @TotalMonthlyCredits = isnull(@MonthlyCreditsPre,0) + isnull(@MonthlyCreditsPost,0)
						END
					Else
					BEGIN
						Select  @InitialCredits = Credits, @PayPeriodCreditsPost = PayPeriodCostPost, @PayPeriodCreditsPre =  PayPeriodCostPre, @MonthlyCreditsPost = MonthlyCostPost,@MonthlyCreditsPre = MonthlyCostPre from PersonCoverage pc INNER JOIN Products p
						ON p.ProductsID = pc.ProductsID WHere pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsiD and 
						p.eeProductTypeID = 12 AND CoverageEndDate is NULL

						set @TotalPayCredits = isnull(@PayPeriodCreditsPost,0) + @PayPeriodCreditsPre
						set @TotalMonthlyCredits = isnull(@MonthlyCreditsPre,0) + isnull(@MonthlyCreditsPost,0)
					END
				
					Select @NbofPayChecks  = NbofPayChecks from PayCycle pcy INNER JOIN Persons p ON pcy.PayCycleID = p.PayCycleID and 
					pcy.EmployersID = p.EmployersID Where p.PersonsID = @PersonsID
					
					Set @TotalPayCredits = @TotalPayCredits + (isnull(@InitialCredits,0)/@NbofPayChecks)
					Set @TotalMonthlyCredits = @TotalMonthlyCredits + (isnull(@InitialCredits,0)/12)
					
					--Select 'Total Per Pay Credits', @TotalPayCredits,@TotalMonthlyCredits
				END
			Else If @CallID in (2, 3)
				BEGIN
					if @CallID = 3
						Select 	@PersonsID = PersonsID, @EmployersID = EmployersID,@ProductsID = ProductsID
						from PersonCoverage Where PersonsCoverageID = @CoverageID
					else if @CallID = 2
						Select 	@PersonsID = PersonsID, @EmployersID = EmployersID
						from Persons Where PersonsID = @CoverageID
				
					Select @InitialCredits = Credits, @PayPeriodCreditsPost = PayPeriodCostPost, @PayPeriodCreditsPre =  PayPeriodCostPre, @MonthlyCreditsPost = MonthlyCostPost,@MonthlyCreditsPre = MonthlyCostPre from PersonCoverage pc INNER JOIN Products p
					ON p.ProductsID = pc.ProductsID Where pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsiD and 
					p.eeProductTypeID = 12 AND (CoverageEndDate is NULL OR CoverageEndDate > getdate())

					set @TotalPayCredits = isnull(@PayPeriodCreditsPost,0) + isnull(@PayPeriodCreditsPre,0)
					set @TotalMonthlyCredits = isnull(@MonthlyCreditsPre,0) + isnull(@MonthlyCreditsPost,0)

					Select @NbofPayChecks  = NbofPayChecks from PayCycle pcy INNER JOIN Persons p ON pcy.PayCycleID = p.PayCycleID and pcy.EmployersID = p.EmployersID 
						Where p.PersonsID = @PersonsID
					
					Set @TotalPayCredits = isnull(@TotalPayCredits,0) + (isnull(@InitialCredits,0)/@NbofPayChecks)
					Set @TotalMonthlyCredits = isnull(@TotalMonthlyCredits,0) + (isnull(@InitialCredits,0)/@NbofPayChecks)
					
					Select @TotalMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre), @TotalPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from PersonCoverage pc INNER JOIN Products p
					ON p.ProductsID = pc.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and 
					p.eeProductTypeID NOT IN (12,13) and (CoverageEndDate is NULL or CoverageEndDate > getdate()) and p.AllocateCreditsFlag = 1 AND (CoverageEndDate is NULL or CoverageEndDate > getdate())
					

	--				Select 'Call 2', @TotalMonthlyCredits,@TotalMonthlyCost,@TotalPayCredits,@TotalPayCost
				END
		END
	Else If @NYFlag = 1
		BEGIN

			Select 	@PersonsID = PersonsID, @EmployersID = EmployersID,@ProductsID = ProductsID
			from NextYearPersonCoverage Where PersonsCoverageID = @CoverageID AND CoverageEndDate is NULL
		
			Select  @InitialCredits = Credits, @PayPeriodCreditsPost = PayPeriodCostPost, @PayPeriodCreditsPre =  PayPeriodCostPre, @MonthlyCreditsPost = MonthlyCostPost,@MonthlyCreditsPre = MonthlyCostPre  from NextYearPersonCoverage pc INNER JOIN NextYearProducts p
			ON p.ProductsID = pc.ProductsID WHere pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsiD and 
			p.eeProductTypeID = 12 AND CoverageEndDate is NULL

			set @TotalPayCredits = isnull(@PayPeriodCreditsPost,0) + isnull(@PayPeriodCreditsPre,0)
			set @TotalMonthlyCredits = isnull(@MonthlyCreditsPre,0) + isnull(@MonthlyCreditsPost,0)


			Select @NbofPayChecks  = NbofPayChecks from NextYearPayCycle pcy INNER JOIN NextYearSalaries p ON pcy.PayCycleID = p.PayCycleID and pcy.EmployersID = p.EmployersID 
				Where p.PersonsID = @PersonsID

			Set @TotalPayCredits = @TotalPayCredits + (isnull(@InitialCredits,0)/@NbofPayChecks)
			Set @TotalMonthlyCredits = @TotalMonthlyCredits + (isnull(@InitialCredits,0)/@NbofPayChecks)

			Select @TotalMonthlyCost = sum(MonthlyCostPost + MonthlyCostPre), @TotalPayCost = sum(PayPeriodCostPost + PayPeriodCostPre) from NextYearPersonCoverage pc INNER JOIN NextYearProducts p
			ON p.ProductsID = pc.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and 
			p.eeProductTypeID NOT IN (12,13) and CoverageEndDate is NULL and p.AllocateCreditsFlag = 1 AND CoverageEndDate is NULL
		END
--	SELECT 'Final', @CallID,@TotalPayCredits,@TotalPayCost
	Set @PayExcessCredits = ISNULL(@TotalPayCredits,0) - ISNULL(@TotalPayCost,0)
	Set @MonthlyExcessCredits = ISNULL(@TotalMonthlyCredits,0) - ISNULL(@TotalMonthlyCost,0)
	
	If @PayExcessCredits < 0
		Set @PayExcessCredits = 0
	If @MonthlyExcessCredits < 0
		Set @MonthlyExcessCredits = 0
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
