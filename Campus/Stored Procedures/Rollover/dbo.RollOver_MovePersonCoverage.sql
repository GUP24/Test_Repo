SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_MovePersonCoverage    Script Date: 8/15/2006 9:22:21 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_MovePersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MovePersonCoverage]
GO


  
/***********************************************************************************  
MODIFICATION HISTORY  
  
    12/6/2001    kbeke    Update PersonsCoverages  
      
            If EffDate = 1/1/02, put in PC  
            If EffDate > 1/1/02, put in AppPC  
            Take PersonsID, EmpID, ProdID, see if matching exists in PC, AppPC, PendPC, if exists, use this PC,   
                else, generate new PC  
  
    1/31/2002    kbeke    changed 1/1/02 to dynamically determined date - use currentyearplanstartdate  
    2/4/2002     kbeke    don't update in App tables; insert only  
  
    5/21/2002    kbeke    Updating for v4.0  
  
    11/06/2002    kbeke    v4.5  
    03/19/2003    kbeke    v5.0  
    05/10/2004    kbeke    v5.5 - added columns to PersonCoverage and AppPersonCoverage  
    11/30/2005 scudd Added changes for new ID generation process  
      
***********************************************************************************/  
  
CREATE procedure dbo.RollOver_MovePersonCoverage (  
    @NYPersonsCoverageID int,  
    @PersonsCoverageID int OUTPUT  
)  
  
as   
  
declare @status int,   
        @PersonsID int,   
        @EmployersID int,  
        @ProductsID int,   
        @CoverageChangeDate smalldatetime,  
        @AppPersonRecordID int,   
        @PlanStartDate smalldatetime  
  
set nocount on              
      
--BEGIN TRANSACTION  
  
 set @PersonsCoverageID = null  
 select @PersonsID = c.PersonsID, @EmployersID = c.EmployersID, @ProductsID = c.ProductsID, @CoverageChangeDate = c.CoverageChangeDate, @PlanStartDate = r.ProductPlanStartDate  
  from NextYearPersonCoverage c inner join NextYearProducts r on c.ProductsID = r.ProductsID  
  where PersonsCoverageID = @NYPersonsCoverageID  
  
/*  
        if exists (select * from PersonCoverage where PersonsID = @PersonsID   
                   and ProductsID = @ProductsID and EmployersID = @EmployersID)  
            begin  
                select @PersonsCoverageID = PersonsCoverageID   
                from PersonCoverage   
                where PersonsID = @PersonsID   
                and ProductsID = @ProductsID   
                and EmployersID = @EmployersID  
            end  
        else if exists (select * from AppPersonCoverage where PersonsID = @PersonsID  
                            and ProductsID = @ProductsID and EmployersID = @EmployersID )  
            begin  
                select @PersonsCoverageID = PersonsCoverageID  
                from AppPersonCoverage  
                where PersonsID = @PersonsID   
                and ProductsID = @ProductsID  
                and EmployersID = @EmployersID  
            end  
        else if exists (select * from PendingPersCoverage where PersonsID = @PersonsID  
                        and ProductsID = @ProductsID and EmployersID = @EmployersID)  
            begin  
                select @PersonsCoverageID = PersonsCoverageID  
                from PendingPersCoverage     
                where PersonsID = @PersonsID  
                and ProductsID = @ProductsID  
                and EmployersID = @EmployersID  
            end  
        else  
            begin  
                exec util_DetermineNewPersonsCoverageID @PersonsCoverageID OUTPUT  
            end  
*/  
 exec stp_s_newid 2, 1, @PersonsID, @ProductsID, @EmployersID, 0, 0, -5, @PersonsCoverageID output  
  
 select @status = @@error  
 if @status <> 0  
 begin  
  close cPC  
  deallocate cPC  
  --ROLLBACK TRANSACTION  
  return @status  
 end  
   
 if @PersonsCoverageID is null  
 begin  
  close cPC  
  deallocate cPC  
  select '******ERROR****** No PersonsCoverageID assigned for person ' + ltrim(@PersonsID) + ' product ' + ltrim(@ProductsID)  
  --ROLLBACK TRANSACTION  
  return (-1)  
 end  
  
 -- 6.6  Delete AppPersonCoverage records that have a CoverageEndDate  
 delete AppPersonCoverage  
 where PersonsID = @PersonsID  
  and ProductsID = @ProductsID  
  and CoverageEndDate is not null  
  
 if datediff(day, @CoverageChangeDate, @PlanStartDate) >= 0  
            begin    -- put in pc  
  if exists (select * from PersonCoverage where PersonsCoverageID = @PersonsCoverageID)  
  begin    -- update  
    
   update PersonCoverage  
   set PersonsID = ny.PersonsID,  
    ProductsID = ny.ProductsID,  
    OptionsID = ny.OptionsID,  
    EmployersID = ny.EmployersID,  
    eeCoverageLevelsID = ny.eeCoverageLevelsID,   
    CoverageBeginDate = ny.CoverageBeginDate,   
    CoverageChangeDate = ny.CoverageChangeDate,  
    CoverageEndDate = ny.CoverageEndDate,  
    ProductStartDate = ny.ProductStartDate,   
    CarrierStartDate = ny.CarrierStartDate,   
    CarrierTerminationDate = ny.CarrierTerminationDate,   
    ProdOptCovTerminationDate = ny.ProdOptCovTerminationDate,   
    CoverageCostChangeDate = ny.CoverageCostChangeDate,   
    PseudoSSN = ny.PseudoSSN,   
    eeElectionTypeID = ny.eeElectionTypeID,  
    eeEventID = ny.eeEventID,  
    EventDate = ny.EventDate,  
    PCPName1 = ny.PCPName1,  
    PCPName2 = ny.PCPName2,  
    EstPCP1Patient = ny.EstPCP1Patient,  
    EstPCP2Patient = ny.EstPCP2Patient,   
    AssignmentDate = ny.AssignmentDate,   
    PayPeriodCostPre = ny.PayPeriodCostPre,  
    PayPeriodCostPost = ny.PayPeriodCostPost,   
    GoalAmount = ny.GoalAmount,  
    MonthlyCostPre = ny.MonthlyCostPre,   
    MonthlyCostPost = ny.MonthlyCostPost,  
    MonthlyPremium = ny.MonthlyPremium,  
    Volume = ny.Volume,  
    EmployerKey = ny.EmployerKey,  
    Rate = ny.Rate,  
    RatePer = isnull(ny.RatePer, 0),   
    TaxFlag = ny.TaxFlag,   
    BillingCode = ny.BillingCode,   
    ReasonID = ny.ReasonID,  
    ReasonText = ny.ReasonText,   
    PriorCoverageMonth = ny.PriorCoverageMonth,   
    DataChangeDate = ny.DataChangeDate,  
    AuditLogonID = ny.AuditLogonID,   
    Credits = ny.Credits,   
    OriginalVolume = ny.OriginalVolume,   
    VolumeAge = ny.VolumeAge  
   from NextYearPersonCoverage ny  
   where PersonCoverage.PersonsCoverageID = @PersonsCoverageID  
    and ny.PersonsCoverageID = @NYPersonsCoverageID  
    and (ny.CoverageEndDate <> @PlanStartDate or ny.CoverageEndDate is null)  
  
   -- want to delete from PersonLevelCoverage here, and let Rollover_personLevelCoverage sp re-insert if needed  
   delete PersonsLevelCoverage where PersonsCoverageID = @PersonsCoverageID  
  end  
  else    --insert  
  begin  
                           
   insert into PersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate,  
    ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate,  
    PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,  PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,  
    Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge)  
    select @PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate,  
    ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate,  
    PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,  PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,  
    MonthlyPremium, Volume, EmployerKey, Rate, isnull(RatePer, 0), TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,  
    Credits, OriginalVolume, VolumeAge  
                         from NextYearPersonCoverage  
                         where PersonsCoverageID = @NYPersonsCoverageID  
    and (CoverageEndDate <> @PlanStartDate or CoverageEndDate is null)  
  end  
            end              
 else    -- put in app pc  
            begin  
  --select @AppPersonRecordID = null  
  --select @AppPersonRecordID = isnull(max(AppPersonRecordID), 0) + 1 from AppPersonCoverage  
   
  exec stp_s_newid 3, 1, 0, 0, 0, 0, 0, -5, @AppPersonRecordID output  
  
                 insert into AppPersonCoverage (AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID,   
   eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate,   
   ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,   
   PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy,   
   ApprovalDate, Rate, RatePer, PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,   
   Credits, OriginalVolume, VolumeAge )  
   select @AppPersonRecordID, @PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID,   
   eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate,   
   ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,   
   PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey, 1/*(eeApprovalFlag*/, -20 /* indicate yearend rollover */,   
   EventDate/*use as ApprovalDate*/, Rate, isnull(RatePer, 0), 0/*pendingflag*/,    
   (select isnull(max(SaveOrder), 0) + 1 from AppPersonCoverage where PersonsCoverageID = @PersonsCoverageID),   
   TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,   
   Credits, OriginalVolume, VolumeAge  
  from NextYearPersonCoverage  
  where PersonsCoverageID = @NYPersonsCoverageID  
  
            end  
  
 select @status = @@error  
 if @status <> 0  
 begin  
     --ROLLBACK TRANSACTION  
     return @status  
 end  
   
   
 --COMMIT TRANSACTION  
 return (0)




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

