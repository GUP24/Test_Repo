SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_MovePendingPersCoverage    Script Date: 8/15/2006 9:22:21 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_MovePendingPersCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MovePendingPersCoverage]
GO



/***********************************************************************************  
MODIFICATION HISTORY  
  
    12/7/2001    kbeke    Update/insert Penidng Records  
    1/31/2002    kbeke    added isnull(synchflag, 0)  
    2/08/2002    kbeke    I don't care if it exists already or not, since I should not  
                            update existing records  
  
    5/21/2002    kbeke    Updating for v4.0  
    11/06/2002   kbeke    v4.5  
    03/20/2003    kbeke    v5.0  
    6/15/2005 scudd Added changes for Dependency Products  
    11/30/2005 scudd Added new ID generation changes  
***********************************************************************************/  
  
create procedure dbo.RollOver_MovePendingPersCoverage (  
    @NYPersonsCoverageID int,  
    @eeElectionTypeID int,  
    @PersonsCoverageID int OUTPUT  
)  
  
as  
  
declare @status int,  
        @PersonsID int,  
        @EmployersID int,  
        @ProductsID int,  
        @CoverageChangeDate smalldatetime,  
        @AppPersonRecordID int,  
        @PendingPersRecordID int,  
        @AppFlag int  
  
  
set nocount on  
  
--BEGIN TRANSACTION  
        select @status = null, @AppPersonRecordID = null, @AppFlag = null  
  
        select @PersonsID = PersonsID, @EmployersID = EmployersID, @ProductsID = ProductsID,  
            @CoverageChangeDate = CoverageChangeDate  
        from NextYearPendingPersCoverage  
        where PersonsCoverageID = @NYPersonsCoverageID  
  
  
  
        --select @PendingPersRecordID = null  
        --select @PendingPersRecordID = isnull(max(PendingPersRecordID), 0) + 1 from PendingPersCoverage  
        exec stp_s_newid 4, 1, 0, 0, 0, 0, 0, -5, @PendingPersRecordID output  
  
        if exists (select * from AppPersonCoverage where PersonsID = @PersonsID  
                    and EmployersID = @EmployersID and ProductsID = @ProductsID  
                    and PersonsCoverageID = @PersonsCoverageID)  
            begin  
  
                select @AppPersonRecordID = AppPersonRecordID, @AppFlag = eeApprovalFlagID  
                from AppPersonCoverage  
                where PersonsID = @PersonsID and EmployersID = @EmployersID  
                and ProductsID = @ProductsID and PersonsCoverageID = @PersonsCoverageID  
            end  
  
        insert into PendingPersCoverage (PendingPersRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID,  
            EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate,  
            ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate,  
            PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,  
            PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,  
            eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate,  
            ProofRequiredDate, Rate, ProcessFlag, TaxFlag, PriorCoverageMonth, ReasonID, ReasonText, BillingCode, AppPersonRecordID, DataChangeDate, AuditLogonID)  
        select @PendingPersRecordID, @PersonsCoverageID, PersonsID, ProductsID, OptionsID,  
            EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate,  
            ProductStartDate, CarrierStartDate, CarrierTerminationDate, prodOptCovTerminationDate, CoverageCostChangeDate,  
            PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,  
            PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,  
            eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate,  
            ProofRequiredDate, Rate, 1, TaxFlag, PriorCoverageMonth, ReasonID, ReasonText, BillingCode,  
            @AppPersonRecordID, DataChangeDate, AuditLogonID  
        from NextYearPendingPersCoverage  
        where PersonsCoverageID = @NYPersonsCoverageID  
 and eeElectionTypeID = @eeElectionTypeID  
  
  
  
  
    select @status = @@error  
    if @status <> 0  
        begin  
            --ROLLBACK TRANSACTION  
            return @status  
        end  
  
  
--    COMMIT TRANSACTION  
    return (0)  
  
  




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

