   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_MoveCensus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MoveCensus]
GO
/***********************************************************************************
MODIFICATION HISTORY

    12/04/2001    	kbeke   	Update Coverages, Persons, etc
    11/05/2002    	kbeke   	v4.5
    03/20/2003    	kbeke   	v5.0
    06/15/2005		scudd		Added change for pending product dependency
    02/22/2007		rcollins	Changes per ITG #48655 (TD #5589)
	    						"A"	End DependentCoverage in CY when no DC exists in NY
	    						"B"	Set DC Product, Option, CoverageLevelsID = PC
    							"C" Update DependentProductOptions
    04/05/2007		rcollins	Fixed issue with DC records being updated which have already
    							termed.
    							Fixed issue with Coverage End date being populated with
    							productplanenddate AFTER RO of Products and not before
    							Code now uses ProductPlanStartDate - 1 Day
***********************************************************************************/

CREATE procedure dbo.RollOver_MoveCensus (
    @EmployersID int, 
    @PlanStartDate smalldatetime
)

as 

declare	@status int, 
	@NYPersonsCoverageID int,
	@PersonsID int,
	@PersonsCoverageID int,
	@Counter int,
	@ProductsID int,
	@eeElectionTypeID int,
	@CoverageRecordCount int

set nocount on

    --BEGIN TRANSACTION
    /*******************
		 02/22/2007	rcollins
		 Change "A"
		 Added code to end DependentCoverage in CY when no DC exists in NY
		 BEGIN MODS
	********************/
		PRINT 'RollOver_MoveDependentCoverage - Dependent not covered in next plan year -- Started!'
	
		update	dc
		set		dc.CoverageEndDate = dateadd(d,-1,prd.productplanstartdate),
				dc.TerminationAssignmentDate = getdate(),
				dc.CarrierTerminationDate = prd.productplanenddate,
				dc.ProdOptCovTerminationDate = prd.productplanenddate,
				reasontext = 'Rollover - Dependent not covered in next plan year',
				auditlogonid = -5
		from	dependentcoverage dc
				inner join personcoverage pc on dc.personscoverageid = pc.personscoverageid
				inner join products prd on pc.productsid = prd.productsid
				inner join nextyearproducts nyprd on prd.productsid = nyprd.productsid
				inner join nextyearpersoncoverage nypc on pc.personsid = nypc.personsid and pc.productsid = nypc.productsid
				left join nextyeardependentcoverage nydc on nypc.personscoverageid = nydc.personscoverageid and dc.dependentsid = nydc.dependentsid
		where	dc.employersid = @EmployersID
		and 	nydc.dependentsid is null
		and 	(dc.coverageenddate is null or dc.coverageenddate > getdate())
		and 	(pc.coverageenddate is null or pc.coverageenddate > getdate())
		and 	pc.coverageenddate is null
		and 	nyprd.productplanstartdate = @PlanStartDate
	
		PRINT 'RollOver_MoveDependentCoverage - Dependent not covered in next plan year -- Completed!'
		
	/*******************
		 02/22/2007	rcollins
		 END CHANGE "A" MODS
	********************/


    /** Persons PayCycle 
        11/5/02 ... we need to do some translation due to paycycleids not matching between years **/
    update p
    set PayCycleID = pc.PayCycleID,
        AuditLogonID = nys.AuditLogonID
    from Persons p inner join NextYearSalaries nys on p.PersonsID = nys.PersonsID
        inner join NextYearPayCycle nypc on nys.PayCycleID = nypc.PayCycleID
        inner join PayCycle pc on nypc.EmployersID = pc.EmployersID and nypc.EmployerKey = pc.EmployerKey
    where p.EmployersID = @EmployersID

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end


    /** Persons Salaries  **/
    update psv
    set Salary1Value = nys.Salary1Value, 
        Salary2Value = nys.Salary2Value, 
        Salary3Value = nys.Salary3Value, 
        Salary4Value = nys.Salary4Value, 
        Salary5Value = nys.Salary5Value, 
        Salary6Value = nys.Salary6Value, 
        Salary7Value = nys.Salary7Value, 
        AuditLogonID = nys.AuditLogonID
    from PersonSalaryValue psv
        inner join NextYearSalaries nys on psv.PersonsID = nys.PersonsID
        inner join Persons p on nys.PersonsID = p.PersonsID
    where p.EmployersID = @EmployersID

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end

    /** Coverages .... **/
    select @Counter = 1, @CoverageRecordCount = (select count(*)
        from NextYearPersonCoverage npc inner join NextYearProducts r on npc.ProductsID = r.ProductsID
        where npc.EmployersID = @EmployersID
        and r.ProductPlanStartDate = @PlanStartDate)

    declare cPC cursor fast_forward for
        select npc.PersonsCoverageID, npc.PersonsID, npc.ProductsID
        from NextYearPersonCoverage npc inner join NextYearProducts r on npc.ProductsID = r.ProductsID
        where npc.EmployersID = @EmployersID
        and r.ProductPlanStartDate = @PlanStartDate

    open cPC
    fetch next from cPC into @NYPersonsCoverageID, @PersonsID, @ProductsID
    while @@fetch_status = 0
        begin

	select 'Person: ' + cast(@personsid as varchar) + ' - NYPersonCoverageID: ' + cast(@NYPersonsCoverageID as varchar) + ' - '+ cast(@Counter as varchar) + ' of ' + cast(@CoverageRecordCount as varchar) + ' -- ' + cast(cast(@Counter as decimal) / cast(@CoverageRecordCount as decimal) * 100 as varchar) + '%'
	set @Counter = @Counter + 1

            exec @status = RollOver_MovePersonCoverage @NYPersonsCoverageID, @PersonsCoverageID OUTPUT

            if @status <> 0
                begin
                    close cPC
                    deallocate cPC

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            /** PersonsLevelCoverage **/
            exec @status = RollOver_MovePersonsLevelCoverage @NYPersonsCoverageID, @PersonsCoverageID 

            if @status <> 0 
                begin
                    close cPC
                    deallocate cPC

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            /** NextYearDependentCoverage & NextYearBenCvgPer  **/
            exec @status = RollOver_MoveDependentCoverage @EmployersID, @NYPersonsCoverageID, @PersonsCoverageID


            if @status <> 0
                begin
                    close cPC
                    deallocate cPC

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            /** NextYear PendingPersCoverage **/
	if (select count(*) from nextyearpendingperscoverage where personsid = @personsid and productsid = @productsid) > 1
	begin
		declare csr cursor fast_forward for
		select eeElectionTypeID from nextyearpendingperscoverage where personsid = @personsid and productsid = @productsid
		open csr
		fetch next from csr into @eeElectionTypeID
		while @@fetch_status = 0
		begin
		            exec @status = RollOver_MovePendingPersCoverage @NYPersonsCoverageID, @eeElectionTypeID, @PersonsCoverageID
			fetch next from csr into @eeElectionTypeID
		end
		close csr
		deallocate csr
	end
	else
	begin
		select @eeElectionTypeID = eeElectionTypeID from nextyearpendingperscoverage where personsid = @personsid and productsid = @productsid
	            exec @status = RollOver_MovePendingPersCoverage @NYPersonsCoverageID, @eeElectionTypeID, @PersonsCoverageID
	end


            if @status <> 0
                begin
                    close cPC
                    deallocate cPC

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            fetch next from cPC into @NYPersonsCoverageID, @PersonsID, @ProductsID

        end
    close cPC
    deallocate cPC


    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end


	/*******************
		 02/22/2007	rcollins
		 Change "B"
		 Set DC Product, Option, CoverageLevelsID = PC
		 BEGIN MODS
	********************/

	update dc
	set	productsid = pc.productsid,
		optionsid = pc.optionsid,
		prodoptcovterminationdate = pc.prodoptcovterminationdate,
		eeCoveragelevelsid = pc.eeCoveragelevelsid,
		Auditlogonid = -5,
		ReasonText = 'Rollover - Set OptionsID for DC = OptionsID PC'
	from personcoverage pc
			inner join dependentcoverage dc
			on pc.personscoverageid = dc.personscoverageid
	where
		(
			isnull(pc.productsid,0) != isnull(dc.productsid,0)
				or
			isnull(pc.optionsid,0) != isnull(dc.optionsid,0)
				or
			isnull(pc.prodoptcovterminationdate,'') != isnull(dc.prodoptcovterminationdate,'')
				or
			isnull(pc.eeCoveragelevelsid,0) != isnull(dc.eeCoveragelevelsID,0)
		)
	and pc.EmployersID = @EmployersID
	-- ITG #xxxxx
	-- Fixed issue with RO updating dc records which have termed already
	and dc.coverageenddate is null
	
	/*******************
		 02/22/2007	rcollins
		 END CHANGE "B" MODS
	********************/
	
	
	
	/*******************
		 02/22/2007	rcollins
		 Change "C"
		 Update DependentProductOptions
		 BEGIN MODS
	********************/
	
	declare @dte1 as datetime
	declare @dte2 as datetime
	
	SET @dte1 = dateadd(d,-1,getdate())
	SET @dte2 = dateadd(d,1,@dte1)

	create table #t
	(
		RecordID int,
		DependentCoveragesID int,
		dcCoverageEndDate datetime,
		dcpoCoverageEndDate datetime,
		dcProductsID int,
		dcpoProductsID int,
		dcOptionsID int,
		dcpoOptionsID int
	)
		


	INSERT into #t (DependentCoveragesID,dcCoverageEndDate,dcpoCoverageEndDate,
				dcProductsID,dcpoProductsID,dcOptionsID,dcpoOptionsID)

	SELECT  dc.DependentCoveragesID, dc.CoverageEndDate, dcpo.CoverageEndDate AS DCPOEndDate,
		dc.ProductsID,dcpo.ProductsID, dc.OptionsID, dcpo.OptionsID
	FROM 	DependentCoverage dc 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
	    	INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE 	((datediff(day, @dte1, dc.DataChangeDate) >= 0 
			AND datediff(day,@dte2, dc.DataChangeDate) <= 0)
	    	OR (datediff(day, @dte1, pc.DataChangeDate) >= 0 
			AND datediff(day, @dte2, pc.DataChangeDate) <= 0)
	)
	AND	(
		ISNULL(dc.CoverageEndDate,@PlanStartDate) != ISNULL(dcpo.CoverageEndDate,@PlanStartDate)
		OR
		ISNULL(dc.ProductsID,0) != ISNULL(dcpo.ProductsID,0)
		OR
		ISNULL(dc.OptionsID,0) != ISNULL(dcpo.OptionsID,0)
		)
	AND	dc.[EmployersID] = @EmployersID
	
	
	UPDATE 	dcpo
	SET 	ProductsID = CASE WHEN ISNULL(t.dcProductsID,0) != ISNULL(t.dcpoProductsID,0) THEN t.dcProductsID ELSE t.dcpoProductsID END,
			OptionsID = CASE WHEN ISNULL(t.dcOptionsID,0) != ISNULL(t.dcpoOptionsID,0) THEN t.dcOptionsID ELSE t.dcpoOptionsID END,
			CoverageEndDate = CASE WHEN ISNULL(t.dcCoverageEndDate,@PlanStartDate) != ISNULL(t.dcpoCoverageEndDate,@PlanStartDate) THEN t.dcCoverageEndDate ELSE t.dcpoCoverageEndDate END,
			DepCovDataChangeDate = dc.DataChangeDate, 
			DataChangeDate = getdate()
	FROM 	DependentCoverageProductOption dcpo
			INNER JOIN DependentCoverage dc
				on dc.DependentCoveragesID = dcpo.DependentCoveragesID
			INNER JOIN #t t
				on t.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE	dc.[EmployersID] = @EmployersID
	

	DROP TABLE #t
	
	/*******************
		 02/22/2007	rcollins
		 END CHANGE "C" MODS
	********************/
	
    --COMMIT TRANSACTION

    return (0)

