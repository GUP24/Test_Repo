
   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_MoveDependentCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MoveDependentCoverage]
GO

/***********************************************************************************
MODIFICATION HISTORY

    12/6/2001	kbeke		Update Dependent coverages related to a specified persons coverage
    1/31/2002	kbeke		Dynamically determine NextYearPlanStartDtae
							add condition isnull(SynchFlag, 0)
    2/4/2002	kbeke		Don't ever update App tables
							Updating how beneficiaries coverage percents works

    5/21/2002	kbeke		Updating for v4.0 
    11/06/2002	kbeke		v4.5
    03/20/2003	kbeke		v5.0

***********************************************************************************/



CREATE procedure dbo.RollOver_MoveDependentCoverage (
    @EmployersID int, 
    @NYPersonsCoverageID int,
    @PersonsCoverageID int 
)

as

declare	@status int,
	@PersonsID int,
	@ProductsID int, 
	@DependentsID int,
	@NYDependentCoveragesID int,
	@DependentCoveragesID int,
	@CoverageChangeDate smalldatetime,
	@AppDepRecordID int,
	@AppPersonRecordID int, 
	@PlanStartDate smalldatetime,
	@NYCoverageBeginDate smalldatetime,
	@NYCoverageEndDate smalldatetime,
	@CYCoverageEndDate smalldatetime,
	@CYPlanEndDate smalldatetime

set nocount on

--BEGIN TRANSACTION


	select	@PlanStartDate = r.ProductPlanStartDate 
	from	NextYearProducts r
		inner join NextYearPersonCoverage c on r.ProductsID = c.ProductsID
	where	c.PersonsCoverageID = @NYPersonsCoverageID

    select	@CYPlanEndDate 		= ProductPlanEndDate,
			@CYCoverageEndDate 	= pc.CoverageEndDate
	from	Products p
		inner join PersonCoverage pc on p.ProductsID = pc.ProductsID
	where	PersonsCoverageID = @PersonsCoverageID
	
	declare	cDep cursor for 
		select	dc.DependentCoveragesID, dc.DependentsID, dc.CoverageChangeDate, dc.CoverageBeginDate, dc.CoverageEndDate
		from	NextYearDependentCoverage dc 
		where	dc.PersonsCoverageID = @NYPersonsCoverageID
        

	open cDep
	fetch next from cDep into @NYDependentCoveragesID, @DependentsID, @CoverageChangeDate, @NYCoverageBeginDate, @NYCoverageEndDate
	while @@fetch_status = 0
		begin

            -- If exists in DepCov or AppDepCov use that dependentcoveragesid
/*
            set @DependentCoveragesID = null
            if exists (select * from DependentCoverage where DependentsID = @DependentsID and PersonsCoverageID = @PersonsCoverageID)
                begin
                    select @DependentCoveragesID = DependentCoveragesID
                    from DependentCoverage 
                    where DependentsID = @DependentsID and PersonsCoverageID = @PersonsCoverageID
                end
            else if exists (select * from AppDependentCoverage where DependentsID = @DependentsID and PersonsCoverageID = @PersonsCoverageID)
                begin
                    select @DependentCoveragesID = DependentCoveragesID
                    from AppDependentCoverage
                    where DependentsID = @DependentsID and PersonsCoverageID = @PersonsCoverageID
                end
            else 
                begin
                    exec util_DetermineNewDependentCoveragesID @DependentCoveragesID OUTPUT
                end
*/
	exec stp_s_newid 7, 1, 0, 0, 0, @DependentsID, @PersonsCoverageID, -5, @DependentCoveragesID output

		            select @status = @@error
	            	if @status <> 0
				begin
					close cDep
					deallocate cDep
					return (@status)
				end

		            if @DependentCoveragesID is null
				begin    -- problem, we don't know which person this record relates too!
					close cDep
					deallocate cDep
					return (@status)
				end

			if datediff(day, @CoverageChangeDate, @PlanStartDate) >= 0
				begin    -- put in depcoverage
				
					if exists (select * from DependentCoverage where DependentCoveragesID = @DependentCoveragesID)
						begin    --update
							if (@NYCoverageBeginDate = @NYCoverageEndDate and @NYCoverageEndDate = @PlanStartDate and @CYCoverageEndDate is null)
								begin
									update	DependentCoverage
									set	CoverageEndDate = @CYPlanEndDate, 
										eeElectionTypeID = 6, 
										eeEventID = 33, 
										EventDate = GetDate(), 
										TerminationAssignmentDate = GetDate(),
										AssignmentDate = GetDate(), 
										ReasonText = 'Rollover - NY coverage was termed as of plan start', 
										DataChangeDate = GetDate(), 
										AuditLogonID = -5
									from	NextYearDependentCoverage ny
									where	ny.DependentCoveragesID = @NYDependentCoveragesID
										and DependentCoverage.DependentCoveragesID = @DependentCoveragesID
								end
							else if (@NYCoverageBeginDate = @NYCoverageEndDate and @NYCoverageEndDate = @PlanStartDate and @CYCoverageEndDate is not null)
								begin
									print '--Skipping Dependent Coverage ' + cast(@DependentCoveragesID as varchar)
								end
							else
								begin
									update	DependentCoverage
									set	DependentsID = ny.DependentsID, 
										PersonsCoverageID = @PersonsCoverageID, 
										EmployersID = ny.EmployersID, 
										ProductStartDate = ny.ProductStartDate, 
										CoverageBeginDate = ny.CoverageBeginDate, 
										CoverageChangeDate = ny.CoverageChangeDate, 
										CoverageEndDate = ny.CoverageEndDate, 
										PseudoSSN = ny.PseudoSSN, 
										eeElectionTypeID = ny.eeElectionTypeID, 
										eeEventID = ny.eeEventID, 
										EventDate = ny.EventDate, 
										PCPName1 = ny.PCPName1, 
										PCPName2 = ny.PCPName2, 
										EstPCP1Patient = ny.EstPCP1Patient,
										EstPCP2Patient = ny.EstPCP2Patient, 
										AssignmentDate = ny.AssignmentDate, 
										OverAgeCoverageFlag = ny.OverAgeCoverageFlag, 
										PriorCoverageMonth = ny.PriorCoverageMonth, 
										ReasonID = ny.ReasonID, 
										ReasonText = ny.ReasonText, 
										EmployerKey = ny.EmployerKey, 
										DataChangeDate = ny.DataChangeDate, 
										AuditLogonID = ny.AuditLogonID,
										ProductsID = ny.ProductsID,
										OptionsID = ny.OptionsID,
										eeCoverageLevelsID = ny.eeCoverageLevelsID,
										CarrierStartDate = ny.CarrierStartDate,
										CarrierTerminationDate = ny.CarrierTerminationDate,
										ProdOptCovTerminationDate = ny.ProdOptCovTerminationDate
									from	NextYearDependentCoverage ny
									where	ny.DependentCoveragesID = @NYDependentCoveragesID
										and DependentCoverage.DependentCoveragesID = @DependentCoveragesID
								end
						end
					else    -- insert
						begin
							if ((@NYCoverageBeginDate <> @NYCoverageEndDate and @NYCoverageEndDate <> @PlanStartDate) or @NYCoverageEndDate is null)
								begin
									insert into DependentCoverage (DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
										CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
										PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, 
										PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, 
										DataChangeDate, AuditLogonID, ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate,
										CarrierTerminationDate, ProdOptCovTerminationDate)
									select	@DependentCoveragesID, DependentsID, @PersonsCoverageID, EmployersID, ProductStartDate, 
										CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
										PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, 
										PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, 
										DataChangeDate, AuditLogonID, ProductsID, OptionsID, eeCoverageLevelsID,CarrierStartDate,
										CarrierTerminationDate,	ProdOptCovTerminationDate
									from	NextYearDependentCoverage 
									where	DependentCoveragesID = @NYDependentCoveragesID
								end
							else
								begin
									print '--Skipping Dependent Coverage ' + cast(@DependentCoveragesID as varchar)
								end
						end
			
				end
			else    -- put in appdepcoverage
				begin
					select	@AppPersonRecordID = AppPersonRecordID 
					from	AppPersonCoverage
					where	PersonsCoverageID = @PersonsCoverageID
						and CoverageChangeDate = @CoverageChangeDate

					--select @AppDepRecordID = isnull(max(AppDepRecordID), 0) + 1 from AppDependentCoverage
					exec stp_s_newid 8, 1, 0, 0, 0, 0, 0, -5, @AppDepRecordID output

					insert into	AppDependentCoverage
						(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
						CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
						PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
						eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
						SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
						ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
						select	@AppDepRecordID, @DependentCoveragesID, DependentsID, @PersonsCoverageID, EmployersID, ProductStartDate, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
							PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
							/*eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, */
							1, -20 /* indicate yearend rollover */, EventDate, null, null, null, 
							(select isnull(max(SaveOrder), 0) + 1 from AppDependentCoverage where DependentCoveragesID = @DependentCoveragesID), 
							PriorCoverageMonth, ReasonID, ReasonText, @AppPersonRecordID, DataChangeDate, AuditLogonID,
							ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate
					from	NextYearDependentCoverage 
					where	DependentCoveragesID = @NYDependentCoveragesID


				end
			
			select @status = @@error
			if @status <> 0
				begin
					close cDep
					deallocate cDep
					return (@status)
				end

			fetch next from cDep into @NYDependentCoveragesID, @DependentsID, @CoverageChangeDate, @NYCoverageBeginDate, @NYCoverageEndDate
		end
	close cDep
	deallocate cDep

	select @status = @@error
	if @status <> 0
		begin
			return (@status)
		end

    /**  Now do Beneficiary Coverages **/
    -- First delete from current year if there is any, and there aren't any in next year
    -- 2/19/02 actually, don't delete,update percentage to 0, and isprimary to 2

    -- To make the job easier, get the PersonsID & ProductsID that is being dealt with
    select @PersonsID = PersonsID, @ProductsID = ProductsID from NextYearPersonCoverage where PersonsCoverageID = @NYPersonsCoverageID

    update b
    set IsPrimary = 2,
        Percentage = 0, 
        AssignmentDate = getdate()
    from BeneficiaryCoveragePercents b 
    where b.PersonsID = @PersonsID and b.ProductsID = @ProductsID
    and b.DependentsID not in (select DependentsID from NextYearBenCvgPer where PersonsID = @PersonsID and ProductsID = @ProductsID)


    -- Then insert/update new percentages
    declare cBen cursor for
        select b.DependentsID 
        from NextYearBenCvgPer b 
        where b.PersonsID = @PersonsID and b.ProductsID = @ProductsID

    open cBen
    fetch next from cBen into @DependentsID
    while @@fetch_status = 0
        begin

            if exists (select * from BeneficiaryCoveragePercents where PersonsID = @PersonsID and ProductsID = @ProductsID and DependentsID = @DependentsID)
                begin    -- update
                    update b
                    set PersonsID = ny.PersonsID, 
                        ProductsID = ny.ProductsID, 
                        EmployersID = ny.EmployersID, 
                        IsPrimary = ny.IsPrimary, 
                        Percentage = ny.Percentage, 
                        AssignmentDate = ny.AssignmentDate, 
                        DataChangeDate = ny.DataChangeDate, 
                        AuditLogonID = ny.AuditLogonID
                    from NextYearBenCvgPer ny inner join BeneficiaryCoveragePercents b on ny.DependentsID = b.DependentsID and 
                        ny.PersonsID = b.PersonsID and ny.ProductsID = b.ProductsID
                    where ny.PersonsID = @PersonsID and ny.ProductsID = @ProductsID
                    and ny.DependentsID = @DependentsID 
                end
            else    --insert
                begin
                    insert into BeneficiaryCoveragePercents (DependentsID, PersonsID, ProductsID, EmployersID, IsPrimary, 
                        Percentage, AssignmentDate, DataChangeDate, AuditLogonID)
                    select DependentsID, PersonsID, ProductsID, EmployersID, IsPrimary, Percentage, AssignmentDate, DataChangeDate, AuditLogonID
                    from NextYearBenCvgPer
                    where DependentsID = @DependentsID and PersonsID = @PersonsID and ProductsID = @ProductsID
                end

                select @status = @@error
                if @status <> 0
                    begin
                        close cBen
                        deallocate cBen

                        --ROLLBACK TRANSACTION
                        return (@status)
                    end


            fetch next from cBen into @DependentsID
        end
    close cBen
    deallocate cBen

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end






--COMMIT TRANSACTION
return (0)
GO
