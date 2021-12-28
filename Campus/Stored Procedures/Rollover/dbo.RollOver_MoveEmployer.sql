SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_MoveEmployer    Script Date: 8/15/2006 9:22:21 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_MoveEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MoveEmployer]
GO



/***********************************************************************************  
MODIFICATION HISTORY  
  
    10/28/2002    kbeke   v4.5 ... Move Employer-specific config  
    03/19/2003    kbeke    v5.0  
exec Rollover_MoveEmployer 1  
***********************************************************************************/  
  
  
  
CREATE procedure dbo.RollOver_MoveEmployer (  
    @EmployersID int  
)  
  
as   
  
    declare @status int,   
        @PayCycleID int, @PayKey int, @CYPID int  
  
set nocount on  
  
  
    /** Employers **/  
    update e  
    set Salary1Label = isnull(nys.Salary1Label, e.Salary1Label) ,  
        Salary2Label = isnull(nys.Salary2Label, e.Salary2Label) ,  
        Salary3Label = isnull(nys.Salary3Label, e.Salary3Label) ,   
        Salary4Label = isnull(nys.Salary4Label, e.Salary4Label) ,   
        Salary5Label = isnull(nys.Salary5Label, e.Salary5Label) ,   
        Salary6Label = isnull(nys.Salary6Label, e.Salary6Label) ,   
        Salary7Label = isnull(nys.Salary7Label, e.Salary7Label) ,   
        AuditLogonID = isnull(nys.AuditLogonID, e.AuditLogonID)  
    from EmployerSalaryLabel e left outer join NextYearSalLabels nys on nys.EmployersID = e.EmployersID  
    where e.EmployersID = @EmployersID  
  
    select @status = @@error  
    if @status <> 0  
        begin  
            return (@status)  
        end  
  
  
     
    /*** NextYearEmployersZipCodes ***/  
/*  
    delete cy   
    from EmployersZipCodesOptions cy left outer join NextYearEmployersZipCodes ny on cy.EmployersID = ny.EmployersID and cy.EmployersZipCodes = ny.EmployersZipCodes  
    where ny.EmployersZipCodes is null and cy.EmployersID = @EmployersID  
  
    delete cy  
    from EmployersZipCodes cy left outer join NextYearEmployersZipCodes ny on cy.EmployersID = ny.EmployersID and cy.EmployersZipCodes = ny.EmployersZipCodes  
    where ny.EmployersZipCodes is null and cy.EmployersID = @EmployersID  
*/  
    insert into EmployersZipCodes (EmployersID, EmployersZipCodes, EmployerKey, DataChangeDate, AuditLogonID)  
    select ny.EmployersID, ny.EmployersZipCodes, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID  
    from NextYearEmployersZipCodes ny left outer join EmployersZipCodes cy on ny.EmployersID = cy.EmployersID and ny.EmployersZipCodes = cy.EmployersZipCodes  
    where cy.EmployersZipCodes is null and ny.EmployersID = @EmployersID  
  
    select @status = @@error  
    if @status <> 0  
        begin  
            --ROLLBACK TRANSACTION  
            return (@status)  
        end  
  
    /*** NextYearPayCycle ***/  
  
    declare cpay cursor for   
        select distinct PayCycleID, EmployerKey from NextYearPayCycle where EmployersID = @EmployersID  
  
    open cPay  
    fetch next from cPay into @PayCycleID, @PayKey  
    while @@fetch_status = 0  
        begin  
  
            if exists (select * from PayCycle where EmployersID = @EmployersID and EmployerKey = @PayKey )  
                begin  
                    select @CYPID = PayCycleID from PayCycle where EmployersID = @EmployersID and EmployerKey = @PayKey  
  
                    update pc  
                    set PayCycleName = ny.PayCycleName,   
                        NbOfPayChecks = ny.NbOfPayChecks,   
                        EmployerKey = ny.EmployerKey,   
                        DataChangeDate = ny.DataChangeDate,   
                        AuditLogonID = ny.AuditLogonID  
                    from PayCycle pc inner join NextYearPayCycle ny on pc.EmployersID = ny.EmployersID and pc.EmployerKey = ny.EmployerKey  
                    where ny.PayCycleID = @PayCycleID  
  
                    select @status = @@error  
                    if @status <> 0  
                        begin  
                            close cPay  
                            deallocate cPay  
                            return (@status)  
                        end  
  
                    delete PayCalendar where PayCycleID = @CYPID  
  
                    select @status = @@error  
                    if @status <> 0  
             begin  
                            close cPay  
                            deallocate cPay  
                            return (@status)  
                        end  
  
                    /*** NextYearPayCalendar ***/  
                    insert into PayCalendar (PayCalendarID, PayCycleID, EmployersID, PayrollSnapDate, PayrollFeedDate, PayYearDate, EmployerKey, DataChangeDate, AuditLogonID)  
                    select PayCalendarID, @CYPID, EmployersID, PayrollSnapDate, PayrollFeedDate, PayYearDate, EmployerKey, DataChangeDate, AuditLogonID  
                    from NextYearPayCalendar  
                    where PayCycleID = @PayCycleID  
  
                end  
            else  
                begin  
                    insert into PayCycle (PayCycleID, EmployersID, PayCycleName, NbOfPayChecks, EmployerKey, DataChangeDate, AUditLogonID)  
                    select PayCycleID, EmployersID, PayCycleName, NbOfPayChecks, EmployerKey, DataChangeDate, AUditLogonID  
                    from NextYearPayCycle  
                    where PayCycleID = @PayCycleID  
  
                    select @status = @@error  
                    if @status <> 0  
                        begin  
                            close cPay  
                            deallocate cPay  
                            return (@status)  
                        end  
  
  
                    /*** NextYearPayCalendar ***/  
                    insert into PayCalendar (PayCalendarID, PayCycleID, EmployersID, PayrollSnapDate, PayrollFeedDate, PayYearDate, EmployerKey, DataChangeDate, AuditLogonID)  
                    select PayCalendarID, PayCycleID, EmployersID, PayrollSnapDate, PayrollFeedDate, PayYearDate, EmployerKey, DataChangeDate, AuditLogonID  
                    from NextYearPayCalendar  
                    where PayCycleID = @PayCycleID  
  
                end  
  
            select @status = @@error  
            if @status <> 0  
                begin  
                    close cPay  
                    deallocate cPay  
                    return (@status)  
                end  
  
            fetch next from cPay into @PayCycleID, @PayKey  
        end  
    close cPay  
    deallocate cPay  
      
  
  
  
    return (0)  
  
  
  
      
  
  
  
  
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

