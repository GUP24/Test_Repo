CREATE procedure stage.Rpt_NotEnrolledReportNew
(@ProductsID int, @AdminID int, @EmployersID int, @GroupID int)

as

set nocount on

Declare @PersonsID int, @DefaultOptionID int, @DefaultCoverageID int, @DefaultCovAmount int,
		@Premium float(8), @EffDate smalldatetime, @eeWaitingRulesID int, @HireDate smalldatetime, @TerminationDate smalldatetime, 
		@ID int, @PersonsCoverageID int, @eeclassID int, @MaxAppPersonsCoverageID int, @MaxPersonsCoverageID int, @formulavaluesid int, 
		@NbOfPayChecks int, @AnnualFactor float(8), @EmployeeCost float(8), @RatePer float(8), @eeProductTypeID int, @CostAgeReduceRuleID int,
		@CurrPayCost float(8), @CurrMonCost float(8), @MonthlyCostPost float(8), @PayPeriodCostPost float(8), @MonthlyCostPre float(8), 
		@PayPeriodCostPre float(8), @EvtID int, @EvtDate smalldatetime , @GracePeriod int, @OptionEligible int, @IsAutomatic int,
		@CurrPremium float(8), @Rate float(8), @Age int, @CurrentYearPlanStartDate smalldatetime, @DateofBirth smallDatetime, 
		@AgeCost float(8), @RoundingCostRuleID int, @SalaryTypesID int, @NewVolume decimal(10,2), @SalaryMultiple float(8), 
		@CurrentYearPlanEndDate smalldatetime, @PCID int, @EOIFlag int, @AppPCID int, @ReInstatementMaxDays int, @NotReInstatementMaxDays int, 
		@SaveOrder int, @bUseWaitingRuleFlag int, @taxBasis int, @datEffDate DateTime, @ProdElg int, @IsOptnSalRngEligable int, @cmd varchar(8000),
		@LevelString varchar(100), @OptionDatesEligible bit, @defOptnsRecordCount int,@defOptnsRecordPosition int,
		@personRecordCount int,@personRecordPosition int, @productRecordCount int,@productRecordPosition int

Create Table #Temp(PersonsID int, ProductsID int, OptionsID int, CoverageLevelsID int, Ineligible varchar(50))

SELECT	@IsAutomatic = IsAutomatic FROM Products WHERE ProductsID = @ProductsID

CREATE TABLE #Person(
	recordPosition int identity(1,1),
	PersonsID int, 
	eeClassID int, 
	DateofBirth smalldatetime, 
	HireDate smalldatetime, 
	NbofPayChecks int, 
	LastTerminationDate smalldatetime)

INSERT INTO #Person(PersonsID,eeClassID,DateofBirth,HireDate,NbofPayChecks,LastTerminationDate)
	SELECT	Distinct P.personsid, P.eeClassID, P.DateofBirth, P.HireDate, PC.NbofPayChecks, P.LastTerminationDate  
	FROM 	Persons P 
			INNER JOIN ClassesOptions CO ON P.eeClassID = CO.eeClassID and P.EmployersID = CO.EmployersID 
			INNER JOIN Products Pr ON CO.ProductsID = Pr.ProductsID 
			INNER JOIN EmployerPersonStatus EPS ON P.eePersonStatusID = EPS.eePersonStatusID AND P.EmployersID = EPS.EmployersID 
			INNER JOIN PayCycle PC ON PC.PayCycleID = P.PayCycleID 
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID 
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID 
			INNER JOIN DefaultProductCoverage DPC ON CO.ProductsID = DPC.ProductsID AND CO.OptionsID = DPC.DefaultOptionsID
			LEFT OUTER JOIN PersonCoverage pcov ON P.PersonsID = pcov.PersonsID AND Pr.ProductsID = pcov.ProductsID AND pcov.CoverageEndDate IS NULL
			LEFT OUTER JOIN AppPersonCoverage apc ON P.PersonsID = apc.PersonsID AND Pr.ProductsID = apc.ProductsID AND apc.CoverageEndDate IS NULL
	WHERE 	EA.AdministrationID = @AdminID AND P.EmployersID = @EmployersID 
			AND CO.ProductsID = @ProductsID AND CO.EmployersID = @EmployersID
			AND EPS.ReceiveDefaultFlag = 1 
			AND pcov.PersonsCoverageID IS NULL
			AND apc.PersonsCoverageID IS NULL

select	@personRecordCount = count(*), @personRecordPosition = 1 from #Person

While (@personRecordPosition <= @personRecordCount)
	begin
		SELECT	@personsID = PersonsID, @eeClassid = eeClassID, @Dateofbirth = DateofBirth, 
				@HireDate = HireDate, @NbOfPayChecks = NbofPayChecks, @TerminationDate = LastTerminationDate
		FROM	#Person
		WHERE	recordPosition = @personRecordPosition

		exec stp_GetEventIDAndDate @PersonsID , @ProductsID , @EvtID OUTPUT, @EvtDate OUTPUT 
		exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, @EvtID, @EvtDate, 2, @ProdElg OUTPUT

		If @ProdElg <> 1
			begin
				Insert into #Temp Values(@PersonsID, @ProductsID, NULL, NULL, 'Product')
			end
		Else if @ProdElg = 1 -- Product Eligible
			begin
				CREATE TABLE #DefOptns(
					recordPosition int identity(1,1),
					DefaultOptionsID int, 
					DefaultCoverageLevelsID int, 
					DefaultCoverageAmount int, 
					eeProductTypeID int, 
					RoundingCostRuleID int, 
					SalaryTypesID int, 
					TaxBasis int, 
					ProductPlanStartDate smalldatetime, 
					ProductPlanEndDate smalldatetime)

				INSERT INTO #DefOptns(DefaultOptionsID,DefaultCoverageLevelsID,DefaultCoverageAmount,eeProductTypeID,RoundingCostRuleID, 
										SalaryTypesID,TaxBasis,ProductPlanStartDate,ProductPlanEndDate)
					SELECT 	DPC.DefaultOptionsID, DPC.DefaultCoverageLevelsID, DPC.DefaultCoverageAmount, P.eeProductTypeID, P.RoundingCostRuleID, 
						P.SalaryTypesID , P.TaxBasis, P.ProductPlanStartDate, P.ProductPlanEndDate
					FROM 	Products P 
						Inner Join DefaultProductCoverage DPC on P.ProductsID = DPC.ProductsID and P.EmployersID = DPC.EmployersID
					WHERE	DPC.ProductsID = @ProductsID
					Order by DPC.ProductsID, DPC.ProcessOrder

				SELECT	@defOptnsRecordCount = count(*), @defOptnsRecordPosition = 1 from #DefOptns

				WHILE (@defOptnsRecordPosition <= @defOptnsRecordCount)
					BEGIN
						SELECT	@DefaultOptionID = DefaultOptionsID, @DefaultCoverageID = DefaultCoverageLevelsID, @DefaultCovAmount = DefaultCoverageAmount,
								@eeProductTypeID = eeProductTypeID, @RoundingCostRuleID = RoundingCostRuleID, @SalaryTypesID = SalaryTypesID, 
								@TaxBasis = TaxBasis, @CurrentYearPlanStartDate = ProductPlanStartDate, @CurrentYearPlanEndDate = ProductPlanEndDate
						FROM	#DefOptns
						WHERE	recordPosition = @defOptnsRecordPosition

						if (Select count(*) from ClassesOptions where OptionsID = @DefaultOptionID and eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID) > 0 
							Begin	
								exec stp_CheckOptionEligible @DefaultOptionID, @PersonsID, @EmployersID, 0, @OptionEligible OUTPUT
								set @IsOptnSalRngEligable = 0

								If @OptionEligible <> 1
									begin
										Insert into #Temp Values(@PersonsID, @ProductsID, NULL, NULL, 'Option Eligibility')
									end
								Else if @OptionEligible = 1 
									begin
										exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @DefaultOptionID, 1, @IsOptnSalRngEligable OUTPUT

										If @IsOptnSalRngEligable <> 1
											begin
												Insert into #Temp Values(@PersonsID, @ProductsID, NULL, NULL, 'Option Salary Range')
											end
										Else if(@IsOptnSalRngEligable = 1)
											begin
												
												exec dbo.stp_GetEffectiveDate @personsID, @EmployersID, @productsid, @EvtID, @EvtDate, Null, @datEffDate OUTPUT, @DefaultOptionID
												Set @EffDate = cast(@datEffDate as SmallDateTime)
												set @OptionDatesEligible = 0
												exec stp_CheckOptionStartTerminationRangeEligable @EmployersID,@ProductsID,@DefaultOptionID, @EffDate, 1, @OptionDatesEligible output

												If @OptionDatesEligible <> 1
													begin
														Insert into #Temp Values(@PersonsID, @ProductsID, NULL, NULL, 'Option Dates')
													end
												Else If @OptionDatesEligible = 1
													begin
														if (@TerminationDate is null) or (not (@EffDate < @TerminationDate))
															begin
																select	@PCID = personsCoverageID 
																from	personcoverage 
																where	employersid = @EmployersID 
																		and productsid = @ProductsID 
																		and PersonsID = @PersonsID 

		       													select	@AppPCID = personsCoverageID 
																from	Apppersoncoverage 
																where	employersid = @EmployersID 
																		and productsid = @ProductsID 
																		and PersonsID = @PersonsID 

																IF datediff(day, @CurrentYearPlanEndDate, @EffDate) < 0
																	begin
																		if (@AppPCID is null or @AppPCID = 0 or @PCID is null or @PCID = 0)
																			begin
																				Insert Into #Temp Values(@PersonsID, @ProductsID, @DefaultOptionID, @DefaultCoverageID, 'GC')
																			end

																		DROP TABLE #DefOptns
																		GoTo NextPerson	
																	END -- End of DateDiff of EffDate and NYPlnStartDt
															end -- End of Termination Date Validity
													end -- End of Option Dates Eligable
											end -- End of Option Salary Range Eligibility
									end -- End of Option Eligiblity
							End -- end of classes options
						Else
							begin
								Insert Into #Temp Values(@PersonsID, @ProductsID, @DefaultOptionID, @DefaultCoverageID, 'no option configured for persons class')
							end
						SET	@defOptnsRecordPosition = @defOptnsRecordPosition + 1
					END -- End of while loop for DefOptns
			end -- End of Product Eligibility Check
		NextPerson:   

		SET @personRecordPosition = @personRecordPosition + 1
	end -- End of While Loop for Person_cx
DROP TABLE #Person

if ((SELECT count(*) FROM #Temp WHERE #Temp.Ineligible = 'GC') = 0)
	SELECT	'Current Year' [CurrentYear],'' [BenefitName],'' [PersonName],'' [SSN],'' [Email],'' [ClassName],'' [EmployerLocation],'No Records Found' [EmployerName]
else
	SELECT DISTINCT'Current Year' [CurrentYear],
			Products.ProductName [BenefitName],
			P.LastName + ', ' + P.FirstName [PersonName],
			P.SSN [SSN],
			P.Email [Email],
			Classes.ClassName [ClassName],
			EmployersLocation.Name [EmployerLocation],
			Employers.Name [EmployerName]
	FROM	Persons P
			INNER JOIN #Temp ON P.PersonsID = #Temp.PersonsID 
			INNER JOIN Products ON #Temp.ProductsID = Products.ProductsID
			INNER JOIN Classes ON P.eeClassID = Classes.eeClassID AND P.EmployersID = Classes.EmployersID
			INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = P.EmployersLocationID AND EmployersLocation.EmployersID = P.EmployersID 
			INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	WHERE	#Temp.Ineligible = 'GC' -- show only Elligible Persons records , If this condition is removed, report can list all ineligible persons with reason (Ineligibility criteria!!)

drop table #Temp
GO

