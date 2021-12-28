SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_RebalanceCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_RebalanceCredits]
GO

Create Procedure dbo.stp_RebalanceCredits
	@CallID int,
	@NYFlag tinyint = 0,
	@EmployersID int,
	@PersonsID int = Null
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 4/10/2004
	Created By		: yogesh
	Description		: this procedure rebalances the credits for apppersoncoverage and personcoverage table
						CallID = 0 Do everything
						CallID = 1 Do PersonCoverage
						CallID = 2 -- Do AppPersonCoverage
						CallID  = 3 -- Do AppPersonCoverage Excess Only
	Modification Date: 9/12/2005
	Modified By		: yogesh
	Description		: Resolved all TD issues related to Flex Rebalancing. Issues related to Sparta and 
						SST that were causing problems after terminations. See TD 4719, 4747 and 4748 for
						fixes.
						Added fix to resolve TD 4779 that was creating an earned credits record incorrectly.

Rebalance Process:
	Get all dates that result in changes to credits (earned or excess)
	for each date get all earning credit records that are effective
	for each date if earned is affected calculate the total credits effective as of that date
	insert\update the record in the apppersoncoverage table
	calculate the excess as of that date
	insert\update apppersoncoverage record
	
	event id = 67
	eelection type = 23
	auditlogon = -23
	approved records only
**/


/** Test Variable Definition
Declare	@CallID int,
	@NYFlag tinyint,
	@EmployersID int,
	@PersonsID int 

Set @CallID = 0
Set @NYFlag = 1
Set @EmployersID = 89
Set @PersonsID = 216623
End Test Variable Definition **/

Declare @CreditCalDate smalldatetime, @i int, @j int,@productPlanStartDate smalldatetime,@CoverageChangeDate smalldatetime
Declare @x int, @y int,@CoverageID int,@newTotalCredits decimal(18,4),@AppRecordID int,
	@TotalCredits decimal(18,4),@Creditinfo decimal(18,4),@ProcessFlag tinyint,
	@TMonthlyCredits decimal(18,4),@TPayPeriodCredits decimal(18,4), @ExcessCredits decimal(18,4),@NbofPayChecks int


Declare @EarnProductsID int,@SaveOrder int,@ExcessProductsID int,@TermRecord int

Set @TotalCredits = 0

BEGIN

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF
	SET XACT_ABORT ON
	BEGIN TRANSACTION Flex_Rebal
	
	-- Two Temp Tables
	Create Table #Tmp_DatesForFlex (CreditDate smalldatetime,ProcessFlag tinyint,ProcessOrder int identity(1,1),TermRecord int)
	Create Table #TemptoFlex (CoverageID int,AppPersonRecordID int,CoverageChangeDate smalldatetime, ProcessOrder int identity(1,1))

	If @NYFlag = 0
		BEGIN
			-- deletes all orphan app records
			delete from AppPersonCoverage Where apppersonrecordID in
			(select AppPersonRecordID from AppPersonCoverage apc INNER JOIN Products p On p.ProductsID = apc.ProductsID Where PersonsID = @PersonsID and apc.employersid = @EmployersID and 
				eeProductTypeID = 12 and AppPersonRecordID NOT IN (Select FlexCreditRecordID from ApppersonCoverage where employersid = @EmployersID and personsid = @PersonsID and FlexCreditRecordID >0))

			delete from AppPersonCoverage Where apppersonrecordID in
			(select AppPersonRecordID from AppPersonCoverage apc INNER JOIN Products p On p.ProductsID = apc.ProductsID Where PersonsID = @PersonsID and apc.employersid = @EmployersID and 
				eeProductTypeID = 13 and AppPersonRecordID NOT IN (Select ExcessCreditRecordID from ApppersonCoverage where employersid = @EmployersID and personsid = @PersonsID and ExcessCreditRecordID >0))

			-- Flag for Either Earn or Excess
			Insert into #Tmp_DatesForFlex (CreditDate,ProcessFlag,TermRecord)
				select distinct(CoverageChangeDate)as CreditCalDate,(Select count(*) from personcoverage pc1
					INNER JOIN Products p on p.productsid = pc1.productsid where personsid = @PersonsID and coveragechangedate = pc.Coveragechangedate and
						p.EarnCreditsFlag = 1) as ProcessFlag,0 from personcoverage pc inner join products ps on pc.productsid = ps.productsid
						where personsid = @PersonsID and ps.eeproducttypeid not in (12,13) and (ps.EarnCreditsFlag = 1 OR ps.AllocateCreditsFlag = 1)
				UNION
				select distinct dateadd(day,1,CoverageEndDate) as CreditCalDate,(Select count(*) from personcoverage pc1
							INNER JOIN Products p on p.productsid = pc1.productsid where personsid = @PersonsID and CoverageEndDate = pc.CoverageEndDate and
								p.EarnCreditsFlag = 1) as ProcessFlag,1 from personcoverage pc inner join products ps on pc.productsid = ps.productsid
								where personsid = @PersonsID and ps.eeproducttypeid not in (12,13) and coverageenddate is not null and (ps.EarnCreditsFlag = 1 OR ps.AllocateCreditsFlag = 1)
				UNION
				select distinct(CoverageChangeDate)as CreditCalDate,(Select count(*) from apppersoncoverage pc1
							INNER JOIN Products p on p.productsid = pc1.productsid where personsid = @PersonsID and coveragechangedate = pc.Coveragechangedate and
								p.EarnCreditsFlag = 1) as ProcessFlag,0 from apppersoncoverage pc inner join products ps on pc.productsid = ps.productsid
								where personsid = @PersonsID and ps.eeproducttypeid not in (12,13) and pc.eeApprovalFlagID = 1 and (ps.EarnCreditsFlag = 1 OR ps.AllocateCreditsFlag = 1)
				UNION
				select distinct dateadd(day,1,CoverageEndDate)as CreditCalDate,(Select count(*) from apppersoncoverage pc1
							INNER JOIN Products p on p.productsid = pc1.productsid where personsid = @PersonsID and coverageenddate = pc.CoverageEndDate and
								p.EarnCreditsFlag = 1) as ProcessFlag,1 from apppersoncoverage pc inner join products ps on pc.productsid = ps.productsid
						where personsid = @PersonsID and ps.eeproducttypeid not in (12,13) and coverageenddate is not null and pc.eeApprovalFlagID = 1 and (ps.EarnCreditsFlag = 1 OR ps.AllocateCreditsFlag = 1)
				order by creditcaldate

			--select * from #Tmp_DatesForFlex



			Select @i = count(*) from #Tmp_DatesForFlex
			Set @j = 1

			if @i > 0
				BEGIN
					--if (Select count(*) from Products where EmployersID = @EmployersID and EarnCreditsFlag = 1) = 0
						--GOTO EndResult
						
					While @j <= @i
						BEGIN
							Select @productPlanStartDate = ProductPlanStartDate,@EarnProductsID = ProductsID from products  where employersid = @employersid and eeproducttypeid = 12
							Select @CreditCalDate = CreditDate, @ProcessFlag = ProcessFlag,@TermRecord = TermRecord from #Tmp_DatesForFlex Where ProcessOrder = @j

							Set @TotalCredits = 0
							Set @AppRecordID = 0
							Set @CoverageID = 0
							Set @CoverageChangeDate = Null

							if @ProcessFlag > 0 
								BEGIN
								if @CreditCalDate < @ProductPlanStartDate
									Set @CreditCalDate = @productPlanStartDate
								--Select 'Date in Process', @CreditCalDate


								Insert into #TempToFlex (CoverageID,AppPersonRecordID,CoverageChangeDate)
								Select Distinct PersonsCoverageID,AppPersonRecordID = 0,CoverageChangeDate from PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where ((CoverageChangeDate <= @CreditCalDate and CoverageEndDate is NULL) OR
									(CoverageEndDate > @CreditCalDate and CoverageChangeDate <= @CreditCalDate)) and
								personsid = @PersonsID and p.eeproducttypeid not in (12,13) and p.EarnCreditsFlag = 1
								UNION
								Select Distinct PersonsCoverageID,AppPersonRecordID,CoverageChangeDate from AppPersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where ((CoverageChangeDate <= @CreditCalDate and CoverageEndDate is NULL) OR
									(CoverageEndDate > @CreditCalDate and CoverageChangeDate <= @CreditCalDate)) and
								personsid = @PersonsID and p.eeproducttypeid not in (12,13) and p.EarnCreditsFlag = 1 and pc.eeApprovalFlagID = 1
								order by coveragechangedate
								--Select * from #TempToFlex
								Select @x = count(*) from #TempToFlex
								Set @y = 1
						
								if @x > 0
									BEGIN
										While @y <= @x
											BEGIN
												Select @CoverageID = CoverageID, @AppRecordID = AppPersonRecordID,@CoverageChangeDate = CoverageChangeDate from #TempToFlex Where ProcessOrder = @y
												if @CoverageChangeDate < @ProductPlanStartDate
													Set @CoverageChangeDate = @ProductPlanStartDate

												if (@CreditCalDate < @productPlanStartDate) OR (@CreditCalDate <= getdate())
													BEGIN
														Exec stp_CalculateEarnedCredits 2,0,@CoverageID,@Creditinfo output,@NewTotalCredits output
														--Select 'Calculate Total Credits', @NewTotalCredits
														Update PersonCoverage
															Set Credits = @NewTotalCredits where PersonsCoverageID = @CoverageID
														Set @TotalCredits = @TotalCredits + @NewTotalCredits
													END
												Else
													BEGIN
														if @CoverageChangeDate <= getdate()
															BEGIN
																Exec stp_CalculateEarnedCredits 2,0,@CoverageID,@Creditinfo output,@NewTotalCredits output
																Update PersonCoverage
																	Set Credits = @NewTotalCredits where PersonsCoverageID = @CoverageID
															END													
														Else
															BEGIN
																Exec stp_CalculateEarnedCredits 4,0,@AppRecordID,@Creditinfo output,@NewTotalCredits output
																Update AppPersonCoverage
																	Set Credits = @CreditInfo where AppPersonRecordID = @AppRecordID

															END 
														--Select 'Calculate Total Credits', @NewTotalCredits
														Set @TotalCredits = @TotalCredits + @NewTotalCredits
													END
												
												if (@y + 1 > @x) and (@CreditCalDate <= getdate())
													Set @AppRecordID = @CoverageID
												Set @y = @y + 1
											END
									END

								--Select 'App Person Record', @PersonsID,@j,@CreditCalDate,@AppRecordID,@TotalCredits
								If @TotalCredits > 0
									Begin
										if @CreditCalDate > getdate()
											Exec stp_ProcessEarnedCredits 4,0,@AppRecordID,@j,@CreditCalDate,@TotalCredits
										else
											Exec stp_ProcessEarnedCredits 2,0,@AppRecordID,@j,@CreditCalDate,@TotalCredits
									End
								Else If @TotalCredits = 0
									Begin
										--Select 'Here, Future Record'
										SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
										AND ProductsID = @EarnProductsID AND EmployersID = @EmployersID)	

										--SELECT @AppRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
										Exec stp_S_NewID 3,1,@PersonsID,@EarnProductsID,@EmployersID,0,0,-5,@AppRecordID output	
										
										If Exists (Select * from AppPersonCoverage Where PersonsID = @PersonsID and 
														ProductsID = @EarnProductsID and 
														(GoalAmount > 0 OR Volume > 0) 
													)
												Insert into AppPersonCoverage
													 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
														CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
														eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
														)
												Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
														@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
														eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,SaveOrder,TaxFlag
												from AppPersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID
										Else
												Insert into AppPersonCoverage
													 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
														CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
														eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
														)
												Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
														@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
														eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,@SaveOrder,TaxFlag
												from PersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID
									End
								
								--Select 'Final Total of Earned on this date',@CreditCalDate, @TotalCredits
							END
						If @ProcessFlag = 0 and @TermRecord = 1
							Begin 
								--Select 'Here, Future Record'
								SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
								AND ProductsID = @EarnProductsID AND EmployersID = @EmployersID)	

								SELECT @AppRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)

								If Exists (Select * from AppPersonCoverage Where PersonsID = @PersonsID and 
												ProductsID = @EarnProductsID and 
												(GoalAmount > 0 OR Volume > 0) 
											)
										Insert into AppPersonCoverage
											 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
												CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
												eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
												)
										Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
												@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
												eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,SaveOrder,TaxFlag
										from AppPersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID
								Else
										Insert into AppPersonCoverage
											 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
												CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
												eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
												)
										Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
												@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
												eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,@SaveOrder,TaxFlag
										from PersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID
							End

						if exists (Select personsCoverageID from personcoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid  =@personsid and p.eeproducttypeid = 12 /**and CoverageChangeDate <= @CreditCalDate**/ UNION
									Select personsCoverageID from apppersoncoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid  =@personsid and p.eeproducttypeid = 12 /**and CoverageChangeDate <= @CreditCalDate**/)
							BEGIN
								--Select ' Start Excess Credit Processing ',@CreditCalDate,@ProductPlanStartDate
								Select @productPlanStartDate = ProductPlanStartDate,@ExcessProductsID = ProductsID from products  where employersid = @employersid and eeproducttypeid = 13
								Set @CoverageID = 0
								Set @TPayPeriodCredits = 0
								Set @TMonthlyCredits = 0
								if @ProcessFlag = 0  
									BEGIN
										Truncate Table #TemptoFlex
										If @CreditCalDate > getdate()
											Insert into #TempToFlex (CoverageID,AppPersonRecordID,CoverageChangeDate)									
											Select Distinct top 1PersonsCoverageID,AppPersonRecordID,CoverageChangeDate from AppPersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where 
											((CoverageChangeDate = @CreditCalDate and CoverageEndDate is NULL) OR
												(CoverageEndDate > @CreditCalDate and CoverageChangeDate = @CreditCalDate)) and
											personsid = @PersonsID and p.eeproducttypeid not in (12,13) and p.AllocateCreditsFlag = 1 and pc.eeApprovalFlagID = 1
											order by coveragechangedate
										Else if @CreditCalDate <= getdate()
											Insert into #TempToFlex (CoverageID,AppPersonRecordID,CoverageChangeDate)									
											Select Distinct top 1 PersonsCoverageID,AppPersonRecordID = -1,CoverageChangeDate from PersonCoverage pc INNER JOIN Products p ON pc.ProductsID = p.ProductsID Where 
											((CoverageChangeDate = @CreditCalDate and CoverageEndDate is NULL) OR
												(CoverageEndDate > @CreditCalDate and CoverageChangeDate = @CreditCalDate)) and
											personsid = @PersonsID and p.eeproducttypeid not in (12,13) and p.AllocateCreditsFlag = 1
											order by coveragechangedate
											--select 'got Here'
											--if not exists (select * from #TemptoFlex)
												--GOTO TruncateTable
											Select @x = count(*) from #TemptoFlex 
											Set @y = 1
									END
								Else
									BEGIN
										Set @x = @y - 1
										Set @y = @y - 1
									END
								
								--select @y,@x
								If @x > 0
									Begin
										While @y <= @x
											BEGIN
												if (@CreditCalDate >= @productPlanStartDate)
														BEGIN
															if (@CreditCalDate <= getdate()) 
																BEGIN
																	Select @AppRecordID = CoverageID from #TempToFlex Where ProcessOrder = @y
																	if exists( Select * from personcoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid = @PersonsID and p.eeproducttypeid = 12 )
																		begin
																			Exec stp_CalculateExcessCredits 2,0,@PersonsID,null,@TMonthlyCredits Output,@TPayPeriodCredits Output
																			--Select 'Here'
																		end
																END
															Else
																BEGIN
																	--Select 'Test'
																	if exists( Select * from apppersoncoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid = @PersonsID and p.eeproducttypeid = 12  
																				and eeApprovalFlagID = 1 and CoverageChangeDate between getdate() and @CreditCalDate and (CoverageEndDate is NULL OR  CoverageEndDate > getdate()))
																		BEGIN
																			Exec stp_CalculateExcessCredits 4,0,@PersonsID,@CreditCalDate,@TMonthlyCredits Output,@TPayPeriodCredits Output
																			Select @AppRecordID = AppPersonRecordID from #TempToFlex Where ProcessOrder = @y
																			--Select 'me'
																		END
																	else if exists( Select * from personcoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid = @PersonsID and p.eeproducttypeid = 12 
																				and (CoverageEndDate is NULL OR  CoverageEndDate > getdate()))
																		BEGIN
																			Exec stp_CalculateExcessCredits 2,0,@PersonsID,null,@TMonthlyCredits Output,@TPayPeriodCredits Output
																			if @ProcessFlag = 0 and @CreditCalDate > getdate()
																				Select @AppRecordID = AppPersonRecordID from #TempToFlex Where ProcessOrder = @y
																			Else
																				Select @AppRecordID = CoverageID from #TempToFlex Where ProcessOrder = @y
																			--Select 'you'
																		END
																END
														END
													Set @y = @y + 1
												END
									End

									--Select ' Excess Record Info', @PersonsID,@y,@CreditCalDate,@AppRecordID,@TPayPeriodCredits,@TMonthlyCredits
									If @TMonthlyCredits > 0
										Begin
											if (@CreditCalDate <= getdate()) 
												Exec stp_ProcessExcessCredits 2,0,@AppRecordID,@y,@CreditCalDate,@TPayPeriodCredits,@TMonthlyCredits
											Else 
												Exec stp_ProcessExcessCredits 4,0,@AppRecordID,@y,@CreditCalDate,@TPayPeriodCredits,@TMonthlyCredits									
										End
									Else If @TMonthlyCredits = 0
										Begin

											SELECT @SaveOrder = (SELECT ISNULL(MAX(SaveOrder)+1, 1) MaxVal FROM AppPersonCoverage WHERE PersonsID =  @PersonsID
											AND ProductsID = @ExcessProductsID AND EmployersID = @EmployersID)	

											--SELECT @AppRecordID = (SELECT ISNULL(MAX(AppPersonRecordId)+1, 1) MaxVal from AppPersonCoverage)
											Exec stp_S_NewID 3,1,@PersonsID,@EarnProductsID,@EmployersID,0,0,-5,@AppRecordID output
											--Select 'Here Too'
											If Exists (Select * from AppPersonCoverage Where PersonsID = @PersonsID and 
															ProductsID = @ExcessProductsID and 
															(GoalAmount > 0 OR Volume > 0) 
														)
													Insert into AppPersonCoverage
														 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
															CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
															eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
															)
													Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
															@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
															eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,SaveOrder,TaxFlag
													from AppPersonCoverage Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID
											Else
													Insert into AppPersonCoverage
														 (	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
															CoverageChangeDate,CoverageEndDate,ProductStartDate,CarrierStartDate,CoverageCostChangeDate,AssignmentDate,eeEventID,EventDate,
															eeElectionTypeID,PayPeriodCostPost,MonthlyCostPost,PayPeriodCostPre,MonthlyCostPre,GoalAmount,eeApprovalFlagID,ApprovedBy,ApprovalDate,AuditLogonID,SaveOrder,TaxFlag
															)
													Select @AppRecordID,PersonsCoverageID,PersonsID,ProductsID,EmployersID,OptionsID,eeCoverageLevelsID,CoverageBeginDate,
															@CreditCalDate,Null,ProductStartDate,CarrierStartDate,@CreditCalDate,getdate(),eeEventID,EventDate,
															eeElectionTypeID,0,0,0,0,0,1,-5,getdate(),-5,@SaveOrder,TaxFlag
													from PersonCoverage Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID
										End
										
									--Select 'Final Total of Excess on this date',@CreditCalDate, @ExcessCredits				

								END
TruncateTable:								
							TRUNCATE Table #TempToFlex								
							Set @j = @j + 1
						END
				END
		END
	Else If @NYFlag = 1
		BEGIN
			/** NEXT YEAR CODE COMPLETION**/
			--if (Select count(*) from NextYearProducts where EmployersID = @EmployersID and EarnCreditsFlag = 1) = 0
				--GOTO EndResult

			Select @productPlanStartDate = ProductPlanStartDate,@EarnProductsID = ProductsID from nextyearproducts  where employersid = @employersid and eeproducttypeid = 12

			Select @ExcessProductsID = ProductsID from NextYearProducts Where EmployersID = @EmployersID and eeProductTypeID = 13

			Set @CreditCalDate = @productPlanStartDate
			
			--select @CreditCalDate

			Insert into #TempToFlex (CoverageID,AppPersonRecordID,CoverageChangeDate)
			Select Distinct PersonsCoverageID,AppPersonRecordID = 0,CoverageChangeDate from NextYearPersonCoverage pc INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID Where ((CoverageChangeDate <= @CreditCalDate and CoverageEndDate is NULL) OR
				(CoverageEndDate > @CreditCalDate and CoverageChangeDate <= @CreditCalDate)) and
				personsid = @PersonsID and p.eeproducttypeid not in (12,13) and (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1)
			order by CoverageChangeDate
			
			--Select * from #TempToFlex
			Select @i = count(*) from #TempToFlex

			Set @j = 1

			if @i > 0
				BEGIN
					While @j <= @i
						BEGIN
							
							Set @ProcessFlag = 1
							Set @TotalCredits = 0
							if @ProcessFlag > 0 
								BEGIN							
									Select @CoverageID = CoverageID, @CoverageChangeDate = CoverageChangeDate from #TempToFlex Where ProcessOrder = @j

									if @CoverageChangeDate < @ProductPlanStartDate
										Set @CoverageChangeDate = @ProductPlanStartDate

									Exec stp_CalculateEarnedCredits 2,1,@CoverageID,@Creditinfo output,@NewTotalCredits output
																--Select 'Calculate Total Credits', @NewTotalCredits
									Update NextYearPersonCoverage
										Set Credits = @NewTotalCredits where PersonsCoverageID = @CoverageID

									Set @TotalCredits = @TotalCredits + @NewTotalCredits
									
									--Select 'App Person Record', @PersonsID,@j,@CreditCalDate,@AppRecordID,@TotalCredits,@CoverageID
								END									
							Set @j = @j + 1

						END		

					If @TotalCredits > 0
						Begin
							Exec stp_ProcessEarnedCredits 4,1,@CoverageID,0,@CreditCalDate,@TotalCredits
							--Select 'Final Total of Earned on this date',@CreditCalDate, @TotalCredits
						End
					Else
						Begin
							If Exists (Select * from NextYearPersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID)
								Begin
									Update NextYearPersonCoverage
										Set CoverageChangeDate = @CreditCalDate,
											CoverageCostChangeDate = @CreditCalDate,
											AssignmentDate = getdate(),
											PayPeriodCostPre = 0,
											PayPeriodCostPost = 0,
											MonthlyCostPre = 0,
											MonthlyCostPost = 0,
											GoalAmount = 0,
											Volume = 0,
											AuditLogonID = -5
									Where PersonsID = @PersonsID and ProductsID = @EarnProductsID
								End
						End

					Select @productPlanStartDate = ProductPlanStartDate from nextyearproducts  where employersid = @employersid and eeproducttypeid = 13
					Set @CreditCalDate = @productPlanStartDate

					if exists( Select * from nextyearpersoncoverage pc inner join products p on pc.productsid = p.productsid where pc.personsid = @PersonsID and p.eeproducttypeid = 12)
						BEGIN
							Exec stp_CalculateExcessCredits 2,1,@CoverageID,null,@TMonthlyCredits Output,@TPayPeriodCredits Output

							If @TMonthlyCredits > 0
								Begin
									--Select ' Excess Record Info', @PersonsID,@y,@CreditCalDate,@AppRecordID,@TPayPeriodCredits,@TMonthlyCredits
									Exec stp_ProcessExcessCredits 4,1,@CoverageID,0,@CreditCalDate,@TPayPeriodCredits,@TMonthlyCredits
								End
							Else
								Begin
									If Exists (Select * from NextYearPersonCoverage Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID)
										Update NextYearPersonCoverage
											Set CoverageChangeDate = @CreditCalDate,
												CoverageCostChangeDate = @CreditCalDate,
												AssignmentDate = getdate(),
												PayPeriodCostPre = 0,
												PayPeriodCostPost = 0,
												MonthlyCostPre = 0,
												MonthlyCostPost = 0,
												GoalAmount = 0,
												Volume = 0,
												AuditLogonID = -5
										Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID
								End
							
						END
					--Select 'Final Total of Excess on this date',@CreditCalDate, @ExcessCredits				
				END
			Else 
				Begin		
					If Exists (Select * from NextYearPersonCoverage Where PersonsID = @PersonsID and ProductsID = @EarnProductsID)
						Update NextYearPersonCoverage
							Set CoverageChangeDate = @CreditCalDate,
								CoverageCostChangeDate = @CreditCalDate,
								AssignmentDate = getdate(),
								PayPeriodCostPre = 0,
								PayPeriodCostPost = 0,
								MonthlyCostPre = 0,
								MonthlyCostPost = 0,
								GoalAmount = 0,
								Volume = 0,
								AuditLogonID = -5
						Where PersonsID = @PersonsID and ProductsID = @EarnProductsID

					If Exists (Select * from NextYearPersonCoverage Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID)
						Update NextYearPersonCoverage
							Set CoverageChangeDate = @CreditCalDate,
								CoverageCostChangeDate = @CreditCalDate,
								AssignmentDate = getdate(),
								PayPeriodCostPre = 0,
								PayPeriodCostPost = 0,
								MonthlyCostPre = 0,
								MonthlyCostPost = 0,
								GoalAmount = 0,
								Volume = 0,
								AuditLogonID = -5
						Where PersonsID = @PersonsID and ProductsID = @ExcessProductsID
				End
		END
EndResult:
drop table #Tmp_DatesForFlex
drop table #TempToFlex
COMMIT TRANSACTION Flex_Rebal
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
