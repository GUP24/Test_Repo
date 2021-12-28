SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_ProcessEarnedCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_ProcessEarnedCredits]
GO

Create Procedure dbo.stp_ProcessEarnedCredits
	@CallID int,
	@NYFlag tinyint = 0,
	@CoverageID int,
	@RSaveOrder int = 0,
	@EffDate smalldatetime = null,
	@Credits decimal(18,4) = 0

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/9/2004
	Created By		: yogesh
	Description		: this procedure processes any earned credits

	Modification Date	: 5/5/2005
	Modified By		: yogesh
	Description		: added code for the New ID generation stuff -- project 66-16
**/



/** Test Variable Definition
Declare	@CallID int,
		@NYFlag tinyint,
		@CoverageID int,
		@Credits decimal(18,4)

Set @CallID = 1
Set @NYFlag = 0
Set @CoverageID = 74613
Set @Credits = 825
End Test Variable Definition **/

Declare @NewTotalCredits decimal(18,4), @CarrierStartDate smalldatetime,
	@ProductStartDate smalldatetime, @PersonsID int, @eeEventsID int, @EventDate smalldatetime,
	@eeElectionTypeID int, @AuditLogonID int, @ApprovalDate smalldatetime, @ApprovedBy int,
	@TPayPeriodCredits decimal(18,4), @TMonthlyCredits decimal(18,4), @PayPeriodCredits decimal(18,4),
	@MonthlyCredits decimal(18,4), @FlexRecordID int, @RoundingCostRuleID int, @EmployersID int,
	@RecordID int, @FlexProductsID int, @FlexOptionsID int,@NbofPayChecks int, 
	@CoverageBeginDate smalldatetime, @CoverageCostChangeDate smalldatetime, @AssignmentDate smalldatetime,
	@intPerCovID int, @SaveOrder int, @ProductPlanStartDate smalldatetime,
	@PayPeriodCostPost decimal(18,4), @MonthlyCostPost decimal(18,4), @PayPeriodCostPre decimal(18,4),
	@MonthlyCostPre decimal(18,4), @TaxFlag tinyint
	
		
BEGIN
	/** NEED TO ADD THE tax flag for Earned and Excess Credits **/
--	select @CallID,@AppRecordID,@EffDate
	SET NOCOUNT ON
	if @CallID in (2,4)
		Set @NewTotalCredits = @Credits
	Else
		Exec stp_CalculateEarnedCredits @CallID,@NYFlag,@CoverageID,@Credits Output,@NewTotalCredits Output

	if @RSaveOrder is NULL
		Set @RSaveOrder = 0
--	Select 'New Total', @NewTotalCredits
	If @NYFlag = 0
		begin
			If @CallID in (0,1,4) -- Work only With APC
				BEGIN
--					Select 'Earned Credits(CAll01)',@CoverageID
					Select @EffDate = Case @CallID When 4 Then @EffDate Else CoverageChangeDate End,@FlexRecordID = FlexCreditRecordID, @EmployersID = EmployersID,
					@PersonsID = PersonsID,@eeEventsID = eeEventID, @EventDate = EventDate, @eeElectionTypeID = eeElectionTypeID,
					@ApprovedBy = ApprovedBy, @ApprovalDate = ApprovalDate, @AuditLogonID = AuditLogonID
					from AppPersonCoverage Where AppPersonRecordID = @CoverageID

					Select @ProductPlanStartDate = p.ProductPlanStartDate,@FlexProductsID = o.ProductsID, @FlexOptionsID = o.OptionsID, 
					@RoundingCostRuleID = RoundingCostRuleID,@TaxFlag = p.TaxBasis from Products p INNER JOIN Options o ON p.ProductsID = o.ProductsID Where 
					p.EmployersID = @EmployersID and p.eeProductTypeID = 12

					if @EffDate < @ProductPlanStartDate -- if eff date is from previous year
						Set @EffDate = @ProductPlanStartDate


					--Select 'Earned Credits(CAll01)',@PersonsID, @FlexProductsID, @EmployersID, @EffDate
					Select @NbofPayChecks  = NbofPayChecks from Persons p INNER JOIN PayCycle pcy ON p.PayCycleID = pcy.PayCycleID Where
					p.PersonsID = @PersonsID and p.EmployersID = @EmployersID

					
					--Select 'nbofPayChecks', @NbofPayChecks	
					Set @TPayPeriodCredits = @NewTotalCredits/@NbofPayChecks
					Set @TMonthlyCredits = @NewTotalCredits/12
					
					
					Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
					Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output
					
					--Select @PayPeriodCredits,@MonthlyCredits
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
						
					
					if @FlexRecordID > 0 
						BEGIN
							Update fapc
								Set 	fapc.GoalAmount = @NewTotalCredits,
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
								from AppPersonCoverage fapc Where AppPersonRecordID = @FlexRecordID
						END
					Else
						BEGIN
							if @RSaveOrder  = 0
								SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
								AND ProductsID = @FlexProductsID AND EmployersID = @EmployersID)	
							Else
								Set @SaveOrder = @RSaveOrder
						
							Select  top 1 @RecordID = apc.AppPersonRecordID,@CoverageBeginDate = CoverageBeginDate, 
							@ProductStartDate = apc.ProductStartDate, @CarrierStartDate = CarrierStartDate
							from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID Where
							p.eeProductTypeID = 12 and apc.eeApprovalFlagID = 1 and apc.EmployersID = @EmployersID
							and apc.PersonsID = @PersonsID	and apc.CoverageChangeDate <= @EffDate and apc.CoverageChangeDate > getdate()  AND CoverageEndDate is NULL
							AND SaveOrder < @SaveOrder order by apc.CoverageChangeDate desc

							If @RecordID = 0 OR @RecordID is NULL
								Select @CoverageBeginDate = CoverageBeginDate, @ProductStartDate = pc.ProductStartDate, @CarrierStartDate = CarrierStartDate from
								PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID
								and p.eeProductTypeID = 12 AND CoverageEndDate is NULL
							
							if not exists (Select  personscoverageid  from PersonCoverage Where PersonsiD = @PersonsID and ProductsID = @FlexProductsID UNION 
											Select  personscoverageid  from AppPersonCoverage Where PersonsiD = @PersonsID and ProductsID = @FlexProductsID)     --and CoverageEndDate is Null
								and @NewTotalCredits <= 0
								return
								
							If @CoverageBeginDate is NULL
								Set @CoverageBeginDate = @EffDate
							If @ProductStartDate is null
								Set @ProductStartDate = @EffDate
							If @CarrierStartDate is NULL
								Set @CarrierStartDate = @EffDate

							Set @CoverageCostChangeDate  = @EffDate
							Set @AssignmentDate = getdate()

							--SELECT @FlexRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
							Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@FlexRecordID Output

							--EXEC stp_PersonCoverageID @PersonsID, @FlexProductsID, @EmployersID, @intPerCovID OUTPUT
							Exec stp_S_NewID 2,1,0,0,0,0,0,@AuditLogonID,@intPerCovID Output
							
							/**Select ' jUst Before insert'
							print 'AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder'
							Select @FlexRecordID,@intPerCovID,@PersonsID,@FlexProductsID,@EmployersID,@FlexOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCredits,@MonthlyCredits,@NewTotalCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder**/

							Insert into AppPersonCoverage (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
							CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
							eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag)
							Values (@FlexRecordID,@intPerCovID,@PersonsID,@FlexProductsID,@EmployersID,@FlexOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewTotalCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder,@TaxFlag)
							
							if @@Error != 0
								GOTO EndResult
							--select @EffDate,getdate()
							if convert(varchar(10),@EffDate,101) >= convert(varchar(10),getdate(),101)
								BEGIN
									--SELECT @FlexRecordID,@cOVERAGEid
									Update AppPersonCoverage
										Set  	FlexCreditRecordID = @FlexRecordID
									Where AppPersonRecordID = @CoverageID
									--SELECT 'COMPLETE'
								END
						END
				END
			Else If @CallID in (2,3) --PersonCoverage enrollment modification of the election
				BEGIN
					--Select 'Here for Earned Credits'
					
					Select @EffDate  = Case @CallID When 2 Then @EffDate Else CoverageChangeDate End,@eeEventsID = eeEventID, @EventDate = EventDate,@PersonsID = PersonsID,
					@EmployersID = EmployersID,@eeElectionTypeID = eeElectionTypeID,@AuditLogonID = AuditLogonID
					from PersonCoverage Where PersonsCoverageID =@CoverageID
						
					Select @ProductPlanStartDate = p.ProductPlanStartDate,@FlexProductsID = p.productsID,@RecordID = personsCoverageID,@RoundingCostRuleID = p.RoundingCostRuleID,@FlexOptionsID = o.OptionsID,
					@TaxFlag = p.TaxBasis from Products p INNER JOIN Options o ON p.ProductsID = o.ProductsID
					LEFT OUTER JOIN PersonCoverage pc ON p.ProductsID = pc.ProductsID
					and pc.PersonsID = @PersonsID  AND CoverageEndDate is NULL  
					Where p.eeProductTypeID = 12  and p.EmployersID = @EmployersID

					if @EffDate < @ProductPlanStartDate -- if eff date is from previous year
						Set @EffDate = @ProductPlanStartDate
					
					Set @CoverageCostChangeDate = @EffDate
					Set @AssignmentDate = convert(smalldatetime,getdate(),101)
					
					Select @NbofPayChecks  = NbofPayChecks from Persons p INNER JOIN PayCycle pcy ON p.PayCycleID = pcy.PayCycleID Where
					p.PersonsID = @PersonsID and p.EmployersID = @EmployersID
					--Select @Nbofpaychecks,@NewTotalCredits
					
					Set @TPayPeriodCredits = @NewTotalCredits/@NbofPayChecks
					Set @TMonthlyCredits = @NewTotalCredits/12
	
--					select @tMonthlyCredits,@tPayPeriodCredits,@RoundingCostRuleID
					Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
					Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output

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

					if exists (Select * from PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where pc.EmployersID = @EmployersID and 
								pc.PersonsID = @PersonsID and p.eeProductTypeID = 12)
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
							GoalAmount = @NewTotalCredits,
							AssignmentDate = @AssignmentDate
						Where PersonsCoverageID = @RecordID
					Else
						BEGIN
							SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
							AND ProductsID = @FlexProductsID AND EmployersID = @EmployersID)	

							Set @CoverageBeginDate = @EffDate
							Set @ProductStartDate = @EffDate
							Set @CarrierStartDate = @EffDate
							Set @CoverageCostChangeDate  = @EffDate
							Set @AssignmentDate = getdate()

							--SELECT @FlexRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
							Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@FlexRecordID Output
							
							Select Distinct @intPerCovID = PersonsCoverageID from AppPersonCoverage apc INNER JOIN Products p ON apc.ProductsID = p.ProductsID
								Where eeApprovalFlagID = 1 and CoverageEndDate is NULL and CoverageChangeDate > getdate() 
									and eeProductTypeID = 12 and apc.PersonsID = @PersonsID and apc.EmployersID = @EmployersID

							if @intPerCovID is null OR @intPerCovID  = 0
								--EXEC stp_PersonCoverageID @PersonsID, @FlexProductsID, @EmployersID, @intPerCovID OUTPUT
								Exec stp_S_NewID 2,1,0,0,0,0,0,@AuditLogonID,@intPerCovID Output
								
							/**Select ' jUst Before insert'
							print 'AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder'
							Select @FlexRecordID,@intPerCovID,@PersonsID,@FlexProductsID,@EmployersID,@FlexOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCredits,@MonthlyCredits,@NewTotalCredits,1,@ApprovedBy,@ApprovalDate,@AuditLogonID,@SaveOrder**/

							Insert into AppPersonCoverage (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
							CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
							eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag)
							Values (@FlexRecordID,@intPerCovID,@PersonsID,@FlexProductsID,@EmployersID,@FlexOptionsID,0,@CoverageBeginDate,
							@EffDate,NULL,@ProductStartDate,@CarrierStartDate,@CoverageCostChangeDate,@AssignmentDate,@eeEventsID,@EventDate,
							@eeElectionTypeID,@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewTotalCredits,1,@AuditLogonID,@EffDate,@AuditLogonID,@SaveOrder,@TaxFlag)
						END
				END
		end
	else
		BEGIN
				Select @EffDate  = CoverageChangeDate,@eeEventsID = eeEventID, @EventDate = EventDate,@PersonsID = PersonsID,
				@EmployersID = EmployersID,@eeElectionTypeID = eeElectionTypeID,@AuditLogonID = AuditLogonID
				from NextYearPersonCoverage Where PersonsCoverageID = @CoverageID

				Select @ProductPlanStartDate = p.ProductPlanStartDate,@FlexProductsID = p.ProductsID, @FlexOptionsID = o.OptionsID, @RecordID = personsCoverageID, @RoundingCostRuleID = p.RoundingCostRuleID, 
				@TaxFlag = p.TaxBasis from NextYearProducts p 
						LEFT OUTER JOIN NextYearPersonCoverage pc ON p.ProductsID = pc.ProductsID and pc.PersonsID = @PersonsID AND CoverageEndDate is NULL
						INNER JOIN NextYearOptions o ON o.ProductsID = p.ProductsID
				Where p.eeProductTypeID = 12  and p.EmployersID = @EmployersID 
		
				if @EffDate < @ProductPlanStartDate -- if eff date is from previous year
					Set @EffDate = @ProductPlanStartDate
		
				Set @CoverageCostChangeDate = @EffDate
				Set @AssignmentDate = getdate()
				--select @TaxFlag
				Select @NbofPayChecks = count(*)  from NextYearPayCalendar nypc INNER JOIN NextYearSalaries nysl ON
				nypc.PayCycleID = nysl.PayCycleID and nypc.EmployersID = nysl.EmployersID Where nysl.PersonsID = @PersonsID
				
				--Select 'Here',@NbofPayChecks,@PersonsID

				Set @TPayPeriodCredits = @NewTotalCredits/@NbofPayChecks
				Set @TMonthlyCredits = @NewTotalCredits/12

				Exec stp_RoundingValue @TPayPeriodCredits,@RoundingCostRuleID,@PayPeriodCredits Output
				Exec stp_RoundingValue @TMonthlyCredits, @RoundingCostRuleID,@MonthlyCredits output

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
							GoalAmount = @NewTotalCredits,
							AssignmentDate = @AssignmentDate
						Where PersonsCoverageID = @RecordID
				Else
					BEGIN
						/**select @RecordID = max(MaxID) from (select isnull(max(PersonsCoverageID),0) + 1 as MaxID from NextYearPersonCoverage
							union select isnull(max(PersonsCoverageID),0) + 1 as MaxID from NextYearPendingPersCoverage) As MaxIDs						
						**/	
						Exec stp_S_NewID 5,1,0,0,0,0,0,@AuditLogonID,@RecordID Output
						
						Insert into NextYearPersonCoverage 
						(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,
						CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,eeEventID,EventDate,eeElectionTypeID,
						PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,AuditLogonID,AssignmentDate,TaxFlag)
						Values (@RecordID,@PersonsID,@FlexProductsID,@FlexOptionsID,@EmployersID,0,@EffDate,@EffDate,
						NULL,@EffDate,@EffDate,@EffDate,@eeEventsID,@EventDate,@eeElectionTypeID,
						@PayPeriodCostPost,@MonthlyCostPost,@PayPeriodCostPre,@MonthlyCostPre,@NewTotalCredits,@AuditLogonID,@AssignmentDate,@TaxFlag)
					END
		END
EndResult:
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
