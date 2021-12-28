if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[DI_stp_CalculateRollupCostForChildren]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DI_stp_CalculateRollupCostForChildren]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/***********************************************************************************
MODIFICATION HISTORY

    02/20/2002    kbeke    Calculate Rollup Cost of a particular record

            TableName is which coverage table we want to calculate the cost in (PersonCoverage, NextYearPersonCoverage)
            TableKey is the id for that table (PersonsCoverageID, AppPersonRecordID)

        Assumptions: 1. Dependent age based on Effective date (CoverageChangeDate)
                     2. Product Type = 4
                     3. Volume is Flat Amount
                     4. No Segmented Costs; Age Rules OK


    04/03/3003    kbeke    Updating for Campus v4.0
    05/21/2002    kbeke    Only Children 23 and younger can be covered. Once they reach 24, they are no longer eligible to be covered. 

    08/26/2002    kbeke    V4.5
    04/03/2003    kbeke    v5.0
***********************************************************************************/


CREATE Procedure dbo.DI_stp_CalculateRollupCostForChildren
    @TableName varchar(50),
    @TableKey int
  
as


--select * from nextyearpersoncoverage where optionsid = 657
/*
declare     @TableName varchar(50),
    @TableKey int
select @TableName = 'NextYearPersonCoverage', @TableKey = 334693
*/


declare @TableKeyName varchar(30),
        @cmd nvarchar(1000),  @parmdef nvarchar(1000), @cmd2 nvarchar(1000),
        @ProductsID int, @OptionsID int,  @eeCoverageLevelsID int, 
        @DependentsID int, @PersonsID int, @EmployersID int, 
        @DateOfBirth smalldatetime, @PlanStartDate smalldatetime, @CostAgeReduceRuleID int, @RoundingCostRuleID int, 
        @FormulaValuesID int, @Premium float(8), @AnnualFactor float(8), @EmployeeCost float(8), @RatePer float(8), 
        @NewVolume decimal(10, 2), @Rate float(8), @CurrPremium float(8), @CurrMonCost float(8), @CurrPayCost float(8), 
        @TotVolume decimal(10, 2), @TotRate float(8), @TotPremium float(8), @TotMonCost float(8), @TotPayCost float(8), 
        @TempYear varchar(10), @TempMonth varchar(10), @TempDay varchar(10), @TempRefDate varchar(40), @FinalDate smalldatetime, 
        @FlatAmount decimal(10, 2), @NbOfPayChecks int, @TaxFlag int, 
        @PayPeriodCostPost float(8), @PayPeriodCostPre float(8), @MonthlyCostPost float(8), @MonthlyCostPre float(8), 
        @iAge int, @AgeCost float(8), @EffectiveDate smalldatetime, 
        @StudentAge int, @NonStudentAge int, @StudentStatus int


      select @TotVolume = 0, @TotRate = 0, @TotPremium = 0, @TotMonCost = 0, @TotPayCost = 0 
      select @PayPeriodCostPre = 0.0, @PayPeriodCostPost = 0.0, @MonthlyCostPre = 0.0, @MonthlyCostPost = 0.0



    select @TableKeyName = k.ColumnName from eeTableKeys k, eeTables t
    where k.eeTablesID = t.eeTablesID and t.TableName = @TableName

    select @cmd = 'select @PersonsID = PersonsID, @ProductsID = ProductsID, @OptionsID = OptionsID, @eeCoverageLevelsID = eeCoverageLevelsID, @EffectiveDate = CoverageChangeDate from ' + @TableName + 
    ' where ' + @TableKeyName + ' = ' + cast(@TableKey as varchar)

    select @parmdef = N'@PersonsID int output, @ProductsID int output, @OptionsID int output, @eeCoverageLevelsID int output, @EffectiveDate smalldatetime output'

    exec sp_executesql @cmd, @parmdef, @PersonsID = @PersonsID output, @ProductsID = @ProductsID output, @OptionsID = @OptionsID output, 
        @eeCoverageLevelsID = @eeCoverageLevelsID output, @EffectiveDate = @EffectiveDate output


    select @cmd
    select @PersonsID, @ProductsID, @OptionsID, @eeCoverageLevelsID, @EffectiveDate

select @TableName as 'Table Name'
    if substring(@TableName, 1, 8) = 'NextYear' 
        begin
select 'in ny'
            select @PlanStartDate = p.ProductPlanStartDate, @FlatAmount = o.FlatAmount, @CostAgeReduceRuleID = o.CostAgeReduceRuleID, 
                @EmployersID = e.EmployersID, @RoundingCostRuleID = p.RoundingCostRuleID, @StudentAge = o.StudentAge, @NonStudentAge = o.NonStudentAge, 
                @TaxFlag = p.TaxBasis
            from NextYearProducts p, NextYearOptions o, Employers e
            where p.ProductsID = @ProductsID and p.ProductsID = o.ProductsID 
            and o.OptionsID = @OptionsID 
            and p.EmployersID = e.EmployersID

            select @NbOfPayChecks = pc.NbOfPayChecks
            from NextYearSalaries p, NextYearPayCycle pc
            where p.PersonsID = @PersonsID and p.PayCycleID = pc.PayCycleID and pc.EmployersID = @EmployersID

        --    Get FormulaValuesID and Costs 
	    exec stp_NextYearCostCalculation @Productsid, @OptionsID, @eeCoverageLevelsID, @personsID, @EmployersID, @FormulaValuesID OUTPUT

    	    select @premium = Premium, @AnnualFactor = AnnualFactor, @EmployeeCost = EmployeeCost, @RatePer = RatePer  
	    from NextYearFormulaValCosts 
            where FormulavaluesID = @FormulaValuesID

            
        end
    else
        begin
select 'in curr'
            select @PlanStartDate = p.ProductPlanStartDate, @FlatAmount = o.FlatAmount, @CostAgeReduceRuleID = o.CostAgeReduceRuleID, 
                @EmployersID = e.EmployersID, @RoundingCostRuleID = p.RoundingCostRuleID, @StudentAge = o.StudentAge, @NonStudentAge = o.NonStudentAge, 
                @TaxFlag = p.TaxBasis
            from Products p, Options o, Employers e
            where p.ProductsID = @ProductsID and p.ProductsID = o.ProductsID 
            and o.OptionsID = @OptionsID 
            and p.EmployersID = e.EmployersID

            select @NbOfPayChecks = pc.NbOfPayChecks
            from Persons p, PayCycle pc
            where p.PersonsID = @PersonsID and p.PayCycleID = pc.PayCycleID and pc.EmployersID = @EmployersID



        --    Get FormulaValuesID and Costs 
    	    exec stp_CostCalculation @Productsid, @OptionsID, @eeCoverageLevelsID, @personsID, @EmployersID, @FormulaValuesID OUTPUT

    	    select @premium = Premium, @AnnualFactor = AnnualFactor, @EmployeeCost = EmployeeCost, @RatePer = RatePer  
	        from FormulavaluesCosts 
            where FormulavaluesID = @FormulaValuesID
        end

    /*   In Order to make it so that the cost on Campus is not shown until after we calculate it, the database has 0 for the 
         EmployeeCost. However, in order to calculate the costs correctly, we need the employee cost to actually be 1.0 */    
    select @EmployeeCost = 1.0


    select @FlatAmount as 'Flat', @CostAgeReduceRuleID as 'Cost ID', @FormulaValuesID as 'Form ID', @Premium as 'Prem', @AnnualFactor as 'ann fact', 
            @EmployeeCost as 'Emp Cost', @RatePer as 'RatePer'



    declare cChild cursor for 
        select d.DependentsID, d.DateOfBirth, d.eeDependentStatusID
        from Dependents d, eeDependentRelation edr
        where d.PersonsID = @PersonsID
        and d.eeDependentRelationID = edr.eeDependentRelationID and edr.RelationType in (4, 5) -- Child or DP Child
    /**  calculate the cost for each child in list above, keep running total  **/

    open cChild
    fetch next from cChild into @DependentsID, @DateOfBirth, @StudentStatus

    while @@fetch_status = 0
        begin
            select @DependentsID, @DateOfBirth

            select @NewVolume = 0, @Rate = 0, @CurrPremium = 0, @CurrMonCost = 0, @CurrPayCost = 0, 
                @PayPeriodCostPost = 0.0, @PayPeriodCostPre = 0.0, @MonthlyCostPost = 0.0, @MonthlyCostPre = 0.0
            /***   TO BE REPLACED:  FOR NOW WE ARE ASSUMING THE VOLUME IS THE FLAT AMOUNT. NO REDUCTIONS. NO CALCULATIONS  ***/
            select @NewVolume = @FlatAmount

            if (@EmployeeCost is not null)
    	        begin
	        	    set @CurrPayCost = (@AnnualFactor  * (@NewVolume *((1/@RatePer) * @EmployeeCost)))/ @NbofPayChecks
	                set @CurrMonCost = (@AnnualFactor * (@NewVolume *((1/@RatePer) * @EmployeeCost)))/12
            	end
            select @CurrPayCost as 'Curr Pay', @CurrMonCost as 'Curr Mon'

    	    if (@Premium is not null)
                begin
	                set @CurrPremium = (@AnnualFactor * (@NewVolume * ( (1/ @RatePer ) * @Premium) ) ) / 12
		            set @Rate = (@AnnualFactor *( (1/@RatePer) * @Premium ) ) / 12
                end

            select @CostAgeReduceRuleID as 'cost rule'
            if (@CostAgeReduceRuleID is not null)
            	begin
	            ---------------------------------- Calculate Dependents Age
                    set @iAge = datediff(yyyy, @DateOfBirth, @EffectiveDate)

                    set @TempYear = ltrim(str(datepart(yyyy, @EffectiveDate)))
                    set @TempMonth = ltrim(str(datepart(mm, @DateOfBirth)))
                    set @TempDay = ltrim(str(datepart(dd, @DateOfBirth)))
                    set @TempRefDate = (@TempYear+'/'+@TempMonth+'/'+@TempDay)

                    if (isdate(@TempRefDate) = 0)  and (@TempMonth = 2) and (@TempDay >= 29)
                        begin
                            set @TempDay = 28
                            set @TempRefDate =  (@TempYear+'/'+@TempMonth+'/'+@TempDay)
                        end

                    set @FinalDate = convert(smalldatetime, @TempRefDate, 101)

                    if @EffectiveDate < @FinalDate
                        begin
                            set @iAge = @iAge - 1
                        end
                    ------------------------------------End Calculating Age

                    -- Make sure they are eligible to be covered
                    if (@iAge > @NonStudentAge and @StudentStatus <> 3) or (@iAge > @StudentAge and @StudentStatus = 3)
                        begin    -- ineligible
                            fetch next from cChild into @DependentsID, @DateOfBirth, @StudentStatus
                            continue
                        end

                    exec stp_CalculateAgeCost @CostAgeReduceRuleID, @iAge, @eeCoverageLevelsID, @EmployersID, 1, @AgeCost output
                    select @iAge as 'Age', @AgeCost as 'Age Cost'

                    if (@CurrPayCost is not null)
        	        	begin
		                    set @CurrPayCost = @CurrPayCost * @AgeCost		
			                set @CurrMonCost = @CurrMonCost * @AgeCost
                		end
                    if (@CurrPremium is not null)
		                begin
			                set @CurrPremium = @CurrPremium * @AgeCost
                		    set @Rate = @Rate * @AgeCost
	                	end
                end

            select 'before rounding', @currpaycost as 'pay cost', @currmoncost as 'mon cost'
            select @RoundingCostRuleID as 'Rounding Rule'
            if (@RoundingCostRuleID is not null)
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

            set @TotVolume = @TotVolume + @NewVolume
            set @TotRate = @TotRate + @Rate
            set @TotPremium = @TotPremium + @CurrPremium
            set @TotMonCost = @TotMonCost + @CurrMonCost
            set @TotPayCost = @TotPayCost + @CurrPayCost 


            fetch next from cChild into @DependentsID, @DateOfBirth, @StudentStatus
        end
    close cChild
    deallocate cChild

    if @TaxFlag in (0, 2)
        begin
            select @PayPeriodCostPost = isnull(@TotPayCost, 0.0), @MonthlyCostPost = isnull(@TotMonCost, 0.0)
        end
    else
        begin
            select @PayPeriodCostPre = isnull(@TotPayCost, 0.0), @MonthlyCostPre = isnull(@TotMonCost, 0.0)
        end

    /** update table with these totals  **/

    select @cmd2 = 
      N'update ' + @TableName + ' 
        set TaxFlag = ' + cast(@TaxFlag as varchar) + ', 
            PayPeriodCostPost = ' + cast(@PayPeriodCostPost as varchar) + ', 
            PayPeriodCostPre = ' + cast(@PayPeriodCostPre as varchar) + ', 
            MonthlyCostPost = ' + cast(@MonthlyCostPost as varchar) + ', 
            MonthlyCostPre = ' + cast(@MonthlyCostPre as varchar) + ', 
            MonthlyPremium = ' + cast(@TotPremium as varchar) +  ', 
            Rate = ' + cast(@TotRate as varchar) + ', 
            RatePer = ' + cast(@RatePer as varchar) + ', 
            Volume = ' + cast(@TotVolume as varchar) +  ', 
            eeElectionTypeID = 3, eeEventID = 56, EventDate = getdate(), AuditLogonID = -5, 
            CoverageCostChangeDate = getdate()
        from ' + @TableName + ' 
        where ' + @TableKeyName + ' = ' + cast(@TableKey as varchar)

    select @cmd2

    exec sp_executesql @cmd2



return




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

