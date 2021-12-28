

   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_ProductsAdditionalTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_ProductsAdditionalTables]
GO



/***********************************************************************************
MODIFICATION HISTORY

    12/2/2002    	kbeke    	Rolls over additional products information 
                        		ProductNotes, AgeEmpProductACarrier; DependencyProducts

    06/12/2002   	 kbeke    	v4.0
    10/28/2002   	 kbeke   	v4.5    -- stopped right before Options
    
    02/22/2007		rcollins	Added fields to Options table for Campus version 6.6
    03/13/2007		subhash		Added Exchange tables for RO process.

***********************************************************************************/




CREATE procedure dbo.RollOver_ProductsAdditionalTables (
    @ProductsID int
)

as


    declare @status int,
        @OptionsID int,
        @AgeEmpProdID int, 
        @NYDepProductsID int, 
        @new_AgeEmpProdID int, 
        @SegID int


    SET NOCOUNT ON

    --BEGIN TRANSACTION



    /*** AgeEmpProductCarrier 
        Delete ones that aren't in next year from current year, before update/inserting from nextyear
        when moving/updating take care of the eeAgeFieldID 5 -> 9
        	18 -> 17	14 -> 13	16 -> 15
    ***/

    delete AgeEmpProductCarrier where ProductsID = @ProductsID

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end

    declare cAPC cursor for
    select AgeEmpProdID from NextYearAgeEmpProductCarrier
    where ProductsID = @ProductsID

    open cAPC
    fetch next from cAPC into @AgeEmpProdID
    while @@fetch_status = 0
        begin

            insert into AgeEmpProductCarrier (AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID, LaterOfFlag, BeforeFlag, AuditLogonID, AgeCalculationFlag)
            select AgeEmpProdID, EmployersID, ProductsID, CarriersID, 
                        (case when AgeField1ID = 5 then 9
                              when AgeField1ID = 18 then 17
                              when AgeField1ID = 14 then 13
                              when AgeField1ID = 16 then 15
                              else AgeField1ID
                         end), 
                        (case when AgeField2ID = 5 then 9
                              when AgeField2ID = 18 then 17
                              when AgeField2ID = 14 then 13
                              when AgeField2ID = 16 then 15
                              else AgeField2ID
                         end), 
                        (case when AgeField3ID = 5 then 9
                              when AgeField3ID = 18 then 17
                              when AgeField3ID = 14 then 13
                              when AgeField3ID = 16 then 15
                              else AgeField3ID
                         end), LaterOfFlag, BeforeFlag, AuditLogonID, AgeCalculationFlag
            from NextYearAgeEmpProductCarrier
            where AgeEmpProdID = @AgeEmpProdID


            select @status = @@error
            if @status <> 0
                begin
                    close cAPC
                    deallocate cAPC

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            fetch next from cAPC into @AgeEmpProdID
        end
    close cAPC
    deallocate cAPC

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end
    

    /*** DependencyProducts 
    As of 12/3/2001 this table had no data in it
    1/31/2002    adding ...
            insert into DependencyProducts (DepProductsID, EmployersID, PrimaryProductID, DependencyProductID, PrimaryOptionsID, DependencyOptionsID, 
                DependencyPercentage, DataChangeDate, AuditLogonID)

    ***/
    -- delete if in current & not next  (based on PrimaryProductsID = @ProductsID)

    /**** 2/4/2002    There is no unique key on this table, and NYDepProdID <> DepProdID, so to simplify ...
        1.  delete all rows for this product
        2.  Insert all rows from NY for this product
     ***/

    delete DependencyProducts where PrimaryProductID = @ProductsID

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end

    -- cursor through, do 1 at time, to determine next DepProductsID to use
    declare cDep cursor for 
        select DepProductsID from NextYearDependencyProducts where PrimaryProductID = @ProductsID

    open cDep
    fetch next from cDep into @NYDepProductsID
    while @@fetch_status = 0
        begin

            insert into DependencyProducts ( DepProductsID, EmployersID, PrimaryProductID, DependencyProductID, PrimaryOptionsID,
                DependencyOptionsID, DependencyPercentage, EmployerKey, DataChangeDate, AuditLogonID )
            select DepProductsID, EmployersID, PrimaryProductID, DependencyProductID,
                PrimaryOptionsID, DependencyOptionsID, DependencyPercentage, EmployerKey, DataChangeDate, AuditLogonID
            from NextYearDependencyProducts
            where DepProductsID = @NYDepProductsID

            fetch next from cDep into @NYDepProductsID

        end
    close cDep
    deallocate cDep
  

    /*** Segmented Coverages ***/
      --12/3/2001 - segmented coverages not in use for PTEK. The plan for this needs to be revisited. I believe this table
      --  is not set up properly, or at least not in the same manner as the rest of our system is. 

      --6/11/2002 - ProductsID new field 

    -- delete any from current year that are not in next year
    delete SegmentedCoverageAmount where ProductsID = @ProductsID
        and SegmentedCoverageRecordID not in (select SegmentedCoverageRecordID from NextYearSegmentedCoverageAmount where ProductsID = @ProductsID)

    declare cSeg cursor for 
        select SegmentedCoverageRecordID
        from NextYearSegmentedCoverageAmount
        where ProductsID = @ProductsID

    open cSeg
    fetch next from cSeg into @SegID 
    while @@fetch_status = 0
        begin

            if exists (select * from SegmentedCoverageAmount where SegmentedCoverageRecordID = @SegID)
                begin    -- update

                    update SegmentedCoverageAmount
                    set SegmentedCoverageAmountID = ny.SegmentedCoverageAmountID, 
                        EmployersID = ny.EmployersID, 
                        ProductsID = ny.ProductsID, 
                        SegmentedCoverageName = ny.SegmentedCoverageName,
                        SegmentedCoverageAmount = ny.SegmentedCoverageAmount,
                        SalaryMultiple = ny.SalaryMultiple,
                        CostAgeCoverageReduceRuleID = ny.CostAgeCoverageReduceRuleID,
                        ProcessOrder = ny.ProcessOrder,
                        EmployerKey = ny.EmployerKey, 
                        DataChangeDate = ny.DataChangeDate,
                        AuditLogonID = ny.AuditLogonID
                    from NextYearSegmentedCoverageAmount ny
                    where ny.SegmentedCoverageRecordID = @SegID
                    and ny.SegmentedCoverageRecordID = SegmentedCoverageAmount.SegmentedCoverageRecordID

                end
            else    -- insert
                begin

                    insert into SegmentedCoverageAmount (SegmentedCoverageRecordID, SegmentedCoverageAmountID, EmployersID, ProductsID, 
                        SegmentedCoverageName, SegmentedCoverageAmount, SalaryMultiple, CostAgeCoverageReduceRuleID, 
                        ProcessOrder, EmployerKey, DataChangeDate, AuditLogonID)
                    select SegmentedCoverageRecordID, SegmentedCoverageAmountID, EmployersID, ProductsID, 
                        SegmentedCoverageName, SegmentedCoverageAmount, SalaryMultiple, CostAgeCoverageReduceRuleID, ProcessOrder, 
                        EmployerKey, DataChangeDate, AuditLogonID
                    from NextYearSegmentedCoverageAmount
                    where SegmentedCoverageRecordID = @SegID 

                end


            select @status = @@error
            if @status <> 0
                begin
                    close cSeg
                    deallocate cSeg

                    --ROLLBACK TRANSACTION
                    return (@status)
                end


            fetch next from cSeg into @SegID
        end
    close cSeg
    deallocate cSeg

    
    /*** NextYearEventsProductsConfig ***/
  -- 06/11/2002 ... they don't need to do all in these ny tables. only changes. so no deletes
    if exists (select * from EventsProductsConfig cy inner join NextYearEventsProductsConfig ny on cy.eeEventsID = ny.eeEventsID and cy.ProductsID = ny.ProductsID
                         where cy.ProductsID = @ProductsID )
        begin
            update cy 
            set eeEventsID = ny.eeEventsID, 
                ProductsID = ny.ProductsID, 
                EmployersID = ny.EmployersID, 
                ChangeAll = ny.ChangeAll, 
                ToOptOut = ny.ToOptOut, 
                FromOptOut = ny.FromOptOut, 
                IncreaseOption = ny.IncreaseOption, 
                DecreaseOption = ny.DecreaseOption, 
                IncreaseCoverage = ny.IncreaseCoverage, 
                DecreaseCoverage = ny.DecreaseCoverage, 
                EmployerKey = ny.EmployerKey, 
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from EventsProductsConfig cy inner join NextYearEventsProductsConfig ny on cy.eeEventsID = ny.eeEventsID and cy.ProductsID = ny.ProductsID
            where cy.ProductsID = @ProductsID
        end
    if exists ( select * from NextYearEventsProductsConfig ny left outer join EventsProductsConfig cy on ny.eeEventsID = cy.eeEventsID and ny.ProductsID = cy.ProductsID
                         where ny.ProductsID = @ProductsID and cy.eeEventsID is null )
        begin
            insert into EventsProductsConfig (eeEventsID, ProductsID, EmployersID, ChangeAll, ToOptOut, FromOptOut, IncreaseOption, DecreaseOption, 
                IncreaseCoverage, DecreaseCoverage, EmployerKey, DataChangeDate, AuditLogonID)
            select ny.eeEventsID, ny.ProductsID, ny.EmployersID, ny.ChangeAll, ny.ToOptOut, ny.FromOptOut, ny.IncreaseOption, ny.DecreaseOption, 
                ny.IncreaseCoverage, ny.DecreaseCoverage, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID
            from NextYearEventsProductsConfig ny left outer join EventsProductsConfig cy on ny.eeEventsID = cy.eeEventsID and ny.ProductsID = cy.ProductsID
            where ny.ProductsID = @ProductsID and cy.eeEventsID is null 
        end

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end    


    /*** NextYEarEmployersWaitingRule ***/
    delete cy
    from EmployersWaitingRule cy left join NextYearEmployersWaitingRule ny on cy.ProductID = ny.ProductID and cy.eeEventID = ny.eeEventID
    					and cy.RangeClassIDFrom = ny.RangeClassIDFrom and cy.RangeClassIDTo = ny.RangeClassIDTo
    where cy.ProductID = @ProductsID and ny.ProductID is null

    if exists (select * from EmployersWaitingRule cy inner join NextYearEmployersWaitingRule ny on cy.ProductID = ny.ProductID and cy.eeEventID = ny.eeEventID
    					and cy.RangeClassIDFrom = ny.RangeClassIDFrom and cy.RangeClassIDTo = ny.RangeClassIDTo
                         where cy.ProductID = @ProductsID )
        begin
            update cy 
            set eeEventID = ny.eeEventID, 
                ProductID = ny.ProductID, 
                EmployersID = ny.EmployersID, 
                RangeClassIDFrom = ny.RangeClassIDFrom, 
                RangeClassIDTo = ny.RangeClassIDTo, 
                EffectiveWaitingRuleID = ny.EffectiveWaitingRuleID, 
                TerminateFlag = ny.TerminateFlag, 
                TerminateWaitingRuleID = ny.TerminateWaitingRuleID, 
                EmployerKey = ny.EmployerKey, 
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from EmployersWaitingRule cy inner join NextYearEmployersWaitingRule ny on cy.ProductID = ny.ProductID and cy.eeEventID = ny.eeEventID
            		and cy.RangeClassIDFrom = ny.RangeClassIDFrom and cy.RangeClassIDTo = ny.RangeClassIDTo
            where cy.ProductID = @ProductsID
        end
    if exists ( select * from NextYearEmployersWaitingRule ny left outer join EmployersWaitingRule cy on ny.ProductID = cy.ProductID and ny.eeEventID = cy.eeEventID
    				and ny.RangeClassIDFrom = cy.RangeClassIDFrom and ny.RangeClassIDTo = cy.RangeClassIDTo
                         where ny.ProductID = @ProductsID and cy.eeEventID is null )
        begin
            insert into EmployersWaitingRule (EmployerWaitingRuleID, eeEventID, ProductID, EmployersID, RangeClassIDFrom, RangeClassIDTo, 
                EffectiveWaitingRuleID, TerminateFlag, TerminateWaitingRuleID, EmployerKey, DataChangeDate, AuditLogonID)
            select ny.EmployerWaitingRuleID, ny.eeEventID, ny.ProductID, ny.EmployersID, ny.RangeClassIDFrom, ny.RangeClassIDTo, 
                ny.EffectiveWaitingRuleID, ny.TerminateFlag, ny.TerminateWaitingRuleID, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID
            from NextYearEmployersWaitingRule ny left outer join EmployersWaitingRule  cy on ny.ProductID = cy.ProductID and ny.eeEventID = cy.eeEventID
            	and ny.RangeClassIDFrom = cy.RangeClassIDFrom and ny.RangeClassIDTo = cy.RangeClassIDTo
            where ny.ProductID = @ProductsID and cy.eeEventID is null 
        end

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end    


    /*** Options and Option related tables ...  ***/

    declare cOpts cursor for 
        select OptionsID 
        from NextYearOptions
        where ProductsID = @ProductsID

    open cOpts
    fetch next from cOpts into @OptionsID
    while @@fetch_status = 0
        begin
            if exists (select * from Options where OptionsID = @OptionsID)
                begin    -- update

                    update Options
                    set OptionName = nyo.OptionName,
                        OptionDisplayOrder = nyo.OptionDisplayOrder, 
                        OptionProcessOrder = nyo.OptionProcessOrder, 
                        CarriersID = nyo.CarriersID,
                        HomeZipEligibiltyType = nyo.HomeZipEligibiltyType,
                        WorkZipEligibilityType = nyo.WorkZipEligibilityType,
                        LocationZipEligibilityType = nyo.LocationZipEligibilityType,
                        DependencyProductFlag = nyo.DependencyProductFlag,
                        LockInMonths = nyo.LockInMonths,
                        LockOutMonths = nyo.LockOutMonths,
                        SalaryMultiple = nyo.SalaryMultiple, 
                        FlatAmount = nyo.FlatAmount,
                        EOI_Step_Limit = nyo.EOI_Step_Limit,
                        MaximumStep = nyo.MaximumStep,
                        OptOutFlag = nyo.OptOutFlag,
                        GrandFatherOptionFlag = nyo.GrandFatherOptionFlag, 
                        PCP1Flag = nyo.PCP1Flag,
                        PCP2Flag = nyo.PCP2Flag,
                        CarrierLink = nyo.CarrierLink,
                        CarrierLinkDescription = nyo.CarrierLinkDescription,
                        PhysicianFindLink = nyo.PhysicianFindLink,
                        EmployerKey = nyo.EmployerKey,
                        SalaryFreezeFlag = nyo.SalaryFreezeFlag,
                        CreditCostFlag = nyo.CreditCostFlag,
                        AgeReduceRuleID = nyo.AgeReduceRuleID,
                        CostAgeReduceRuleID = nyo.CostAgeReduceRuleID,
                        SegmentedCoverageAmountRuleID = nyo.SegmentedCoverageAmountRuleID,    -- hmmm, be careful of the translation here
                        SegmentedCoverageAmountFlag = nyo.SegmentedCoverageAmountFlag,
                        StudentAge = nyo.StudentAge, 
                        NonStudentAge = nyo.NonStudentAge, 
                        OptionStartAppFlag = nyo.OptionStartAppFlag,
                        OptionStartDate = nyo.OptionStartDate,
                        OptionTerminationAppFlag = nyo.OptionTerminationAppFlag,
                        OptionTerminationDate = nyo.OptionTerminationDate,
                        PolicyNumber = nyo.PolicyNumber, 
                        GroupNumber = nyo.GroupNumber, 
                        SalaryEligibilityFlag = nyo.SalaryEligibilityFlag, 
                        SalaryMinCheckFlag = nyo.SalaryMinCheckFlag, 
                        SalaryEligibilityMinAmount = nyo.SalaryEligibilityMinAmount, 
                        SalaryEligibilityMinProcessFlag = nyo.SalaryEligibilityMinProcessFlag, 
                        SalaryMaxCheckFlag = nyo.SalaryMaxCheckFlag, 
                        SalaryEligibilityMaxAmount = nyo.SalaryEligibilityMaxAmount, 
                        SalaryEligibilityMaxProcessFlag = nyo.SalaryEligibilityMaxProcessFlag, 
                        GeneralPurposeFlag = nyo.GeneralPurposeFlag, 
                        GeneralPurposeDate = nyo.GeneralPurposeDate, 
                        GeneralPurposeID = nyo.GeneralPurposeID, 
                        GeneralPurposeString = nyo.GeneralPurposeString, 
                        DataChangeDate = nyo.DataChangeDate, 
                        AuditLogonID = nyo.AuditLogonID,
                        HIPAAPlanName = nyo.HIPAAPlanName,
                        PolicyNumber2 = nyo.PolicyNumber2
                    from NextYearOptions nyo
                    where Options.ProductsID = @ProductsID
                    and Options.OptionsID = nyo.OptionsID and nyo.OptionsID = @OptionsID


                end
            else    -- insert
                begin
                    insert into Options (OptionsID, ProductsID, EmployersID, OptionName, OptionDisplayOrder, OptionProcessOrder, 
                      CarriersID, HomeZipEligibiltyType, WorkZipEligibilityType, LocationZipEligibilityType, DependencyProductFlag, 
                      LockInMonths, LockOutMonths, SalaryMultiple, FlatAmount, EOI_Step_Limit, MaximumStep, OptOutFlag, 
                      GrandFatherOptionFlag, PCP1Flag, PCP2Flag, CarrierLink, CarrierLinkDescription, PhysicianFindLink, EmployerKey, 
                      SalaryFreezeFlag, CreditCostFlag, AgeReduceRuleID, CostAgeReduceRuleID, SegmentedCoverageAmountRuleID, 
                      SegmentedCoverageAmountFlag, StudentAge, NonStudentAge, OptionStartAppFlag, OptionStartDate, 
                      OptionTerminationAppFlag, OptionTerminationDate, PolicyNumber, GroupNumber, SalaryEligibilityFlag, SalaryMinCheckFlag, 
                      SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, 
                      SalaryEligibilityMaxProcessFlag, GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
                      DataChangeDate, AuditLogonID, HIPAAPlanName, PolicyNumber2)
                    select OptionsID, ProductsID, EmployersID, OptionName, OptionDisplayOrder, OptionProcessOrder, 
                      CarriersID, HomeZipEligibiltyType, WorkZipEligibilityType, LocationZipEligibilityType, DependencyProductFlag, 
                      LockInMonths, LockOutMonths, SalaryMultiple, FlatAmount, EOI_Step_Limit, MaximumStep, OptOutFlag, 
                      GrandFatherOptionFlag, PCP1Flag, PCP2Flag, CarrierLink, CarrierLinkDescription, PhysicianFindLink, EmployerKey, 
                      SalaryFreezeFlag, CreditCostFlag, AgeReduceRuleID, CostAgeReduceRuleID, SegmentedCoverageAmountRuleID, 
                      SegmentedCoverageAmountFlag, StudentAge, NonStudentAge, OptionStartAppFlag, OptionStartDate, 
                      OptionTerminationAppFlag, OptionTerminationDate, PolicyNumber, GroupNumber, SalaryEligibilityFlag, SalaryMinCheckFlag, 
                      SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, 
                      SalaryEligibilityMaxProcessFlag, GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
                      DataChangeDate, AuditLogonID, HIPAAPlanName, PolicyNumber2
                    from NextYearOptions
                    where OptionsID = @OptionsID
                end

            select @status = @@error
            if @status <> 0
                begin
                    close cOpts
                    deallocate cOpts

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            exec @status = RollOver_OptionsAdditionalTables @OptionsID

            if @status <> 0
                begin
                    close cOpts
                    deallocate cOpts

                    --ROLLBACK TRANSACTION
                    return (@status)
                end


            fetch next from cOpts into @OptionsID
        end
    close cOpts
    deallocate cOpts


    

    /** DefaultProductCoverage **/
    delete DefaultProductCoverage where ProductsID = @ProductsID
    select @status = @@error
    if @status <> 0 
        begin
            -- ROLLBACK TRANSACTION
            return (@status)
        end

    insert into DefaultProductCoverage (ProductsID, EmployersID, ProcessOrder, DefaultOptionsID, DefaultCoverageLevelsID, DefaultCoverageAmount, 
        EmployerKey, DataChangeDate, AuditLogonID)
    select ProductsID, EmployersID, ProcessOrder, DefaultOptionsID, DefaultCoverageLevelsID, DefaultCoverageAmount, 
        EmployerKey, DataChangeDate, AuditLogonID
    from NextYearDefaultProductCoverage
    where ProductsID = @ProductsID

    select @status = @@error
    if @status <> 0 
        begin
            -- ROLLBACK TRANSACTION
            return (@status)
        end


/**** Exchange Table update for column mapping for Products. See the EE_TABLE and EE_COLUMN tables to understand the mappings  ***/
	
	Declare @PIColumnMapID int, @MaxColumnMapID int, @EmployersID int

	Select @EmployersID = EmployersID from NextYearProducts Where ProductsID = @ProductsID

	Delete from Exg_Column_Map
		Where	PI_Campus_Employers_ID = @EmployersID	and
				EE_Column_ID= 4 and
				PI_Campus_Value = @ProductsID 
	
	select @status = @@error
	if @status <> 0
	begin
	    --ROLLBACK TRANSACTION
	    return (@status)
	end
	
	-- Introduce a Cursor to loop through records and process them.

	Select @MaxColumnMapID = Max(PI_Column_Map_ID) from Exg_Column_Map
	
	Declare ExgProducts insensitive cursor for
		Select PI_Column_Map_ID
		From Exg_Column_Map
		Where	PI_Campus_Employers_ID = @EmployersID	and
			EE_Column_ID= 7 and
			PI_Campus_Value = @ProductsID 
	
	Open ExgProducts
	fetch next from ExgProducts into @PIColumnMapID
	While(@@fetch_status=0)
	begin
	
		set @MaxColumnMapID = @MaxColumnMapID +1
	
		Insert into Exg_Column_Map(PI_Column_Map_ID,EE_Column_ID,PI_Campus_Employers_ID,
		PI_Campus_Value,PI_Third_Party_Application_ID,PI_Third_Party_Value,PI_Data_Change_Date,
		PI_Audit_Logon_ID)
		Select @MaxColumnMapID,4,PI_Campus_Employers_ID,PI_Campus_Value,PI_Third_Party_Application_ID,
		PI_Third_Party_Value,getdate(),PI_Audit_Logon_ID
		from Exg_Column_Map 
		Where	PI_Column_Map_ID = @PIColumnMapID
		
		select @status = @@error
		if @status <> 0
		begin
		    --ROLLBACK TRANSACTION
		    return (@status)
		end
	
	fetch next from ExgProducts into @PIColumnMapID
	
	end
	
	Close ExgProducts
	Deallocate ExgProducts




    --COMMIT TRANSACTION 
    return 0
GO
