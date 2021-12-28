CREATE Procedure stage.stp_CheckProductEligibility
	@PersonsID int,
	@EventsID int,
	@EventDate smalldatetime,
	@ProcessFlag tinyint, -- 0 -- Current Year , 1 -- Next Year
	@SessionID uniqueidentifier
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 4/23/2004
	Created By		: yogesh
	Description		: this procedure checks for person eligibility for a single product

	Modification Date	: 6/28/2004
	Modified By		: yogesh
	Description		: treat new Hire and NH by admin events as same for "Forced Seq Step"-- TD 912
	
	Modification Date	: 7/27/2004
	Modified By		: yogesh
	Description		: only products that are scheduled in the OEScheduleproducts should be shown on the Admin Site.

	Modification Date	: 8/31/2004
	Modified By		: yogesh
	Description		: for Forced Seq Step, the requirement is that the enrollment record should be present,
						it doesn't matter how the record has come inside. TD 1430 
	
	Modification Date	: 4/28/2006
	Modified By		: Carlis
	Description		: Removing Unadministered Product from list of products where eligibility is not checked. 

	Modification Date	: 2/8/2007
	Modified by 		: Subhash
	Description		: Session Info Added for usability and the Data model changes. TD 6882

	Modification Date	: 4/24/2008
	Modified by 		: Leland
	Description		: Following changes done for increased performance:
					Changed Product and Option temp tables to memory tables.
					Removed delete logic, and added @z to track total record count.
					Replaced cursor with Inner Join for bulk update.
	
**/



/** Test Variable Definition
declare 	@PersonsID int,
	@EventsID int,
	@EventDate smalldatetime,
	@ProcessFlag tinyint

--set @personsid = 227554
set @personsid = 114722
set @EventsID = 29
Set @EventDate = '7/22/2004'
set @ProcessFlag = 0
End Test Variable Definition **/

Declare @OptionsID int,@Productsid int, @Employersid int,@IsEligible tinyint,@ClassID int
Declare @i int, @j int, @x int, @y int, @z int, @SalaryEligible int,@OptionDatesEligible int,@EffDate smalldatetime,
	@OptionEligible tinyint,@ThisYear tinyint

Declare @blnProdElg tinyint,@dtMaxEndDate smalldatetime,@RightNow smalldatetime
Set @IsEligible = 0 -- ineligible
SEt @j = 1
set @z = 0
Set @RightNow = getDate()
BEGIN
	Set NOCOUNT ON
	-- Table for Products
	
	-- Add code to handle new table information
	If ((Select count(*) from PersonProductEligibility where PersonsID= @PersonsID  and RecordFlag = @ProcessFlag and eeEventsID = @EventsID and SessionID = @SessionID 
			and datediff(minute,RecordDateTime,@RightNow) <= 20) <= 0 )
		BEGIN
				Delete  from PersonProductEligibility where PersonsID= @PersonsID  and RecordFlag = @ProcessFlag and eeEventsID = @EventsID
				Declare @tmpproductslist Table (productsID int,optionsid int,processorder int identity(1,1))
				-- Table for Options
				Declare @tmpOptionsList Table (OptionsID int, OptionProcessOrder int identity(1,1))
				Select @ClassID = eeClassID,@EmployersID = EmployersID from persons where personsiD = @PersonsID

				if @ProcessFlag = 0
					Insert into @tmpproductslist (productsid)
						Select Distinct p.productsID from Options o  INNER JOIN Products p ON p.ProductsID  = o.ProductsID 
						INNER JOIN Persons ps ON p.EmployersID = ps.EmployersID
						INNER JOIN EventsProductsConfig epc ON epc.ProductsID = p.ProductsID and epc.eeEventsID = @EventsID
						Where ps.PersonsID = @PersonsID --and @EventDate between p.ProductPlanStartDate and p.ProductPlanEndDate
						AND (
							(
								(
									(
										(p.ProductView in (2,3)) 
											AND (epc.ChangeAll = 1 OR epc.ToOptOut = 1 OR epc.FromOptOut = 1 OR epc.IncreaseOption <> 0
													OR epc.DecreaseOption <> 0 OR epc.IncreaseCoverage = 1 OR epc.DecreaseCoverage = 1)
									)
									OR 	
										(p.ProductView in (1,2) and p.BeneficiaryFlag =1))
									And 
										p.ProductsID in (Select Distinct ProductsID from ClassesOptions where eeClassID = @ClassID and EmployersID = @EmployersID)
								)
								or 
								(
									p.eeProductTypeID = 8 
										and  (epc.ChangeAll = 1 OR epc.ToOptOut = 1 OR epc.FromOptOut = 1 OR epc.IncreaseOption <> 0
											OR epc.DecreaseOption <> 0 OR epc.IncreaseCoverage = 1 OR epc.DecreaseCoverage = 1)
								)
							)
				Else		
					BEGIN
						if (@EventsID = 31)
							Begin
								Insert into @tmpproductslist (productsid)				
								Select Distinct p.ProductsID 
									from NextYearProducts p 
										INNER JOIN NextYearOptions o ON p.ProductsID = o.ProductsID
										INNER JOIN NextYearClassesOptions nyclo ON nyclo.ProductsID = o.ProductsID and nyclo.OptionsID = o.OptionsID and nyclo.eeClassID = @ClassID
										INNER JOIN OESchedules oes ON  nyclo.eeClassID = oes.eeClassID and nyclo.EmployersID = oes.EmployersID
										INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID
								Where p.EmployersID = oes.EmployersID and p.EmployersID = @EmployersID and 
								p.ProductsID = oesp.ProductsID and datediff(day, oes.BeginDate,getdate()) >= 0
								and ( p.ProductView  in (2,3) OR (p.ProductView in (1,2) and p.BeneficiaryFlag = 1)) and p.eeProductTypeID not in (8)
							End
						else
							Begin
								if exists (Select OESchedulesID from OESchedules oes INNER JOIN Persons p on p.EmployersID = oes.EmployersID and 
									p.EmployersLocationID = oes.EmployersLocationID and p.eeClassID = oes.eeClassID 
									Where p.PersonsID = @PersonsID and datediff(day,oes.EndDate,getdate()) <= 0)
										Insert into @tmpproductslist (productsid)						
										Select Distinct p.ProductsID 
										from NextYearProducts p 
											INNER JOIN NextYearOptions o ON p.ProductsID = o.ProductsID
											INNER JOIN NextYearClassesOptions nyclo ON nyclo.ProductsID = o.ProductsID and nyclo.OptionsID = o.OptionsID and nyclo.eeClassID = @ClassID
											INNER JOIN Persons po ON p.EmployersID= po.EmployersID
											INNER JOIN OESchedules oes ON p.EmployersID = oes.EmployersID and po.EmployersLocationID = oes.EmployersLocationID and po.eeClassID = oes.eeClassID
											INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID
										Where oesp.ProductsID = p.ProductsID and datediff(day,oes.Begindate,getdate())>= 0 
											and datediff(day,oes.EndDate,getdate()) <= 0 and po.PersonsID = @PersonsID
											and (p.ProductView in (2,3) OR (p.ProductView in (1,2) and p.BeneficiaryFlag = 1)) and p.eeProductTypeID not in (8)
								else
									begin
										if ((Select count(*) from EventTracker Where PersonsID = @PersonsID and eeEventsID = 2 and StatusFlag != 0) > 0) OR 
											((Select count(*) from Persons p INNER JOIN EmployersEvents ev ON p.EmployersID  = ev.EmployersID and ev.eeEventsID = 1 
													Where p.PersonsID = @PersonsID and datediff(day,p.HireDate,getdate()) < (ev.GracePeriod + 1)) > 0)
											BEGIN
													Select @dtMaxEndDate = max(Enddate) from OESchedules oes INNER JOIN Persons p ON 
														oes.EmployersID = p.EmployersID and oes.eeClassID = p.eeClassID and oes.EmployersLocationID = p.EmployersLocationID
														WHere p.PersonsID = @PersonsID and datediff(day,EndDate,getdate())>0
													Insert into @tmpproductslist (productsid)
													Select Distinct p.ProductsID 
													from NextYearProducts p 
														INNER JOIN NextYearOptions o ON p.ProductsID = o.ProductsID
														INNER JOIN NextYearClassesOptions nyclo ON nyclo.ProductsID = o.ProductsID and nyclo.OptionsID = o.OptionsID and nyclo.eeClassID = @ClassID
														INNER JOIN Persons po ON p.EmployersID= po.EmployersID
														INNER JOIN OESchedules oes ON p.EmployersID = oes.EmployersID and po.EmployersLocationID = oes.EmployersLocationID and po.eeClassID = oes.eeClassID
														INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID
													Where oesp.ProductsID = p.ProductsID and datediff(day,oes.Begindate,getdate())>= 0 
														and datediff(day,@dtMaxEndDate,oes.EndDate) = 0 and po.PersonsID = @PersonsID
														and (p.ProductView in (2,3) OR (p.ProductView in (1,2) and p.BeneficiaryFlag = 1)) and p.eeProductTypeID not in (8)
											END
									end
							end 

					END
					if @@Error != 0
						goto error_handler

			--		Select * from @tmpproductslist 
					Select @i = count(*) from @tmpproductslist 

					if @i > 0
						BEGIN
							While @j <= @i
								BEGIN
									Set @blnProdElg = 0
									Set @EffDate = null						

									Select @productsID = productsID from @tmpproductslist where processorder = @j

									if @ProcessFlag = 0
										exec stp_ProductEligible @PersonsID,@EmployersID,@ProductsID,@EventsID,@EventDate,2,@blnProdElg output
									Else
										exec stp_ProductEligible @PersonsID,@EmployersID,@ProductsID,@EventsID,@EventDate,1,@blnProdElg output

									if @@Error != 0
										goto error_handler
									IF @blnProdElg = 0
										delete @tmpproductslist  where processorder = @j

									--  Option Eligibility Begin

									if @ProcessFlag = 0
										Insert into @tmpOptionsList(OptionsID)
										--Declare Csr_OptionsList cursor fast_forward for
											Select OptionsID from Options Where ProductsID = @ProductsID
									Else
										Insert into @tmpOptionsList(OptionsID)
										--Declare Csr_OptionsList cursor fast_forward for
											Select OptionsID from NextYearOptions Where ProductsID = @ProductsID

									Select @y = count(*) from @tmpOptionsList
									if @y > @z
										begin
											Set @x = 1 + @z
											While @x <= @y
												begin
													Select @OptionsID  = OptionsID from @tmpOptionsList where OptionProcessOrder = @x

													Set @SalaryEligible = 0
													Set @OptionDatesEligible = 0
													Set @OptionEligible = 0


													If @ProcessFlag = 0
														exec stp_CheckOptionEligible @OptionsID, @PersonsID, @EmployersID, 0, @OptionEligible OUTPUT
													Else
														exec stp_CheckNYOptionEligible @OptionsID, @PersonsID, @EmployersID, 1, @OptionEligible OUTPUT

													If @OptionEligible = 0 -- Option is not eligible due to location, zip.. return.
														goto NextOption	

													If @ProcessFlag = 0
														Set @ThisYear = 1
													Else
														Set @ThisYear = 0

													exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @OptionsID, @ThisYear, @SalaryEligible OUTPUT

													If @SalaryEligible = 0 -- option salary range not eligible, return
														goto NextOption	

													If @ProcessFlag = 0
														exec dbo.stp_GetEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, Null, @EffDate OUTPUT, @OptionsID
													Else
														exec dbo.stp_GetNextYearEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, Null, @EffDate OUTPUT, @OptionsID								

													exec stp_CheckOptionStartTerminationRangeEligable @EmployersID,@ProductsID,@OptionsID, @EffDate, @ThisYear, @OptionDatesEligible OUTPUT

													If @OptionDatesEligible = 0 -- option dates not eligible, return
														goto NextOption																					
													Else	-- eligibility conditions met.. return
														begin
															--select @ProductsID,@OptionsID
															goto TruncateTable
														end


											NextOption:
													Set @x = @x + 1
												end
											delete @tmpproductslist  where processorder = @j
											TruncateTable:
												set @z = @y
										end
									Else
										begin
											delete @tmpproductslist  where processorder = @j
										end
									-- Option Eligibility End	
									Set @j = @j + 1

								END
							goto finalprocess
						END

			error_handler:
				delete from @tmpproductslist
			finalprocess:
				if @ProcessFlag = 0 	-- CY
					BEGIN
						Insert into PersonProductEligibility(PersonsID,ProductsID,eeEventsID,RecordFlag,ProductName,eeProductTypeID,ProductOrder,DependentFlag,BeneficiaryFlag,TaxBasis, 
							DependentCheckflag,ProductLongName,TaxSelectionFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,ConfirmationPageFlag,
							Prorate,Result,IsEligible,RecordDateTime, SessionID)
						Select distinct @PersonsID,tmp.productsid,@EventsID,0,P.ProductName,P.eeProductTypeID,p.ProductOrder,P.DependentFlag,P.BeneficiaryFlag,P.TaxBasis, 
							P.DependentCheckflag,p.ProductLongName,p.TaxSelectionFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,p.ConfirmationPageFlag,
							p.Prorate,
							Case When (isnull(pc.PersonsCoverageID,0) = 0) 	Then Case 	When (isnull(apc.PersonsCoverageID,0) = 0) Then 0 
																						Else 1 End 
																			Else 1 End as Result,
							IsEligible = 1,@RightNow, @SessionID
							from @tmpproductslist tmp 
								INNER JOIN Products p ON tmp.ProductsID = p.ProductsID
								LEFT OUTER JOIN PersonCoverage pc ON p.ProductsID = pc.ProductsID and pc.PersonsID = @PersonsID and (pc.CoverageEndDate is NULL OR pc.CoverageEndDate > getdate())
								LEFT OUTER JOIN AppPersonCoverage apc ON p.ProductsID = apc.ProductsID and apc.PersonsID = @PersonsID and (apc.CoverageEndDate is NULL OR apc.CoverageEndDate > getdate())
	
						Insert into PersonProductEligibility(PersonsID,ProductsID,eeEventsID,RecordFlag,ProductName,eeProductTypeID,ProductOrder,DependentFlag,BeneficiaryFlag,TaxBasis, 
							DependentCheckflag,ProductLongName,TaxSelectionFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,ConfirmationPageFlag,
							Prorate,Result,IsEligible,RecordDateTime, SessionID)
						Select Distinct @PersonsID,P.ProductsID,@EventsID,0,P.ProductName,P.eeProductTypeID,p.ProductOrder,P.DependentFlag,p.BeneficiaryFlag,P.TaxBasis, 
							P.DependentCheckflag,p.ProductLongName,p.TaxSelectionFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,
							p.ConfirmationPageFlag,p.Prorate,
							Case When (isnull(pc.PersonsCoverageID,0) = 0) 	Then Case 	When (isnull(apc.PersonsCoverageID,0) = 0) Then 0 
																						Else 1 End 
																			Else 1 End as Result,
							IsEligible = 1,@RightNow, @SessionID
							From Products P	
								INNER JOIN Employers e on e.employersid = p.employersid 
								LEFT OUTER JOIN PersonCoverage pc ON p.ProductsID = pc.ProductsID and pc.PersonsID = @PersonsID and (pc.CoverageEndDate is NULL OR pc.CoverageEndDate > getdate())
								LEFT OUTER JOIN AppPersonCoverage apc ON p.ProductsID = apc.ProductsID and apc.PersonsID = @PersonsID and (apc.CoverageEndDate is NULL OR apc.CoverageEndDate > getdate())
							WHERE P.EmployersID = @EmployersID and 
							(
								(P.ProductView in (2,3) and p.eeProductTypeID in (12,13) and e.FlexCreditUsageFlag > 1 AND (getdate() between p.ProductPlanStartDate and p.ProductPlanEndDate)) 
								OR 
								(p.eeProductTypeID in(8) and (Select count(*) from EventsProductsConfig Where ProductsID = p.ProductsID 
															and eeEventsID = @EventsID) = 1)
							) 
					END
				Else If @ProcessFlag = 1 -- NY
					BEGIN
						Insert into PersonProductEligibility(PersonsID,ProductsID,eeEventsID,RecordFlag,ProductName,eeProductTypeID,ProductOrder,
															DependentFlag,BeneficiaryFlag,TaxBasis,DependentCheckflag,ProductLongName,TaxSelectionFlag,
															ProductCampusTypeFlag,BeneficiaryEmployeeFlag,ConfirmationPageFlag,Prorate,Result,
															IsEligible,RecordDateTime, SessionID)
						Select distinct @PersonsID,nyp.ProductsID,@EventsID,1,nyp.ProductName,nyp.eeProductTypeID,nyp.ProductOrder,nyp.DependentFlag,
										nyp.BeneficiaryFlag,nyp.TaxBasis,nyp.DependentCheckFlag,nyp.ProductLongName,nyp.TaxSelectionFlag,
										nyp.ProductCampusTypeFlag,nyp.BeneficiaryEmployeeFlag,nyp.ConfirmationPageFlag,nyp.Prorate,
										Case When (isnull(nypc.PersonsCoverageID,0) = 0) then 0 Else 1 End as Result,IsEligible = 1,@RightNow, @SessionID
						from NextYearProducts nyp 
								INNER JOIN @tmpproductslist tmp ON tmp.ProductsID = nyp.ProductsID
								INNER JOIN NextYearEventsProductsConfig epc ON tmp.ProductsID = epc.ProductsID and epc.eeEventsID = @EventsID
								LEFT OUTER JOIN NextYearPersonCoverage nypc ON nypc.ProductsID = nyp.ProductsID and nypc.PersonsID = @PersonsID and (nypc.CoverageEndDate is NULL OR nypc.CoverageEndDate > getdate())
						Where (nyp.ProductView in (2,3) AND (epc.ChangeAll = 1 OR epc.ToOptOut = 1 OR epc.FromOptOut = 1 OR epc.IncreaseOption <> 0
											OR epc.DecreaseOption <> 0 OR epc.IncreaseCoverage = 1 OR epc.DecreaseCoverage = 1))
							OR 	
							(nyp.ProductView in (1,2) and nyp.BeneficiaryFlag =1)
						
						Insert into PersonProductEligibility(PersonsID,ProductsID,eeEventsID,RecordFlag,ProductName,eeProductTypeID,ProductOrder,
															DependentFlag,BeneficiaryFlag,TaxBasis,DependentCheckflag,ProductLongName,TaxSelectionFlag,
															ProductCampusTypeFlag,BeneficiaryEmployeeFlag,ConfirmationPageFlag,Prorate,Result,
															IsEligible,RecordDateTime, SessionID)
						Select distinct @PersonsID,nyp.ProductsID,@EventsID,1,nyp.ProductName,nyp.eeProductTypeID,nyp.ProductOrder,nyp.DependentFlag,
										nyp.BeneficiaryFlag,nyp.TaxBasis,nyp.DependentCheckFlag,nyp.ProductLongName,nyp.TaxSelectionFlag,
										nyp.ProductCampusTypeFlag,nyp.BeneficiaryEmployeeFlag,nyp.ConfirmationPageFlag,nyp.Prorate,
										Case When (isnull(nypc.PersonsCoverageID,0) = 0) then 0 Else 1 End as Result,IsEligible = 1,@RightNow, @SessionID
						from NextYearProducts nyp 
							INNER JOIN Employers e  ON nyp.EmployersID = e.EmployersID 
							LEFT OUTER JOIN NextYearPersonCoverage nypc ON nypc.ProductsID = nyp.ProductsID and nypc.PersonsID = @PersonsID and (nypc.CoverageEndDate is NULL OR nypc.CoverageEndDate > getdate())
						Where nyp.EmployersID = @EmployersID and 
							((eeProductTypeID in (8) and 
								(Select count(*) from NextYearEventsProductsConfig Where ProductsID = nyp.ProductsID 
											and eeEventsID = @EventsID) = 1) OR (eeProductTypeID in (12,13) and e.FlexCreditUsageFlag > 1 and nyp.ProductView in(2,3)))
					END
									
		END
	Else
		BEGIN

			Declare @tmpProducts Table (ProductsID int)
			insert into @tmpProducts (ProductsID)
				(Select ProductsID from personproducteligibility where PersonsID = @PersonsID and RecordFlag = @ProcessFlag and eeEventsID = @EventsID and SessionID = @SessionID 
				and datediff(minute,RecordDateTime,@RightNow) <= 20)
			
			if @ProcessFlag = 0
				Update ppe
					Set RecordDateTime = @RightNow,
						Result = Case When (isnull(pc.PersonsCoverageID,0) = 0) 	Then Case 	When (isnull(apc.PersonsCoverageID,0) = 0) Then 0 
									Else 1 End Else 1 End
				from PersonProductEligibility ppe
					INNER JOIN @tmpProducts t on ppe.ProductsID = t.ProductsID
					LEFT OUTER JOIN PersonCoverage pc ON ppe.ProductsID = pc.ProductsID and ppe.PersonsID = pc.PersonsID and (pc.CoverageEndDate is NULL OR pc.CoverageEndDate > getdate())
					LEFT OUTER JOIN AppPersonCoverage apc ON ppe.ProductsID = apc.ProductsID and ppe.PersonsID = apc.PersonsID and (apc.CoverageEndDate is NULL OR apc.CoverageEndDate > getdate())
				Where ppe.PersonsID = @PersonsID and ppe.RecordFlag = @ProcessFlag and ppe.eeEventsID = @EventsID /*and ppe.ProductsID = @ProductsID*/ and ppe.SessionID = @SessionID and 
				datediff(minute,RecordDateTime,@RightNow) <= 20	
			Else if @ProcessFlag = 1
				Update ppe
					Set RecordDateTime = @RightNow,
						Result = Case When (isnull(nypc.PersonsCoverageID,0) = 0) then 0 Else 1 End
				from PersonProductEligibility ppe
					INNER JOIN @tmpProducts t on ppe.ProductsID = t.ProductsID
					LEFT OUTER JOIN NextYearPersonCoverage nypc ON nypc.ProductsID = ppe.ProductsID and nypc.PersonsID = ppe.PersonsID and (nypc.CoverageEndDate is NULL OR nypc.CoverageEndDate > getdate())
				Where ppe.PersonsID = @PersonsID and ppe.RecordFlag = @ProcessFlag and ppe.eeEventsID = @EventsID /*and ppe.ProductsID = @ProductsID*/ and ppe.SessionID = @SessionID and
					datediff(minute,RecordDateTime,@RightNow) <= 20	
			
		END	
	Select * from PersonProductEligibility where PersonsID = @PersonsID and RecordFlag = @ProcessFlag and eeEventsID = @EventsID and SessionID = @SessionID 
		and datediff(minute,RecordDateTime,@RightNow) <= 20 order by ProductOrder
	
END






