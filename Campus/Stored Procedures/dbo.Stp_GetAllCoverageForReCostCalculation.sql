
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetAllCoverageForReCostCalculation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetAllCoverageForReCostCalculation]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Used for Recalculation admin feature for Campus
CAMPUS VERSION: 4.5
DATE CREATED:	01/01/2002
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will provide old and new Cost, Voulme for all coverage - Current, Pending 
		due to future date, QLE and EOI, for a given product and person
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	Subhash		Procedure Encrypted
11/17/02	Pradeep		If voulme is present do not recalculate the volume based on Age.
01/10/2003	Pradeep		Change Float to Decimal
01/10/2003	Tamara		Added @RatePer OUTPUT into stp_CalculateCosts
01/10/2003	Tamara		Use alias name 'P' for PersonCoverage 
01/10/2003	Tamara		Added RatePerOld, RatePerNew  columns into #temp1 Table
				and into Update Statement 
02/14/2003	Pradeep		Add Logic to do recost calculation for Product type 11
02/27/2004	yogesh			added fields to the stp_CalculateCosts , additonal return parameters: 
								ReducedStateFlag and OriginalVolume -- Removed these changes
03/08/2004	subhash		tableflag included in Stp_GetStringForOptionsLevels procedure
03/19/2004	yogesh			any age reduced record should have only the cost recalculated.
04/11/2004	Subhash		OptionsID passed into GI amount procedure
06/24/2004	yogesh			added new parameters to the "stp_getGuaranteedIssueAmount" to handle Age Reduction Processing
07/08/2004	yogesh			added logic to handle age reduced GI processing, TD -- 1159
07/16/2004	yogesh			products that have "Frozen Costs" set to yes should not be processed for cost recalc
							changed the cursor to a temp table
08/25/2004	Subhash		TD #1243 Mannual Recalc is not updated with volume changes
1/31/2005	subhash		vol, vol & cov level are included to consider salary corridor for CY (EOI Rewrite)
3/03/2005	subhash		Exclude Pending EOI records with salary decreases when approved > pending
********************************************************************************/
CREATE Procedure dbo.Stp_GetAllCoverageForReCostCalculation
			@PersonsID int,
			@EmployersID int,
			@ProductsID int

as

Declare  	@OptionsID integer , @FormulaValuesID integer , @CurrPayCost Decimal(18,2), @CurrMonCost Decimal(18,2), 
		@CurrPremium Decimal(18,2), @Rate Decimal(18,4), @RoundingCostRuleID integer , @AgeCost Decimal(18,4) , 
		@DateOfBirth smalldatetime ,@CurrentYearPlanStartDate smalldatetime, @Age int , @NewVolume decimal(10,2), 
		@AnnualFactor Decimal(18,2), @RatePer Decimal(18,2), @CostAgeReduceRuleID int, @PremiumFactor Decimal(18,2), 
		@EmployeeCost Decimal(18,2), @SalaryMultiple Decimal(18,4), @eeProductTypeID int , @NumPayChecks int,
		@eeCoverageLevelsID int, @PersonCoverageID int, @AppRecordID int, @TableFlag int, @NextYearFlag int, 
		@CalculateVolFlag int, @GivenVolume Decimal(18,2), @EOIFlag int , @EffDate smalldatetime, 
		@EventDate smalldatetime, @OldVolume Decimal(18,2), @DecCode int, @TaxBasis int, @EventID int, @fCoverageAmount Decimal(18,2),
		@levelString varchar(50),
		@OldVolume_BeforeRedn decimal(18,4)
Declare @VolumeAge int, @OriginalVolume decimal(18,4),@j int,@i int

Declare @SalaryCorridor decimal(18,2), @today varchar(10), @lastday varchar(10), @SalMultile decimal(18,2), @OldSalary decimal(18,2), @NewSalary decimal(18,2), 
	@CurrentSalary decimal(18,2), @SalaryDiff decimal(18,2), @SalCorrAppVol decimal(18,2), @SalMultiVolume decimal(18,2), @iRoundingVolRuleID int 

Declare @CheckPendEOIRecForDel int, @NewApprdVolume Decimal(18,2), @DPendPersRecID int, @DVolume Decimal(18,2), @DeeElecTypeID int, @ProcessNextPendRec int, 
	@NewVolLTCA int, @ProcessFlag int, @eeElectionTypeID int, @PendCount int, @DOptionsID int


SET NOCOUNT ON

Create table #tmp (OldSalary decimal(18,2), NewSalary Decimal(18,2), CurrentSalary Decimal(18,2), SalaryDiff Decimal(18,2))

select @DateOfBirth=p.DateOfBirth, @NumPayChecks=pc.NbOfPayChecks  from Persons p, PayCycle pc
            	where p.PersonsID = @PersonsID and p.PayCycleID = pc.PayCycleID and pc.EmployersID = @EmployersID

create table #CoverageforReCost
		(ProductsID int,OptionID int,OptionName varchar(100),CoverageLevelID int, CoverageName varChar(100), VolumeOld Decimal(18,2), 
		VolumeNew Decimal(18,2), PayPeriodCostOld Decimal(18,2), payPeriodCostNew Decimal(18,2), MonthlyCostOld Decimal(18,2), 
		MonthlyCostNew Decimal(18,2), MonthlyPremiumOld Decimal(18,2), MonthlyPremiumNew Decimal(18,2), RateOld Decimal(18,4), 
		RateNew Decimal(18,4), RatePerOld Decimal(18,2), RatePerNew Decimal(18,2), PersonCoverageID int, AppRecordID int, TableFlag int, EffDate Smalldatetime, 
		EventDate SmallDatetime, EventID int,VolumeAge int, OriginalVolume decimal(18,4),eeProductTypeID int, 
		GrandFatherOptionFlag tinyint, SalaryCorridor decimal(18,2), RoundingVolRuleID int, ProcessFlag int, eeElectionTypeID int, ProcessOrder int identity(1,1))

Insert into #CoverageforReCost (ProductsID,OptionID,OptionName,CoverageLevelID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostOld,
					PayPeriodCostNew,MonthlyCostOld,MonthlyCostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonCoverageID,AppRecordID,TableFlag,EffDate,EventDate,EventID,VolumeAge,OriginalVolume,
					eeProductTypeID,GrandFatherOptionFlag, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
Select Distinct 	pc.ProductsID,pc.OptionsID,o.OptionName,pc.eeCoverageLevelsID,ocl.CoverageName,pc.Volume,0.00,
				Case pc.TaxFlag when 0 then pc.PayPeriodCostPost 
								when 1 then pc.PayPeriodCostPre 
								when 2 then pc.PayPeriodCostPost end,
 				0.00,
 				Case pc.TaxFlag when 0 then pc.MonthlyCostPost
								when 1 then pc.MonthlyCostPre 
								when 2 then pc.MonthlyCostPost end,
				0.00, pc.MonthlyPremium,0.00, pc.Rate, 0.00, pc.RatePer, 0.00, pc.PersonsCoverageID ,-1,
				1 ,pc.CoverageChangeDate, pc.EventDate, pc.eeEventID,pc.VolumeAge,pc.OriginalVolume,
				pr.eeProductTypeID,o.GrandFatherOptionFlag, pr.SalaryCorridor, pr.RoundingVolumeRuleID, 1, pc.eeElectionTypeID 
from PersonCoverage pc 
	INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsiD 
	INNER JOIN Options o ON  pc.OptionsID = o.OptionsID
	LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.optionsID = ocl.optionsID
	WHERE (pc.ProductsID = @ProductsID) AND (pc.EmployersID = @EmployersID) AND (pc.PersonsID = @PersonsID)
	AND pr.FrozenCostFlag = 0

Insert into #CoverageforReCost (ProductsID,OptionID,OptionName,CoverageLevelID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostOld,
					PayPeriodCostNew,MonthlyCostOld,MonthlyCostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonCoverageID,AppRecordID,TableFlag,EffDate,EventDate,EventID,VolumeAge,OriginalVolume,
					eeProductTypeID,GrandFatherOptionFlag, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
Select Distinct 	pc.ProductsID,pc.OptionsID,o.OptionName,pc.eeCoverageLevelsID,ocl.CoverageName,pc.Volume,0.00,
				Case pc.TaxFlag when 0 then pc.PayPeriodCostPost 
								when 1 then pc.PayPeriodCostPre 
								when 2 then pc.PayPeriodCostPost end,
 				0.00,
 				Case pc.TaxFlag when 0 then pc.MonthlyCostPost
								when 1 then pc.MonthlyCostPre 
								when 2 then pc.MonthlyCostPost end,
				0.00, pc.MonthlyPremium,0.00, pc.Rate, 0.00, pc.RatePer, 0.00, pc.PersonsCoverageID ,-1,
				2 ,pc.CoverageChangeDate, pc.EventDate, pc.eeEventID,pc.VolumeAge,pc.OriginalVolume,
				pr.eeProductTypeID,o.GrandFatherOptionFlag, pr.SalaryCorridor, pr.RoundingVolumeRuleID, 1, pc.eeElectionTypeID 
from AppPersonCoverage pc 
	INNER JOIN Products pr ON pC.ProductsID  = pr.ProductsiD 
	INNER JOIN Options o ON  pc.OptionsID = o.OptionsID
	LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.optionsID = ocl.optionsID
	WHERE (pc.ProductsID = @ProductsID) AND (pc.EmployersID = @EmployersID) AND (pc.PersonsID = @PersonsID)
	AND pr.FrozenCostFlag = 0 and pc.eeApprovalFlagID != 4

Insert into #CoverageforReCost(ProductsID,OptionID,OptionName,CoverageLevelID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostOld,
					PayPeriodCostNew,MonthlyCostOld,MonthlyCostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonCoverageID,AppRecordID,TableFlag,EffDate,EventDate,EventID,VolumeAge,OriginalVolume,
					eeProductTypeID,GrandFatherOptionFlag, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
Select Distinct 	pc.ProductsID,pc.OptionsID,o.OptionName,pc.eeCoverageLevelsID,ocl.CoverageName,pc.Volume,0.00,
				Case pc.TaxFlag when 0 then pc.PayPeriodCostPost 
								when 1 then pc.PayPeriodCostPre 
								when 2 then pc.PayPeriodCostPost end,
 				0.00,
 				Case pc.TaxFlag when 0 then pc.MonthlyCostPost
								when 1 then pc.MonthlyCostPre 
								when 2 then pc.MonthlyCostPost end,
				0.00, pc.MonthlyPremium,0.00, pc.Rate, 0.00, pc.RatePer, 0.00, pc.PersonsCoverageID ,-1,
				3 ,pc.CoverageChangeDate, pc.EventDate, pc.eeEventID,pc.VolumeAge,pc.OriginalVolume,
				pr.eeProductTypeID,o.GrandFatherOptionFlag, pr.SalaryCorridor, pr.RoundingVolumeRuleID, 1, pc.eeElectionTypeID 
from PendingPersCoverage pc 
	INNER JOIN Products pr ON pC.ProductsID  = pr.ProductsiD 
	INNER JOIN Options o ON  pc.OptionsID = o.OptionsID
	LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.optionsID = ocl.optionsID
	WHERE (pc.ProductsID = @ProductsID) AND (pc.EmployersID = @EmployersID) AND (pc.PersonsID = @PersonsID)
	AND pr.FrozenCostFlag = 0 and pc.eeApprovalFlagID != 4

Select @i = count(*) from #CoverageforReCost
Set @j = 1

if @i > 0
	BEGIN
		While @j <= @i
			BEGIN
				Select 	@eeProductTypeID = eeProductTypeID,@OptionsID = OptionID,@eeCoverageLevelsID = CoverageLevelID,
						@PersonCoverageID = PersonCoverageID,@AppRecordID = AppRecordID,@TableFlag = TableFlag,
						@DecCode = GrandFatherOptionFlag,@EffDate = EffDate,@EventDate = EventDate,
						@OldVolume = VolumeOld,@EventID = EventID,@VolumeAge = VolumeAge,@OriginalVolume = OriginalVolume,
						@SalaryCorridor = SalaryCorridor, @iRoundingVolRuleID = RoundingVolRuleID, @ProcessFlag = ProcessFlag,
						@eeElectionTypeID = eeElectionTypeID 
				from #CoverageforReCost Where ProcessOrder = @j
				
				Set @OldVolume_BeforeRedn = 0
				set @CheckPendEOIRecForDel = 0

				If @ProcessFlag = 1
					Begin
						If @DecCode = 1 
							Begin
								Update #CoverageforReCost set VolumeNew = VolumeOld, payPeriodCostNew = PayPeriodCostOld , MonthlyCostNew = MonthlyCostOld , 
								MonthlyPremiumNew = MonthlyCostNew,  RateNew = RateOld, RatePerNew = RatePerOld where ProcessOrder = @j
							End
						Else If @DecCode = 0 
							Begin
			  					if (@eeProductTypeID not in (2, 4))
					                    		select @eeCoverageLevelsID = 0
		
								If @eeProductTypeID  in (5,6)
									Begin
										if @eeProducttypeID = 5 and @VolumeAge > 0
											begin
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
													@eeCoverageLevelsID,4,@OldVolume,
													@CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
													Set @NewVolume = @OldVolume
											end
										Else
											exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
												@eeCoverageLevelsID,2,@OldVolume,
												@CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
												@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
									End
								Else If @eeProductTypeID  in (3,4)
									Begin
										if @VolumeAge > 0
											BEGIN
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
													@eeCoverageLevelsID,4,@oLDvOLUME, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
												Set @NewVolume = @OldVolume
											END
										Else
											BEGIN
												if @TableFlag in (1,2)
													Begin
														--select'B'
														exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
															@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
															@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,@OriginalVolume output

														select @SalMultile = SalaryMultiple from options where optionsid = @OptionsID
														If isnull(@SalMultile,0) > 0 
															Begin
																set @lastday = convert (varchar(10),@EffDate,101)
																set @today = convert(varchar(10),getdate(),101)
																delete from #tmp
																Insert into #tmp (OldSalary, NewSalary, CurrentSalary, SalaryDiff)
																	exec stp_S_PersonSalaryChanges @lastday, @today, @PersonsID, @ProductsID, 0,1
																
																If (Select (NewSalary - OldSalary) from #tmp) < 0 -- salary decrease: set the flag to delete EOI rec if required
																	begin
																		set @CheckPendEOIRecForDel = 1 -- to delete EOI rec
																		set @NewApprdVolume = isnull(@NewVolume,0)  -- to compare with EOI volume
																	end
															End
		
														exec dbo.Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @OptionsID, @PersonsID, @EventID, 0, @fCoverageAmount output,
														null,null,@VolumeAge,@eeCoverageLevelsID,0
		
														if @VolumeAge > 0
															begin
																Set @OldVolume_BeforeRedn = @OldVolume
																exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , 
																	@EffDate , 0, @eeCoverageLevelsID,2,@OldVolume, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, 
																	@CurrPremium  OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @OldVolume  OUTPUT, @EOIFlag OUTPUT
															end
														--Select 'Old', @OldVolume ,'GI', @fCoverageAmount, 'New',@NewVolume
														Else
															Begin
																if (@NewVolume > @fCoverageAmount) and (@fCoverageAmount > 0)
																	Begin
																		if @NewVolume > @OldVolume
																			Begin
		
																				If @VolumeAge > 0 -- get unreduced GI and then calculate the volume --no
																					BEGIN
																						exec dbo.Stp_GetGuaranteedIssueAmount @EmployersID ,@ProductsID , @OptionsID, @PersonsID , 56 ,0 , @OriginalVolume output,
																						null,null,0,@eeCoverageLevelsID,0	
																						set @fCoverageAmount = @OriginalVolume		
		
																						exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , 
																						@EffDate , 0, @eeCoverageLevelsID,2,@fCoverageAmount, @CurrPayCost OUTPUT, 
																						@CurrMonCost OUTPUT, @CurrPremium  OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, 
																						@EOIFlag OUTPUT
																					END
																				Else
																					Begin
																						--select 'A'
																						
																						If isnull(@SalMultile,0) > 0 
																							Begin
																								select @OldSalary = OldSalary, @NewSalary = NewSalary, @CurrentSalary = CurrentSalary, @SalaryDiff = SalaryDiff from #tmp
																								Set @SalMultiVolume = @SalMultile * @OldSalary
																								If isnull(@iRoundingVolRuleID,0) > 0 and @SalMultiVolume > 0
																									Exec Stp_RoundingValue @SalMultiVolume,@iRoundingVolRuleID,@SalMultiVolume output
																								--select '@OldVolume', @OldVolume, '@SalMultile',@SalMultile,'@OldSalary',@OldSalary,'@SalaryCorridor', @SalaryCorridor, '@NewVolume', @NewVolume, '@NewSalary', @NewSalary, '@CurrentSalary', @CurrentSalary, '@SalaryDiff', @SalaryDiff, '@SalMultiVolume', @SalMultiVolume
																								If @OldVolume <> @SalMultiVolume --Curr Appr'd volume not equal to Exact salary multiple
																									Begin
																										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
																										@eeCoverageLevelsID, 2, @OldVolume, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
																										@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge Output,
																										@OriginalVolume Output
																										
																										set @NewApprdVolume = @NewVolume
																									End
																								Else -- same volume
																									Begin
																										If @OldVolume + @SalaryCorridor < @NewVolume
																											Begin
																												Set @SalCorrAppVol = @OldVolume + @SalaryCorridor
																												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
																												@eeCoverageLevelsID, 2, @SalCorrAppVol, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
																												@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge Output,
																												@OriginalVolume Output

																												set @NewApprdVolume = @NewVolume
																											End
																									End
																							End -- end sal multiple
																					End -- end volAge = 0	
																			End -- end new vol > old
																		Else
																			Begin
																				Set @NewVolLTCA = 1 
																			End
																	End -- end new vol > GI and cov amt > 0
																Else
																	Begin
																		If @NewVolume < @OldVolume
																			Set @NewVolLTCA = 1 
																	End
															End -- end vol age = 0
													End -- end tbl flag 1,2
												Else
													Begin
														exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
															@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
															@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
													End
											END -- end volage = 0
									End
								Else If @eeProductTypeID  in (11)
									Begin
										exec Stp_GetStringForOptionsLevels @PersonsID, @EmployersID, @AppRecordID, @PersonCoverageID, 0, @TableFlag, @levelString output
										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
											@eeCoverageLevelsID,2,@OldVolume, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT, @levelString
									End
								Else 
									Begin
										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
											@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
									End

								If @CheckPendEOIRecForDel = 1 
									Begin
										Select @PendCount = count(*) from PendingPersCoverage  where PersonsCoverageID = @PersonCoverageID
										If @PendCount = 1
											begin
												Select @DOptionsID = OptionsID, @DPendPersRecID = PendingPersRecordID, @DVolume = Volume, @DeeElecTypeID= eeElectionTypeID from PendingPersCoverage Where PersonsCoverageID = @PersonCoverageID
												IF ((@NewApprdVolume - @DVolume) > 0 OR @NewVolLTCA = 1) And @DOptionsID = @OptionsID -- #3372
													Set @CheckPendEOIRecForDel = 2 -- process delete
											end
										Else if @PendCount > 1
											begin
												declare PendRecCx cursor for
													select OptionsID, PendingPersRecordID, Volume, eeElectionTypeID from PendingPersCoverage Where PersonsCoverageID = @PersonCoverageID
												open PendRecCx
												Fetch next from PendRecCx into @DOptionsID, @DPendPersRecID, @DVolume, @DeeElecTypeID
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
														Fetch next from PendRecCx into @DOptionsID, @DPendPersRecID, @DVolume, @DeeElecTypeID
													end
												close PendRecCx
												deallocate PendRecCx
											end

										PendRecDelete:
										If @CheckPendEOIRecForDel = 2 -- delete pending EOI record
											begin
												Update #CoverageforReCost Set ProcessFlag = 0 -- do not process pending record
												Where TableFlag = 3 and PersonCoverageID = @PersonCoverageID and eeElectionTypeID = @DeeElecTypeID

												If @ProcessNextPendRec > 0
													GoTo nextpendRec
											end

										Set @CheckPendEOIRecForDel = 0
										Set @NewVolLTCA = 0
									End
							
								Update #CoverageforReCost set VolumeNew = @NewVolume, payPeriodCostNew = @CurrPayCost , MonthlyCostNew = @CurrMonCost , 
									MonthlyPremiumNew = @CurrPremium,  RateNew = @Rate, RatePerNew = @RatePer where
									ProcessOrder = @j
							End
					End -- end of @ProcessFlag = 1
				Set @j = @j + 1
			END
	END

Select * from #CoverageforReCost Where ProcessFlag = 1
drop table #CoverageforReCost
drop table #tmp

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



