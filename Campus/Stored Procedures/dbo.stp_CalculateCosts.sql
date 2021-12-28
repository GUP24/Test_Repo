

/********************************************************************************
FOR:		Calculate Premium, Pay Period cost, Monthly Cost , Rate and Rate 
		Per for Products and Options
CAMPUS VERSION: 4.5
DATE CREATED:	01/1/2000
AUTHOR: 	Pradeep Kumar
USED AT		Used in Other Store Procedure and COM Objects
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
01/07/2002	Pradeep			Change Float to decimal
********************************************************************************/
CREATE PROCEDURE stage.stp_CalculateCosts
(
@PersonsID int,
@EmployersID int,
@ProductsID int,
@OptionsID int,
@EventsID int,
@EventDate smallDatetime,
@EffDate smallDatetime,
@NextYearFlag int,
@CoverageLevelsID int,
@CalculateVolFlag int,	-- <4 normal  processing = 4 -- automated recalc for already reduced volume 5-- scheduled reduction job
@GivenVolume Decimal(18,8),
@CurrPayCost Decimal(18,8) OUTPUT,
@CurrMonCost Decimal(18,8) OUTPUT,
@CurrPremium Decimal(18,8) OUTPUT,
@Rate Decimal(18,4) OUTPUT,
@RatePer Decimal(18,4) OUTPUT,
@NewVolume decimal(18,4) OUTPUT,
@EOIFlag int OutPut,
@LevelString varchar(100) = '',
@VolAge int  = 0 output,
@OriginalVolume decimal(18,8) = null  Output
)

AS
--=============== Verified for Campus 4.5 -- Logic OK -- PK =====================
/********************************************************************************
FOR:		CalculateCosts
CAMPUS VERSION: 4.5
DATE CREATED:	[06/01/2000]
AUTHOR: 	[Pradeep Kumar]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/05/01	pkumar		--
06/05/02	sdarisipudi	Procedure Encrypted
02/26/2004	yogesh		added two different variables, one for Age for Cost Calculations and the other for 
						Age for VolumeCalculations.
04/20/2004	yogesh		modified the VolumeAge logic .						
06/10/2004	yogesh		if volume reduction due to age is taking place then the cost should also be calculated
							for the same age, do not use the "age as of" for cost --TD954
04/03/2008	Leland		Modified 2 queries to correctly determine the need to calc the age.
********************************************************************************/
--select @PersonsID, @EmployersID , @ProductsID ,@OptionsID ,@EventsID ,@EventDate ,@EffDate ,@NextYearFlag ,@CoverageLevelsID ,@CalculateVolFlag ,@GivenVolume 

/*
@NextYearFlag 
	0 - Calculate this year Cost
	1- Calculate NextYear Cost
@CalculateVolFlag
	0 - Calculate Volume
	1 - Do not calculate Volume use @Given Volume
@EOIFlag
	0 - EOI Does not require
	1 - EOI Required
*/

Set nocount on
declare @eeProductTypeID int,
        @FormulaValuesID int,
        @AnnualFactor decimal(18,8),
        @EmployeeCost decimal(18,8),
        @Premium decimal(18,8),
        @NbOfPayChecks int,
        @CurrentYearPlanStartDate smalldatetime,
        @Age int,
        @AgeCost decimal(18,8),
        @CostAgeReduceRuleID int,
        @SegmentedCoverageAmountFlag int,
        @SegmentedCoverageAmountRuleID int,
        @RoundingCostRuleID int,
        @SalaryMultiple decimal(18,8),
        @SegCovAmount decimal(18,8), 
        @CostAgeCoverageReduceRuleID int,
        @VolLeft decimal(18,8),
        @ProcessVolume decimal(18,8),
        @TempPayCost decimal(18,8),
        @TempMonCost decimal(18,8),
        @TempPremium decimal(18,8),
        @TempRate decimal(18,8), 
        @BaseDateID int, 
        @OptOutFlag int,
        @CreditCostFlag int,
        @SegSalMultiple int,
        @SegSalary decimal(18,8),
        @SalType int, 
        @RoundSalID int, 
        @RoundVolID int,
        @SalVolume decimal(18,8),
        @CalSalaryValue decimal(18,8), 
        @C1 int,
        @C2 int

Declare @VolumeAge int, @CostAge int

Set @VolumeAge = 0
Set @CostAge = 0
Set @OriginalVolume = 0
select @CurrPayCost = 0, @CurrMonCost = 0, @CurrPremium = 0, @Rate = 0
select @TempPayCost = 0, @TempMonCost = 0, @TempPremium = 0, @TempRate = 0, @Age = 0

--Select '@NextYearFlag ', @NextYearFlag 
if @NextYearFlag = 0    -- use this years values
        	begin
		-- Changed to take Salary from Persons Table by PK ob 11/02/2001
		-- Changed to take Salary from PersonSalaryValue Table by SD on 06/05/02
    		select @NbOfPayChecks = pc.NbOfPayChecks from Persons p, PayCycle pc, PersonSalaryValue ps 
			where p.PersonsID = @PersonsID and p.PersonsID = ps.PersonsID and p.PayCycleID = pc.PayCycleID 
			and pc.EmployersID = @EmployersID

            		select @eeProductTypeID=p.eeProductTypeID, @RoundingCostRuleID=p.RoundingCostRuleID, @CurrentYearPlanStartDate = ProductPlanStartDate, 
                	@BaseDateID=BaseDateForCostAgeCalculationID, @SalType = p.SalaryTypesID, @RoundSalID = p.RoundingSalaryRuleID, @RoundVolID = p.RoundingVolumeRuleID 
            		from Products p where p.ProductsID = @ProductsID

            		select @CostAgeReduceRuleID=o.CostAgeReduceRuleID, @SegmentedCoverageAmountFlag=o.SegmentedCoverageAmountFlag, 
                	@SalaryMultiple = o.SalaryMultiple, @SegmentedCoverageAmountRuleID=o.SegmentedCoverageAmountRuleID,
                	@OptOutFlag = o.OptOutFlag, @CreditCostFlag = o.CreditCostFlag
            		from Options o where o.OptionsID = @OptionsID

		Select @C1 = count(*) from Options o Left Outer join SegmentedCOverageAmount s on o.SegmentedCoverageAmountRuleID = 
		s.SegmentedCoverageAmountID  where ((o.SegmentedCoverageAmountFlag = 1 and  s.CostAgeCoverageReduceRuleID > 0) or 
		(o.CostAgeReduceRuleID > 0) or (o.ageReduceRuleID > 0)) and o.OptionsID = @OptionsID
		If @C1 > 0 
			Begin
			
				exec Util_AgeCalculate @EmployersID , @PersonsID , @ProductsID , @OptionsID , @EventDate , @EffDate , @NextYearFlag ,1, @VolumeAge  output 
				
				exec Util_AgeCalculate @EmployersID , @PersonsID , @ProductsID , @OptionsID , @EventDate , @EffDate , @NextYearFlag ,0, @CostAge  output 
			--Select 'Age', @Age
			End
        	end
else    -- use next year tables
        	begin
		--Select '12'
		-- Changed to take Salary from NextYearSalaries Table for OE by PK ob 11/02/2001
    		select @NbOfPayChecks = pc.NbOfPayChecks from Persons p, NextYearPayCycle pc, NextYearSalaries ns where p.PersonsID = @PersonsID
    		and ns.PayCycleID = pc.PayCycleID and p.Personsid = ns.Personsid and pc.EmployersID = @EmployersID

            		select @eeProductTypeID=p.eeProductTypeID, @RoundingCostRuleID=p.RoundingCostRuleID, @CurrentYearPlanStartDate = ProductPlanStartDate,  
                	@BaseDateID=BaseDateForCostAgeCalculationID, @SalType = p.SalaryTypesID, @RoundSalID = p.RoundingSalaryRuleID, @RoundVolID = p.RoundingVolumeRuleID
            		from NextYearProducts p where p.ProductsID = @ProductsID

            		select @CostAgeReduceRuleID=o.CostAgeReduceRuleID, @SegmentedCoverageAmountFlag=o.SegmentedCoverageAmountFlag, 
                	@SalaryMultiple = o.SalaryMultiple, @SegmentedCoverageAmountRuleID=o.SegmentedCoverageAmountRuleID, 
                	@OptOutFlag = o.OptOutFlag, @CreditCostFlag = o.CreditCostFlag
            		from NextYearOptions o where o.OptionsID = @OptionsID


		--Select 'OPT', @OptionsID
		Select @C2 = count(*) from NextYearOptions o Left Outer join NextYearSegmentedCOverageAmount s on o.SegmentedCoverageAmountRuleID = 
		s.SegmentedCoverageAmountID  where ((o.SegmentedCoverageAmountFlag = 1 and  s.CostAgeCoverageReduceRuleID > 0) or 
		(o.CostAgeReduceRuleID > 0) or (o.ageReduceRuleID > 0)) and o.OptionsID = @OptionsID
		--Select '@C2', @C2
		If @C2 > 0 
			Begin
				exec Util_AgeCalculate @EmployersID , @PersonsID , @ProductsID , @OptionsID , @EventDate , @EffDate , @NextYearFlag ,1, @VolumeAge  output 
				
				exec Util_AgeCalculate @EmployersID , @PersonsID , @ProductsID , @OptionsID , @EventDate , @EffDate , @NextYearFlag ,0, @CostAge  output 

			--Select 'Age', @Age
			End
    	end
-- Initialize the value
set @CurrPayCost = 0
set @CurrMonCost = 0
set @CurrPremium = 0
set @Rate = 0
set @RatePer = 0
set @NewVolume = 0
set @EOIFlag = 0	


if @OptOutFlag = 1 and @CreditCostFlag = 0
    	begin
		if @NextYearFlag = 0
			BEGIN
				if @eeProductTypeID in (3,4,5) and @VolumeAge > 0 
					BEGIN
						if exists	(Select  e.EmployersID from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
								INNER JOIN Products pr ON e.EmployersID = p.EmployersID INNER JOIN Options o ON pr.ProductsID = o.ProductsID
								INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
								INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
								INNER JOIN EmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
								Where pr.AgeReductionTimingFlag in (1,3) and pr.ProductsID = @ProductsID and p.PersonsID = @PersonsID and o.OptionsID = @OptionsID
								and e.EmployersID = @EmployersID and apc.AgeCalculationFlag  = 1 and
								((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
								Age <= (@VolumeAge - 1) Order by Age Desc),0)
								!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
								OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0))
							Set @VolAge = @VolumeAge
					END
			END
		Else
			BEGIN
				if @eeProductTypeID in (3,4,5) and @VolumeAge > 0 
					BEGIN
						if exists	(Select  e.EmployersID from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
								INNER JOIN NextYearProducts pr ON e.EmployersID = p.EmployersID INNER JOIN NextYearOptions o ON pr.ProductsID = o.ProductsID
								INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
								INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
								INNER JOIN NextYearEmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
								Where pr.AgeReductionTimingFlag in (1,2) and pr.ProductsID = @ProductsID and p.PersonsID = @PersonsID and o.OptionsID = @OptionsID
								and e.EmployersID = @EmployersID and apc.AgeCalculationFlag =1 and
								((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
								Age <= (@VolumeAge - 1) Order by Age Desc),0)
								!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
								OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0))
							Set @VolAge = @VolumeAge
					END
			END
		IF @VolAge is NULL
			Set @VolAge = 0
        		-- we don't want to calculate, just return everything as 0
        		return
    	end

if @OptOutFlag = 1 and @CreditCostFlag = 1 
    	begin
        		if @CoverageLevelsID is null
            			select @CoverageLevelsID = 0
    	end
if @NextYearFlag = 0    -- use this years values
        	begin
		--	*******************Calculate Cost  
    	    	exec stp_CostCalculation @Productsid, @OptionsID, @CoverageLevelsID, @personsID, @EmployersID, @FormulaValuesID OUTPUT, @LevelString
	--	select 'FV', @FormulaValuesID
		-- 	*******************Calculate Premium, PayPeriodCost MonthlyCost,Rate  
		if @FormulaValuesID > 0 
    	    		select @premium = Premium, @AnnualFactor = AnnualFactor, @EmployeeCost = EmployeeCost, @RatePer = RatePer  
	    		from FormulavaluesCosts  where FormulavaluesID = @FormulaValuesID
		Else
			Begin
				Set @premium = 0
				Set @AnnualFactor  = 0
				Set @EmployeeCost  = 0
				Set @RatePer  = 0
			End
--   	    	select 'P', @premium , 'AF' , @AnnualFactor , 'EC', @EmployeeCost , 'RP', @RatePer  , 'FORMulID', @FormulaValuesID 

			-- Process to decide whether Reduced State is present
			if @eeProductTypeID in (3,4,5) and @VolumeAge > 0 
				BEGIN
					if exists	(Select  e.EmployersID from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
							INNER JOIN Products pr ON e.EmployersID = p.EmployersID INNER JOIN Options o ON pr.ProductsID = o.ProductsID
							INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
							INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
							INNER JOIN EmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
							Where pr.AgeReductionTimingFlag in (1,3) and pr.ProductsID = @ProductsID and p.PersonsID = @PersonsID and o.OptionsID = @OptionsID
							and e.EmployersID = @EmployersID and apc.AgeCalculationFlag  = 1 and
							((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
							Age <= (@VolumeAge - 1) Order by Age Desc),0)
							!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
							OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0))
					Set @VolAge = @VolumeAge
				Else
					Set @VolAge = null
				END

			-- End Process
        	end
else    -- use next year tables
        	begin
		--	*******************Calculate Cost  
	    	exec stp_NextYearCostCalculation @Productsid, @OptionsID, @CoverageLevelsID, @personsID, @EmployersID, @FormulaValuesID OUTPUT, @LevelString
		--select 'FV', @FormulaValuesID
		-- 	*******************Calculate Premium, PayPeriodCost MonthlyCost,Rate  
		if @FormulaValuesID > 0 
	    	    	select @premium = Premium, @AnnualFactor = AnnualFactor, @EmployeeCost = EmployeeCost, @RatePer = RatePer  
		    	from NextYearFormulaValCosts  where FormulavaluesID = @FormulaValuesID
		Else
			Begin
				Set @premium = 0
				Set @AnnualFactor  = 0
				Set @EmployeeCost  = 0
				Set @RatePer  = 0
			End
    	    	--select 'P', @premium , 'AF' , @AnnualFactor , 'EC', @EmployeeCost , 'RP', @RatePer  , 'FORMulID', @FormulaValuesID 
    	    	
			-- Process to decide whether Reduced State is present
			if @eeProductTypeID in (3,4,5) and @VolumeAge > 0 
				BEGIN
					if exists	(Select  e.EmployersID from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
							INNER JOIN NextYearProducts pr ON e.EmployersID = p.EmployersID INNER JOIN NextYearOptions o ON pr.ProductsID = o.ProductsID
							INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
							INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
							INNER JOIN NextYearEmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
							Where pr.AgeReductionTimingFlag in (1,2) and pr.ProductsID = @ProductsID and p.PersonsID = @PersonsID and o.OptionsID = @OptionsID
							and e.EmployersID = @EmployersID and apc.AgeCalculationFlag =1 and
							((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
							Age <= (@VolumeAge - 1) Order by Age Desc),0)
							!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
							OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0))
					Set @VolAge = @VolumeAge
				END
			-- End Process
    	    	
        	end
        	

if (@eeProductTypeID = 1)
    	begin
	If @FormulaValuesID <> 0 and  @FormulaValuesID is Not null
		Begin
		set @CurrPayCost = (@AnnualFactor * @EmployeeCost)/@NbofPayChecks
		set @CurrMonCost = (@AnnualFactor * @EmployeeCost)/12
		set @CurrPremium = (@AnnualFactor * @Premium) /12
		set @Rate = (@AnnualFactor * @Premium) /12
		if (@CostAgeReduceRuleID is not null) and (@CostAgeReduceRuleID > 0)
	    		begin
			exec stp_CalculateAgeCost @CostAgeReduceRuleID,@CostAge,0,@EmployersID, 1,@AgeCost output
			If @AgeCost > 0 
				Begin
				set @CurrPayCost = @CurrPayCost * @AgeCost		
				set @CurrMonCost = @CurrMonCost * @AgeCost
				set @CurrPremium = @CurrPremium * @AgeCost
				set @Rate = @Rate * @AgeCost
				End
	    		end
		if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
	    		begin
			exec stp_RoundingValue @CurrPayCost, @RoundingCostRuleID, @CurrPayCost output
			exec stp_RoundingValue @CurrMonCost, @RoundingCostRuleID, @CurrMonCost output
			exec stp_RoundingValue @CurrPremium, @RoundingCostRuleID, @CurrPremium output
	    		end
		else
	    		begin
			set @CurrPayCost = round(@CurrPayCost,2)
			set @CurrMonCost = round(@CurrMonCost,2)
			set @CurrPremium = round(@CurrPremium,2)
	    		end
		End
    	end
else if (@eeProductTypeID = 2)
    	begin
	if @FormulaValuesID <> 0 and @FormulaValuesID is Not null
		Begin
		set @CurrPayCost = (@AnnualFactor * @EmployeeCost)/@NbofPayChecks
		set @CurrMonCost = (@AnnualFactor * @EmployeeCost)/12
		set @CurrPremium = (@AnnualFactor * @Premium) /12
		set @Rate = (@AnnualFactor * @Premium) /12
		if (@CostAgeReduceRuleID  is not null) and (@CostAgeReduceRuleID>0)
	    		begin
			exec stp_CalculateAgeCost @CostAgeReduceRuleID, @CostAge, 0, @EmployersID, 1, @AgeCost output
			If @AgeCost > 0 
				Begin
       				set @CurrPayCost = @CurrPayCost * @AgeCost		
       				set @CurrMonCost = @CurrMonCost * @AgeCost
				set @CurrPremium = @CurrPremium * @AgeCost
				set @Rate = @Rate * @AgeCost
				End
	    		end
		if (@RoundingCostRuleID is not null) and  (@RoundingCostRuleID > 0)
	    		begin
			exec stp_RoundingValue @CurrPayCost,@RoundingCostRuleID, @CurrPayCost output
			exec stp_RoundingValue @CurrMonCost,@RoundingCostRuleID, @CurrMonCost output
			exec stp_RoundingValue @CurrPremium,@RoundingCostRuleID, @CurrPremium output
	    		end
		else
	    		begin
			set @CurrPayCost = round(@CurrPayCost,2)
			set @CurrMonCost = round(@CurrMonCost,2)
			set @CurrPremium = round(@CurrPremium,2)
	    		end
		End
    	end
else if (@eeProductTypeID = 3) or (@eeProductTypeID = 5)
    	begin
	--select 'NYF', @NextYearFlag
	if @CalculateVolFlag < 4
		BEGIN
			if @NextYearFlag = 0
				Begin
				--select '1'
				exec Stp_CalculateNewVolume @EmployersID ,@ProductsID ,@PersonsID ,@OptionsID, @CoverageLevelsID,  @EventsID, @VolumeAge, @CalculateVolFlag, 
					@GivenVolume,  @NewVolume output, @EOIFlag output,@OriginalVolume Output
				end
			else
				Begin
				exec Stp_CalculateOEVolume @EmployersID ,@ProductsID ,@PersonsID ,@OptionsID , @CoverageLevelsID, @EventsID, @VolumeAge, @CalculateVolFlag, 
					@GivenVolume, @NewVolume output, @EOIFlag output,@OriginalVolume Output
				End
			
			If @VolAge > 0 and @OriginalVolume > 0
				Set @CostAge = @VolAge -- Cost age should be same as volume age for age reduction 
		END
	Else if @CalculateVolFlag in (4,5)
		BEGIN
			Set @NewVolume = @GivenVolume
			Set @EOIFlag = 0
			Set @OriginalVolume = 0
			If @VolAge > 0 and @CalculateVolFlag = 5
				Set @CostAge = @VolAge -- Cost age should be same as volume age for age reduction 
		END
--	Select 'Vol', @NewVolume , 'EOI', @EOIFlag ,'@Age',@Age
	If @FormulaValuesID <> 0 and @FormulaValuesID is Not null
		Begin
        	if @SegmentedCoverageAmountFlag=0
        		begin
--			Select 'No'
			if @RatePer > 0 
				Begin
				-- Age Reduction Code End		 	
				--select @CurrPayCost,@AnnualFactor,@NewVolume ,@RatePer, @EmployeeCost, @NbofPayChecks
	       			set @CurrPayCost = (@AnnualFactor  * (@NewVolume *((1/@RatePer) * @EmployeeCost) ) ) / @NbofPayChecks
				--select @CurrPayCost
        			set @CurrMonCost = (@AnnualFactor * (@NewVolume *((1/@RatePer) * @EmployeeCost) ) ) / 12    
	       			set @CurrPremium = (@AnnualFactor * (@NewVolume * ((1/@RatePer) * @Premium)))/12
        			set @Rate = (@AnnualFactor *@Premium)/12
				End
        		if (@CostAgeReduceRuleID is not null) and (@CostAgeReduceRuleID > 0)
				begin
        			exec stp_CalculateAgeCost @CostAgeReduceRuleID,@CostAge,0,@EmployersID, 1,@AgeCost output
	        		set @CurrPayCost = @CurrPayCost * @AgeCost		
				set @CurrMonCost = @CurrMonCost * @AgeCost
	        		set @CurrPremium = @CurrPremium * @AgeCost
				set @Rate = @Rate * @AgeCost
	        		end
        		if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
	        		begin
				exec stp_RoundingValue @CurrPayCost,@RoundingCostRuleID, @CurrPayCost output
        			exec stp_RoundingValue @CurrMonCost,@RoundingCostRuleID, @CurrMonCost output
	        		exec stp_RoundingValue @CurrPremium,@RoundingCostRuleID, @CurrPremium output
        	    		end
	        	else
        			begin
	        		set @CurrPayCost = round(@CurrPayCost,2)
				set @CurrMonCost = round(@CurrMonCost,2)
        			set @CurrPremium = round(@CurrPremium,2)
	        		end
            		end    -- @SegmentedCoverageAmountFlag=0
        	else    --@SegmentedCoverageAmountFlag=1
            		begin
			--Select 'Yes'
              		if @NextYearFlag = 0
                		declare cSegVol cursor for 
	                		select SegmentedCoverageAmount, CostAgeCoverageReduceRuleID, SalaryMultiple
        	        		from SegmentedCoverageAmount  where SegmentedCoverageAmountID = @SegmentedCoverageAmountRuleID
                			order by ProcessOrder
              		else
       				declare cSegVol cursor for 
              				select SegmentedCoverageAmount, CostAgeCoverageReduceRuleID,SalaryMultiple
              				from NextYearSegmentedCoverageAmount where SegmentedCoverageAmountID = @SegmentedCoverageAmountRuleID
               				order by ProcessOrder
      			open cSegVol
       			fetch next from cSegVol into @SegCovAmount, @CostAgeCoverageReduceRuleID, @SegSalMultiple
      			set @VolLeft = @NewVolume
			while @@fetch_status=0
                    		begin
				-- by PK ob 11/02/2001 Take less of 1 * sal and SegCovAmount and round it as sal round and volume round based on products
				--Select 'SegVol', @SegCovAmount, 'CostRedRule', @CostAgeCoverageReduceRuleID, 'SegSalMul', @SegSalMultiple
				if (@SegSalMultiple > 0 )
					begin
					exec dbo.STP_GetSalaryValueBySalaryType @PersonsID, @SalType, @NextYearFlag, @SegSalary output
					if (@RoundSalID is not null)
						begin
						exec Stp_RoundingValue @SegSalary, @RoundSalID, @SegSalary output
						end
		   			else
						set @SegSalary = round(@SegSalary,2)
					set @SalVolume = (@SegSalMultiple * @SegSalary)
					if (@RoundVolID is not null) and (@RoundVolID> 0) 
						begin
							exec Stp_RoundingValue @SalVolume, @RoundVolID, @SalVolume output
						end
					else
						begin
							set @SalVolume = round(@SalVolume,2)
						end
					end
				else
					begin
						set @SalVolume = 0
					end
				--Select 'SalVol',@SalVolume ,'SegVol', @SegCovAmount 
				if @SalVolume < @SegCovAmount 
					begin
			 			set @SegCovAmount = @SalVolume
					end
				--Select 'New Seg Vol', @SegCovAmount 
                        	if @SegCovAmount > 0
                            		begin
					--Select 'Vol Left', @VolLeft
                                	if @VolLeft >= @SegCovAmount
                                    		begin
                                        	set @VolLeft = @VolLeft - @SegCovAmount
						set @ProcessVolume = @SegCovAmount
						end
                                	else
                                    		begin
                                        	set @ProcessVolume = @VolLeft
            	set @VolLeft = 0
                                    		end
                            		end
                        	else    -- @segcovamount = 0
                            		begin
                                	set @ProcessVolume = @VolLeft
                                	set @VolLeft = 0
                            		end
				--Select 'Process Volume', @ProcessVolume
		                set @TempPayCost = (@AnnualFactor  * (@ProcessVolume *((1/@RatePer) * @EmployeeCost) ) ) / @NbofPayChecks
        		        set @TempMonCost = (@AnnualFactor * (@ProcessVolume *((1/@RatePer) * @EmployeeCost) ) ) / 12    
		                set @TempPremium = (@AnnualFactor * (@ProcessVolume * ((1/@RatePer) * @Premium)))/12
                		set @TempRate = (@AnnualFactor * @Premium)/12
                		if (@CostAgeCoverageReduceRuleID is not null) and (@CostAgeCoverageReduceRuleID > 0)
	                    		begin
					--Select '1'
                			exec stp_CalculateAgeCost @CostAgeCoverageReduceRuleID, @CostAge, 0, @EmployersID, 1, @AgeCost output
					--Select 'Age' ,@Age, 'AgeCost', @AgeCost
					set @TempPayCost = @TempPayCost * @AgeCost		
        			        set @TempMonCost = @TempMonCost * @AgeCost
	        	        	set @TempPremium = @TempPremium * @AgeCost
		        	        set @TempRate = @TempRate * @AgeCost
	                    		end
        	        	if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID  > 0)
        	            		begin
	        	        	exec stp_RoundingValue @TempPayCost, @RoundingCostRuleID, @TempPayCost output
        	        		exec stp_RoundingValue @TempMonCost, @RoundingCostRuleID, @TempMonCost output
	        	        	exec stp_RoundingValue @TempPremium, @RoundingCostRuleID, @TempPremium output
                	    		end
	                	else
        	            		begin
	        	        	set @TempPayCost = round(@TempPayCost,2)
        		        	set @TempMonCost = round(@TempMonCost,2)
                			set @TempPremium = round(@TempPremium,2)
	                    		end
                        	-- Add TempCalculatedCosts to the RunningTotals
				--Select @TempPayCost 
        		        --Select @TempMonCost
                		--Select @TempPremium 
				set @CurrPayCost = @CurrPayCost + @TempPayCost
                        	set @CurrMonCost = @CurrMonCost + @TempMonCost
                        	set @CurrPremium = @CurrPremium + @TempPremium
                        	set @Rate = @Rate + @TempRate
                        	--Select '1',@CurrPayCost 
                        	--Select @CurrMonCost 
                        	--Select @CurrPremium 
                        	--Select @Rate 
                        	if @VolLeft > 0
                            		begin
                                	fetch next from cSegVol into @SegCovAmount, @CostAgeCoverageReduceRuleID, @SegSalMultiple
                                	continue
                            		end
                        	else     -- jump out of while    
                            		begin
                                	break
                            		end
                    		end
                	close cSegVol
                	deallocate cSegVol
            		end    --@SegmentedCoverageAmountFlag=1
		End
		
		
    	end
else if (@eeProductTypeID = 4)
    	begin
    		if @CalculateVolFlag < 4
    			BEGIN
				if @NextYearFlag = 0
					exec Stp_CalculateNewVolume @EmployersID ,@ProductsID ,@PersonsID ,@OptionsID, @CoverageLevelsID, @EventsID, @VolumeAge, @CalculateVolFlag, @GivenVolume,  @NewVolume output, @EOIFlag output,@OriginalVolume output
				else
					exec Stp_CalculateOEVolume @EmployersID ,@ProductsID ,@PersonsID ,@OptionsID , @CoverageLevelsID,  @EventsID, @VolumeAge, @CalculateVolFlag, @GivenVolume, @NewVolume output, @EOIFlag output, @OriginalVolume output
					
				If @VolAge > 0 and @OriginalVolume > 0
					Set @CostAge = @VolAge -- Cost age should be same as volume age for age reduction 
			END
		Else if @CalculateVolFlag in (4,5)
			BEGIN
				Set @NewVolume = @GivenVolume
				Set @EOIFlag = 0
				Set @OriginalVolume = 0
				If @VolAge > 0 and @CalculateVolFlag = 5
					Set @CostAge = @VolAge -- Cost age should be same as volume age for age reduction 
			END
	--Select 'NV', @NewVolume
	If @FormulaValuesID <> 0 and @FormulaValuesID is not null
		Begin
        	if @SegmentedCoverageAmountFlag = 0
            		begin
			if @RatePer > 0 
				Begin
		        	set @CurrPayCost = (@AnnualFactor  * (@NewVolume *((1/@RatePer) * @EmployeeCost)))/ @NbofPayChecks
	        		set @CurrMonCost = (@AnnualFactor * (@NewVolume *((1/@RatePer) *  @EmployeeCost)))/12
	        		set @CurrPremium = (@AnnualFactor * (@NewVolume * ( (1/ @RatePer ) * @Premium) ) ) / 12
		        	set @Rate = (@AnnualFactor * @Premium ) / 12
				End
			if (@CostAgeReduceRuleID is not null) and (@CostAgeReduceRuleID > 0)
        	    		begin
		        	exec stp_CalculateAgeCost @CostAgeReduceRuleID, @CostAge, @CoverageLevelsID, @EmployersID, 1, @AgeCost output
				--Select '@AgeCost',@AgeCost
        			set @CurrPayCost = @CurrPayCost * @AgeCost		
				set @CurrMonCost = @CurrMonCost * @AgeCost
				set @CurrPremium = @CurrPremium * @AgeCost
        			set @Rate = @Rate * @AgeCost
        	    		end
	        	if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
        	    		begin
				--Select '3'
	        		exec stp_RoundingValue @CurrPayCost, @RoundingCostRuleID, @CurrPayCost output
		        	exec stp_RoundingValue @CurrMonCost, @RoundingCostRuleID, @CurrMonCost output
        			exec stp_RoundingValue @CurrPremium, @RoundingCostRuleID, @CurrPremium output
	            		end
        		else
	            		begin
				--Select '4'
		        	set @CurrPayCost = round(@CurrPayCost,2)
        			set @CurrMonCost = round(@CurrMonCost,2)
	        		set @CurrPremium = round(@CurrPremium,2)
        	    		end
			--Select '5'
            		end -- @SegmentedCoverageAmountFLag = 0
        	else    -- @segmentedCoverageAmountFlag = 1
            		begin
			--Select 'SegID',@SegmentedCoverageAmountRuleID
              		if @NextYearFlag = 0
                		declare cSegVol cursor for 
                		select SegmentedCoverageAmount, CostAgeCoverageReduceRuleID, SalaryMultiple
                			from SegmentedCoverageAmount
                			where SegmentedCoverageAmountID = @SegmentedCoverageAmountRuleID
                			order by ProcessOrder
              		else
                		declare cSegVol cursor for 
                			select SegmentedCoverageAmount, CostAgeCoverageReduceRuleID, SalaryMultiple
                    			from NextYearSegmentedCoverageAmount
                    			where SegmentedCoverageAmountID = @SegmentedCoverageAmountRuleID
                    			order by ProcessOrder
                	open cSegVol
                	fetch next from cSegVol into @SegCovAmount, @CostAgeCoverageReduceRuleID, @SegSalMultiple
                	set @VolLeft = @NewVolume
                	while @@fetch_status=0
                    		begin
				-- by PK ob 11/02/2001Take less of 1 * sal and SegCovAmount and round it as sal round and volume round based on products
				if (@SegSalMultiple is not null)
					begin
					exec dbo.STP_GetSalaryValueBySalaryType @PersonsID, @SalType, @NextYearFlag, @SegSalary output
					if (@RoundSalID is not null)
						begin
						exec Stp_RoundingValue @SegSalary, @RoundSalID, @SegSalary output
						end
			   		else
						set @SegSalary = round(@SegSalary,2)
					set @SalVolume = (@SegSalMultiple * @SegSalary)
					if (@RoundVolID is not null) and (@RoundVolID > 0)
						begin
						exec Stp_RoundingValue @SalVolume, @RoundVolID, @SalVolume output
						end
					else
						begin
						set @SalVolume = round(@SalVolume,2)
						end
					end
				else
					begin
					set @SalVolume = 0
					end
				--Select 'SalVol',@SalVolume ,'SegVol', @SegCovAmount 
				if @SalVolume < @SegCovAmount 
					begin
			 		set @SegCovAmount = @SalVolume
					end
                        	if @SegCovAmount > 0
                            		begin
                                	if @VolLeft > @SegCovAmount
                                		begin
                                		set @VolLeft = @VolLeft - @SegCovAmount
                                		set @ProcessVolume = @SegCovAmount
                                		end
                                	else
                                		begin
                                		set @ProcessVolume = @VolLeft
                                		set @VolLeft = 0
                                		end
                            		end
                        	else    -- @segcovamount = 0
                            		begin
                                	set @ProcessVolume = @VolLeft
                                	set @VolLeft = 0
                            		end
		                set @TempPayCost = (@AnnualFactor  * (@ProcessVolume *((1/@RatePer) * @EmployeeCost)))/ @NbofPayChecks
        	        	set @TempMonCost = (@AnnualFactor * (@ProcessVolume *((1/@RatePer) * @EmployeeCost)))/12
	                	set @TempPremium = (@AnnualFactor * (@ProcessVolume * ( (1/ @RatePer ) * @Premium) ) ) / 12
		                set @TempRate = (@AnnualFactor * @Premium ) / 12
	                	if (@CostAgeCoverageReduceRuleID is not null) and (@CostAgeCoverageReduceRuleID > 0)
        	            		begin
					exec stp_CalculateAgeCost @CostAgeCoverageReduceRuleID, @CostAge, @CoverageLevelsID, @EmployersID, 1, @AgeCost output
		                	set @TempPayCost = @TempPayCost * @AgeCost		
			                set @TempMonCost = @TempMonCost * @AgeCost
			                set @TempPremium = @TempPremium * @AgeCost
        			        set @TempRate = @TempRate * @AgeCost
                	    		end
	                	if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
                	    		begin
	                		exec stp_RoundingValue @TempPayCost, @RoundingCostRuleID, @TempPayCost output
		                	exec stp_RoundingValue @TempMonCost, @RoundingCostRuleID, @TempMonCost output
        		        	exec stp_RoundingValue @TempPremium, @RoundingCostRuleID, @TempPremium output
        	            		end
                		else
	                    		begin
		                	set @TempPayCost = round(@TempPayCost,2)
        	        		set @TempMonCost = round(@TempMonCost,2)
	                		set @TempPremium = round(@TempPremium,2)
                	    		end
				-- Add TempCalculatedCosts to the RunningTotals
                        	set @CurrPayCost = @CurrPayCost + @TempPayCost
                        	set @CurrMonCost = @CurrMonCost + @TempMonCost
                        	set @CurrPremium = @CurrPremium + @TempPremium
                        	set @Rate = @Rate + @TempRate
                        	if @VolLeft > 0
                            		begin
                                	fetch next from cSegVol into @SegCovAmount, @CostAgeCoverageReduceRuleID , @SegSalMultiple
                                	continue
                            		end
                        	else     -- jump out of while    
                            		begin
                                	break
                            		end
                    		end
                	close cSegVol
                	deallocate cSegVol
            		end    -- @SegmentedCoverageAmountFlag = 1
			--Select '123'
		End
    	end			
else if (@eeProductTypeID = 6)
    	begin
	set @CurrPayCost = 0
	set @CurrMonCost = 0
	set @CurrPremium = 0
	set @Rate = 0
	exec dbo.STP_GetSalaryValueBySalaryType @PersonsID, @SalType, @NextYearFlag, @CalSalaryValue output
	--Select ' Sal', @CalSalaryValue
	Set @CalSalaryValue = (@GivenVolume * @CalSalaryValue)/100 
	Set @CurrPayCost = @CalSalaryValue / @NbOfPayChecks
	--Set @CurrPayCost = round(@CurrPayCost,2)
	Set @CurrMonCost = @CalSalaryValue / 12
	--Set @CurrMonCost = round(@CurrMonCost,2)
	Set @Rate = 0.0
	Set @RatePer = 0.0
	Set @NewVolume = @GivenVolume
       	if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
		begin
		--Select '3'
	        exec stp_RoundingValue @CurrPayCost, @RoundingCostRuleID, @CurrPayCost output
		exec stp_RoundingValue @CurrMonCost, @RoundingCostRuleID, @CurrMonCost output
        	exec stp_RoundingValue @CurrPremium, @RoundingCostRuleID, @CurrPremium output
	        end
        else
		begin
		--Select '4'
		set @CurrPayCost = round(@CurrPayCost,2)
        	set @CurrMonCost = round(@CurrMonCost,2)
	        set @CurrPremium = round(@CurrPremium,2)
        	end
    	end
else if (@eeProductTypeID = 7)
    	begin
	set @CurrPayCost = 0
	set @CurrMonCost = 0
	set @CurrPremium = 0
	set @Rate = 0
	Set @RatePer = 0.0
    	end

else if (@eeProductTypeID = 11)
    	begin
	Set @NewVolume = @GivenVolume
--	Select 'Vol', @NewVolume , 'EOI', @EOIFlag ,'@Age',@Age
	If @FormulaValuesID <> 0 and @FormulaValuesID is Not null
       		begin
--		Select 'No'
		
		if @RatePer > 0 
			Begin
			--select @CurrPayCost,@AnnualFactor,@NewVolume ,@RatePer, @EmployeeCost, @NbofPayChecks
       			set @CurrPayCost = (@AnnualFactor  * (@NewVolume *((1/@RatePer) * @EmployeeCost) ) ) / @NbofPayChecks
			--select @CurrPayCost
       			set @CurrMonCost = (@AnnualFactor * (@NewVolume *((1/@RatePer) * @EmployeeCost) ) ) / 12    
       			set @CurrPremium = (@AnnualFactor * (@NewVolume * ((1/@RatePer) * @Premium)))/12
       			set @Rate = (@AnnualFactor * @Premium )/12
			End
       		if (@CostAgeReduceRuleID is not null) and (@CostAgeReduceRuleID > 0)
			begin
       			exec stp_CalculateAgeCost @CostAgeReduceRuleID,@CostAge,0,@EmployersID, 1,@AgeCost output
        		set @CurrPayCost = @CurrPayCost * @AgeCost		
			set @CurrMonCost = @CurrMonCost * @AgeCost
        		set @CurrPremium = @CurrPremium * @AgeCost
			set @Rate = @Rate * @AgeCost
        		end
       		if (@RoundingCostRuleID is not null) and (@RoundingCostRuleID > 0)
        		begin
			exec stp_RoundingValue @CurrPayCost,@RoundingCostRuleID, @CurrPayCost output
       			exec stp_RoundingValue @CurrMonCost,@RoundingCostRuleID, @CurrMonCost output
        		exec stp_RoundingValue @CurrPremium,@RoundingCostRuleID, @CurrPremium output
       	    		end
        	else
       			begin
        		set @CurrPayCost = round(@CurrPayCost,2)
			set @CurrMonCost = round(@CurrMonCost,2)
       			set @CurrPremium = round(@CurrPremium,2)
        		end
		end    
	End


if (@VolAge is Null) OR @VolAge = 0
	begin
		Set @VolAge = 0
		set @OriginalVolume = 0
	end
if @OriginalVolume is Null
	Set @OriginalVolume = 0

