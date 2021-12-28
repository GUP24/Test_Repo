   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_MoveConfig]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MoveConfig]
GO

/***********************************************************************************
MODIFICATION HISTORY

    12/2/2001   	 kbeke  	Update employers columns; segmented coverages
                         		Update products /options continued next year; call 
                         		stored procedures to handle the rest of the related tables

    10/28/2002    	kbeke   	removing employer specific tables from this section; 
                          		update v4.5

    12/02/2002    	kbeke   	added call to move EmployersCustomizeMessage
    
    02/22/2007		rcollins	Added new fields for 6.6 Campus to Products table move
    							ITG #48655 and TD #5589
***********************************************************************************/



CREATE procedure dbo.RollOver_MoveConfig (
    @EmployersID int, 
    @PlanStartDate smalldatetime
)

as 

    declare @status int, 
        @ProductsID int

set nocount on


    /**  Employers Customize Message **/

    exec RollOver_MoveEmployersCustomizeMessage @EmployersID, @PlanStartDate     

    

    /*** Products ***/
    /*** For each Product for this Employer, do the additional Products tables - 
        ProductsNotes; AgeEmpProductCarrier; DependencyProducts; 
        Options & all Options tables ***/

    declare cProducts cursor for 
        select ProductsID 
        from NextYearProducts 
        where EmployersID = @EmployersID and ProductPlanStartDate = @PlanStartDate

    open cProducts
    fetch next from cProducts into @ProductsID
    while @@fetch_status = 0
        begin
            select 'we are on ', @productsid

            if exists(select * from Products where ProductsID = @ProductsID)
                begin    -- update

                    update Products 
                    set eeProductTypeID = nyp.eeProductTypeID,
                        ProductName = nyp.ProductName, 
                        ProductLongName = nyp.ProductLongName, 
                        ProductOrder = nyp.ProductOrder, 
                        MaxProdVolumeCombinedID = nyp.MaxProdVolumeCombinedID,
                        GuaranteedIssue = nyp.GuaranteedIssue,
                        GuaranteedIssueSalMultiple = nyp.GuaranteedIssueSalMultiple, 
                        MaximumVolume = nyp.MaximumVolume,
                        MinimumVolume = nyp.MinimumVolume,
                        MaxVolSalMultiple = nyp.MaxVolSalMultiple, 
                        SalaryTypesID = nyp.SalaryTypesID,
                        RoundingSalaryRuleID = nyp.RoundingSalaryRuleID,
                        RoundingVolumeRuleID = nyp.RoundingVolumeRuleID,
                        RoundingCostRuleID = nyp.RoundingCostRuleID,
                        NewHireMaxVolume = nyp.NewHireMaxVolume, 
                        NewHireMaxVolSalMultiple = nyp.NewHireMaxVolSalMultiple, 
                        NewHireGI = nyp.NewHireGI, 
                        NewHireGISalMultiple = nyp.NewHireGISalMultiple, 
                        EOIProcessFlag = nyp.EOIProcessFlag,
                        EOIStepLimitProcessFlag = nyp.EOIStepLimitProcessFlag, 
                        ProductView = nyp.ProductView,
                        Prorate = nyp.Prorate,
                        COBRA_Flag = nyp.COBRA_Flag,
                        DependentFlag = nyp.DependentFlag,
                        BeneficiaryFlag = nyp.BeneficiaryFlag,
                        ShowVolumeFlag = nyp.ShowVolumeFlag,
                        ShowDuplicateCovAmtFlag = nyp.ShowDuplicateCovAmtFlag, 
                        ViewCostFlag = nyp.ViewCostFlag,
                        BenForceFlag = nyp.BenForceFlag, 
                        TaxBasis = nyp.TaxBasis,
                        IsAutomatic = nyp.IsAutomatic,
                        DependentCheckFlag = nyp.DependentCheckFlag,
                        ApplyMaxSalaryFlag = nyp.ApplyMaxSalaryFlag, 
                        MaxSalary = nyp.MaxSalary,
                        BaseDateForCostAgeCalculationID = (case nyp.BaseDateForCostAgeCalculationID when 5 then 9

                                                                                                    when 14 then 13
                                                                                                    when 16 then 15
                                                                else nyp.BaseDateForCostAgeCalculationID
                                                           end),
                        BaseDateForProductAvailibilityID = (case nyp.BaseDateForProductAvailibilityID when 5 then 9
                                                                                                      when 14 then 13
                                                                                                      when 16 then 15
                                                                 else nyp.BaseDateForProductAvailibilityID
                                                           end),
                        ProductAvailibilityYears = nyp.ProductAvailibilityYears,
                        ProductStartAppFlag = nyp.ProductStartAppFlag,
                        ProductStartDate = nyp.ProductStartDate,
                        ProductTerminationAppFlag = nyp.ProductTerminationAppFlag,
                        ProductTerminationDate = nyp.ProductTerminationDate,
                        TaxSelectionFlag = nyp.TaxSelectionFlag, 
                        GrandFatherProductFlag = nyp.GrandFatherProductFlag, 
                        ProductCampusTypeFlag = nyp.ProductCampusTypeFlag, 
                        BeneficiaryEmployeeFlag = nyp.BeneficiaryEmployeeFlag, 
                        ProductPlanStartDate = nyp.ProductPlanStartDate, 
                        ProductPlanEndDate = nyp.ProductPlanEndDate, 
                        ConfirmationPageFlag = nyp.ConfirmationPageFlag, 
                        SalaryEligibilityFlag = nyp.SalaryEligibilityFlag, 
                        SalaryMinCheckFlag = nyp.SalaryMinCheckFlag, 
                        SalaryEligibilityMinAmount = nyp.SalaryEligibilityMinAmount, 
                        SalaryEligibilityMinProcessFlag = nyp.SalaryEligibilityMinProcessFlag, 
                        SalarymaxCheckFlag = nyp.SalaryMaxCheckFlag, 
                        SalaryEligibilityMaxAmount = nyp.SalaryEligibilityMaxAmount, 
                        SalaryEligibilityMaxProcessFlag = nyp.SalaryEligibilityMaxProcessFlag, 
                        HireDateUseFlag = nyp.HireDateUseFlag, 
                        SalaryCorridor = nyp.SalaryCorridor, 
                        GeneralPurposeFlag = nyp.GeneralPurposeFlag, 
                        GeneralPurposeDate = nyp.GeneralPurposeDate, 
                        GeneralPurposeID = nyp.GeneralPurposeID, 
                        GeneralPurposeString = nyp.GeneralPurposeString, 
                        EmployerKey = nyp.EmployerKey,
                        
                        EarnCreditsFlag = nyp.EarnCreditsFlag,
                        AllocateCreditsFlag = nyp.AllocateCreditsFlag,
                        ExcessCreditsFlag = nyp.ExcessCreditsFlag,
                        CreditsEarnedByFlag = nyp.CreditsEarnedByFlag,
                        AgeReductionTimingFlag = nyp.AgeReductionTimingFlag,
                        RoundingReducedVolumeRuleID = nyp.RoundingReducedVolumeRuleID,
                        VolumeReductionFlag = nyp.VolumeReductionFlag, 
						FrozenCostFlag = nyp.FrozenCostFlag,
                        PremiumProcessingOrder = nyp.PremiumProcessingOrder,
                        ETSProductName = nyp.ETSProductName,
                        FastAppProductType = nyp.FastAppProductType,
                        FastAppUsedFlag = nyp.FastAppUsedFlag,
                        AmountEntryType = nyp.AmountEntryType,
                        
                        AuditLogonID = nyp.AuditLogonID
                    from NextYearProducts nyp
                    where Products.ProductsID = @ProductsID
                    and Products.ProductsID = nyp.ProductsID


                end
            else    -- insert
                begin

                    insert into Products (ProductsID, eeProductTypeID, EmployersID, ProductName, ProductLongName, ProductOrder, 
                      MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, MaximumVolume, MinimumVolume, 
                      MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID,
                      NewHireMaxVolume, newHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, 
                      ProductView, Prorate, COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, 
                      ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, 
                      BaseDateForCostAgeCalculationID, BaseDateForProductAvailibilityID, ProductAvailibilityYears, ProductStartAppFlag, 
                      ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
                      ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, 
                      SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, 
                      SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, 
                      GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
                      EmployerKey, DataChangeDate, AuditLogonID,EarnCreditsFlag,AllocateCreditsFlag,
                      ExcessCreditsFlag, CreditsEarnedByFlag, AgeReductionTimingFlag, RoundingReducedVolumeRuleID,
                      VolumeReductionFlag, FrozenCostFlag, PremiumProcessingOrder,ETSProductName,
                      FastAppProductType, FastAppUsedFlag, AmountEntryType
                      )
                    select ProductsID, eeProductTypeID, EmployersID, ProductName, ProductLongName, ProductOrder, 
                      MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, MaximumVolume, MinimumVolume, 
                      MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID,
                      NewHireMaxVolume, newHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, 
                      ProductView, Prorate, COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, 
                      ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, 
                      (case BaseDateForCostAgeCalculationID when 5 then 9
                                                            when 14 then 13
                                                            when 16 then 15
                                                            when 18 then 17
                                                            else BaseDateForCostAgeCalculationID 
                       end) , (case BaseDateForProductAvailibilityID when 5 then 9
                                                            when 14 then 13
                                                            when 16 then 15
                                                            when 18 then 17
                                                            else BaseDateForProductAvailibilityID end), ProductAvailibilityYears, ProductStartAppFlag, 
                      ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
                      ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, 
                      SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, 
                      SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, 
                      GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
                      EmployerKey, DataChangeDate, AuditLogonID,EarnCreditsFlag,AllocateCreditsFlag,
                      ExcessCreditsFlag, CreditsEarnedByFlag, AgeReductionTimingFlag, RoundingReducedVolumeRuleID,
                      VolumeReductionFlag, FrozenCostFlag, PremiumProcessingOrder,ETSProductName,
                      FastAppProductType, FastAppUsedFlag, AmountEntryType
                      
                      
                    from NextYearProducts
                    where ProductsID = @ProductsID
                end
            select @status = @@error
            if @status <> 0
                begin
                    close cProducts
                    deallocate cProducts

                    return (@status)
                end


            exec @status = RollOver_ProductsAdditionalTables @ProductsID

            if @status <> 0
                begin
                    close cProducts
                    deallocate cProducts

                    return (@status)
                end



            /*** Costs ***/
            exec @status = RollOver_FormulasAndCosts @ProductsID

            if @status <> 0
                begin
                    close cProducts
                    deallocate cProducts

                    return (@status)
                end


            fetch next from cProducts into @ProductsID
        end
    close cProducts
    deallocate cProducts



    return (0)



    





GO
