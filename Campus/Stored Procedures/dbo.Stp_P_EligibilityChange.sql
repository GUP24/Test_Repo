
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.Stp_P_EligibilityChange
/*Procedure Parameters */
	@PersonsID int,
	@EmployersID int,
	@eeEventsID int,
	@EventDate smalldatetime,
	@AuditLogonID int
	
AS

/********************************************************************************
FOR:		Eligibility Change Processing
CAMPUS VERSION: [6.6]
DATE CREATED:	[5/31/2005]
AUTHOR: 	[Yogesh Padgaokar]
DESCRIPTION	: This procedure handles person profile processing for any address
			changes that a person might undergo.

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
10/11/2005	yogesh		added code to exclude product type 12,13, and 9 from the selection list as they cannot
				be terminated in the system.
				
06/29/2006	R. Collins	Removed unneeded joins to Persons table to help with
						deadlocks during Mapper Load TD 6033/Release 7.33729
01/28/2010	Subhash		QC#10526 Exclude HSA product Eligiblity evaluation in PPP (HSA do not have Class eligiblity configuration)
8/30/2010	Subhash		QC# 97589 Active or Future terminated dependent coverages are ended with loss of eligiblity
********************************************************************************/

SET NOCOUNT ON

Declare @j int,@i int,@ProductsID int,@OptionsID int,
		@CoverageID int,@CoverageEndDate smalldatetime,
		@TableFlag tinyint,@ProductPlanStartDate smalldatetime

Declare	@ProcessFlag tinyint,@EndDate smalldatetime,@IsEligible tinyint,
		@IneligibilityConditionflag int,@TerminateWaitingRuleID int,
		@EventsID int,@eeClassID int,@CoverageChangeDate smalldatetime,
		@TerminateFlag tinyint,@CYProcessFlag tinyint,@NYProcessFlag tinyint

Declare @tbl_Change_ProfileProcessing table(	ProductsID int,
						OptionsID int,
						CoverageID int,
						CoverageEndDate smalldatetime,
						ProductPlanStartDate smalldatetime,
						CoverageChangeDate smalldatetime,
						TableFlag tinyint,
						ProcessOrder int identity(1,1)
					  )
Set @j = 1
Set @CYProcessFlag = 0
Set @NYProcessFlag = 0
BEGIN

	Insert into @tbl_Change_ProfileProcessing(ProductsID,OptionsID,CoverageID,CoverageEndDate,ProductPlanStartDate,CoverageChangeDate,TableFlag)
	Select 	pc.ProductsID,pc.OptionsID,pc.PersonsCoverageID,pc.CoverageEndDate,pr.ProductPlanStartDate,pc.CoverageChangeDate,
				TablFlag = 1
		from Products pr
				INNER JOIN PersonCoverage pc ON pc.EmployersID = pr.EmployersID 
				     AND pc.ProductsID = pr.ProductsID
		Where	(pc.CoverageEndDate is NULL or pc.CoverageEndDate > convert(varchar(10),getdate(),101)) and
					pc.PersonsID = @PersonsID and
					pr.eeProductTypeID NOT IN (12,13,9)
		Order by pr.productorder
	
	Insert into @tbl_Change_ProfileProcessing(ProductsID,OptionsID,CoverageID,CoverageEndDate,ProductPlanStartDate,CoverageChangeDate,TableFlag)
	Select 	pc.ProductsID,pc.OptionsID,pc.AppPersonRecordID,pc.CoverageEndDate,pr.ProductPlanStartDate,pc.CoverageChangeDate,
			TableFlag = 2
		from Products pr
					INNER JOIN AppPersonCoverage pc ON pc.EmployersID = pr.EmployersID 
					     AND pc.ProductsID = pr.ProductsID
		Where	(pc.CoverageEndDate is NULL or pc.CoverageEndDate > convert(varchar(10),getdate(),101)) and
						pc.PersonsID = @PersonsID and
						pr.eeProductTypeID NOT IN (12,13,9)
		Order by pr.productorder
	
	Insert into @tbl_Change_ProfileProcessing(ProductsID,OptionsID,CoverageID,CoverageEndDate,ProductPlanStartDate,CoverageChangeDate,TableFlag)
	Select 	pc.ProductsID,pc.OptionsID,pc.PendingPersRecordID,pc.CoverageEndDate,pr.ProductPlanStartDate,pc.CoverageChangeDate,
				TableFlag = 3
		from Products pr
					INNER JOIN PendingPersCoverage pc ON pc.EmployersID = pr.EmployersID 
					     AND pc.ProductsID = pr.ProductsID						
		Where	(pc.CoverageEndDate is NULL or pc.CoverageEndDate > convert(varchar(10),getdate(),101)) and
						pc.PersonsID = @PersonsID  and
						pr.eeProductTypeID NOT IN (12,13,9)
		Order by pr.productorder
	
	Insert into @tbl_Change_ProfileProcessing(ProductsID,OptionsID,CoverageID,CoverageEndDate,ProductPlanStartDate,CoverageChangeDate,TableFlag)
	Select 	pc.ProductsID,pc.OptionsID,pc.PersonsCoverageID,pc.CoverageEndDate,pr.ProductPlanStartDate,pc.CoverageChangeDate,
			TableFlag = 4
		from NextYearProducts pr
					INNER JOIN NextYearPersonCoverage pc ON pc.EmployersID = pr.EmployersID 
					     AND pc.ProductsID = pr.ProductsID						
		Where	(pc.CoverageEndDate is NULL or pc.CoverageEndDate > convert(varchar(10),getdate(),101)) and
						pc.PersonsID = @PersonsID  and
						pr.eeProductTypeID NOT IN (12,13,9)
		Order by pr.productorder
				
				
	Insert into @tbl_Change_ProfileProcessing(ProductsID,OptionsID,CoverageID,CoverageEndDate,ProductPlanStartDate,CoverageChangeDate,TableFlag)
	Select 	pc.ProductsID,pc.OptionsID,pc.PersonsCoverageID,pc.CoverageEndDate,pr.ProductPlanStartDate,pc.CoverageChangeDate,
			TableFlag = 5
		from NextYearProducts pr
					INNER JOIN NextYearPendingPersCoverage pc ON pc.EmployersID = pr.EmployersID 
					     AND pc.ProductsID = pr.ProductsID								
		Where	(pc.CoverageEndDate is NULL or pc.CoverageEndDate > convert(varchar(10),getdate(),101)) and
						pc.PersonsID = @PersonsID and
						pr.eeProductTypeID NOT IN (12,13,9)
		Order by pr.productorder
	
	--select 'Stp_P_EligibilityChange:"'
	--select * from @tbl_Change_ProfileProcessing
	Select @i = count(*) from @tbl_Change_ProfileProcessing

	If @i > 0
		Begin
			While @j <= @i
				Begin
					Select 	@ProductsID = ProductsID, @OptionsID = OptionsID, @CoverageID = CoverageID, 
							@CoverageEndDate = CoverageEndDate,@ProductPlanStartDate = ProductPlanStartDate,
							@TableFlag = TableFlag,@CoverageChangeDate = CoverageChangeDate
					from @tbl_Change_ProfileProcessing
					Where ProcessOrder = @j
					/*
					If @eeEventsID = 22 
						Select @eeClassID = convert(int,OldValue) from PersonProfileProcessing
							Where PersonsID = @PersonsID and eeEventsID = 22 and ProcessFlag = 0
					Else
						Select @eeClassID = eeClassID from Persons Where PersonsID =  @PersonsID
					*/
					-- Check only Address Change eligibility		
					If @TableFlag in (1,2,3)
						Set @ProcessFlag = 0
					Else
						Set @ProcessFlag = 1


					-- CY Eligibility Check

					Set @EndDate = Null
					Set @IsEligible = 0
					Set @IneligibilityConditionFlag = 0
					Set @TerminateWaitingRuleID = Null
					Set @EventsID = @eeEventsID
					Set @TerminateFlag = Null
					
					
					If @EventDate is NOT NULL
						Begin
							Exec stp_CheckOptionEligibility @EmployersID,
															@PersonsID ,
															@ProductsID,
															@OptionsID,
															@EventsID,
															@EventDate,
															Null,
															@ProcessFlag ,  --0 -- CY 1 -- NY
															0,
															@IsEligible output,
															@IneligibilityConditionFlag output

							--select 'Stp_P_EligibilityChange:"', '@IsEligible', @IsEligible, '@IneligibilityConditionFlag', @IneligibilityConditionFlag
							If @IsEligible = 0
								Begin
									If @ProcessFlag = 0
										Begin
											If Exists (Select * From EmployersWaitingRule
													Where 	ProductID = @ProductsID and
															(eeEventID  = 67 OR eeEventID= @eeEventsID) 
													)
												Begin
													Select TOP 1 	@TerminateWaitingRuleID = TerminateWaitingRuleID,
																	@EventsID = eeEventID,
																	@TerminateFlag = TerminateFlag
													From EmployersWaitingRule
													Where 	ProductID = @ProductsID and
															(eeEventID  = 67 OR eeEventID= @eeEventsID) 
													Order by CASE  	WHEN eeEventID = 22 THEN 1
															WHEN eeEventID = 60 THEN 2
															WHEN eeEventID = 24 THEN 3
															WHEN eeEventID = 84 THEN 4
															WHEN eeEventID = 67 THEN 5
														END
												End
										End
									Else
										Begin
											If Exists	(Select * from NextYearEmployersWaitingRule
														Where 	ProductID = @ProductsID and
																(eeEventID  = 67 OR eeEventID= @eeEventsID) 
														)
												Begin
													Select TOP 1 	@TerminateWaitingRuleID = TerminateWaitingRuleID,
																	@EventsID = eeEventID,
																	@TerminateFlag = TerminateFlag	
													from NextYearEmployersWaitingRule
													Where 	ProductID = @ProductsID and
															(eeEventID  = 67 OR eeEventID= @eeEventsID) 
													Order by CASE  	WHEN eeEventID = 22 THEN 1
															WHEN eeEventID = 60 THEN 2
															WHEN eeEventID = 24 THEN 3
															WHEN eeEventID = 84 THEN 4
															WHEN eeEventID = 67 THEN 5
													END
											
												End
										End

									--select 'Stp_P_EligibilityChange:"', '1a. @EventsID', @EventsID, '@TerminateWaitingRuleID', @TerminateWaitingRuleID 							
									If (@TerminateWaitingRuleID > 0 and @TerminateFlag = 1)
										exec stp_CalculateBeginandChangeDate @TerminateWaitingRuleID, @EventDate, @EndDate output
									Else If (@TerminateWaitingRuleID = 0 and @TerminateFlag = 0)
										Begin
											Goto NextRecord
										End
									Else
										Begin
											Set @EndDate = convert(varchar(10),getdate(),101)
											Set @EventsID = 67
										End
								End

								--select 'Stp_P_EligibilityChange:"', '1b.@EventsID', @EventsID, '@EndDate', @EndDate,'@CoverageEndDate',@CoverageEndDate
								If @CoverageEndDate IS NOT NULL
									If DateDiff(day, @CoverageEndDate, @EndDate) >= 0
										goto NextRecord
										
								If @EndDate < @CoverageChangeDate 
									Set @EndDate = @CoverageChangeDate
								
								-- i think the above condition will trap this condition also, just leaving it out there as a double check.					
								If @TableFlag in (4,5) and (@CoverageChangeDate = @ProductPlanStartDate) and (@EndDate < @ProductPlanStartDate)
									Set @EndDate = @ProductPlanStartDate
								

						End
					--select 'Stp_P_EligibilityChange:"', '1c.@EventsID', @EventsID, '@EndDate', @EndDate,'@CoverageEndDate',@CoverageEndDate					
					If @EventsID > 0 and @EndDate is NOT NULL
						Begin
							--select 'Stp_P_EligibilityChange:"', '1d.@EventsID', @EventsID, '@EndDate', @EndDate, '@CoverageID', @CoverageID, '@TableFlag', @TableFlag
							If @TableFlag = 1
								Begin
									Update PersonCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PersonsCoverageID = @CoverageID

									Update DependentCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PersonsCoverageID = @CoverageID
											and (CoverageEndDate is null or CoverageEndDate > getdate())
									
									If @CYProcessFlag  = 0
										Set @CYProcessFlag = 1
								End				
							Else If @TableFlag = 2
								Begin
									Update AppPersonCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where AppPersonRecordID = @CoverageID

									Update AppDependentCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where AppPersonRecordID = @CoverageID
											and (CoverageEndDate is null or CoverageEndDate > getdate())

									If @CYProcessFlag  = 0
										Set @CYProcessFlag = 1

								End				
							Else If @TableFlag = 3
								Begin
									Update PendingPersCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PendingPersRecordID = @CoverageID
								End	
							Else If @TableFlag = 4
								Begin
									Update NextYearPersonCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PersonsCoverageID = @CoverageID

									Update NextYearDependentCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PersonsCoverageID = @CoverageID
											and (CoverageEndDate is null or CoverageEndDate > getdate())

									If @NYProcessFlag  = 0
										Set @NYProcessFlag = 1
									
								End				
							Else If @TableFlag = 5
								Begin
									Update NextYearPendingPersCoverage
										Set CoverageEndDate = @EndDate,
											CarrierTerminationDate = @EndDate,
											ProdOptCovTerminationDate = @EndDate,
											TerminationAssignmentDate = getdate(),
											eeEventID = @EventsID,
											EventDate = @EventDate,
											AuditLogonID = @AuditLogonID
									Where PersonsCoverageID = @CoverageID
								End				
						End
NextRecord:
					Set @j = @j + 1
				End
				
				-- TD 5557 FIX BEGIN  Flex Rebalancing for 
				-- Flex Processing Start Rebalancing everything 
				
				 if exists ( Select p.* from Products p 
				 				INNER JOIN Employers e on p.EmployersID = e.EmployersID
							Where 	e.EmployersID = @EmployersID and 
								e.FlexUpdateFlag = 1 and  
								((e.FlexSysProcessFlag = 1 and @eeEventsID = 22) OR (e.FlexSysProcessFlag = 2)) and
								e.FlexCreditUsageFlag in (2,3) and 
								(p.EarnCreditsFlag  = 1 OR p.ExcessCreditsFlag = 1) 
						and @CYProcessFlag = 1
					)
					Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID
				-- Flex Credit Processing End
				
				-- Flex Processing Start , Need to Add Event Validity
				 if exists ( Select p.* from NextYearProducts p INNER JOIN Employers e on p.EmployersID = e.EmployersID
							Where 	e.EmployersID = @EmployersID and 
								e.FlexUpdateFlag = 1 AND
								((e.FlexSysProcessFlag = 1 and @eeEventsID = 22) OR (e.FlexSysProcessFlag = 2)) and 								
								e.FlexCreditUsageFlag in (2,3) and 
								(p.EarnCreditsFlag  = 1 OR p.ExcessCreditsFlag = 1) 
						and @NYProcessFlag = 1
					)
					Exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
				-- Flex Credit Processing End
				-- TD 5557 FIX END

		End
END

GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO


