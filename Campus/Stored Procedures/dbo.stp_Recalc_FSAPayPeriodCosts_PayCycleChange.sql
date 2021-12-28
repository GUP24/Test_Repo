
CREATE PROCEDURE stage.[stp_Recalc_FSAPayPeriodCosts_PayCycleChange]

(
@PersonsID int, 
@EmployersID int, 
@AuditLogonID int = -5
)
/******************************************************************************************
PROCEDURE NAME:	stp_Recalc_FSAPayPeriodCosts_PayCycleChange
AUTHOR:		Karen Beke
DATE CREATED:	08/01/2003
DESCRIPTION:	On PayCycleID change, if configured to recalc, payperiod costs should 
        be recalculated to retain goal amount
USED AT:  STP_AutomatedRecalculateCost	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
3/14/2005	Carlis Knight	Remove potential for divide by 0
3/30/2010	Subhash			Release 10.05 - QC# 10626 Rounding rules for pay costs & optimized the stored proc
********************************************************************************************/

AS


declare @PersonsCoverageID int, @CCD smalldatetime, 
    @CurrPayPeriodAmt float(8), @GoalAmount float(8), 
    @NewPayPeriodAmt float(8), @NbPC_CCDYE int, @NbPC_CCDToday int, @NbPC_TodayYE int, 
    @AmtContribPriorToCCD float(8), @AmtContribSinceCCD float(8), @TotalContrib float(8), @AmtLeftToContrib float(8), 
    @NewMonthlyCost float(8), @TableFlag int, 
    @Old_PayCycleID int, @New_PayCycleID int, @RoundingCostRuleID int, @MinimumVolume decimal(18,2), @MaximumVolume decimal(18,2),
	@NbOfPayChecks int

Declare @FSATmp table(PersonsCoverageID int, CoverageChangeDate smalldatetime, PayPeriodCostPre float(8), GoalAmount float(8), TableFlag int, RoundingCostRuleID int, MinimumVolume decimal(18,2), MaximumVolume decimal(18,2))


    select @New_PayCycleID = p.PayCycleID, @NbOfPayChecks = pc.NbOfPayChecks 
	from Persons p
	inner join paycycle pc on p.paycycleid = pc.paycycleid
	where p.PersonsID = @PersonsID

    select @Old_PayCycleID = (select top 1 PayCycleID
                              from PersonsHistory 
                              where PersonsID = @PersonsID and PayCycleID <> @New_PayCycleID
                              order by HistoryDataChangeDate desc, UpdateNumber desc)

    if (@Old_PayCycleID is null or @Old_PayCycleID <= 0) or (@New_PayCycleiD is null or @New_PayCycleID <= 0)
        return
    else
        begin

            -- PersonCoverage
            insert into @FSATmp (PersonsCoverageID, CoverageChangeDate, PayPeriodCostPre, GoalAmount, TableFlag, RoundingCostRuleID,MinimumVolume, MaximumVolume)
            select PersonsCoverageID, CoverageChangeDate, PayPeriodCostPre, GoalAmount, 1, RoundingCostRuleID, MinimumVolume, MaximumVolume
            from PersonCoverage pc inner join Products p on pc.ProductsID = p.ProductsID
                inner join Options o on pc.OptionsID = o.OptionsID
            where pc.PersonsID = @PersonsID and (pc.CoverageEndDate is null or pc.CoverageEndDate > getdate())
                and pc.GoalAmount > 0
                and p.eeProductTypeID = 7 and o.OptOutFlag = 0        
        
            -- AppPersonCoverage
            insert into @FSATmp (PersonsCoverageID, CoverageChangeDate, PayPeriodCostPre, GoalAmount, TableFlag, RoundingCostRuleID, MinimumVolume, MaximumVolume)
            select PersonsCoverageID, CoverageChangeDate, PayPeriodCostPre, GoalAmount, 2, RoundingCostRuleID, MinimumVolume, MaximumVolume
            from AppPersonCoverage apc inner join Products p on apc.ProductsID = p.ProductsID
                inner join Options o on apc.OptionsID = o.OptionsID
            where apc.PersonsID = @PersonsID and (apc.CoverageEndDate is null or apc.CoverageEndDate > getdate())
                and apc.GoalAmount > 0
                and p.eeProductTypeID = 7 and o.OptOutFlag = 0        
        
        
        
            declare curs cursor for 
                select PersonsCoverageID, CoverageChangeDate, PayPeriodCostPre, GoalAmount, TableFlag, RoundingCostRuleID, MinimumVolume, MaximumVolume
                from @FSATmp
        
            open curs
            fetch next from curs into @PersonsCoverageID, @CCD, @CurrPayPeriodAmt, @GoalAmount, @TableFlag, @RoundingCostRuleID, @MinimumVolume, @MaximumVolume
        
            while @@fetch_status = 0
                begin
        
                    select @NbPC_CCDYE = count(*) from PayCalendar 
                    where PayCycleID = @Old_PayCycleID and PayrollSnapDate >= @CCD
        
                    select @NbPC_CCDToday = count(*) from PayCalendar
                    where PayCycleID = @Old_PayCYcleID and PayrollSnapDate between @CCD and getdate()
        
                    select @NbPC_TodayYE = count(*) from PayCalendar
                    where PayCycleID = @New_PayCycleID and PayrollSnapDate >= getdate()
        
        
                    select @AmtContribPriorToCCD = @GoalAmount - (@NbPC_CCDYE * @CurrPayPeriodAmt)
                    select @AmtContribSinceCCD = @NbPC_CCDToday * @CurrPayPeriodAmt
        
                    select @TotalContrib = @AmtContribPriorToCCD + @AmtContribSinceCCD
                    select @AmtLeftToContrib = @GoalAmount - @TotalContrib
        
                    if @NbPC_TodayYE != 0   
						select @NewPayPeriodAmt = @AmtLeftToContrib / @NbPC_TodayYE
        			else
						set @NewPayPeriodAmt = 0

					if @RoundingCostRuleID = 30
						begin
							If @NewPayPeriodAmt > 0 And @NbPC_TodayYE > 0 And (@NewPayPeriodAmt * @NbPC_TodayYE) < @MinimumVolume
								exec Stp_RoundingValue @NewPayPeriodAmt, 6 , @NewPayPeriodAmt output --Round Up

							If @NewPayPeriodAmt > 0 And @NbPC_TodayYE > 0 And (@NewPayPeriodAmt * @NbPC_TodayYE) > @MaximumVolume
								exec Stp_RoundingValue @NewPayPeriodAmt, 7 , @NewPayPeriodAmt output --Round down
						end
					else
							exec Stp_RoundingValue @NewPayPeriodAmt,@RoundingCostRuleID,@NewPayPeriodAmt output

                    select @NewMonthlyCost = (@NewPayPeriodAmt * @NbOfPayChecks)/12
        
        
                    if @TableFlag = 1
                        begin
                            update PersonCoverage
                            set PayPeriodCostPre = @NewPayPeriodAmt, 
                                MonthlyCostPre = @NewMonthlyCost, 
                                CoverageChangeDate = getdate(), CoverageCostChangeDate = getdate(), 
                                eeEventID = 56, 
                                EventDate = getdate(), 
                                eeElectionTypeID = 3, ReasonID = 0, ReasonText = null, 
                                AuditLogonID = @AuditLogonID
                            where PersonsCoverageID = @PersonsCoverageID
                        end
                    else if @TableFlag = 2
                        begin
                            update AppPersonCoverage
                            set PayPeriodCostPre = @NewPayPeriodAmt, 
                                MonthlyCostPre = @NewMonthlyCost, 
                                CoverageChangeDate = getdate(), CoverageCostChangeDate = getdate(), 
                                eeEventID = 56, 
                                EventDate = getdate(), 
                                eeElectionTypeID = 3, ReasonID = 0, ReasonText = null, 
                                AuditLogonID = @AuditLogonID
                            where PersonsCoverageID = @PersonsCoverageID
                        end
        
        
                    fetch next from curs into @PersonsCoverageID, @CCD, @CurrPayPeriodAmt, @GoalAmount, @TableFlag, @RoundingCostRuleID, @MinimumVolume, @MaximumVolume
        
                end
        
            close curs
            deallocate curs

        end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
