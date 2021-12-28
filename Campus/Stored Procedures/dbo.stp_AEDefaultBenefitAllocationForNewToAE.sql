if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_AEDefaultBenefitAllocationForNewToAE]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_AEDefaultBenefitAllocationForNewToAE]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE procedure dbo.stp_AEDefaultBenefitAllocationForNewToAE


as

/**************************************************************************************************
FOR:		stp_AEDefaultBenefitAllocationForNewToAE
CAMPUS VERSION: 5.0
DATE CREATED:	[11/05/2003]
AUTHOR: 	[Subhash Darisipudi]
DESCRIPTION:	AE Default Assignment for Persons who does not have CY benefits (old hires, new AE client)
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
05/21/2004	yogesh			added the Age processing logic to this stored procedure
05/21/2004	yogesh			added the flex credit processing logic to this stored procedure
___________________________________________________________________________________________________

**************************************************************************************************/
set nocount on

Declare @Debug int
select @Debug = 0

declare @EmployersID int, @eeClassID int, @OESchedulesID int, @EmployersLocationID int, @ProductsID int, @ICount int
Declare @PersonsID int, @DefaultOptionID int, @DefaultCoverageID int, @DefaultCoverageAmount int, 	--SD 
	@Premium float(8), @EffDate smalldatetime, @eeWaitingRulesID int, @HireDate smalldatetime, @ID int, @PersonsCoverageID int, 
	@MaxNextYearPersonsCoverageID int, @formulavaluesid int, @NbOfPayChecks int, @AnnualFactor float(8), @EmployeeCost float(8), 
	@RatePer float(8), @eeProductTypeID int, @CostAgeReduceRuleID int, @CurrPayCost float(8), @CurrMonCost float(8), @CurrPremium float(8), 
	@Rate float(8), @Age int, @CurrentYearPlanStartDate smalldatetime, @DateofBirth smallDatetime,  @AgeCost float(8), @RoundingCostRuleID int, 
	@SalaryTypesID int, @NewVolume decimal(10,2), @SalaryMultiple float(8), @NextYearPlanStartDate smalldatetime, @NextYearCoverageBeginDate smallDatetime, 
	@NextYearCoverageChangeDate smalldatetime, @eeCoverageLevelsID int, @CurrYearOptionsID int, @CoverageBeginDate smalldatetime,
	@EOIFlag int, @CoverageChangeDate smalldatetime, @ReInstatementMaxDays int, @NotReInstatementMaxDays int, @TerminationDate smalldatetime,
	@bUseWaitingRuleFlag int, @datEffDate DateTIme, @TaxBasis int, @PayPeriodCostPre float(8), @PayPeriodCostPost float(8),
	@MonthlyCostPre float(8), @MonthlyCostPost float(8), @ProdElg int, @IsOptnEligable int, @NYOptionEligible int, @LevelString varchar(100), @nullstr varchar(10),
	@IsAutomatic int, @cmd varchar(8000), @GracePeriod int, @OptionDatesEligible bit, @OEBeginDate smalldatetime, @OEEndDate smalldatetime, @CurDt smalldatetime ,
	@VolumeAge int,@OriginalVolume decimal(18,4)
set @nullstr = NULL

Declare @j int, @RecordCount int

Create Table #Tmp_AEDefAllocCredits(PersonsID int, EmployersID int,ProcessOrder int identity(1,1))


declare NewHireNYAutoEmp_Cx cursor for 
	SELECT 	DISTINCT OESchedulesID, EmployersID, eeClassID, EmployersLocationID, BeginDate, EndDate 
	FROM 	OESchedules 
	WHERE 	Datediff(day, BeginDate, getdate()) >= 0 -- AE Period start
	ORDER BY EmployersID

open NewHireNYAutoEmp_Cx
if @Debug = 1
	Select 'A. Cursor Rows for OE Schedules:', @@Cursor_Rows

fetch next from NewHireNYAutoEmp_Cx into @OESchedulesID, @EmployersID, @eeClassID, @EmployersLocationID, @OEBeginDate, @OEEndDate 
	
while @@Fetch_Status = 0
begin
	Declare Products_Cx insensitive cursor for
		SELECT 	OESP.ProductsID, NYP.IsAutomatic FROM OEScheduleProducts OESP INNER JOIN
			NextYearProducts NYP ON OESP.ProductsID = NYP.ProductsID AND OESP.EmployersID = NYP.EmployersID
		WHERE OESP.OESchedulesID = @OESchedulesID 
	Open Products_Cx
	if @Debug = 1
		Select 'B. Products for OE Schedules ', @OESchedulesID, ' are:', @@Cursor_Rows
	Fetch Next from Products_Cx into @ProductsID, @IsAutomatic
	While @@Fetch_Status = 0
		Begin
			SELECT 	@ICount = count(*) FROM NextYearProducts 
			WHERE 	ProductsID = @ProductsID AND DateDiff(Day, getDate(), ProductPlanStartDate) > 0
			If @Debug = 1
				Select 'ICount:', @ICount
			If @iCount > 0
			Begin
				If @Debug = 1
					Select '1.ProductsID:', @ProductsID

				Declare NYDPC insensitive cursor for
				-- Check New Hire Default Option ID is present for that class, employer in the ClassessOptions table for Automatic Products Only
					SELECT 	nDPC.DefaultOptionsID, nDPC.DefaultCoverageLevelsID, nDPC.DefaultCoverageAmount, 
						nP.eeProductTypeID, nP.RoundingCostRuleID, nP.SalaryTypesID, nP.TaxBasis, nP.ProductPlanStartDate 
					FROM	NextYearProducts nP 
						INNER JOIN NextYearDefaultProductCoverage nDPC ON nP.ProductsID =nDPC.ProductsID AND nP.EmployersID = nDPC.EmployersID
					WHERE 	nP.EmployersID = @EmployersID AND nP.Productsid = @ProductsID

				open NYDPC
				If @Debug = 1
					Select '2.Row Count from NextYearDefaultProductCoverage:', @@Cursor_Rows

				fetch next from NYDPC into @DefaultOptionID, @DefaultCoverageID, @DefaultCoverageAmount, 
					@eeProductTypeID, @RoundingCostRuleID, @SalaryTypesID, @TaxBasis, @NextYearPlanStartDate
    
				While(@@fetch_status=0)
				begin
					--Take One Person at a Time
					set @cmd = ''
					set @cmd = 'Declare  AutoNYPerson_cx cursor for '
					set @cmd = @cmd + 
						'SELECT	DISTINCT P.personsid, P.eeClassID, P.DateofBirth, P.HireDate, NYPC.NbofPayChecks 
						FROM 	NextYearClassesOptions NYCO 
							INNER JOIN NextYearProducts NYP ON NYP.Productsid = NYCO.Productsid AND NYP.Employersid = NYCO.Employersid
							INNER JOIN Persons P ON P.eeClassid = NYCO.eeClassid
							INNER JOIN NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
							INNER JOIN NextYearPayCycle NYPC ON NYPC.PayCycleID = NYS.PayCycleID
							INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID AND EPS.EmployersID = P.EmployersID 
						WHERE 	P.EmployersID = ' + ltrim(@EmployersID) + ' AND P.EmployersLocationID =' + ltrim(@EmployersLocationID) + ' AND P.eeClassID =' + ltrim(@eeClassID) + '
							AND NYCO.productsid =' + ltrim(@ProductsID) + ' AND NYCO.OptionsID = ' + ltrim(@DefaultOptionID) + ' 
							AND NYCO.eeClassID = '+ ltrim(@eeClassID) +' AND NYCO.employersid =' + ltrim(@EmployersID) + '
							AND (EPS.ReceiveDefaultFlag = 1) 
							AND (P.PersonsID not in (SELECT PersonsID FROM NextYearPersonCoverage 
										WHERE EmployersID =' + ltrim(@EmployersID) + ' AND ProductsID =' + ltrim(@ProductsID) + '))
							AND (P.PersonsID not in (SELECT PersonsID FROM PersonCoverage 
										WHERE EmployersID =' + ltrim(@EmployersID) + ' AND ProductsID =' + ltrim(@ProductsID) + ')) 
							AND (P.PersonsID not in (SELECT PersonsID FROM AppPersonCoverage 
										WHERE EmployersID =' + ltrim(@EmployersID) + ' AND ProductsID =' + ltrim(@ProductsID) + '))'
						If @IsAutomatic = 0
							set @cmd = @cmd + ' AND datediff(day,"'+ltrim(convert(varchar(10),@OEEndDate,101))+'",getdate()) > 0'

					if @Debug = 1
						print @cmd
					exec(@cmd)
	
					Open AutoNYPerson_cx
					If @Debug = 1
						Select '3.Number of Persons who does not have any coverages for this product:', @@Cursor_Rows

					fetch  next from AutoNYPerson_cx into @personsID, @eeClassid, @DateofBirth, @HireDate, @NbOfPayChecks	

					while (@@Fetch_status = 0)
					begin
						If @Debug = 1
							select '4.PersonsID:',@PersonsID,'--ProductsID:',@ProductsID,'--DOB:',@DateofBirth,'--Hire Date:',@HireDate

						set @ProdElg = 0
						select @CurDt = getdate()
						exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, 2, @CurDt, 1, @ProdElg OUTPUT
						If @Debug = 1
							Select '5.Product Eligible:',@ProdElg

						-- check for new hire: if new hire, don't assign with AE event, next job NYNH Defaults will assgin with New hire eventID
						select @GracePeriod = GracePeriod from EmployersEvents where EmployersID = @EmployersID and eeEventsID = 1  
						If datediff(day, @OEBeginDate, dateadd(day,@GracePeriod,@HireDate)) > 0 
							set @ProdElg = 0

						If @Debug = 1
							Select '5a.Product Eligible (old hire: eligible, new hire not eligible in AE event):',@ProdElg 

						If (@ProdElg = 1)
						begin
							if (Select count(*) from NextYearClassesOptions where OptionsID = @DefaultOptionID and eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID) > 0 
							Begin
								set @NYOptionEligible = 0
								exec dbo.stp_CheckNYOptionEligible @DefaultOptionID, @PersonsID, @EmployersID, 1, @NYOptionEligible OUTPUT
								If @Debug = 1
									Select '6.Option Eligibile:', @NYOptionEligible

								If (@NYOptionEligible = 1)
								begin
									set @IsOptnEligable = 0
									exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @DefaultOptionID, 0, @IsOptnEligable OUTPUT
									If @Debug = 1
										Select '7.Option Salary Range Eligible:', @IsOptnEligable
								end
							End
							else
							begin
								set @NYOptionEligible = 0
								set @IsOptnEligable = 0
							end
						end

						If (@ProdElg = 1) and (@NYOptionEligible = 1) and (@IsOptnEligable = 1)
						begin
							-- Calculate Effective Date
							exec stp_GetNextYearEffectiveDate @PersonsID, @EmployersID, @ProductsID,2, @CurDt, NULL, @EffDate OUTPUT
							Set @EffDate = cast(@EffDate as SmallDateTime)
							If @Debug = 1
								Select '8.Effective Date:', @EffDate, '@NextYearPlanStartDate:', @NextYearPlanStartDate

							set @OptionDatesEligible = 0
							exec stp_CheckOptionStartTerminationRangeEligable @EmployersID, @ProductsID, @DefaultOptionID, @datEffDate, 0, @OptionDatesEligible output
							If @Debug = 1
								select '9a.@OptionDatesEligible', @OptionDatesEligible
						   	If (@OptionDatesEligible = 1)
							begin

							If datediff(dd,@NextYearPlanStartDate,@EffDate) > = 0
							begin
								set @NextYearCoverageBeginDate = @EffDate
								set @NextYearCoverageChangeDate  =  @EffDate
							end
							else
							begin
								set @NextYearCoverageBeginDate = @NextYearPlanStartDate
								set @NextYearCoverageChangeDate = @NextYearPlanStartDate
							end			

							exec util_DetermineNewPersonsCoverageID @ID output
							If @Debug = 1
								Select '9.New Person Coverage ID:', @ID

								Select @CurrPayCost=0, @CurrMonCost=0, @CurrPremium=0, @Rate=0, @Age=0, @AgeCost=0, @NewVolume=0, @FormulavaluesID=0, @RatePer = 0, @LevelString = ''

								if (@DefaultCoverageAmount > 0) -- do not calculate volume
								begin
									exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @DefaultOptionID, 1, @CoverageChangeDate, 
									@CoverageBeginDate, 1, @DefaultCoverageID, 1, @DefaultCoverageAmount, @CurrPayCost OUTPUT, 
									@CurrMonCost OUTPUT, @CurrPremium OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, 
									@EOIFlag OUTPUT, @LevelString,@VolumeAge output, @OriginalVolume output
								end
								else  -- calculate volume
								begin 
									exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @DefaultOptionID, 1, @CoverageChangeDate, 
									@CoverageBeginDate, 1, @DefaultCoverageID, 0, 0, @CurrPayCost OUTPUT, 
									@CurrMonCost OUTPUT, @CurrPremium OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, 
									@EOIFlag OUTPUT, @LevelString, @VolumeAge output, @OriginalVolume output
								end

								set @CurrMonCost = isnull(@CurrMonCost,0)
								set @CurrPayCost = isnull(@CurrPayCost,0)
								set @CurrPremium = isnull(@CurrPremium,0)

								if (@TaxBasis in (0,2)) -- Post Tax
								begin
									set @MonthlyCostPost = @CurrMonCost
									set @PayPeriodCostPost = @CurrPayCost
									set @MonthlyCostPre = 0
									set @PayPeriodCostPre = 0
								end
								else if (@TaxBasis = 1) -- Pre Tax
								begin
									set @MonthlyCostPost = 0
									set @PayPeriodCostPost = 0
									set @MonthlyCostPre = @CurrMonCost
									set @PayPeriodCostPre = @CurrPayCost
								end
								else if (@TaxBasis = 3) -- N/A
								begin
									set @MonthlyCostPost = 0
									set @PayPeriodCostPost = 0
									set @MonthlyCostPre = 0
									set @PayPeriodCostPre = 0
								end

								if (@eeCoverageLevelsID is null or @eeCoverageLevelsID < 1 )
									set @eeCoverageLevelsID = 0
								if (@DefaultCoverageID is null or @DefaultCoverageID < 1)
									set @DefaultCoverageID = 0

								if @eeProductTypeID in (3,4,5)
									begin
										if @VolumeAge is null OR @VolumeAge = 0
											begin
												Set @OriginalVolume = null
												Set @VolumeAge = 0
											end
									end
								else
									begin
										Set @OriginalVolume = null
										Set @VolumeAge = 0
									end
									
								If @Debug = 1
									Select '10.New Person Coverage Record will be inserted into NextYearPersonCoverage Table when @Debug value = 0'
								Else
								begin
									if not exists (select * from #Tmp_AEDefAllocCredits Where PersonsID = @PersonsID and EmployersID = @EmployersID)
										Insert into #Tmp_AEDefAllocCredits (PersonsID,EmployersID) VALUES (@PersonsID,@EmployersID)
								
									--Select 'before insert:- PersonsID:', @PersonsID, '--ProductsID:', @ProductsID, '--@DefaultOptionID', @DefaultOptionID, '--EmployersID:', @EmployersID, '--DefCovID:', @DefaultCoverageID
									Insert into NextYearPersonCoverage(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
									CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate,
									ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate,  
									PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount,
									MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, Rate, RatePer, 
									TaxFlag, BillingCode, ConfirmationFlag,ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,
									VolumeAge,OriginalVolume)

									Values (@ID, @PersonsID, @ProductsID, @DefaultOptionID, @EmployersID, @DefaultCoverageID,
									@NextYearCoverageBeginDate, @NextYearCoverageChangeDate, @nullstr, @EffDate, @EffDate, @nullstr,
									@nullstr, @EffDate, @nullstr, 13, 2, @CurDt,
									@nullstr, @nullstr, 0, 0, getdate(), rtrim(@PayPeriodCostPre), rtrim(@PayPeriodCostPost), 0,
									rtrim(@MonthlyCostPre), rtrim(@MonthlyCostPost), rtrim(@CurrPremium), rtrim(@NewVolume), rtrim(@Rate), rtrim(@RatePer), 
									@TaxBasis, @nullstr, 0, @nullstr, @nullstr, @nullstr, @nullstr, -5,@VolumeAge,@OriginalVolume)
								--return
								end
	                 
	        	 				       select @CurrPayCost = 0, @CurrMonCost = 0, @CurrPremium= 0, @Rate = 0, @Age = 0, @AgeCost = 0, @NewVolume = 0, 
								@FormulavaluesID = 0, @ID = 0, @MonthlyCostPost = 0, @PayPeriodCostPost = 0, @MonthlyCostPre = 0, @PayPeriodCostPre = 0
						   end -- End of Option Dates Eligible validity
						end -- End of Product,Option,SalaryRange Eligibility Check
					fetch  next from AutoNYPerson_cx into @personsID, @eeClassid , @DateofBirth, @HireDate, @NbofPayChecks	      -- Dateofbirth added 12/15/00
					end -- End of NYDefaultProductCoverage row
		
					Close AutoNYPerson_cx
					Deallocate AutoNYPerson_cx

				fetch next from NYDPC into @DefaultOptionID, @DefaultCoverageID, @DefaultCoverageAmount, 
				@eeProductTypeID, @RoundingCostRuleID, @SalaryTypesID, @TaxBasis, @NextYearPlanStartDate
				end -- End of DefaultProductCoverage

				Close NYDPC
				Deallocate NYDPC
			End -- End of Product count
		Fetch Next from Products_Cx into @ProductsID, @IsAutomatic
		End -- End of One Product

		Close Products_Cx
		Deallocate Products_Cx
	
fetch next from NewHireNYAutoEmp_Cx into @OESchedulesID, @EmployersID, @eeClassID, @EmployersLocationID, @OEBeginDate, @OEEndDate 

end

Close NewHireNYAutoEmp_Cx
Deallocate NewHireNYAutoEmp_Cx

-- Flex Credit ProcessingStart
	Select @RecordCount  = count(*) from #Tmp_AEDefAllocCredits
	
	if @RecordCount > 0
		BEGIN
			Set @j = 1
			While @j <= @RecordCount
				BEGIN
					Select @PersonsID = PersonsID, @EmployersID = EmployersID from #Tmp_AEDefAllocCredits Where ProcessOrder = @j
					
					if exists ( Select * from NextYearProducts p INNER JOIN Employers e ON p.EmployersID = e.EmployersID Where 
						e.FlexCreditUsageFlag in (2,3) and (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) and e.EmployersID = @EmployersID
						and e.FlexUpdateFlag >0 and e.FlexSysProcessFlag = 2)
						Exec stp_RebalanceCredits  0,1,@EmployersID,@PersonsID
					Set @j = @j + 1
				END
		END
	drop table #Tmp_AEDefAllocCredits
-- Flex Credit Processing End

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

