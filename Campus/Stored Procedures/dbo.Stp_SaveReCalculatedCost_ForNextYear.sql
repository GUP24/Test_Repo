
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SaveReCalculatedCost_ForNextYear]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SaveReCalculatedCost_ForNextYear]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO

/************************************************************************************************
FOR:		SaveReCalculatedCost
CAMPUS VERSION: 4.5
DATE CREATED:	03/14/2002
AUTHOR: 	SUBHASH

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/15/2002	Subhash		Table Changes PayPeriodCostPre, Post & MonthlyCostPre, Post were made
11/17/2002	Pradeep		Reclaculate Volume based on Age if Volume is New.
01/10/2003	Pradeep		Change Float to Decimal
01/13/2003	Tamara		Added @RatePer OUTPUT into stp_CalculateCosts
01/13/2003	Tamara		Added @RatePer Value for updating NextYearPersonCoverage,
					 NextYearPendingPersonCoverge Tables
02/15/2003	Pradeep		Add logic to do recost calculation for products type 11
06/27/2003	sdarisipudi	Updated the CoverageCostChangeDate field during the CostReCalculation
08/29/2003	kbeke		IsNull check for costs before update
09/04/2003	Subhash		Record is not updated if there is no change in Volume or Cost fields #4924 (CoverageCostChangeDate)
02/26/2004	yogesh			added flex related changes to the stored procedure.
02/27/2004	yogesh			added new fields to the stp_CalculateCosts Stored Procedure:
								VolumeAge, OriginalVolume
							Removed the "With Encryption" and "Grant Rights" statement.
							records with reduced volume should not be processed
03/08/2004	subhash		for prodtype 11, procedure updated for additional param into Stp_GetStringForOptionsLevels
							volume updated for person level coverage for vol change.
07/16/2004	yogesh		products that have "Frozen Costs" set to yes should not be processed for cost recalc,
						cleaned up code and table processing, removed cursor usage.
08/06/2004	yogesh		update the coveragechangedate when there is a volume change.	
11/19/2004	Carlis		TD #2254 - The table flag was wrong for nextyearpendingperscoverage.  It was trying to 
							update nextYearPersonCoverage.						
12/23/2004	yogesh		added filters for OptOut elections	
1/31/2005	subhash		vol, vol & cov level are included to consider salary corridor for CY & NY (EOI Rewrite)	
3/01/2005	subhash		Delete Pending EOI records with salary decreases when approved > pending				
*****************************************************************************************************/
CREATE Procedure dbo.Stp_SaveReCalculatedCost_ForNextYear
		@PersonsID int,
		@EmployersID int,
		@ProductsID int,
		@AuditLogonID int,
		@EventsID int = 0

AS

SET NOCOUNT ON

Declare @OptionsID int, @FormulaValuesID int, @CurrPayCost Decimal(18,2), @CurrMonCost Decimal(18,2), @CurrPremium Decimal(18,2),
	@Rate Decimal(18,4), @RoundingCostRuleID int, @AgeCost Decimal(18,4), @DateOfBirth smalldatetime, @Age int,
	@CurrentYearPlanStartDate smalldatetime, @NewVolume decimal(10,2), @AnnualFactor Decimal(18,2), @RatePer Decimal(18,2),
	@CostAgeReduceRuleID int, @PremiumFactor Decimal(18,2),	@EmployeeCost Decimal(18,2), @SalaryMultiple Decimal(18,4),
	@eeProductTypeID int, @NumPayChecks int, @eeCoverageLevelsID int, @PersonsCoverageID int, @AppRecordID int, @TableFlag int,
	@NextYearFlag int, @CalculateVolFlag int, @GivenVolume Decimal(18,2), @EOIFlag int, @BaseDateID int, @AppPersonRecordID int,
	@SaveOrder int, @EffDate smalldatetime, @EventDate smalldatetime, @VolumeOld decimal(18,2), @TaxFlag int,
	@PayPeriodCostPre Decimal(18,2), @PayPeriodCostPost Decimal(18,2), @MonthlyCostPre Decimal(18,2), @MonthlyCostPost Decimal(18,2),
	@OptoutFlag int, @CreditCostFlag Int, @levelString varchar(50),
	@MonthlyPremium decimal(18,2), @PayPeriodCostPreOld decimal(18,2), @PayPeriodCostPostOld decimal(18,2), @MonthlyCostPreOld decimal(18,2),
	@MonthlyCostPostOld decimal(18,2), @CurrPremiumOld decimal(18,2), @RateOld decimal(18,4), @RatePerOld decimal(18,2), @eeElectionTypeID int

Declare @VolumeAge tinyint, @OriginalVolume decimal(18,8),@j int,@i int

Declare @tblmanualRecalcNY Table (ProductsID int,OptionsID int,OptionName varchar(255),CoverageLevelsID int, 
			CoverageName varChar(255), VolumeOld decimal(10,2), VolumeNew decimal(10,2), 
			PayPeriodCostPreOld decimal(10,2), PayPeriodCostPostOld decimal(10,2), PayPeriodCostPreNew decimal(10,2), PayPeriodCostPostNew decimal(10,2), 
			MonthlyCostPreOld decimal(10,2), MonthlyCostPostOld decimal(10,2), MonthlyCostPreNew decimal(10,2), MonthlyCostPostNew decimal(10,2), 
			MonthlyPremiumOld decimal(10,2), MonthlyPremiumNew decimal(10,2), RateOld decimal(10,4), RateNew decimal(10,4), RatePerOld decimal(10,2), RatePerNew decimal(10,2), 
			PersonsCoverageID int, AppRecordID int, TableFlag int, EffDate smalldatetime, EventDate smalldatetime, TaxFlag int, EventID int,VolumeAge int,OriginalVolume decimal(18,4),
			eeProductTypeID int,OptOutFlag tinyint,CreditCostFlag tinyint,SalaryCorridor decimal(18,2), RoundingVolumeRuleID int, 
			ProcessFlag int, eeElectionTypeID int, ProcessOrder int identity(1,1))

Declare @SalaryCorridor decimal(18,2), @today varchar(10), @lastday varchar(10), @SalMultile decimal(18,2), @OldSalary decimal(18,2), @NewSalary decimal(18,2), 
	@CurrentSalary decimal(18,2), @SalaryDiff decimal(18,2), @SalCorrAppVol decimal(18,2), @SalMultiVolume decimal(18,2), @iRoundingVolRuleID int,
	@VolumeOld_CY decimal(18,2), @icyRoundingVolRuleID int

Declare @AddNewEOIRecord_NY int, @CurrPayCost_EOI_NY Decimal(18,2), @CurrMonCost_EOI_NY Decimal(18,2), @fCoverageAmount_NY decimal(18,2),
	@CurrPremium_EOI_NY  Decimal(18,2), @Rate_EOI_NY Decimal(18,4), @RatePer_EOI_NY Decimal(18,2), @NewVolume_EOI_NY  Decimal(18,2), @PCID_EOI_NY int, 
	@PayPeriodCostPre_EOI_NY Decimal(18,2), @MonthlyCostPre_EOI_NY Decimal(18,2), @PayPeriodCostPost_EOI_NY Decimal(18,2), 
	@MonthlyCostPost_EOI_NY Decimal(18,2), @PendCount_NY int, @VolumeAge_EOI_NY tinyint, @OriginalVolume_EOI_NY decimal(18,4)

Declare @CheckPendEOIRecForDel int, @NewApprdVolume Decimal(18,2), @DPendPersRecID int, @DVolume Decimal(18,2), @DeeElecTypeID int, @ProcessNextPendRec int, 
	@NewVolLTCA int, @ProcessFlag int, @DOptionsID int

Create table #tmp (OldSalary decimal(18,2), NewSalary Decimal(18,2), CurrentSalary Decimal(18,2), SalaryDiff Decimal(18,2))

Set @NewVolume = 0.0
Set @CurrPayCost  = 0.0
Set @CurrMonCost = 0.0
Set @CurrPremium = 0.0
Set @Rate = 0.0
Set @RatePer = 0.0

If @EventsID = 0
	Set @EventsID = 56

Select @DateOfBirth=p.DateOfBirth, @NumPayChecks=NYpc.NbOfPayChecks From Persons p
INNER JOIN (NextYearSalaries nys INNER JOIN NextYearPayCycle nypc ON nys.PayCycleID = nypc.PayCycleID) ON p.PersonsID = nys.PersonsID
Where p.PersonsID = @PersonsID

Insert Into @tblmanualRecalcNY(ProductsID,OptionsID,OptionName,CoverageLevelsID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostPreOld,
					PayPeriodCostPostOld,PayPeriodCostPreNew,PayPeriodCostPostNew,MonthlyCostPreOld,MonthlyCostPostOld,
					MonthlyCostPreNew,MonthlyCostPostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonsCoverageID,AppRecordID,TableFlag,EffDate,EventDate,TaxFlag,
					VolumeAge,OriginalVolume,eeProductTypeID,OptOutFlag,CreditCostFlag, SalaryCorridor, RoundingVolumeRuleID, 
					ProcessFlag, eeElectionTypeID)
SELECT Distinct pc.ProductsID, pc.OptionsID, o.OptionName, pc.eeCoverageLevelsID, 
	ocl.CoverageName, pc.Volume, 0.00, 
	pc.PayPeriodCostPre, pc.PayPeriodCostPost, 0.00, 0.00, 
	pc.MonthlyCostPre, pc.MonthlyCostPost, 0.00, 0.00, 
	pc.MonthlyPremium, 0.00, pc.Rate, 0.00,pc.RatePer, 0.00, 
	pc.PersonsCoverageID, -1,1,pc.CoverageChangedate ,pc.EventDate ,pc.TaxFlag,
	pc.VolumeAge,pc.OriginalVolume,p.eeProductTypeID,o.OptOutFlag,o.CreditCostFlag, p.SalaryCorridor, p.RoundingVolumeRuleID, 
	1, pc.eeElectionTypeID 
	FROM NextYearPersonCoverage pc
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON  pc.OptionsID = o.OptionsID 
    			LEFT OUTER JOIN NextYearOptionsCvgLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.OptionsID = ocl.OptionsID
	WHERE pc.ProductsID = @ProductsID AND pc.EmployersID = @EmployersID AND pc.PersonsID = @PersonsID and
	pc.CoverageEndDate is Null and o.GrandFatherOptionFlag = 0 and p.eeProductTypeID NOT IN (12,13) and p.FrozenCostFlag = 0 and p.ProductCampusTypeFlag = 0 and
	o.OptOutFlag = 0

Insert Into @tblmanualRecalcNY(ProductsID,OptionsID,OptionName,CoverageLevelsID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostPreOld,
					PayPeriodCostPostOld,PayPeriodCostPreNew,PayPeriodCostPostNew,MonthlyCostPreOld,MonthlyCostPostOld,
					MonthlyCostPreNew,MonthlyCostPostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonsCoverageID,AppRecordID,TableFlag,EffDate,EventDate,TaxFlag,
					VolumeAge,OriginalVolume,eeProductTypeID,OptOutFlag,CreditCostFlag, SalaryCorridor, RoundingVolumeRuleID, 
					ProcessFlag, eeElectionTypeID)
SELECT Distinct pc.ProductsID, pc.OptionsID, o.OptionName, pc.eeCoverageLevelsID, 
	ocl.CoverageName, pc.Volume, 0.00, 
	pc.PayPeriodCostPre, pc.PayPeriodCostPost, 0.00, 0.00, 
	pc.MonthlyCostPre, pc.MonthlyCostPost, 0.00, 0.00, 
	pc.MonthlyPremium, 0.00, pc.Rate, 0.00,pc.RatePer, 0.00, 
	pc.PersonsCoverageID, -1,2,pc.CoverageChangedate ,pc.EventDate ,pc.TaxFlag,
	pc.VolumeAge,pc.OriginalVolume,p.eeProductTypeID,o.OptOutFlag,o.CreditCostFlag, p.SalaryCorridor, p.RoundingVolumeRuleID, 
	1, pc.eeElectionTypeID 
	FROM NextYearPendingPersCoverage pc
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON  pc.OptionsID = o.OptionsID 
    			LEFT OUTER JOIN NextYearOptionsCvgLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.OptionsID = ocl.OptionsID
	WHERE pc.ProductsID = @ProductsID AND pc.EmployersID = @EmployersID AND pc.PersonsID = @PersonsID and
	pc.CoverageEndDate is Null and o.GrandFatherOptionFlag = 0 and p.eeProductTypeID NOT IN (12,13) and p.FrozenCostFlag = 0 and p.ProductCampusTypeFlag = 0 and
	o.OptOutFlag = 0


Select @i = count(*) from @tblmanualRecalcNY
Set @j = 1

if @i > 0
	BEGIN
		While @j <= @i
			BEGIN
				Select 	@eeProductTypeID = eeProductTypeID, @OptionsID = OptionsID, @VolumeOld = VolumeOld, 
						@eeCoverageLevelsID = CoverageLevelsID, @PersonsCoverageID = PersonsCoverageID, @AppRecordID = AppRecordID, 
						@TableFlag = TableFlag, @EffDate = EffDate, @EventDate = EventDate, @TaxFlag = TaxFlag, 
						@PayPeriodCostPre = PayPeriodCostPreOld, @PayPeriodCostPost = PayPeriodCostPostOld, 
						@MonthlyCostPre = MonthlyCostPreOld, @MonthlyCostPost = MonthlyCostPostOld, 
						@MonthlyPremium = MonthlyPremiumOld, @RateOld = RateOld, @RatePerOld = RatePerOld,
						@VolumeAge = VolumeAge,@OriginalVolume = OriginalVolume,
						@OptOutFlag = OptOutFlag,@CreditCostFlag = CreditCostFlag, @SalaryCorridor = SalaryCorridor,
						@iRoundingVolRuleID = RoundingVolumeRuleID, @ProcessFlag = ProcessFlag, @eeElectionTypeID = eeElectionTypeID 
				from @tblmanualRecalcNY Where ProcessOrder = @j

				If @ProcessFlag = 1
					Begin
						Set @AddNewEOIRecord_NY = 0
						Set @CheckPendEOIRecForDel = 0
						
						Select @PayPeriodCostPreOld = @PayPeriodCostPre, @PayPeriodCostPostOld = @PayPeriodCostPost, @MonthlyCostPreOld = @MonthlyCostPre,
							@MonthlyCostPostOld = @MonthlyCostPost, @CurrPremiumOld = @MonthlyPremium -- #4924, SD, 9/3/03
		
						If @OptoutFlag = 1 and  @CreditCostFlag = 0
							Begin
								Set @CurrPayCost = 0
								Set @CurrMonCost = 0
								Set @CurrPremium = 0
								Set @Rate = 0
								Set @RatePer = 0
								Set @NewVolume = 0
							End
						Else
							Begin
								--set @rateper = -1
								-- Calculate costs & get FormulaValuesID
								if (@eeProductTypeID in (1,2,3,4))
									begin
										if (@eeProductTypeID not in (2,4))
											set @eeCoverageLevelsID = 0
			
								-- Adding the common function to calculate cost PK 11/02/2001
										if (@eeProductTypeID in (3,4) AND @VolumeAge > 0)
											BEGIN
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
													@eeCoverageLevelsID, 4, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT
												Set @NewVolume = @VolumeOld
											END
										else
											BEGIN
												Set @VolumeAge = 0
												Set @OriginalVolume = NULL
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
													@eeCoverageLevelsID, 0, 0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
													@OriginalVolume output
		
												if @eeProductTypeID in (3,4)
													begin
														Set @CurrPayCost_EOI_NY = isnull(@CurrPayCost ,0)
														Set @CurrMonCost_EOI_NY = isnull(@CurrMonCost,0)
														Set @CurrPremium_EOI_NY = isnull(@CurrPremium,0) 
														Set @Rate_EOI_NY = isnull(@Rate,0)
														Set @RatePer_EOI_NY = isnull(@RatePer,0)
														Set @NewVolume_EOI_NY = isnull(@NewVolume,0) 
														Set @OriginalVolume_EOI_NY = @OriginalVolume
														Set @VolumeAge_EOI_NY = @VolumeAge
				
														exec dbo.Stp_GetGuaranteedIssueAmount @EmployersID ,@ProductsID , @OptionsID, @PersonsID , @EventsID ,1 , @fCoverageAmount_NY output,
														null,null,@VolumeAge,@eeCoverageLevelsID,0
		
														if @VolumeAge > 0
															Begin
																exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
																	@eeCoverageLevelsID, 2, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
																	@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT
															End
				
														else
															Begin
																If @TableFlag = 1
																	begin
																		select @SalMultile = SalaryMultiple from nextyearoptions where optionsid = @OptionsID
																		If isnull(@SalMultile, 0) > 0 --And Exists(Select * from PersonCoverage Where PersonsID = @PersonsID And OptionsID = @OptionsID)
																			Begin
																				set @lastday = convert (varchar(10),@EffDate,101)
																				set @today = convert(varchar(10),getdate(),101)
																				delete from #tmp
																				Insert into #tmp (OldSalary, NewSalary, CurrentSalary, SalaryDiff)
																					exec stp_S_PersonSalaryChanges @lastday, @today, @PersonsID, @ProductsID, 1, 0
																				If (Select (NewSalary - OldSalary) from #tmp ) < 0
																					begin
																						set @CheckPendEOIRecForDel = 1 -- to delete EOI rec
																						set @NewApprdVolume = isnull(@NewVolume,0)  -- to compare with EOI volume
																					end
																				
																			End
		
																		if @fCoverageAmount_NY > 0
																		Begin
																			if @NewVolume > @fCoverageAmount_NY -- selected(new) volume is greater than Guaranteed Issue
																				Begin
																					if @NewVolume > @VolumeOld -- selected (new) volume is greater than current (App'd) volume 
																						Begin
																							--Consider Salary corridor
																							If isnull(@SalMultile, 0) > 0 And Exists(Select * from PersonCoverage Where PersonsID = @PersonsID And OptionsID = @OptionsID)
																								Begin
																									select @OldSalary = OldSalary, @NewSalary = NewSalary, @CurrentSalary = CurrentSalary, @SalaryDiff = SalaryDiff from #tmp
																									Set @SalMultiVolume = @SalMultile * @OldSalary
				
																									Select @icyRoundingVolRuleID = P.RoundingVolumeRuleID, @VolumeOld_CY = PC.Volume
																									From PersonCoverage PC Inner Join Products P On PC.ProductsID = P.ProductsID
																									Where PC.PersonsID = @PersonsID And PC.ProductsID = @ProductsID
						
																									If isnull(@icyRoundingVolRuleID,0) > 0 and @SalMultiVolume > 0
																										Exec Stp_RoundingValue @SalMultiVolume,@icyRoundingVolRuleID,@SalMultiVolume output
				
																									If @VolumeOld_CY <> @SalMultiVolume --Curr Appr'd volume not equal to Exact salary multiple
																										Begin
																											Set @AddNewEOIRecord_NY = 1
																											exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
																											@eeCoverageLevelsID, 2, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
																											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
																											@OriginalVolume output
																											
																											set @NewApprdVolume = @NewVolume 
																										End
																									Else -- same volume
																										Begin
																											If @VolumeOld_CY + @SalaryCorridor < @NewVolume -- salary diff exceeded the salary corridor amount
																												Begin
																													Set @AddNewEOIRecord_NY = 1
																													Set @SalCorrAppVol = @VolumeOld_CY + @SalaryCorridor
																													exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
																													@eeCoverageLevelsID, 2, @SalCorrAppVol, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
																													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
																													@OriginalVolume output
		
																													set @NewApprdVolume = @NewVolume
																												End
																										End
																								End
																							Else
																								Begin
																									Set @AddNewEOIRecord_NY = 1
																								End
																						End -- end of @NewVolume > @VolumeOld
																					else
																						Begin
																							Set @NewVolLTCA = 1
																						End
																				End -- end of @NewVolume > @fCoverageAmount_NY
																			Else
																				Begin
																					If @NewVolume < @VolumeOld
																						Set @NewVolLTCA = 1
																				End
																		End -- end of @fCoverageAmount_NY >0
																	end -- end of @TableFlag = 1
															End -- end of volage=0
													end -- end of @eeProductTypeID in (3,4)
											END 
									end
								else if (@eeProductTypeID in (5,6))
									begin
										-- Adding the common function to calculate cost PK 11/02/2001
										if (@eeProductTypeID = 5 and @VolumeAge > 0)
											BEGIN
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
													@eeCoverageLevelsID, 4, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
													@OriginalVolume output
												Set @NewVolume = @VolumeOld
											END
										Else
											BEGIN
												Set @VolumeAge = 0
												Set @OriginalVolume = NULL
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
													@eeCoverageLevelsID, 2, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
													@OriginalVolume output
											END
									end
								Else If @eeProductTypeID  in (11)
									Begin
										exec Stp_GetStringForOptionsLevels @PersonsID, @EmployersID, 0, @PersonsCoverageID, 1, @TableFlag, @levelString output
										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID, @EventsID, @EventDate, @EffDate,1,
											@eeCoverageLevelsID, 2, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium OUTPUT,
											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume OUTPUT, @EOIFlag OUTPUT, @levelString
									End
		
							End
			
						if (@eeProductTypeID <> 7)
							begin
								if (@TaxFlag in (0,2))
									begin
										set @PayPeriodCostPost = isnull(@CurrPayCost, 0.0)
										set @MonthlyCostPost = isnull(@CurrMonCost, 0.0)
										set @PayPeriodCostPre = 0.0
										set @MonthlyCostPre = 0.0
									end
								else if(@TaxFlag = 1)
									begin
										set @PayPeriodCostPre = isnull(@CurrPayCost, 0.0)
										set @MonthlyCostPre = isnull(@CurrMonCost, 0.0)
										set @PayPeriodCostPost = 0.0
										set @MonthlyCostPost = 0.0
									end
		
								if @NewVolume is null
									set @NewVolume = 0.0
		
								If ((isnull(@VolumeOld, 0.0) <> @NewVolume) or (isnull(@PayPeriodCostPreOld, 0.0) <> @PayPeriodCostPre) or (isnull(@PayPeriodCostPostOld, 0.0) <> @PayPeriodCostPost)
									or (isnull(@MonthlyCostPreOld, 0.0) <> @MonthlyCostPre) or (isnull(@MonthlyCostPostOld, 0.0) <> @MonthlyCostPost)
									or (@CurrPremiumOld <> @CurrPremium) or (@RateOld <> @Rate) or (@RatePerOld <> @RatePer)) -- #4924, SD, 9/3/03
									BEGIN
										if (@TableFlag = 1)
											Update NextYearPersonCoverage set eeEventID =  @EventsID, EventDate = getDate(),  Volume = @NewVolume,
												PayPeriodCostPre = @PayPeriodCostPre , PayPeriodCostPost = @PayPeriodCostPost ,
												MonthlyCostPre = @MonthlyCostPre , MonthlyCostPost = @MonthlyCostPost ,
												MonthlyPremium = @CurrPremium,  Rate = @Rate, RatePer = @RatePer, CoverageCostChangeDate = getdate(),
												AuditLogonID = @AuditLogonID,
												VolumeAge = @VolumeAge, OriginalVolume = @OriginalVolume,
												CoverageChangeDate = Case When (@VolumeOld != @NewVolume) Then 
																			Case When (CoverageChangeDate > convert(varchar(10),getdate(),101)) Then CoverageChangeDate
																						Else convert(varchar(10),getdate(),101) End
																			Else CoverageChangeDate End
												Where PersonsCoverageID = @PersonsCoverageID
										else if (@TableFlag = 2)
											Update NextYearPendingPersCoverage  set eeEventID = @EventsID, EventDate = getDate(), Volume = @NewVolume,
												PayPeriodCostPre = @PayPeriodCostPre , PayPeriodCostPost = @PayPeriodCostPost ,
												MonthlyCostPre = @MonthlyCostPre , MonthlyCostPost = @MonthlyCostPost ,
												MonthlyPremium = @CurrPremium,  Rate = @Rate,  RatePer = @RatePer, CoverageCostChangeDate = getdate(),
												AuditLogonID = @AuditLogonID,
												VolumeAge = @VolumeAge, OriginalVolume = @OriginalVolume,
												CoverageChangeDate = Case When (@VolumeOld != @NewVolume) Then 
																			Case When (CoverageChangeDate > convert(varchar(10),getdate(),101)) Then CoverageChangeDate
																						Else convert(varchar(10),getdate(),101) End
																			Else CoverageChangeDate End
												Where PersonsCoverageID = @PersonsCoverageID
		
										-- For ProdType 11, when volume changed, update cov level volume record for new volume
										If ((@eeProductTypeID = 11) And (isnull(@VolumeOld, 0.0) <> @NewVolume))
											Begin
												--dbo.stp_UpdateLevelVolumeForRecalculatedCost @ProductsID int,@EmployersID int,@PersonsCoverageID int,@RecordID int,@TableFlag int,@CYNYFlag int,@NewVolume decimal(18,2),@AuditLogonID int
												exec stp_UpdateLevelVolumeForRecalculatedCost @ProductsID, @EmployersID, @PersonsCoverageID, 0, @TableFlag, 1, @NewVolume, @AuditLogonID
											End
									END
		
								Select @PendCount_NY = count(*) from NextYearPendingPersCoverage  where PersonsCoverageID = @PersonsCoverageID
								if @PendCount_NY =0
									Begin
										If @AddNewEOIRecord_NY = 1
											Begin
												if (@TableFlag = 1)
													Begin
														if (@TaxFlag in (0,2))
															begin
																set @PayPeriodCostPost_EOI_NY = isnull(@CurrPayCost_EOI_NY, 0.0)
																set @MonthlyCostPost_EOI_NY = isnull(@CurrMonCost_EOI_NY, 0.0)
																set @PayPeriodCostPre_EOI_NY = 0.0
																set @MonthlyCostPre_EOI_NY = 0.0
															end
														else if(@TaxFlag = 1)
															begin
																set @PayPeriodCostPost_EOI_NY = 0.0
																set @MonthlyCostPost_EOI_NY = 0.0
																set @PayPeriodCostPre_EOI_NY = isnull(@CurrPayCost_EOI_NY, 0.0)
																set @MonthlyCostPre_EOI_NY = isnull(@CurrMonCost_EOI_NY, 0.0)
															end
														Insert into NextYearPendingPersCoverage
														(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
														eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
														ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
														CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
														PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
														PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
														MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
														ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
														ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth,DataChangeDate,
														AuditLogonID,VolumeAge,OriginalVolume)
														Select PersonsCoverageID, PersonsID,ProductsID, OptionsID, EmployersID, 
														eeCoverageLevelsID,CoverageBeginDate,
														CoverageChangeDate = case when ((@VolumeOld <> @NewVolume)) 
																			then Case When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) then CoverageChangeDate
																					Else convert(varchar(10),getdate(),101) End
																			Else CoverageChangeDate End,
														CoverageEndDate,
														ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
														CoverageCostChangeDate,	PseudoSSN, 5, 56, getdate(), PCPName1, PCPName2, 
														isnull(EstPCP1Patient,0), isnull(EstPCP2Patient,0), AssignmentDate, isnull(@PayPeriodCostPre_EOI_NY,0), 
														isnull(@PayPeriodCostPost_EOI_NY,0), isnull(GoalAmount,0), isnull(@MonthlyCostPre_EOI_NY,0), isnull(@MonthlyCostPost_EOI_NY,0), 
														isnull(@CurrPremium_EOI_NY,0), isnull(@NewVolume_EOI_NY,0), EmployerKey, 2, Null, Null, Null, 
														'Evidence of Insurability', dateadd(day,30,getdate()), dateadd(day,30,getdate()), 
														isnull(@Rate_EOI_NY,0), isnull(@RatePer_EOI_NY,0), @TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime,
														ReasonID, ReasonText, PriorCoverageMonth,  GetDate(), -5,@VolumeAge_EOI_NY,@OriginalVolume_EOI_NY from NextYearPersonCoverage  
														Where PersonsCoverageID = @PersonsCoverageID
													End
											End -- end of @AddNewEOIRecord_NY = 1
									End -- end of @PendCount_NY = 0
		
								If @CheckPendEOIRecForDel  = 1
									Begin
										If @PendCount_NY  = 1
											Begin
												Select @DOptionsID = OptionsID, @DVolume = Volume, @DeeElecTypeID= eeElectionTypeID from NextYearPendingPersCoverage Where PersonsCoverageID = @PersonsCoverageID	
												IF ((@NewApprdVolume - @DVolume) > 0 OR @NewVolLTCA = 1) And @DOptionsID = @OptionsID -- #3372
													Set @CheckPendEOIRecForDel = 2 -- process delete
											End
										Else If @PendCount_NY > 1
											Begin
												declare PendRecCx cursor for
													select OptionsID, Volume, eeElectionTypeID from NextYearPendingPersCoverage Where PersonsCoverageID = @PersonsCoverageID
												open PendRecCx
												Fetch next from PendRecCx into @DOptionsID, @DVolume, @DeeElecTypeID
												While (@@fetch_status=0)
													begin
														If ((@NewApprdVolume - @DVolume) > 0 OR @NewVolLTCA = 1) And @DOptionsID = @OptionsID -- #3372
															begin
																Set @CheckPendEOIRecForDel = 2 -- process delete
																Set @ProcessNextPendRec = 1
																GoTo PendRecDelete
															end
		
														nextpendRec:
														Set @ProcessNextPendRec = 0
														Set @CheckPendEOIRecForDel = 0
														Fetch next from PendRecCx into @DOptionsID, @DVolume, @DeeElecTypeID
													end
												close PendRecCx
												deallocate PendRecCx
											End
		
										PendRecDelete:
										If @CheckPendEOIRecForDel = 2 -- delete pending EOI record
											begin
												Update @tblmanualRecalcNY Set ProcessFlag = 0 
												Where TableFlag = 2 and PersonsCoverageID = @PersonsCoverageID and eeElectionTypeID = @DeeElecTypeID
												Delete from NextYearPendingPersCoverage Where PersonsCoverageID = @PersonsCoverageID and eeElectionTypeID = @DeeElecTypeID
		
												If @ProcessNextPendRec > 0
													GoTo nextpendRec
											end
		
										Set @CheckPendEOIRecForDel = 0
										Set @NewVolLTCA = 0
									End
							end -- end of @eeProductTypeID <> 7
					End -- end of @ProcessFlag = 1
				Set @j = @j + 1
			END
	END

-- Flex Processing Start
if  exists (Select * from Employers e INNER JOIN NextYearProducts p ON  e.EmployersID = p.EmployersID
	Where e.FlexCreditUsageFlag > 1 and e.FlexUpdateFlag in (1,2,5,7) and e.FlexSysProcessFlag = 2 and
	(p.EarnCreditsFlag = 1 OR p.ExcessCreditsFlag = 1))
	Exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
-- Flex Processing End

drop table #tmp
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO
