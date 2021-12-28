SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_ProcessExcessCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_ProcessExcessCredits]
GO

Create Procedure dbo.stp_ProcessExcessCredits
		@CallID int,
		@NYFlag tinyint = 0,
		@CoverageID int,
		@RSaveOrder int = 0,
		@EffDate smalldatetime = NULL,
		@PerPayExcessCredits decimal(18,4) = null,
		@MonthlyExcessCredits decimal(18,4) = null
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/10/2004
	Created By		: yogesh
	Description		: this procedure completes the excess credits processing

	Modification Date	:
	Modified By		:
	Description		:
**/


/** Test Variable Definition
Declare	@CallID int,
	@NYFlag tinyint,
	@CoverageID int

Set @CallID = 1
Set @NYFlag = 0
Set @CoverageID = 74613


End Test Variable Definition **/

Declare @NewExcessCredits decimal(18,4),@ExcessProductsID int,
	@PersonsID int,@nbofPayChecks int, @TMonthlyCredits decimal(18,4),@TPayPeriodCredits decimal(18,4),
	@PayPeriodCredits decimal(18,4), @MonthlyCredits decimal(18,4),@eeEventsID int, @EventDate smalldatetime,
	@eeElectionTypeID int, @ApprovalDate smalldatetime, @ApprovedBy int, @RecordID int, @RoundingCostRuleID int,
	@AuditLogonID int,@ExcessRecordID int,@ExcessOptionsID int,@CoverageBeginDate smalldatetime, @CarrierStartDate smalldatetime,
	@ProductStartDate smalldatetime,@CoverageCostChangeDate smalldatetime, @AssignmentDate smalldatetime, @intPerCovID int,
	@EmployersID int, @SaveOrder int, @ProductPlanStartDate smalldatetime,
	@PayPeriodCostPost decimal(18,4), @MonthlyCostPost decimal(18,4), @PayPeriodCostPre decimal(18,4),
	@MonthlyCostPre decimal(18,4), @TaxFlag tinyint


BEGIN
	SET NOCOUNT ON

	if @RSaveOrder is null
		Set @RSaveOrder = 0

	if @CallID in (2,4)
		BEGIN
			Set @TMonthlyCredits = @MonthlyExcessCredits
			Set @TPayPeriodCredits = @PerPayExcessCredits
		END
	Else
		Exec stp_CalculateExcessCredits @CallID,@NYFlag,@CoverageID, null,@TMonthlyCredits Output,@TPayPeriodCredits Output

	-- Select 'Pay and Monthly Excess Credits' @TPayPeriodCredits,@TMonthlyCredits,@CallID
	
	if @NYFlag = 0
		BEGIN
			if @CallID in(0,1,4)
				BEGIN
					Select @EffDate = Case @CallID When 4 Then @EffDate Else CoverageChangeDate End, @eeEventsID = eeEventID, @EventDate = EventDate,
					@eeElectionTypeID = eeElectionTypeID, @ApprovedBy  = ApprovedBy, @ApprovalDate = ApprovalDate,
					@ExcessRecordID = ExcessCreditRecordID, @EmployersID = EmployersID, @PersonsID = PersonsID,
					@AuditLogonID = AuditLogonID
					from AppPersonCoverage Where AppPersonRecordID = @CoverageID

					Select @ProductPlanStartDate = p.ProductPlanStartDate,@ExcessProductsID = o.ProductsID, @ExcessOptionsID = o.OptionsID,@RoundingCostRuleID = p.RoundingCostRuleID,
					@TaxFlag = p.TaxBasis from Products p INNER JOIN Options o ON p.ProductsID = o.ProductsID Where p.EmployersID = @EmployersID and p.eeProductTypeID = 13
				
					if @EffDate < @ProductPlanStartDate 
						Set @EffDate = @ProductPlanStartDate
						
					Select @NbofPayChecks  = NbofPayChecks from Persons p INNER JOIN PayCycle pcy ON p.PayCycleID = pcy.PayCycleID Where
					p.PersonsID = @PersonsID and p.EmployersID = @EmployersID
					
					--Select 'nbofPayChecks', @NbofPayChecks	

					Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
					Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output

					Set @NewExcessCredits = @PayPeriodCredits * @NbofPayChecks

					if @TaxFlag = 0
						BEGIN
							Set @PayPeriodCostPost = @PayPeriodCredits
							Set @MonthlyCostPost = @MonthlyCredits
							Set @PayPeriodCostPre = 0
							Set @MonthlyCostPre = 0
						END
					Else If @TaxFlag = 1
						BEGIN
							Set @PayPeriodCostPre = @PayPeriodCredits
							Set @MonthlyCostPre = @MonthlyCredits
							Set @PayPeriodCostPost = 0
							Set @MonthlyCostPost = 0
						END
					
					--Select @PayPeriodCredits,@MonthlyCredits,@CallID
					
					if @ExcessRecordID > 0
						BEGIN
							Update fapc
								Set 	fapc.GoalAmount = @NewExcessCredits,
									fapc.MonthlyCostPost = @MonthlyCostPost,
									fapc.PayPeriodCostPost = @PayPeriodCostPost,
									fapc.MonthlyCostPre = @MonthlyCostPre,
									fapc.PayPeriodCostPre = @PayPeriodCostPre,
									fapc.TaxFlag = @TaxFlag,
									fapc.AuditLogonID = @AuditLogonID,
									fapc.CoverageChangeDate = @EffDate,
									fapc.eeEventID = @eeEventsID,
									fapc.EventDate = @EventDate,
									fapc.eeElectionTypeID = @eeElectionTypeID,
									fapc.ApprovedBy = @ApprovedBy,
									fapc.ApprovalDate = @ApprovalDate,
									fapc.SaveOrder = Case @RSaveOrder When 0 then SaveOrder Else @RSaveOrder END,
									fapc.AssignmentDate = getdate()
								from AppPersonCoverage fapc Where AppPersonRecordID = @ExcessRecordID
						END
					Else
						BEGIN
							if @RSaveOrder = 0
								SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
								AND ProductsID = @ExcessProductsID AND EmployersID = @EmployersID)	
							Else
								Set @SaveOrder = @RSaveOrder
						
							Select  top 1 @RecordID = apc.AppPersonRecordID,@CoverageBeginDate = CoverageBeginDate,
							@ProductStartDate = apc.ProductStartDate, @CarrierStartDate = CarrierStartDate
							from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID Where
							p.eeProductTypeID = 13 and apc.eeApprovalFlagID = 1 and apc.EmployersID = @EmployersID AND CoverageEndDate is NULL
							and apc.PersonsID = @PersonsID	and apc.CoverageChangeDate <= @EffDate and apc.CoverageChangeDate > getdate() 
							and SaveOrder < @SaveOrder order by apc.CoverageChangeDate desc

							If @RecordID = 0 OR @RecordID is NULL
								Select @CoverageBeginDate = CoverageBeginDate, @ProductStartDate = pc.ProductStartDate, @CarrierStartDate = CarrierStartDate from
								PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID
								and p.eeProductTypeID = 13 AND CoverageEndDate is NULL

							If @CoverageBeginDate is NULL
								Set @CoverageBeginDate = @EffDate
							If @ProductStartDate is null
								Set @ProductStartDate = @EffDate
							If @CarrierStartDate is NULL
								Set @CarrierStartDate = @EffDate

							Set @CoverageCostChangeDate  = @EffDate
							Set @AssignmentDate = getdate()

							--SELECT @ExcessRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
							Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@ExcessRecordID output
							
							--EXEC stp_PersonCoverageID @PersonsID, @ExcessProductsID, @EmployersID, @intPerCovID OUTPUT
							
							Exec stp_S_NewID 2,1,@PersonsID,@ExcessProductsID,@EmployersID,0,0,@AuditLogonID, @intPerCovID output


							/**Select ' just before insert'
							print 'AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder'
							Select @ExcessRecordID,@intPerCovID,@PersonsID,@ExcessProductsID,@EmployersID,@ExcessOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCredits,@MonthlyCredits,@NewExcessCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder**/

							Insert into AppPersonCoverage (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
							CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
							eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag)
							Values (@ExcessRecordID,@intPerCovID,@PersonsID,@ExcessProductsID,@EmployersID,@ExcessOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewExcessCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder,@TaxFlag)
							
							if @@Error != 0
								Goto EndResult
							
							--select @EffDate,getdate()
							if convert(varchar(10),@EffDate,101) >= convert(varchar(10),getdate(),101)
								BEGIN
									--SELECT @ExcessRecordID,@cOVERAGEid
									Update AppPersonCoverage
										Set  	ExcessCreditRecordID = @ExcessRecordID
									Where AppPersonRecordID = @CoverageID
									--SELECT 'COMPLETE'
								END
				
						END
				END
			Else If @CallID in (2,3)
				BEGIN
					-- CY PersonCoverage
--					Select 'Excess Employer', @CoverageiD
					Select @EffDate = Case @CallID When 2 then @EffDate Else CoverageChangeDate End,@eeEventsID = eeEventID,@EventDate = EventDate,@eeElectionTypeID = eeElectionTypeID,
					@EmployersID = EmployersID,@PersonsID = PersonsID,@AuditLogonID = AuditLogonID
					from PersonCoverage Where PersonsCoverageID = @CoverageID
					
					Select @ProductPlanStartDate = p.ProductPlanStartDate,@ExcessProductsID = p.ProductsID,@RecordID = PersonsCoverageID , @RoundingCostRuleID  = p.RoundingCostRuleID,@ExcessOptionsID = o.OptionsID,
					@TaxFlag = p.TaxBasis from Products p INNER JOIN Options o ON p.ProductsID = o.ProductsID
					 LEFT OUTER JOIN  PersonCoverage pc	ON  p.ProductsID = pc.ProductsiD and pc.PersonsID = @PersonsID
					WHere   p.eeProductTypeID = 13 and p.EmployersID = @EmployersID
					
					if @EffDate < @ProductPlanStartDate
						Set @EffDate = @ProductPlanStartDate
						
--					Select 'Excess info', @PersonsID, @ExcessProductsID, @EmployersID, @EffDate
					Select @NbofPayChecks  = NbofPayChecks from Persons p INNER JOIN PayCycle pcy ON p.PayCycleID = pcy.PayCycleID Where
					p.PersonsID = @PersonsID and p.EmployersID = @EmployersID

					
--					Select 'nbofPayChecks', @NbofPayChecks	

					Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
					Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output

					Set @NewExcessCredits = @PayPeriodCredits * @NbofPayChecks
					
					if @TaxFlag = 0
						BEGIN
							Set @PayPeriodCostPost = @PayPeriodCredits
							Set @MonthlyCostPost = @MonthlyCredits
							Set @PayPeriodCostPre = 0
							Set @MonthlyCostPre = 0
						END
					Else If @TaxFlag = 1
						BEGIN
							Set @PayPeriodCostPre = @PayPeriodCredits
							Set @MonthlyCostPre = @MonthlyCredits
							Set @PayPeriodCostPost = 0
							Set @MonthlyCostPost = 0
						END
					
	--				Select @PayPeriodCredits,@MonthlyCredits
					if exists (Select * from PersonCoverage pc INNER JOIN Products p ON p.ProductsID = pc.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID
						and p.eeProductTypeID = 13)
						Update PersonCoverage
							Set CoverageChangeDate = @EffDate,
							eeEventID = @eeEventsID,
							EventDate = @EventDate,
							CoverageCostChangeDate = @EffDate,
							eeElectionTypeID = @eeElectionTypeID,
							AuditLogonID = @AuditLogonID,
							MonthlyCostPost = @MonthlyCostPost,
							PayPeriodCostPost = @PayPeriodCostPost,
							MonthlyCostPre = @MonthlyCostPre,
							PayPeriodCostPre = @PayPeriodCostPre,
							TaxFlag = @TaxFlag,
							GoalAmount = @NewExcessCredits,
							AssignmentDate = getdate()
						Where PersonsCoverageID = @RecordID
					Else
						BEGIN
							if exists (Select * from personcoverage pc inner join products p on pc.productsid = p.productsid where
								pc.personsid = @PersonsID and pc.employersID = @EmployersID and coverageenddate is null
								and p.eeProductTypeID = 12)
							BEGIN
								SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
								AND ProductsID = @ExcessProductsID AND EmployersID = @EmployersID)	

								Set @CoverageBeginDate = @EffDate
								Set @ProductStartDate = @EffDate
								Set @CarrierStartDate = @EffDate
								Set @CoverageCostChangeDate  = @EffDate
								Set @AssignmentDate = getdate()

								--SELECT @ExcessRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
								Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@ExcessRecordID output
								
								Select Distinct @intPerCovID = PersonsCoverageID from AppPersonCoverage apc INNER JOIN Products p ON apc.ProductsID = p.ProductsID
									Where eeApprovalFlagID = 1 and CoverageEndDate is NULL and CoverageChangeDate > getdate() 
										and eeProductTypeID = 13 and apc.PersonsID = @PersonsID and apc.EmployersID = @EmployersID

								if @intPerCovID is null OR @intPerCovID  = 0
									Exec stp_S_NewID 2,1,@PersonsID,@ExcessProductsID,@EmployersID,0,0,@AuditLogonID, @intPerCovID output
								
								--EXEC stp_PersonCoverageID @PersonsID, @ExcessProductsID, @EmployersID, @intPerCovID OUTPUT

								/**Select ' just before insert'
								print 'AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder'
								Select @ExcessRecordID,@intPerCovID,@PersonsID,@ExcessProductsID,@EmployersID,@ExcessOptionsID,0,@CoverageBeginDate,
								@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
								@eeElectionTypeID,@PayPeriodCredits,@MonthlyCredits,@NewExcessCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder**/

								Insert into AppPersonCoverage (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
								CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
								eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag)
								Values (@ExcessRecordID,@intPerCovID,@PersonsID,@ExcessProductsID,@EmployersID,@ExcessOptionsID,0,@CoverageBeginDate,
								@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
								@eeElectionTypeID,@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewExcessCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder,@TaxFlag)
							END
						END
				END
		END
	Else If @NYFlag = 1
		BEGIN

			Select @EffDate = CoverageChangeDate,@eeEventsID = eeEventID,@EventDate = EventDate,@eeElectionTypeID = eeElectionTypeID,
			@EmployersID = EmployersID,@PersonsID = PersonsID,@AuditLogonID = AuditLogonID from NextYearPersonCoverage Where PersonsCoverageID = @CoverageID
	
			Select @ProductPlanStartDate = p.ProductPlanStartDate,@ExcessProductsID = p.ProductsID,@ExcessOptionsID = nyo.OptionsID,@RecordID = PersonsCoverageID , @RoundingCostRuleID  = p.RoundingCostRuleID, 
			@TaxFlag = p.TaxBasis from NextYearProducts p 
				LEFT OUTER JOIN  NextYearPersonCoverage pc ON  p.ProductsID = pc.ProductsID and pc.PersonsID = @PersonsID  
				INNER JOIN NextYearOptions nyo ON nyo.ProductsID = p.ProductsID WHere p.EmployersID = @EmployersID and p.eeProductTypeID = 13

--		 	select 'Excess', @TaxFlag
		 	if @EffDate < @ProductPlanStartDate
		 		Set @EffDate = @ProductPlanStartDate
		 		
			Select @NbofPayChecks = count(*) from NextYearPayCalendar nypc INNER JOIN NextYearSalaries nysl ON nypc.PayCycleID = nysl.PayCycleID and
			nypc.EmployersID = nysl.EmployersID Where nysl.PersonsID = @PersonsID and nysl.EmployersID = @EmployersID
			
			--Select 'nbofPayChecks', @NbofPayChecks	
--			Set @TPayPeriodCredits = @NewExcessCredits/@NbofPayChecks
--			Set @TMonthlyCredits = @NewExcessCredits/12

			Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
			Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output

			Set @NewExcessCredits = @PayPeriodCredits * @NbofPayChecks

				if @TaxFlag = 0
					BEGIN
						Set @PayPeriodCostPost = @PayPeriodCredits
						Set @MonthlyCostPost = @MonthlyCredits
						Set @PayPeriodCostPre = 0
						Set @MonthlyCostPre = 0
					END
				Else If @TaxFlag = 1
					BEGIN
						Set @PayPeriodCostPre = @PayPeriodCredits
						Set @MonthlyCostPre = @MonthlyCredits
						Set @PayPeriodCostPost = 0
						Set @MonthlyCostPost = 0
					END

--			Select @PayPeriodCredits,@MonthlyCredits

			if @RecordID > 0
				Update NextYearPersonCoverage
					Set CoverageChangeDate = @EffDate,
						eeEventID = @eeEventsID,
						EventDate = @EventDate,
						CoverageCostChangeDate = @EffDate,
						eeElectionTypeID = @eeElectionTypeID,
						AuditLogonID = @AuditLogonID,
						MonthlyCostPost = @MonthlyCostPost,
						PayPeriodCostPost = @PayPeriodCostPost,
						MonthlyCostPre = @MonthlyCostPre,
						PayPeriodCostPre = @PayPeriodCostPre,
						TaxFlag = @TaxFlag,
						GoalAmount = @NewExcessCredits,
						AssignmentDate = getdate()
					Where PersonsCoverageID = @RecordID
			Else
				BEGIN
--					select @RecordID = max(MaxID) from (select isnull(max(PersonsCoverageID),0) + 1 as MaxID from NextYearPersonCoverage
--						union select isnull(max(PersonsCoverageID),0) + 1 as MaxID from NextYearPendingPersCoverage) As MaxIDs						

					Exec stp_S_NewID 5,1,@PersonsID,@ExcessProductsID,@EmployersID,0,0,@AuditLogonID, @RecordID output
					
					Insert into NextYearPersonCoverage 
					(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,
					CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,eeEventID,EventDate,eeElectionTypeID,
					PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,AuditLogonID,AssignmentDate,TaxFlag)
					Values (@RecordID,@PersonsID,@ExcessProductsID,@ExcessOptionsID,@EmployersID,0,@EffDate,@EffDate,
					NULL,@EffDate,@EffDate,@EffDate,@eeEventsID,@EventDate,@eeElectionTypeID,
					@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewExcessCredits,@AuditLogonID,getdate(),@TaxFlag)
				END
		END
		
EndResult:
END


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


