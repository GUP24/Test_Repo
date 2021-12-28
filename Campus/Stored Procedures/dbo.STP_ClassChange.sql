
if exists (select * from sysobjects where id = object_id(N'[dbo].[STP_ClassChange]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[STP_ClassChange]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR		:Validation of current coverage due to Class Change
CAMPUS VERSION	:4.5
DATE CREATED	:01/12/2001
AUTHOR		:Pradeep Kumar
DESCRIPTION	:Will terminate the coverage for product if Product is no more eligible
		due to class change. This will terminate all coverage from current year 
		and next year. 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
10/18/2002	Pradeep Kumar	Check for Negative Options is added before terminating Coverage
03/24/2003	sdarisipudi	Already Terminated COBRA Coverage for Dependent Should not be processed 
				during Class Change event for Person (may be during Person Termination also)
02/11/2004	yogesh		added flex related changes to the stored procedure
07/06/2004	subhash		Dependent coverage termination fixed #TD 1098
04/26/2005	yogesh		changed the COBRA call to ensure that it gets processed for the person and 
						dependent at the same time, added one more input parameter to the stored procedure.
********************************************************************************/
CREATE PROCEDURE DBO.STP_ClassChange
(
	@PersonsID int, 
	@AuditLogonID int
)

As

Set nocount on
--Select 'Class'
Declare @PClassID int, @eeClassID int, @EventDate smalldatetime, @EmployersID int, @ProductsID int, @OptionsID int, 
	@eeTermWaitingRulesID int, @effenddate smalldatetime, @DependentsID int, @PersonsCoverageID int,
	@AppPersonRecordID int, @PendingPersrecordID int, @CLID int, @PCID int, @EffDate smallDatetime, @NegOptionsID int,
	@DependentCoverageID Int, @AppDeprecordID Int, @RecordCount Int

Declare @CreditProcessFlag tinyint
Set @CreditProcessFlag = 0
Select @PClassID = PreviouseeClassID , @eeClassID = eeClassID, @EventDate = ClassDate, @EmployersID = EmployersID 
	From Persons where PersonsID = @PersonsID
-- for each product/option for person, is it available for the classid
--Changed the Select for the cursor not to include producttypeid = 12,13 -- for flex , yogesh
declare cProd11 cursor STATIC for select pc.ProductsID, pc.OptionsID, pc.EmployersID, pc.PersonsCoverageID
	from PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID
	where PersonsID = @PersonsID and p.eeProductTypeID NOT IN (12,13)
open cProd11
fetch next from cProd11 into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
while @@fetch_status = 0
	begin
	Select @NegOptionsID = OptionsID from EmployersNegativesOptions where ProductsID = @ProductsID and 
		EmployersID = @EmployersID And NegativeOptionsID = @OptionsID
	if @NegOptionsID is not null and @NegOptionsID > 0 
		Begin
		Set @OptionsID = @NegOptionsID
		End
	if not exists (select * from ClassesOptions where eeClassID = @eeClassID
        	and EmployersID = @EmployersID and ProductsID = @ProductsID and OptionsID = @OptionsID )
                and exists (select * from EmployersWaitingRule where eeEventID = 22 and ProductID = @ProductsID
                and TerminateFlag = 1 )
                begin
		select @eeTermWaitingRulesID = TerminateWaitingRuleID from EmployersWaitingRule where 
			ProductID = @ProductsID and eeEventID = 22 and TerminateFlag = 1
		exec stp_CalculateBeginandChangeDate @eeTermWaitingRulesID, @EventDate, @effenddate output
		Set @RecordCount = 0
		Select @RecordCount = count(*) from PersonCoverage where PersonsCoverageID = @PersonsCoverageID
			and (CoverageEndDate Is Null or dateDiff(day , @effenddate, CoverageEnddate) > 0) 	
		If @RecordCount > 0
			Begin
			Set @CreditProcessFlag = 1
			update PersonCoverage set eeEventID = 22, EventDate = @EventDate, CoverageEndDate = @effenddate, 
				CarrierTerminationDate = @effenddate, ProdoptCovTerminationDate = @effenddate,
				AUditLogonID = @AuditLogonID where PersonsCoverageID = @PersonsCoverageID
                	-- cobra logic   @PCID = PersonsCoverageID, 
			Select @OptionsID = OptionsID, @CLID = eeCoverageLevelsID from PersonCoverage 
				where PersonsCoverageID = @PersonsCoverageID
			-- Current Dependent Coverage Termination
			Declare cDep cursor for 
				Select 	DependentsID, DependentCoveragesID 
				from 	DependentCoverage 
				where 	PersonsCoverageID = @PersonsCoverageID 
					AND (CoverageEndDate IS NULL or dateDiff(day, @effenddate, CoverageEndDate) > 0)
			Open cDep
			Fetch next from cDep into @DependentsID, @DependentCoverageID
			While @@Fetch_Status = 0
				Begin
				update DependentCoverage set eeEventID = 22 , EventDate = @EventDate, CoverageEndDate = @effenddate, 
					TerminationAssignmentDate = getdate(), AuditLogonID = @AuditLogonID 
				where DependentCoveragesID = @DependentCoverageID and DependentsID = @DependentsID
				Fetch next from cDep into @DependentsID, @DependentCoverageID
				End
			Close cDep
			Deallocate cDep
			-- Future Dependent Coverage Termination 
			Declare cDep cursor for 
				Select 	DependentsID, AppDepRecordID 
				from 	AppDependentCoverage 
				where 	PersonsCoverageID = @PersonsCoverageID 
					and AppPersonrecordID = 0 
					AND (CoverageEndDate IS NULL or dateDiff(day, @effenddate, CoverageEndDate) > 0)
			Open cDep
			Fetch next from cDep into @DependentsID, @AppDeprecordID
			While @@Fetch_Status = 0
				Begin
				update AppDependentCoverage set eeEventID = 22 , EventDate = @EventDate, CoverageEndDate = @effenddate, 	
					TerminationAssignmentDate = getdate(), AuditLogonID = @AuditLogonID 
				where AppDeprecordID = @AppDeprecordID and DependentsID = @DependentsID
				Fetch next from cDep into @DependentsID, @DependentCoverageID
				End
			Close cDep
			Deallocate cDep
                	end
			exec  dbo.STP_ProcessCOBRAForPersonAndDependent @PersonsID , 22 , @EventDate ,  @AuditLogonID ,  2,  0, 
				@OptionsID , @CLID, @ProductsID,0
		End
		
	fetch next from cProd11 into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
	end
close cProd11
deallocate cProd11

-- Do the same for App & Pending
--Changed the Select for the cursor not to include producttypeid = 12,13 -- for flex , yogesh
declare cAProd11 cursor STATIC for select apc.ProductsID, apc.OptionsID, apc.EmployersID, apc.AppPersonRecordID
	from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID
	where PersonsID = @PersonsID and p.eeProductTypeID NOT IN (12,13)
open cAProd11
fetch next from cAProd11 into @ProductsID, @OptionsID, @EmployersID, @AppPersonRecordID
while @@fetch_status = 0
	begin
	Select @NegOptionsID = OptionsID from EmployersNegativesOptions where ProductsID = @ProductsID and EmployersID = @EmployersID
		And NegativeOptionsID = @OptionsID
	if @NegOptionsID is not null and @NegOptionsID > 0 
		Begin
		Set @OptionsID = @NegOptionsID
		End
        if not exists (select * from ClassesOptions where eeClassID = @eeClassID and EmployersID = @EmployersID
		and ProductsID = @ProductsID and OptionsID = @OptionsID )
               	and exists (select * from EmployersWaitingRule where eeEventID = 22 and ProductID = @ProductsID
                and TerminateFlag = 1 )
                begin
		select @eeTermWaitingRulesID = TerminateWaitingRuleID from EmployersWaitingRule where 
			ProductID = @ProductsID and eeEventID = 22 and TerminateFlag = 1
	    	exec stp_CalculateBeginandChangeDate @eeTermWaitingRulesID, @EventDate, @effenddate output
		Set @RecordCount = 0
		Select @RecordCount = count(*) from AppPersonCoverage where AppPersonRecordID = @AppPersonRecordID
			and (CoverageEndDate Is Null or dateDiff(day , @effenddate, CoverageEnddate) > 0) and
			(CoverageEndDate Is Null or dateDiff(day,CoverageEndDate, CoverageChangedate) <> 0)	
		If @RecordCount > 0
			Begin
			Set @CreditProcessFlag = 1
	    		update AppPersonCoverage set eeEventID = 22, EventDate = @EventDate, CoverageEndDate = @effenddate, 
				CarrierTerminationDate = @effenddate, ProdoptCovTerminationDate = @effenddate,
				AUditLogonID = @AuditLogonID where AppPersonRecordID = @AppPersonRecordID 

			Declare cDep cursor for 
				Select 	DependentsID, AppDepRecordID 
				from 	AppDependentCoverage 
				where 	AppPersonRecordID = @AppPersonRecordID 
					AND (CoverageEndDate IS NULL or dateDiff(day, @effenddate, CoverageEndDate) > 0)
			Open cDep
			Fetch next from cDep into @DependentsID, @AppDeprecordID
			While @@Fetch_Status = 0
				Begin
				update AppDependentCoverage set eeEventID = 22 , EventDate = @EventDate, CoverageEndDate = @effenddate, 	
					TerminationAssignmentDate = getdate(), AuditLogonID = @AuditLogonID 
				where AppDeprecordID = @AppDeprecordID and DependentsID = @DependentsID
				Fetch next from cDep into @DependentsID, @DependentCoverageID
				End
			Close cDep
			Deallocate cDep
			end
		End
	fetch next from cAProd11 into @ProductsID, @OptionsID, @EmployersID, @AppPersonRecordID
	end
close cAProd11
deallocate cAProd11

-- Flex Processing Start Rebalancing everything 
 if exists ( Select p.* from Products p INNER JOIN Employers e on p.EmployersID = e.EmployersID
			Where e.EmployersID = @EmployersID and e.FlexUpdateFlag >0 and  e.FlexSysProcessFlag in (1,2)
			and e.FlexCreditUsageFlag in (2,3) and (p.EarnCreditsFlag  = 1 OR p.ExcessCreditsFlag = 1) and @CreditProcessFlag = 1)
	Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID
-- Flex Credit Processing End
	
declare cPProd11 cursor STATIC for select ProductsID, OptionsID, EmployersID, PendingPersRecordID
	from PendingPersCoverage where PersonsID = @PersonsID
open cPProd11
fetch next from cPProd11 into @ProductsID, @OptionsID, @EmployersID, @PendingPersRecordID
while @@fetch_status = 0
	begin
	Select @NegOptionsID = OptionsID from EmployersNegativesOptions where ProductsID = @ProductsID and 
		EmployersID = @EmployersID And NegativeOptionsID = @OptionsID
	if @NegOptionsID is not null and @NegOptionsID > 0 
		Begin
		Set @OptionsID = @NegOptionsID
		End
        if not exists (select * from ClassesOptions	where eeClassID = @eeClassID and EmployersID = @EmployersID
		and ProductsID = @ProductsID and OptionsID = @OptionsID ) and exists (select * from EmployersWaitingRule 
		where eeEventID = 22 and ProductID = @ProductsID and TerminateFlag = 1 )
                begin

		select @eeTermWaitingRulesID = TerminateWaitingRuleID from EmployersWaitingRule
                where ProductID = @ProductsID and eeEventID = 22 and TerminateFlag = 1
		exec stp_CalculateBeginandChangeDate @eeTermWaitingRulesID, @EventDate, @effenddate output
		Set @RecordCount = 0
		Select @RecordCount = count(*) from PendingPersCoverage where PendingPersRecordID = @PendingPersRecordID
			and (CoverageEndDate Is Null or dateDiff(day , @effenddate, CoverageEnddate) > 0) and
			(CoverageEndDate Is Null or dateDiff(day,CoverageEndDate, CoverageChangedate) <> 0)	
		If @RecordCount > 0
			Begin
			update PendingPersCoverage set eeEventID = 22, EventDate = @EventDate, CoverageEndDate = @effenddate, 
				CarrierTerminationDate = @effenddate, ProdoptCovTerminationDate = @effenddate,
				AUditLogonID = @AuditLogonID where PendingPersRecordID = @PendingPersRecordID
			End
		end
	fetch next from cPProd11 into @ProductsID, @OptionsID, @EmployersID, @PendingPersRecordID
	end       
close cPProd11
deallocate cPProd11

Set @CreditProcessFlag = 0 -- For Flex
-- Changed the Select Statement for the Cursor to exclude flex products
declare cNYProd11 cursor STATIC for select nypc.ProductsID, nypc.OptionsID, nypc.EmployersID,nypc.PersonsCoverageID
	from NextYearPersonCoverage nypc INNER JOIN NextYearProducts nyp ON nypc.EmployersID= nypc.EmployersID
	where PersonsID = @PersonsID and nyp.eeProductTypeID NOT IN (12,13)
open cNYProd11
fetch next from cNYProd11  into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
while @@fetch_status = 0
	begin
	Select @NegOptionsID = OptionsID from NextYearEmpNegOptions where ProductsID = @ProductsID 
		and EmployersID = @EmployersID And NegativeOptionsID = @OptionsID
	if @NegOptionsID is not null and @NegOptionsID > 0 
		Begin
		Set @OptionsID = @NegOptionsID
		End
        if not exists (select * from NextYearClassesOptions	where eeClassID = @eeClassID and EmployersID = @EmployersID
		and ProductsID = @ProductsID and OptionsID = @OptionsID ) and exists (select * from NextYearEmployersWaitingRule
		where eeEventID = 22 and ProductID = @ProductsID and TerminateFlag = 1 )
                begin
		select @eeTermWaitingRulesID = TerminateWaitingRuleID from NextYearEmployersWaitingRule where 
			ProductID = @ProductsID and eeEventID = 22 and TerminateFlag = 1
		exec stp_CalculateBeginandChangeDate @eeTermWaitingRulesID, @EventDate, @effenddate output
		Set @RecordCount = 0
		Select @RecordCount = count(*) from NextYearPersonCoverage where PersonsCoverageID = @PersonsCoverageID
			and (CoverageEndDate Is Null or dateDiff(day , @effenddate, CoverageEnddate) > 0) and
			(CoverageEndDate Is Null or dateDiff(day,CoverageEndDate, CoverageChangedate) <> 0)	
		If @RecordCount > 0
			Begin
			Set @CreditProcessFlag = 1
			update NextYearPersonCoverage set eeEventID = 22, EventDate = @EventDate, CoverageEndDate = @effenddate,
				CarrierTerminationDate = @effenddate, ProdoptCovTerminationDate = @effenddate,
				AUditLogonID = @AuditLogonID where PersonsCoverageID = @PersonsCoverageID
			Declare cDep cursor for 
				Select DependentsID, DependentCoveragesID from NextYearDependentCoverage where PersonsCoverageID = @PersonsCoverageID
			Open cDep
			Fetch next from cDep into @DependentsID, @DependentCoverageID
			While @@Fetch_Status = 0
				Begin
				update NextYearDependentCoverage set eeEventID = 22 , EventDate = @EventDate, CoverageEndDate = @effenddate, 	
					TerminationAssignmentDate = getdate(), AuditLogonID = @AuditLogonID 
				where DependentCoveragesID = @DependentCoverageID and DependentsID = @DependentsID
				Fetch next from cDep into @DependentsID, @DependentCoverageID
				End
			Close cDep
			Deallocate cDep
			End
		end
	fetch next from cNYProd11 into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
	end       
close cNYProd11
deallocate cNYProd11

-- Flex Processing Start , Need to Add Event Validity
 if exists ( Select p.* from NextYearProducts p INNER JOIN Employers e on p.EmployersID = e.EmployersID
			Where e.EmployersID = @EmployersID and e.FlexCreditUsageFlag in (2,3) and e.FlexSysProcessFlag in (1,2)
			and (p.EarnCreditsFlag  = 1 OR p.ExcessCreditsFlag = 1) and @CreditProcessFlag = 1)
	Exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
-- Flex Credit Processing End

declare cNYPend12 cursor STATIC for select ProductsID, OptionsID, EmployersID, PersonsCoverageID
	from NextYearPendingPersCoverage where PersonsID = @PersonsID
open cNYPend12
fetch next from cNYPend12  into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
while @@fetch_status = 0
	begin
	Select @NegOptionsID = OptionsID from NextYearEmpNegOptions where ProductsID = @ProductsID 
		and EmployersID = @EmployersID And NegativeOptionsID = @OptionsID
	if @NegOptionsID is not null and @NegOptionsID > 0 
		Begin
		Set @OptionsID = @NegOptionsID
		End
        if not exists (select * from NextYearClassesOptions	where eeClassID = @eeClassID and EmployersID = @EmployersID
		and ProductsID = @ProductsID and OptionsID = @OptionsID ) and exists (select * from NextYearEmployersWaitingRule 
		where eeEventID = 22 and ProductID = @ProductsID and TerminateFlag = 1 )
                begin
		select @eeTermWaitingRulesID = TerminateWaitingRuleID from NextYearEmployersWaitingRule 
                    	where ProductID = @ProductsID and eeEventID = 22 and TerminateFlag = 1
		exec stp_CalculateBeginandChangeDate @eeTermWaitingRulesID, @EventDate, @effenddate output
		Set @RecordCount = 0
		Select @RecordCount = count(*) from NextYearPendingPersCoverage where PersonsCoverageID = @PersonsCoverageID
			and (CoverageEndDate Is Null or dateDiff(day , @effenddate, CoverageEnddate) > 0) and
			(CoverageEndDate Is Null or dateDiff(day,CoverageEndDate, CoverageChangedate) <> 0)	
		If @RecordCount > 0
			Begin
			update NextYearPendingPersCoverage set eeEventID = 22, EventDate = @EventDate, CoverageEndDate = @effenddate ,
				CarrierTerminationDate = @effenddate, ProdoptCovTerminationDate = @effenddate,
				AUditLogonID = @AuditLogonID where PersonsCoverageID = @PersonsCoverageID
			End
		end
	fetch next from cNYPend12 into @ProductsID, @OptionsID, @EmployersID, @PersonsCoverageID
	end       
close cNYPend12
deallocate cNYPend12

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
