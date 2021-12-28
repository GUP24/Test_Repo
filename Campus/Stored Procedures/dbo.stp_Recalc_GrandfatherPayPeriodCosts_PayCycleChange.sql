SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange]
go
CREATE PROCEDURE [dbo].[stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange]

(
@PersonsID int, 
@EmployersID int, 
@AuditLogonID int = -5
)
/******************************************************************************************
PROCEDURE NAME:	stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange
AUTHOR:		Karen Beke
DATE CREATED:	08/01/2003
DESCRIPTION:	On PayCycleID change, if configured to recalc, Grandfathered Options payperiod costs should 
        be recalculated 
USED AT:  STP_AutomatedRecalculateCost	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/

WITH ENCRYPTION
AS

declare @OptionsID int, @NbOfPayChecks int


declare grandcurs cursor for
    select p.PersonsID, o.OptionsID, pc.NbOfPayChecks
    from Persons p 
        inner join Products r on p.EmployersID = r.EmployersID 
        inner join Options o on p.EmployersID = o.EmployersID and r.ProductsID = o.ProductsID
        inner join PayCycle pc on p.PayCycleID = pc.PayCycleID
    where p.PersonsID = @PersonsID
        and p.EmployersID = @EmployersID and o.GrandFatherOptionFlag = 1
        and r.eeProductTypeID in (1, 2, 3, 4, 5, 6) and r.ProductCampusTypeFlag = 0
        and ( o.OptionsID in (select OptionsID from PersonCoverage where PersonsID = p.PersonsID and ( CoverageEndDate is null or datediff(day, getdate(), CoverageEndDate) > 0 ))
            or o.OptionsID in (select OptionsID from AppPersonCoverage where PersonsID = p.PersonsID and ( CoverageEndDate is null or datediff(day, getdate(), CoverageEndDate) > 0 ))
            or o.OptionsID in (select OptionsID from PendingPersCoverage where PersonsID = p.PersonsID and ( CoverageEndDate is null or datediff(day, getdate(), CoverageEndDate) > 0 )) )


open grandcurs
fetch next from grandcurs into @PersonsID, @OptionsID, @NbOfPayChecks
while @@fetch_status = 0
    begin

        update PersonCoverage
        set eeElectionTypeID = 3, eeEventID = 56, EventDate = getdate(), 
            CoverageCostChangeDate = getdate(), ReasonID = 0, ReasonText = null, 
            PayPeriodCostPre = ( MonthlyCostPre * 12.0 ) / @NbOfPayChecks, 
            PayPeriodCostPost = ( MonthlyCostPost * 12.0 ) / @NbOfPayChecks, 
            AuditLogonID = @AuditLogonID 
        where PersonsID = @PersonsID and OptionsID = @OptionsID

        update AppPersonCoverage
        set eeElectionTypeID = 3, eeEventID = 56, EventDate = getdate(), 
            CoverageCostChangeDate = getdate(), ReasonID = 0, ReasonText = null, 
            PayPeriodCostPre = ( MonthlyCostPre * 12.0 ) / @NbOfPayChecks, 
            PayPeriodCostPost = ( MonthlyCostPost * 12.0 ) / @NbOfPayChecks, 
            AuditLogonID = @AuditLogonID 
        where PersonsID = @PersonsID and OptionsID = @OptionsID

        update PendingPersCoverage
        set eeElectionTypeID = 3, eeEventID = 56, EventDate = getdate(), 
            CoverageCostChangeDate = getdate(), ReasonID = 0, ReasonText = null, 
            PayPeriodCostPre = ( MonthlyCostPre * 12.0 ) / @NbOfPayChecks, 
            PayPeriodCostPost = ( MonthlyCostPost * 12.0 ) / @NbOfPayChecks, 
            AuditLogonID = @AuditLogonID 
        where PersonsID = @PersonsID and OptionsID = @OptionsID


        fetch next from grandcurs into @PersonsID, @OptionsID, @NbOfPayChecks
    end
close grandcurs
deallocate grandcurs


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange]  TO [eeCampus]
GRANT  EXECUTE  ON [dbo].[stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange]  TO [eeMapper]
GO