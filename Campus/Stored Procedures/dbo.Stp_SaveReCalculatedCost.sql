
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SaveReCalculatedCost]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SaveReCalculatedCost]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/*****************************************************************************************
FOR:		SaveReCalculatedCost
CAMPUS VERSION: 4.5
DATE CREATED:	01/01/2001
AUTHOR: 	Pradeep

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/12/2002	Subhash		Changed for PayperodCostPre, post and monthlycostpre & post
11/17/2002	Pradeep		Reclaculate Volume based on Age if Volume is not supplied.
01/10/2003	Pradeep		Change Float to Decimal
01/13/2003	Tamara		Added @RatePer OUTPUT into stp_CalculateCosts 
01/14/2003	Tamara		Added into #temp1 columns RatePerNew, RatePerOld and 
				RatePerNew.Value, RatePerOld.Value into 'Insert into #temp1' statement
01/13/2003	Tamara		Added @RatePer Value for updating PersonCoverage, 
					appPersonCoverage, PendingPersonCoverge Tables
02/14/2003	Pradeep		Add Logic for recalculated cost for product type 11
06/27/2003	Subhash		Updated the CoverageCostChangeDate field during the CostReCalculation
08/29/2003	kbeke		IsNull check for costs before update
09/04/2003	Subhash		Record is not updated if there is no change in Volume or Cost fields #4924 (CoverageCostChangeDate)
				@Rate , @RateOld variables are adjusted to the precision scale from (10,2) to (10,4) to have consistency
02/27/2004	yogesh		added new fields to the stp_CalculateCosts stored procedure:
							VolumeAge,OriginalVolume
						Removed the "Grant Rights" and "With Encryption" statements
						filter records that are already volume reduced
03/08/2004	subhash		for prodtype 11, procedure updated for additional param into Stp_GetStringForOptionsLevels
							volume updated for person level coverage for vol change.
03/19/2004	yogesh		added logic where if a record is volume reduced ue to age, only cost should be recalculated.
04/11/2004	Subhash		OptionsID passed into GI amount procedure
06/24/2004	yogesh		added new parameters to the "stp_GetGuaranteedIssueAmount" to handle Age Reduction Processing
07/08/2004	yogesh		added logic to handle Age Reduced GI -- TD 1159
07/16/2004	yogesh		products that have "Frozen Costs" set to yes should not be processed for cost recalc,
						cleaned up code and table processing, removed cursor usage.
08/06/2004	yogesh		update the CoverageChangeDate for records that have volume changes (TD#1243) 
12/22/2004	yogesh		added filters for optout elections
1/31/2005	subhash		vol, vol & cov level are included to consider salary corridor for CY & NY (EOI Rewrite)
2/28/2005	subhash		Delete Pending EOI records with salary decreases when approved > pending
*******************************************************************************************/
CREATE Procedure dbo.Stp_SaveReCalculatedCost
	@PersonsID int,
	@EmployersID int,
	@ProductsID int,
	@AuditLogonID int,
	@EventsID int = 0

AS

Declare @OptionsID int, @CurrPayCost decimal(10,2), @CurrMonCost decimal(10,2), @CurrPremium decimal(10,2), @Rate decimal(10,4), 
		@AgeCost decimal(10,4), @DateOfBirth smalldatetime,@Age int,@NewVolume decimal(10,2), @RatePer decimal(10,2), 
		@eeProductTypeID int, @NumPayChecks int, @eeCoverageLevelsID int,@PersonCoverageID int, @AppRecordID int, @TableFlag int, 
		@EOIFlag int, @AppPersonRecordID int, @SaveOrder int, @EffDate smalldatetime, @EventDate smalldatetime,
		@VolumeOld decimal(10,2), @TaxFlag int, @PayPeriodCostPre decimal(10,2), @PayPeriodCostPost decimal(10,2), @MonthlyCostPre decimal(10,2), 
		@MonthlyCostPost decimal(10,2), @fCoverageAmount decimal(10,2), @levelString varchar(50),
		@MonthlyPremium decimal(10,2), @PayPeriodCostPreOld decimal(10,2), @PayPeriodCostPostOld decimal(10,2), @MonthlyCostPreOld decimal(10,2),
		@MonthlyCostPostOld decimal(10,2), @CurrPremiumOld decimal(10,2), @RateOld decimal(10,4), @RatePerOld decimal(10,2)

Declare @VolumeAge tinyint, @OriginalVolume decimal(18,4),@VolumeOld_BeforeRedn decimal(18,4)

Declare @j int,@i int

Declare @tblmanualRecalForCY Table (ProductsID int,OptionsID int,OptionName varchar(255),CoverageLevelsID int, 
			CoverageName varChar(255), VolumeOld decimal(10,2), VolumeNew decimal(10,2), 
			PayPeriodCostPreOld decimal(10,2), PayPeriodCostPostOld decimal(10,2), PayPeriodCostPreNew decimal(10,2), PayPeriodCostPostNew decimal(10,2), 
			MonthlyCostPreOld decimal(10,2), MonthlyCostPostOld decimal(10,2), MonthlyCostPreNew decimal(10,2), MonthlyCostPostNew decimal(10,2), 
			MonthlyPremiumOld decimal(10,2), MonthlyPremiumNew decimal(10,2), RateOld decimal(10,4), RateNew decimal(10,4), RatePerOld decimal(10,2), RatePerNew decimal(10,2), 
			PersonsCoverageID int, AppRecordID int, TableFlag int, EffDate smalldatetime, EventDate smalldatetime, TaxFlag int, EventID int,VolumeAge int,OriginalVolume decimal(18,4),
			eeProductTypeID int, SalaryCorridor decimal(18,2), RoundingVolRuleID int, ProcessFlag int, eeElectionTypeID int, ProcessOrder int identity(1,1))

Declare @SalaryCorridor decimal(18,2), @today varchar(10), @lastday varchar(10), @SalMultile decimal(18,2), @OldSalary decimal(18,2), @NewSalary decimal(18,2), 
	@CurrentSalary decimal(18,2), @SalaryDiff decimal(18,2), @SalCorrAppVol decimal(18,2), @SalMultiVolume decimal(18,2), @iRoundingVolRuleID int

Declare @AddNewEOIRecord int, @CurrPayCost_EOI Decimal(18,2), @CurrMonCost_EOI Decimal(18,2), @CurrPremium_EOI  Decimal(18,2), @Rate_EOI Decimal(18,4), 
	@RatePer_EOI Decimal(18,2), @NewVolume_EOI  Decimal(18,2), @PCID_EOI int, @AppPersID_EOI int, @PendingPersID_EOI int, @PayPeriodCostPre_EOI Decimal(18,2), 
	@MonthlyCostPre_EOI Decimal(18,2), @PayPeriodCostPost_EOI Decimal(18,2), @MonthlyCostPost_EOI Decimal(18,2), @PendCount int, @VolumeAge_EOI tinyint,
	@OriginalVolume_EOI decimal(18,4)

Declare @CheckPendEOIRecForDel int, @NewApprdVolume Decimal(18,2), @DPendPersRecID int, @DVolume Decimal(18,2), @DeeElecTypeID int, @ProcessNextPendRec int, 
	@NewVolLTCA int, @ProcessFlag int, @DOptionsID int
	
Set NOCOUNT ON

Create table #tmp (OldSalary decimal(18,2), NewSalary Decimal(18,2), CurrentSalary Decimal(18,2), SalaryDiff Decimal(18,2))

If @EventsID = 0 
	Set @EventsID = 56

select @DateOfBirth=p.DateOfBirth, @NumPayChecks=pc.NbOfPayChecks  from Persons p INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID
            where p.PersonsID = @PersonsID
            
Insert Into @tblmanualRecalForCY(ProductsID,OptionsID,OptionName,CoverageLevelsID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostPreOld,
					PayPeriodCostPostOld,PayPeriodCostPreNew,PayPeriodCostPostNew,MonthlyCostPreOld,MonthlyCostPostOld,
					MonthlyCostPreNew,MonthlyCostPostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonsCoverageID,AppRecordID,TableFlag,EffDate,EventDate,TaxFlag,
					VolumeAge,OriginalVolume,eeProductTypeID, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
SELECT Distinct pc.ProductsID, pc.OptionsID, o.OptionName, pc.eeCoverageLevelsID, 
	ocl.CoverageName, pc.Volume, 0.00, 
	pc.PayPeriodCostPre, pc.PayPeriodCostPost, 0.00, 0.00, 
	pc.MonthlyCostPre, pc.MonthlyCostPost, 0.00, 0.00, 
	pc.MonthlyPremium, 0.00, pc.Rate, 0.00,pc.RatePer, 0.00, 
	pc.PersonsCoverageID, -1,1,pc.CoverageChangedate ,pc.EventDate ,pc.TaxFlag,
	pc.VolumeAge,pc.OriginalVolume,p.eeProductTypeID, p.SalaryCorridor, p.RoundingVolumeRuleID, 1, pc.eeElectionTypeID
	FROM PersonCoverage pc
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON  pc.OptionsID = o.OptionsID 
    			LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.OptionsID = ocl.OptionsID
	WHERE pc.ProductsID = @ProductsID AND pc.EmployersID = @EmployersID AND pc.PersonsID = @PersonsID and
	pc.CoverageEndDate is Null and o.GrandFatherOptionFlag = 0 and p.eeProductTypeID NOT IN (12,13) and p.FrozenCostFlag = 0 and p.ProductCampusTypeFlag = 0 and
	o.OptOutFlag = 0

Insert Into @tblmanualRecalForCY(ProductsID,OptionsID,OptionName,CoverageLevelsID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostPreOld,
					PayPeriodCostPostOld,PayPeriodCostPreNew,PayPeriodCostPostNew,MonthlyCostPreOld,MonthlyCostPostOld,
					MonthlyCostPreNew,MonthlyCostPostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonsCoverageID,AppRecordID,TableFlag,EffDate,EventDate,TaxFlag,
					VolumeAge,OriginalVolume,eeProductTypeID, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
SELECT Distinct pc.ProductsID, pc.OptionsID, o.OptionName, pc.eeCoverageLevelsID, 
	ocl.CoverageName, pc.Volume, 0.00, 
	pc.PayPeriodCostPre, pc.PayPeriodCostPost, 0.00, 0.00, 
	pc.MonthlyCostPre, pc.MonthlyCostPost, 0.00, 0.00, 
	pc.MonthlyPremium, 0.00, pc.Rate, 0.00,pc.RatePer, 0.00, 
	pc.PersonsCoverageID, pc.AppPersonRecordID,2,pc.CoverageChangedate ,pc.EventDate ,pc.TaxFlag,
	pc.VolumeAge,pc.OriginalVolume,p.eeProductTypeID, p.SalaryCorridor, p.RoundingVolumeRuleID, 1, pc.eeElectionTypeID
	FROM AppPersonCoverage pc
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON  pc.OptionsID = o.OptionsID 
    			LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.OptionsID = ocl.OptionsID
	WHERE pc.ProductsID = @ProductsID AND pc.EmployersID = @EmployersID AND pc.PersonsID = @PersonsID and pc.eeApprovalFlagID != 4 and 
	pc.CoverageEndDate is Null and o.GrandFatherOptionFlag = 0 and p.eeProductTypeID NOT IN (12,13) and p.FrozenCostFlag = 0 and p.ProductCampusTypeFlag = 0 and
	o.OptOutFlag = 0

Insert Into @tblmanualRecalForCY(ProductsID,OptionsID,OptionName,CoverageLevelsID,CoverageName,VolumeOld,VolumeNew,PayPeriodCostPreOld,
					PayPeriodCostPostOld,PayPeriodCostPreNew,PayPeriodCostPostNew,MonthlyCostPreOld,MonthlyCostPostOld,
					MonthlyCostPreNew,MonthlyCostPostNew,MonthlyPremiumOld,MonthlyPremiumNew,RateOld,RateNew,
					RatePerOld,RatePerNew,PersonsCoverageID,AppRecordID,TableFlag,EffDate,EventDate,TaxFlag,
					VolumeAge,OriginalVolume,eeProductTypeID, SalaryCorridor, RoundingVolRuleID, ProcessFlag, eeElectionTypeID)
SELECT Distinct pc.ProductsID, pc.OptionsID, o.OptionName, pc.eeCoverageLevelsID, 
	ocl.CoverageName, pc.Volume, 0.00, 
	pc.PayPeriodCostPre, pc.PayPeriodCostPost, 0.00, 0.00, 
	pc.MonthlyCostPre, pc.MonthlyCostPost, 0.00, 0.00, 
	pc.MonthlyPremium, 0.00, pc.Rate, 0.00,pc.RatePer, 0.00, 
	pc.PersonsCoverageID, pc.PendingPersRecordID,3,pc.CoverageChangedate ,pc.EventDate ,pc.TaxFlag,
	pc.VolumeAge,pc.OriginalVolume,p.eeProductTypeID, p.SalaryCorridor, p.RoundingVolumeRuleID, 1, pc.eeElectionTypeID
	FROM PendingPersCoverage pc
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON  pc.OptionsID = o.OptionsID 
    			LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID AND pc.OptionsID = ocl.OptionsID
	WHERE pc.ProductsID = @ProductsID AND pc.EmployersID = @EmployersID AND pc.PersonsID = @PersonsID and pc.eeApprovalFlagID != 4 and 
	pc.CoverageEndDate is Null and o.GrandFatherOptionFlag = 0 and p.eeProductTypeID NOT IN (12,13) and p.FrozenCostFlag = 0 and p.ProductCampusTypeFlag = 0 and
	o.OptOutFlag = 0

Select @i = count(*) from @tblmanualRecalForCY
Set @j = 1

if @i > 0
	BEGIN
		While @j <= @i
			BEGIN
				Select 	@eeProductTypeID = eeProductTypeID, @OptionsID = OptionsID, @VolumeOld = VolumeOld, 
						@eeCoverageLevelsID = CoverageLevelsID, @PersonCoverageID = PersonsCoverageID, @AppRecordID = AppRecordID, 
						@TableFlag = TableFlag, @EffDate = EffDate, @EventDate = EventDate, @TaxFlag = TaxFlag, 
						@PayPeriodCostPre = PayPeriodCostPreOld, @PayPeriodCostPost = PayPeriodCostPostOld, 
						@MonthlyCostPre = MonthlyCostPreOld, @MonthlyCostPost = MonthlyCostPostOld, 
						@MonthlyPremium = MonthlyPremiumOld, @RateOld = RateOld, @RatePerOld = RatePerOld,
						@VolumeAge = VolumeAge,@OriginalVolume = OriginalVolume, @SalaryCorridor = SalaryCorridor,
						@iRoundingVolRuleID = RoundingVolRuleID, @ProcessFlag = ProcessFlag
				from @tblmanualRecalForCY Where ProcessOrder = @j
				
				If @ProcessFlag = 1
					Begin
						Select 	@PayPeriodCostPreOld = @PayPeriodCostPre, @PayPeriodCostPostOld = @PayPeriodCostPost, @MonthlyCostPreOld = @MonthlyCostPre, 
								@MonthlyCostPostOld = @MonthlyCostPost, @CurrPremiumOld = @MonthlyPremium -- #4924, SD, 9/3/03
			  			set @AddNewEOIRecord = 0
						set @CheckPendEOIRecForDel = 0
		
						if (@eeProductTypeID not in (2, 4))
		             	    			select @eeCoverageLevelsID = 0
		                
						If @eeProductTypeID  in (5,6)
							Begin
								if (@eeProductTypeID = 5 and @VolumeAge > 0)
									begin
										Exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
											@eeCoverageLevelsID,4,@VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
		
										Set @NewVolume = @VolumeOld -- Volume should not be reduced for age reduced records.
									end
		                        			Else
		                        				begin
										Set @VolumeAge = 0
										Set @OriginalVolume = Null
										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
											@eeCoverageLevelsID,2,@VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
											@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
											@OriginalVolume output
									end
							End
						Else If @eeProductTypeID  in (3,4)
							Begin
								if @VolumeAge > 0 -- if volume in reduced state then recalc should be done for the cost not volume
									BEGIN
										exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , 
										@EffDate , 0, @eeCoverageLevelsID,4,@VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT,
										@CurrPremium  OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
		
										Set @NewVolume = @VolumeOld -- Volume should not be recalculated for Age Reduced Records, only Costs will
									END
								Else
									BEGIN
										Set @VolumeAge = 0
										Set @OriginalVolume =  Null
				
										if @TableFlag in (1,2)
											Begin
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
													@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
													@OriginalVolume output
		
												Set @CurrPayCost_EOI = isnull(ltrim(@CurrPayCost),0) 
												Set @CurrMonCost_EOI = isnull(ltrim(@CurrMonCost),0)
												Set @CurrPremium_EOI = isnull(ltrim(@CurrPremium),0) 
												Set @Rate_EOI = isnull(ltrim(@Rate),0)
												Set @RatePer_EOI = isnull(ltrim(@RatePer),0)
												Set @NewVolume_EOI = isnull(ltrim(@NewVolume),0) 
												Set @OriginalVolume_EOI = @OriginalVolume
												Set @VolumeAge_EOI = @VolumeAge
		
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
		
												exec dbo.Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @OptionsID, @PersonsID, 56, 0, @fCoverageAmount output,
												null,null,@VolumeAge,@eeCoverageLevelsID,0
										
												if @VolumeAge > 0
													begin
														Set @VolumeOld_BeforeRedn = @VolumeOld
														exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , 
														@EffDate , 0, @eeCoverageLevelsID,2,@VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT,
														@CurrPremium  OUTPUT, @Rate OUTPUT, @RatePer OUTPUT, @VolumeOld  OUTPUT
													end
												Else
													begin
														If @NewVolume > @fCoverageAmount
															Begin
																If @NewVolume > @VolumeOld
																	Begin
																		--Consider Salary corridor
																		If isnull(@SalMultile,0) > 0 
																			Begin
																				Select @OldSalary = OldSalary, @NewSalary = NewSalary, @CurrentSalary = CurrentSalary, @SalaryDiff = SalaryDiff from #tmp
																				Set @SalMultiVolume = @SalMultile * @OldSalary
																				If isnull(@iRoundingVolRuleID,0) > 0 and @SalMultiVolume > 0
																					Exec Stp_RoundingValue @SalMultiVolume,@iRoundingVolRuleID,@SalMultiVolume output
		
																				If @VolumeOld <> @SalMultiVolume --Curr Appr'd volume not equal to Exact salary multiple
																					Begin
																						Set @AddNewEOIRecord = 1
																						exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
																						@eeCoverageLevelsID, 2, @VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
																						@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge Output,
																						@OriginalVolume Output
		
																						set @NewApprdVolume = @NewVolume  -- to compare with EOI volume 
																					End
																				Else -- same volume
																					Begin
																						If @VolumeOld + @SalaryCorridor < @NewVolume
																							Begin
																								Set @AddNewEOIRecord = 1
																								Set @SalCorrAppVol = @VolumeOld + @SalaryCorridor
																								exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
																								@eeCoverageLevelsID, 2, @SalCorrAppVol, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
																								@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge Output,
																								@OriginalVolume Output
																								
																								set @NewApprdVolume = @NewVolume  -- to compare with EOI volume 
																							End
																					End
																			End -- end of SalMultiple
																		Else
																			Begin
																				Set @AddNewEOIRecord = 1
																			End
																	End
															End -- end of newvol > GI
														Else
															Begin
																If @NewVolume < @VolumeOld
																	Set @NewVolLTCA = 1 
															End
													End -- end of volage=0
											End
										Else -- pending pers cov record
											Begin
												exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
													@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
													@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT,'',@VolumeAge output,
													@OriginalVolume output
											End
									END
							End
						Else If @eeProductTypeID  in (11)
							Begin
								exec Stp_GetStringForOptionsLevels @PersonsID, @EmployersID, @AppRecordID, @PersonCoverageID, 0, @TableFlag, @levelString output
								exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
									@eeCoverageLevelsID,2,@VolumeOld, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
									@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT, @levelString
							End
						Else 
							Begin
								exec stp_CalculateCosts @PersonsID, @EmployersID, @ProductsID, @OptionsID,56, @EventDate , @EffDate , 0, 
									@eeCoverageLevelsID,0,0, @CurrPayCost OUTPUT, @CurrMonCost OUTPUT, @CurrPremium  OUTPUT,
									@Rate OUTPUT, @RatePer OUTPUT, @NewVolume  OUTPUT, @EOIFlag OUTPUT
							End
		
						if @eeProductTypeID in(1,2,3,4,5,6,11)
							begin
								if (@taxflag in (0, 2))
									begin
										set @PayPeriodCostPost = isnull(@CurrPayCost, 0.0)
										set @MonthlyCostPost = isnull(@CurrMonCost, 0.0)
										set @PayPeriodCostPre = 0.0
										set @MonthlyCostPre = 0.0
									end
								else if (@taxflag = 1)
									begin
										set @PayPeriodCostPre = isnull(@CurrPayCost, 0.0)
										set @MonthlyCostPre = isnull(@CurrMonCost, 0.0)
										set @PayPeriodCostPost = 0.0
										set @MonthlyCostPost = 0.0
									end
		
								If ((@VolumeOld <> @NewVolume) or (isnull(@PayPeriodCostPreOld, 0.0) <> @PayPeriodCostPre) or (isnull(@PayPeriodCostPostOld, 0.0) <> @PayPeriodCostPost) 
									or (isnull(@MonthlyCostPreOld, 0.0) <> @MonthlyCostPre) or (isnull(@MonthlyCostPostOld, 0.0) <> @MonthlyCostPost) 
									or (@CurrPremiumOld <> @CurrPremium) or (@RateOld <> @Rate) or (@RatePerOld <> @RatePer)) -- #4924, SD, 9/3/03
									BEGIN
										if (@TableFlag = 1)
											Begin	
												Update PersonCoverage set eeEventID =  @EventsID, EventDate = getDate(),  Volume = @NewVolume, 
													PayPeriodCostPre = @PayPeriodCostPre, PayPeriodCostPost = @PayPeriodCostPost, 
													MonthlyCostPre = @MonthlyCostPre, MonthlyCostPost = @MonthlyCostPost, 
													MonthlyPremium = @CurrPremium,  Rate = @Rate, RatePer = @RatePer, CoverageCostChangeDate = getdate(), 
													AuditLogonID = @AuditLogonID,
													VolumeAge = @VolumeAge, OriginalVolume = @OriginalVolume,
													CoverageChangeDate = Case When (@VolumeOld != @NewVolume) Then 
																				Case When (CoverageChangeDate > convert(varchar(10),getdate(),101)) Then CoverageChangeDate
																							Else convert(varchar(10),getdate(),101) End
																				Else CoverageChangeDate End
													Where PersonsCoverageID = @PersonCoverageID
											End
										else if (@TableFlag = 2)
											Begin
												Update AppPersonCoverage set eeEventID =  @EventsID, EventDate = getDate(),  Volume = @NewVolume, 
													PayPeriodCostPre = @PayPeriodCostPre, PayPeriodCostPost = @PayPeriodCostPost, 
													MonthlyCostPre = @MonthlyCostPre, MonthlyCostPost = @MonthlyCostPost, 
													MonthlyPremium = @CurrPremium,  Rate = @Rate,  RatePer = @RatePer, CoverageCostChangeDate = getdate(),
													AuditLogonID = @AuditLogonID,
													VolumeAge = @VolumeAge, OriginalVolume = @OriginalVolume,
													CoverageChangeDate = Case When (@VolumeOld != @NewVolume) Then 
																				Case When (CoverageChangeDate > convert(varchar(10),getdate(),101)) Then CoverageChangeDate
																							Else convert(varchar(10),getdate(),101) End
																				Else CoverageChangeDate End
													Where AppPersonRecordID = @AppRecordID
											End
										else if (@TableFlag = 3)
											Begin
												Update PendingPersCoverage  set eeEventID = @EventsID, EventDate = getDate(), Volume = @NewVolume, 
													PayPeriodCostPre = @PayPeriodCostPre, PayPeriodCostPost = @PayPeriodCostPost, 
													MonthlyCostPre = @MonthlyCostPre, MonthlyCostPost = @MonthlyCostPost, 
													MonthlyPremium = @CurrPremium,  Rate = @Rate,  RatePer = @RatePer, CoverageCostChangeDate = getdate(), 
													AuditLogonID = @AuditLogonID,
													VolumeAge = @VolumeAge, OriginalVolume = @OriginalVolume,
													CoverageChangeDate = Case When (@VolumeOld != @NewVolume) Then 
																				Case When (CoverageChangeDate > convert(varchar(10),getdate(),101)) Then CoverageChangeDate
																							Else convert(varchar(10),getdate(),101) End
																				Else CoverageChangeDate End
													Where PendingPersRecordID = @AppRecordID
											End
		
										-- For ProdType 11, when volume changed, update cov level volume record for new volume
										If ((@eeProductTypeID = 11) And (@VolumeOld <> @NewVolume))
											Begin
											--dbo.stp_UpdateLevelVolumeForRecalculatedCost @ProductsID int,@EmployersID int,@PersonsCoverageID int,@RecordID int,@TableFlag int,@CYNYFlag int,@NewVolume decimal(18,2),@AuditLogonID int
											exec stp_UpdateLevelVolumeForRecalculatedCost @ProductsID, @EmployersID, @PersonCoverageID, @AppRecordID, @TableFlag, 0, @NewVolume, @AuditLogonID
											End
									END
		
		
									Select @PendCount = count(*) from PendingPersCoverage  where PersonsCoverageID = @PersonCoverageID
									If @PendCount = 0
										Begin
											If @AddNewEOIRecord = 1
												begin
													if (@taxflag in (0, 2))
														begin
															set @PayPeriodCostPost_EOI = isnull(@CurrPayCost_EOI, 0.0)
															set @MonthlyCostPost_EOI = isnull(@CurrMonCost_EOI, 0.0)
															set @PayPeriodCostPre_EOI = 0.0
															set @MonthlyCostPre_EOI = 0.0
														end
													else if (@taxflag = 1)
														begin
															set @PayPeriodCostPost_EOI = 0.0
															set @MonthlyCostPost_EOI = 0.0
															set @PayPeriodCostPre_EOI = isnull(@CurrPayCost_EOI, 0.0)
															set @MonthlyCostPre_EOI = isnull(@CurrMonCost_EOI, 0.0)
														end
													
													Select @PendingPersID_EOI = isnull((Max(PendingPersRecordID)+1),1) from PendingPersCoverage  	
													if (@TableFlag = 1)
														Begin
															insert into PendingPersCoverage
															(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
															CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
															ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
															EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
															MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
															ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
															AuditLogonID,OriginalVolume,VolumeAge)
															Select @PendingPersID_EOI, PersonsCoverageID, PersonsID, 
															ProductsID, OptionsID, EmployersID, eeCoverageLevelsID,CoverageBeginDate, 
															CoverageChangeDate = case when (isnull(@VolumeOld, 0) <> isnull(@NewVolume, 0)) 
																					then Case When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) then CoverageChangeDate 
																							Else convert(varchar(10),getdate(),101) End
																					Else CoverageChangeDate End,
															CoverageEndDate,Null, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
															CoverageCostChangeDate,	PseudoSSN, 5, 56, getdate(), PCPName1, PCPName2, 
															isnull(EstPCP1Patient,0), isnull(EstPCP2Patient,0), AssignmentDate, isnull(@PayPeriodCostPre_EOI,0), isnull(@PayPeriodCostPost_EOI,0), 
															isnull(GoalAmount,0), isnull(@MonthlyCostPre_EOI,0), isnull(@MonthlyCostPost_EOI,0), isnull(@CurrPremium_EOI,0), 
															isnull(@NewVolume_EOI,0), EmployerKey, 2, Null, Null, Null, 'Evidence of Insurability', dateadd(day,30,getdate()), 
															dateadd(day,30,getdate()), isnull(@Rate_EOI,0), isnull(@RatePer_EOI,0), 1, @TaxFlag, BillingCode, ReasonID, 
															ReasonText, 0, PriorCoverageMonth, GetDate(), -5,@OriginalVolume_EOI,@VolumeAge_EOI
															from PersonCoverage  
															Where PersonsCoverageID = @PersonCoverageID
														End
													else if (@TableFlag = 2)
														Begin
															insert into PendingPersCoverage
															(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
															CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
															ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
															EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
															MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
															ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
															AuditLogonID,OriginalVolume,VolumeAge)
															Select @PendingPersID_EOI, PersonsCoverageID, PersonsID, 
															ProductsID, OptionsID, EmployersID, eeCoverageLevelsID,CoverageBeginDate,
															CoverageChangeDate = case when (isnull(@VolumeOld, 0) <> isnull(@NewVolume, 0)) 
																					then Case When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) then CoverageChangeDate 
																							Else convert(varchar(10),getdate(),101) End
																					Else CoverageChangeDate End,
															CoverageEndDate, Null,ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
															CoverageCostChangeDate,	PseudoSSN, 5 , 56, getdate(), PCPName1, PCPName2,   
															isnull(EstPCP1Patient,0), isnull(EstPCP2Patient,0), AssignmentDate, isnull(@PayPeriodCostPre_EOI,0), isnull(@PayPeriodCostPost_EOI,0), 
															isnull(GoalAmount,0), isnull(@MonthlyCostPre_EOI,0), isnull(@MonthlyCostPost_EOI,0), isnull(@CurrPremium_EOI,0), 
															isnull(@NewVolume_EOI,0), EmployerKey, 2, Null, Null, Null, 'Evidence of Insurability', dateadd(day,30,getdate()), 
															dateadd(day,30,getdate()), isnull(@Rate_EOI,0), isnull(@RatePer_EOI,0),  (select case when eeApprovalFlagID = 1 then 1 when eeApprovalFlagID = 2 then 0 end), 
															@TaxFlag, BillingCode, ReasonID, ReasonText, (select case when eeApprovalFlagID = 1 then 0 when eeApprovalFlagID = 2 then AppPersonRecordID end), 
															PriorCoverageMonth, GetDate(), -5,@OriginalVolume_EOI,@VolumeAge_EOI
															from AppPersonCoverage where AppPersonRecordID = @AppRecordID
														End
												end -- end @AddNewEOIRecord = 1
										End -- end @PendCount = 0
		
										If @CheckPendEOIRecForDel = 1 
											Begin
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
														Update @tblmanualRecalForCY Set ProcessFlag = 0 -- do not process pending record
														Where TableFlag = 3 and PersonsCoverageID = @PersonCoverageID and eeElectionTypeID = @DeeElecTypeID
														Delete from PendingPersCoverage Where PendingPersRecordID = @DPendPersRecID
		
														If @ProcessNextPendRec > 0
															GoTo nextpendRec
													end
		
												Set @CheckPendEOIRecForDel = 0
												Set @NewVolLTCA = 0
											End
							end
					End -- end of @ProcessFlag = 1
				Set @j = @j + 1
			END
	END
-- Flex Processing Start
if Exists (Select * from Employers e INNER JOIN Products p ON e.EmployersID = p.EmployersID 
	Where e.FlexCreditUsageFlag > 1 and e.FlexUpdateFlag > 0 and e.FlexSysProcessFlag = 2
	and (p.EarnCreditsFlag = 1 OR p.ExcessCreditsFlag = 1))
	Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID
-- Flex Processing End

Drop table #tmp
	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


