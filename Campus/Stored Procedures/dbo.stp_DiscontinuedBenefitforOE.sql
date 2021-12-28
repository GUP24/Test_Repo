if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_DiscontinuedBenefitforOE]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_DiscontinuedBenefitforOE]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
FOR:		DiscontinuedBenefitforOE
CAMPUS VERSION: 4.5
DATE CREATED:	01/01/2000
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will provide a list of all product not eligible for person in next year
		based on class.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	Sdarisipudi	Procedure Encrypted
02/11/03	Pradeep		Include logic for Option and product Eligibility based on Location, Salary and Others
10/15/03	sdarisipudi	fixed for the issue #5131; Show only CY eligible and NY not eligible products/options
9/14/2004	yogesh		if product is added with all benefits do not reevaluate eligibility for the option
9/15/2004	yogesh		Admin should not see the benefits that were available during AE in this list after AE is over, TD#1586
********************************************************************************/
CREATE PROCEDURE dbo.stp_DiscontinuedBenefitforOE (
	@PersonsID int, 
	@EmployerID int
)
AS

Declare @blnProdElg TINYINT, @intProductsID INT, @cntOE INT, @Eventdate SMALLDATETIME, @dtMaxEndDate SMALLDATETIME, @ClassID INT,
	@intELID INT, @OEProdElig INT, @intOptionsID INT, @OptionEligible INT, @IsEligable INT, @cnt1 INT, @Cnt123 INT
Select @ClassID = eeClassID , @intELID = EmployersLocationID from persons where PersonsID = @PersonsID and EmployersID = @EmployerID

Set @Eventdate = getdate()
Create table #Temp1 (ProductName varchar(100), OptionName varchar(100), ProductsID INT, OptionsID INT)

Declare curProd cursor for 
	Select Distinct ProductsID from ClassesOptions where eeClassID = @ClassID and EmployersID = @EmployerID
Open curProd
Fetch next from curProd into @intProductsID
while @@fetch_Status =0
Begin
--	Select 'A'
	exec stp_ProductEligible @PersonsID, @EmployerID, @intProductsID, 29, @Eventdate, 2, @blnProdElg OUTPUT 
--	Select 'B', '@intProductsID', @intProductsID, '@blnProdElg', @blnProdElg
	if @blnProdElg = 1 --(Product is eligible in current year)
	Begin
		-- Products Avalilable during OE open period
		Select @cntOE = count(*) from OEScheduleProducts where OESchedulesID in 
			(Select OESchedulesID from OESchedules where eeClassID = @ClassID and EmployersID = @EmployerID 
			and EmployersLocationID = @intELID and datediff(day,Begindate,getdate())>= 0 and datediff(day,EndDate,getdate()) <= 0) 
		and ProductsID = @intProductsID and EmployersID = @EmployerID

		if @cntOE = 0
		Begin
--			Select 'B1'
			Select @dtMaxEndDate = max(Enddate) from OESchedules where eeClassID = @ClassID and EmployersLocationID = @intELID and 
					EmployersID = @EmployerID and datediff(day,EndDate,getdate())>0
--			select '@dtMaxEndDate', @dtMaxEndDate
			if (Select count(*) from EventTracker where PersonsID = @PersonsID and eeEventsID = 2 and StatusFlag <> 0) > 0 OR 
				@dtMaxEndDate IS NOT NULL
			Begin
--				Select 'B2'
				if @dtMaxEndDate is not null
				Begin
--					Select 'B3'
					Select @cntOE = count(*) from OEScheduleProducts where OESchedulesID in 
						(Select OESchedulesID from OESchedules where eeClassID = @ClassID and EmployersLocationID = @intELID and 
						EmployersID = @EmployerID and datediff(day,@dtMaxEndDate,enddate)=0) 
					and ProductsID = @intProductsID and EmployersID = @EmployerID
					If @cntOE = 0
					Begin
--						Select 'c'
						if (Select count(*) from Persons p inner join employersEvents ee on ee.EmployersID = p.employersID 
							where p.personsid = @PersonsID and ee.eeEventsID = 1 and 
							datediff(day , hiredate, getdate()) < (ee.graceperiod + 1) ) > 0			
						Begin
							Set @OEProdElig  = 1 -- True
						End
						Else
						Begin
							Set @OEProdElig  = 0 -- False
						End
					End
					Else
					Begin
						Set @OEProdElig = 1 -- True
					End
				End
			End
			Else --no event is open and/or product not eligible for next year
			Begin
--				Select 'cc'
				Set @OEProdElig = 0
			End

		End
		Else
		Begin
			Set @OEProdElig = 1 -- True
		End

		if @OEProdElig = 1 -- CY product is Eligible, Check NY product and option level
		Begin
--			select 'peli'
			Select @Cnt123 = count(*) from NextYearClassesOptions where eeClassID = @ClassID and EmployersID = @EmployerID 
				and ProductsID = @intProductsID
			if @Cnt123 > 0 -- Product is eligible in Next year due to Classes
				Begin
--				Select 'E'
				exec stp_ProductEligible @PersonsID, @EmployerID, @intProductsID, 2, @Eventdate, 1, @blnProdElg OUTPUT 
				if @blnProdElg = 1 -- Product is eligible in Next year due to Sal, Avialability Month and others
					Begin
					Declare curOpt cursor for
						Select 	Distinct C.OptionsID 
						from 	ClassesOptions C 
							inner join options O on C.EmployersID = O.EmployersID and C.ProductsID = O.ProductsID  
							and C.OptionsID = O.OptionsID 
						where 	C.EmployersID = @EmployerID and C.ProductsID = @intProductsID and O.OptoutFlag = 0 
							and C.eeClassID = @ClassID -- SD, 10/15/2003
					Open curOpt
					Fetch next from curOpt into @intOptionsID		
					while @@fetch_status = 0
						Begin
						--Select '1', 'Options', @intOptionsID
						exec stp_CheckOptionEligible @intOptionsID , @PersonsID , @EmployerID , 0, @OptionEligible OUTPUT
						exec stp_CheckOptionSalaryRangeEligable  @EmployerID, @PersonsID, @intProductsID, @intOptionsID, 1, @IsEligable output
						if @OptionEligible = 1 and @IsEligable = 1-- Option is eligible
							Begin
							Select @cnt1 = count(*) from NextYearClassesOptions where employersid = @EmployerID
								and ProductsID = @intProductsID and OptionsID = @intOptionsID
							exec stp_CheckNYOptionEligible @intOptionsID , @PersonsID , @EmployerID , 
								1, @OptionEligible OUTPUT -- SD, changed to NY option Eligibility
							exec stp_CheckOptionSalaryRangeEligable  @EmployerID, @PersonsID, @intProductsID, 
								@intOptionsID, 0, @IsEligable output
							if not(@OptionEligible = 1 and @IsEligable = 1 and @cnt1 > 0)
								Begin
								insert into #temp1 Select Products.ProductName , Options.OptionName, 
								Products.ProductsID, Options.OptionsID from Products inner join Options
								on Options.ProductsID = Products.ProductsID and Options.EmployersID =
								Products.EmployersID and Options.OptionsID = @intOptionsID and
								Options.ProductsID = @intProductsID and Options.EmployersID = @employerID	and 
								products.productname not in (select productname from #temp1 where 
									productname = products.productname and optionname = 'All Benefits')													
								End
							End
						Fetch next from curOpt into @intOptionsID			
						End
					close curOpt
					deallocate curOpt
					End
				Else
					Begin 
					-- Old process displayed each option for the product
					/*
					Declare curOpt cursor for
						Select Distinct C.OptionsID from ClassesOptions C inner join options O 
							on C.EmployersID = O.EmployersID and C.ProductsID = O.ProductsID 
							and C.OptionsID = O.OptionsID where C.EmployersID = @EmployerID 
							and C.ProductsID = @intProductsID and O.OptoutFlag = 0
					Open curOpt
					Fetch next from curOpt into @intOptionsID		
					while @@fetch_status = 0
						Begin
						--Select '2', 'Options', @intOptionsID
						exec stp_CheckOptionEligible @intOptionsID , @PersonsID , @EmployerID , 
							0, @OptionEligible OUTPUT
						exec stp_CheckOptionSalaryRangeEligable  @EmployerID, @PersonsID, @intProductsID, 
							@intOptionsID, 1, @IsEligable output
						if @OptionEligible = 1 and @IsEligable = 1-- Option is eligible
							Begin
							insert into #temp1 Select Products.ProductName , Options.OptionName, 
							Products.ProductsID, Options.OptionsID from Products inner join Options
							on Options.ProductsID = Products.ProductsID and Options.EmployersID =
							Products.EmployersID and Options.OptionsID = @intOptionsID and
							Options.ProductsID = @intProductsID and Options.EmployersID = @employerID								
							End
						Fetch next from curOpt into @intOptionsID			
						End
					close curOpt
					deallocate curOpt
					*/
					-- New Process displayes just Product Name
					insert into #temp1 
						Select 	Products.ProductName , "All Benefits", Products.ProductsID, 0
						from 	Products 
						Where 	Products.ProductsID = @intProductsID and Products.EmployersID = @employerID
					End
				End
		End
		Else -- @blnProdElg = 0
		begin
--			select 'p not eli'
			insert into #temp1 
				Select Products.ProductName , "All Benefits", Products.ProductsID, 0
				from Products 
				Where Products.ProductsID = @intProductsID and Products.EmployersID = @employerID
		end
	End --cy prod eligible

	Fetch next from curProd into @intProductsID
End

Close curProd
Deallocate curProd

Select * from #Temp1
Drop Table #Temp1

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
