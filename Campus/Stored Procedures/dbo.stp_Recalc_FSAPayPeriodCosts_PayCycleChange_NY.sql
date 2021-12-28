
CREATE PROCEDURE stage.[stp_Recalc_FSAPayPeriodCosts_PayCycleChange_NY]

(
@PersonsID int, 
@EmployersID int, 
@AuditLogonID int = -5
)
/******************************************************************************************
PROCEDURE NAME:	stp_Recalc_FSAPayPeriodCosts_PayCycleChange_NY
AUTHOR:		Karen Beke
DATE CREATED:	08/05/2003
DESCRIPTION:	On PayCycleID change, if configured to recalc, payperiod costs should 
        be recalculated to retain goal amount
USED AT:  STP_AutomatedRecalculateCost	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
3/30/2010	Subhash			Release 10.05 - QC# 10626 Rounding rules for pay costs
********************************************************************************************/


AS


declare @PersonsCoverageID int, @GoalAmount float(8), 
    @Old_PayCycleID int, @New_PayCycleID int, @NbOfPayChecks int
declare @RoundingCostRuleID int, @MinimumVolume decimal(18,2), @MaximumVolume decimal(18,2), @NewPayPeriodAmt decimal(18,4), @NewMonthlyCost decimal(18,2)


    select @New_PayCycleID = PayCycleID from NextYearSalaries where PersonsID = @PersonsID

    select @Old_PayCycleID = (select top 1 PayCycleID
                              from NextYearSalariesHistory 
                              where PersonsID = @PersonsID and PayCycleID <> @New_PayCycleID
                              order by HistoryDataChangeDate desc, UpdateNumber desc)

    if (@Old_PayCycleID is null or @Old_PayCycleID <= 0) or (@New_PayCycleiD is null or @New_PayCycleID <= 0)
        return
    else
        begin

            select @NbOfPayChecks = NbofPayChecks from NextYearPayCycle where PayCycleID = @New_PayCycleID

        
            declare PCcurs cursor for 
                select PersonsCoverageID, GoalAmount, RoundingCostRuleID , MinimumVolume , MaximumVolume 
                from NextYearPersonCoverage c inner join NextYearProducts r on c.ProductsID = r.ProductsID
                    inner join NextYEarOptions o on c.OptionsiD = o.Optionsid
                where c.PersonsID = @PersonsID and (c.CoverageEndDate is null or c.COverageEndDate > r.ProductPlanStartDate)
                and r.eeProductTypeID = 7 and o.OptOutFlag = 0
        
            open PCcurs
            fetch next from PCcurs into @PersonsCoverageID, @GoalAmount, @RoundingCostRuleID , @MinimumVolume , @MaximumVolume 
        
            while @@fetch_status = 0
                begin

					set @NewPayPeriodAmt = @GoalAmount/@NbOfPayChecks

					if @RoundingCostRuleID = 30
						begin
							If @NewPayPeriodAmt > 0 And @NbOfPayChecks > 0 And (@NewPayPeriodAmt * @NbOfPayChecks) < @MinimumVolume
								exec Stp_RoundingValue @NewPayPeriodAmt, 6 , @NewPayPeriodAmt output --Round Up

							If @NewPayPeriodAmt > 0 And @NbOfPayChecks > 0 And (@NewPayPeriodAmt * @NbOfPayChecks) > @MaximumVolume
								exec Stp_RoundingValue @NewPayPeriodAmt, 7 , @NewPayPeriodAmt output --Round down
						end
					else
							exec Stp_RoundingValue @NewPayPeriodAmt,@RoundingCostRuleID,@NewPayPeriodAmt output

                    select @NewMonthlyCost = (@NewPayPeriodAmt * @NbOfPayChecks)/12

                    update NextYearPersonCoverage
                    set PayPeriodCostPre = @NewPayPeriodAmt, 
                        MonthlyCostPre = @NewMonthlyCost, 
                        CoverageCostChangeDate = getdate(), 
                        eeEventID = 56, EventDate = getdate(), 
                        eeElectionTypeID = 3, ReasonID = 0, ReasonText = null, 
                        AuditLogonID = @AuditLogonID
                    where PersonsCoverageID = @PersonsCoverageID
                
                    fetch next from PCcurs into @PersonsCoverageID, @GoalAmount, @RoundingCostRuleID , @MinimumVolume , @MaximumVolume 
        
                end
        
            close PCcurs
            deallocate PCcurs

        end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
