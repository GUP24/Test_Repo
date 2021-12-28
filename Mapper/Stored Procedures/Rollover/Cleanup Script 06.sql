
DECLARE     @EmployersID int, 
    @PlanStartDate smalldatetime

SET @EmployersID = 80
SET @PlanStartDate = '1/1/2007'

    declare @status int, @FVID int

  --  BEGIN TRANSACTION



    /** NextYearDependentCoverage **/

    delete dc
    from NextYearDependentCoverage dc inner join NextYearPersonCoverage pc on dc.PersonsCoverageID = pc.PersonsCoverageID
        inner join NextYearProducts p on pc.ProductsID = p.ProductsID
    where pc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
        --    ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYEarPendingPersLevelCoverage **/
    delete pplc
    from NextYearPendingPersLevelCoverage pplc inner join NextYearOptionsLevels ol on pplc.OptionsLevelsID = ol.OptionsLevelsID
        inner join NextYearProducts p on ol.ProductsID = p.ProductsID
    where pplc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
      --      ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYear PendingPersCoverage **/
    delete ppc
    from NextYearPendingPersCoverage ppc inner join NextYearProducts p on ppc.ProductsID = p.ProductsID
    where ppc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** RejectedNYPendingPersCoverage **/
    delete rppc
    from RejectedNYPendingPersCoverage rppc inner join NextYearProducts p on rppc.ProductsID = p.ProductsID
    where rppc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate 

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end



    /** NextYearBenCvgPer **/

    delete bc 
    from NextYearBenCvgPer bc inner join NextYearProducts p on bc.ProductsID = p.ProductsID
    where p.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYEarPersonsLevelCoverage **/
    delete plc
    from NextYearPersonsLevelCoverage plc inner join NextYearOptionsLevels ol on plc.OptionsLevelsID = ol.OptionsLevelsID
        inner join NextYearProducts p on ol.ProductsID = p.ProductsID
    where plc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** NextYearPersonCoverage **/
    delete pc
    from NextYearPersonCoverage pc inner join NextYearProducts p on pc.ProductsID = p.ProductsID
    where pc.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end



    /** NextYearEmpLocationOptions **/
    delete lo 
    from NextYearEmpLocationOptions lo inner join NextYearOptions o on lo.OptionsID = o.OptionsID
        inner join NextYearProducts p on o.ProductsID = p.ProductsID
    where p.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYEarEmpStateOpts **/
    delete so
    from NextYEarEmpStateOpts so inner join NextYearOptions o on so.OptionsID = o.OptionsID 
        inner join NextYearProducts p on o.ProductsID = p.ProductsID
    where p.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearEmpZipCodesOpts **/
    delete zo
    from NextYearEmpZipCodesOpts zo inner join NextYearOptions o on zo.OptionsID = o.OptionsID
        inner join NextYearProducts p on o.ProductsID = p.ProductsID
    where zo.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** NextYEarEmployersZipCodes **/

    if ( (select count(*) from NextYearEmpZipCodesOpts zo where zo.EmployersID = @EmployersID ) = 0 )
        begin

            delete NextYEarEmployersZipCodes where EmployersID = @EmployersID
            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end
        end




    /** NextYearFormulaValues & NextYearFormulaValCosts **/

    declare f cursor for 
        select FormulaValuesID 
        from NextYearFormulaValues f inner join NextYearProducts p on f.ProductsID = p.ProductsID
        where f.EmployersID = @EMployersID and p.ProductPlanStartDate = @PlanStartDate

    open f
    fetch next from f into @FVID
    while @@fetch_status = 0
        begin
            delete NextYearFormulaValues where FormulaValuesID = @FVID

            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end

            delete NextYearFormulaValCosts where FOrmulaValuesID = @FVID

            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end


            fetch next from f into @FVID
        end
    close f
    deallocate f


    /** NextYearFormula **/

    delete f
    from NextYearFormula f inner join NextYearProducts p on f.ProductsID = p.ProductsID
    where f.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** NextYearOptionsCvgLevles **/
    delete co 
    from NextYearOptionsCvgLevels co inner join NextYearOptions o on co.OptionsID = o.OptionsID
        inner join NextYearProducts p on o.ProductsID = p.ProductsID
    where co.EmployersID = @EmployersID  and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearEmpNegOptions **/

    delete en 
    from NextYearEmpNegOptions en inner join NextYearProducts p on en.ProductsID = p.ProductsID
    where en.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
---            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearClassesOptions **/

    delete co 
    from NextYearClassesOptions co inner join NextYearProducts p on co.ProductsID = p.productsID
   where co.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYEarDefaultProductCoverage **/
    delete nd
    from NextYearDefaultProductCoverage nd inner join NextYearProducts p on nd.ProductsID = p.ProductsID
    where nd.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearOptionsLevelsText **/
    delete lt
    from NextYearOptionsLevelsText lt inner join NextYearProducts p on lt.ProductsID = p.ProductsID
    where lt.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearOptionsLevels **/
    delete lt
    from NextYearOptionsLevels lt inner join NextYearProducts p on lt.ProductsID = p.ProductsID
    where lt.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end



    /** NextYearOptions **/
    delete o
    from NextYearOptions o inner join NextYearProducts p on o.ProductsID = p.ProductsID
    where o.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearAgeEmpProductCarrier **/
    delete a
    from NextYearAgeEmpProductCarrier a inner join NextYearProducts p on a.ProductsID = p.ProductsID
    where a.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearDependencyProducts **/

    delete d
    from NextYearDependencyProducts d inner join NextYearProducts p on d.PrimaryProductID = p.ProductsID
    where d.EmployersID = @EmployersID and p.ProductPlanStartDate = @planStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** NextYearEmployersWaitingRule **/
    delete w
    from NextYearEmployersWaitingRule w inner join NextYearProducts p on w.ProductID = p.productsID
    where w.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearEventsProductsConfig **/
    delete v
    from NextYearEventsProductsConfig v inner join NextYearProducts p on v.ProductsID = p.productsID
    where v.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartdate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** NextYearSegmentedCoverageAmounts **/
    delete s
    from NextYearSegmentedCoverageAmount s inner join NextYearProducts p on s.ProductsID = p.ProductsID
    where s.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** EmployersCustomizeMessage **/
    delete c 
    from EmployersCustomizeMessage c inner join NextYearProducts p on c.ProductsID = p.ProductsID
    where c.CurrentAEFlag = 1 and c.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    /** OEDefaults **/

    delete o

    from OEDefaults o inner join NextYearProducts p on o.productsID = p.ProductsID
    where o.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** OEDefaultReplaceOptions **/
    delete o
    from OEDefaultReplaceOptions o inner join NextYearProducts p on o.productsID = p.ProductsID
    where o.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** OEScheduleProducts **/
    delete o
    from OEScheduleProducts o inner join nextYearProducts p on o.productsID = p.ProductsID
    where p.EmployersID = @EmployersID and p.ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** OESchedules **/

    delete OESchedules 
    where EmployersID = @EmployersID 
    and OESchedulesID not in (select OESchedulesID from OEScheduleProducts where EmployersID = @EmployersID)

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end

    /** OEEmployerPlanInfo **/
    delete OEEmployerPlanInfo
    where EmployersID = @EmployersID
    and OEEmployerPlanInfoID not in (select OEEmployerPlanInfoID from OESchedules where EmployersID = @EmployersID)

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** NextYearProducts **/
    delete NextYearProducts where EmployersID = @EmployersID and ProductPlanStartDate = @PlanStartDate

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end



    /** NextYearSalaries **/

    delete s
    from NextYearSalaries s inner join Persons p on s.PersonsID = p.PersonsID
        left join OESchedules o on p.EmployersLocationID = o.EmployersLocationID and p.eeClassID = o.eeClassID
    where p.EmployersID = @EmployersID
    and o.EmployersID = @EMployersID and o.OESchedulesID is null

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    /** PersonForcedStep **/

    delete s
    from PersonForcedStep s inner join Persons p on s.PersonsID = p.PersonsID
        left join OESchedules o on p.EmployersLocationID = o.EmployersLocationID and p.eeClassID = o.eeClassID
    where p.EmployersID = @EmployersID and s.eeEventsID in (2,31) 
    and o.EmployersID = @EmployersID and o.OESchedulesID is null

    select @status = @@error
    if @status <> 0
        begin
--            ROLLBACK TRANSACTION
            PRINT (@status)
        end


    if ( ( (select count(*) from NextYearProducts where EmployersID = @EmployersID and ProductPlanStartDate > @PlanStartDate) = 0) 
        and 
         ( (select count(*) from NextYearSalaries s inner join Persons p on s.PersonsID = p.PersonsID where p.EmployersID = @EmployersID ) = 0 )
        ) 
        begin

            /** NextYearPayCalendar **/
        
            delete NextYearPayCalendar where PayCycleID in (select PayCycleID from nextYEarPayCycle where EmployersID = @EmployersID)
            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end


            /** NextYearPayCycle **/
        
            delete NextYearPayCycle where EmployersID = @EmployersID
            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end



            /** NextYearSalLabels **/
            delete NextYearSalLabels where EmployersID = @EmployersID
            select @status = @@error
            if @status <> 0
                begin
--                    ROLLBACK TRANSACTION
                    PRINT (@status)
                end
        end



--    COMMIT TRANSACTION

