if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_NewBenefitAvialable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_NewBenefitAvialable]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		NewBenefitAvialable
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	Subhash		Procedure Encrypted
10/15/03	sdarisipudi	fixed for the issue #5131; Show only CY eligible and NY not eligible products/options
********************************************************************************/
CREATE PROCEDURE dbo.stp_NewBenefitAvialable (
 @EmployerID int,
 @PersonsID int
)
WITH ENCRYPTION
AS

Declare @blnProdElg TINYINT, @intProductsID INT, @cntOE INT, @Eventdate SMALLDATETIME, @dtMaxEndDate SMALLDATETIME, @ClassID INT,
	@intELID INT, @OEProdElig INT, @intOptionsID INT, @OptionEligible INT, @IsEligable INT, @cnt1 INT, @Cnt123 INT
Select @ClassID = eeClassID , @intELID = EmployersLocationID from persons where PersonsID = @PersonsID and EmployersID = @EmployerID
Set @Eventdate = getdate()
Create table #Temp1 (ProductName varchar(100), OptionName varchar(100), ProductsID INT, OptionsID INT)
Declare curProd cursor for 
	Select Distinct ProductsID from NextYearClassesOptions where eeClassID = @ClassID and EmployersID = @EmployerID
Open curProd
Fetch next from curProd into @intProductsID
While @@Fetch_Status = 0
Begin
	Select @cntOE = count(*) from OEScheduleProducts where OESchedulesID in 
		(Select OESchedulesID from OESchedules where eeClassID = @ClassID and EmployersID = @EmployerID 
		and EmployersLocationID = @intELID and datediff(day,Begindate,getdate())>= 0 
		and datediff(day,EndDate,getdate()) <= 0) and ProductsID = @intProductsID and EmployersID = @EmployerID
	if @cntOE = 0
	Begin
		if (Select count(*) from EventTracker where PersonsID = @PersonsID and eeEventsID = 2 and StatusFlag <> 0) > 0
		Begin
			Select @dtMaxEndDate = max(Enddate) from OESchedules where eeClassID = @ClassID and EmployersLocationID = @intELID and 
				EmployersID = @EmployerID and datediff(day,EndDate,getdate())>0
			if @dtMaxEndDate is not null
			Begin
				Set @cntOE = 0
				Select @cntOE = count(*) from OEScheduleProducts where OESchedulesID in 
				(Select OESchedulesID from OESchedules where eeClassID = @ClassID and EmployersLocationID = @intELID and 
				EmployersID = @EmployerID and datediff(day,@dtMaxEndDate,enddate)=0) 
				and ProductsID = @intProductsID and EmployersID = @EmployerID
				If @cntOE = 0
				Begin
					if (Select count(*) from Persons p inner join employersEvents ee on ee.EmployersID = p.employersID 
					where p.personsid = @PersonsID and ee.eeEventsID = 1 and 
					datediff(day , hiredate, getdate()) < (ee.graceperiod + 1) ) > 0			
					Begin
						Select @dtMaxEndDate = max(Enddate) from OESchedules where eeClassID = @ClassID 
						and EmployersLocationID = @intELID and EmployersID = @EmployerID and 
						datediff(day,EndDate,getdate())>0
						if @dtMaxEndDate is not null
						Begin
							Set @cntOE = 0
							Select @cntOE = count(*) from OEScheduleProducts where OESchedulesID in 
								(Select OESchedulesID from OESchedules where eeClassID = @ClassID and 
								EmployersLocationID = @intELID and EmployersID = @EmployerID and 
								datediff(day,@dtMaxEndDate,enddate)=0) and ProductsID = @intProductsID 
								and EmployersID = @EmployerID
							If @cntOE = 0
								Set @OEProdElig  = 0 -- False
							else
								Set @OEProdElig  = 1 -- True
						End	
					End
				End
				Else
					Begin
					Set @OEProdElig = 1 -- True
					End
			End
		End
	End
	Else -- Product configured for AE
	Begin
		Set @OEProdElig = 1 -- True
	End

	if @OEProdElig = 1 -- Check Eligibilities for Next Year
	Begin
		-- Check Product Eligibility in Next Year
		--Select 'ProductsID', @intProductsID
		exec stp_ProductEligible @PersonsID, @EmployerID, @intProductsID, 2, @Eventdate, 1, @blnProdElg OUTPUT 
		if @blnProdElg = 1 
		Begin 
			--Check Product Eligibility in current Year
			Select @Cnt123 = count(*) from ClassesOptions where eeClassID = @ClassID and EmployersID = @EmployerID 
				and ProductsID = @intProductsID
			exec stp_ProductEligible @PersonsID, @EmployerID, @intProductsID, 29, @Eventdate, 2, @blnProdElg OUTPUT 
			if @Cnt123 > 0 and @blnProdElg = 1 -- Product is eligible in current year
			Begin
				Declare curOpt cursor for
					Select 	Distinct C.OptionsID 
					from 	NextYearClassesOptions C 
						inner join NextYearoptions O on C.EmployersID = O.EmployersID 
						and C.ProductsID = O.ProductsID and C.OptionsID = O.OptionsID and C.eeClassID = @ClassID
					where 	C.EmployersID = @EmployerID 
						and C.ProductsID = @intProductsID and O.OptoutFlag = 0
				Open curOpt
				Fetch next from curOpt into @intOptionsID		
				while @@fetch_status = 0
				Begin
					Select 	@cnt1 = count(*) 
					from 	ClassesOptions 
					where 	employersid = @EmployerID and ProductsID = @intProductsID 
						and OptionsID = @intOptionsID and eeClassID = @ClassID

					exec stp_CheckOptionEligible @intOptionsID , @PersonsID , @EmployerID , 0, @OptionEligible OUTPUT
					exec stp_CheckOptionSalaryRangeEligable @EmployerID, @PersonsID, @intProductsID, @intOptionsID, 1, @IsEligable output

					if Not(@OptionEligible = 1 and @IsEligable = 1 and @cnt1 > 0) -- Option is Not eligible in current Year
					Begin
						exec stp_CheckNYOptionEligible @intOptionsID , @PersonsID , @EmployerID , 1, @OptionEligible OUTPUT
						exec stp_CheckOptionSalaryRangeEligable  @EmployerID, @PersonsID, @intProductsID, @intOptionsID, 0, @IsEligable output
						if @OptionEligible = 1 and @IsEligable = 1 -- Option is eligible in Next year
						Begin
							insert into #temp1 Select NYP.ProductName , NYO.OptionName, NYP.ProductsID, NYO.OptionsID 
							from NextYearProducts NYP inner join NextYearOptions NYO on NYO.ProductsID = NYP.ProductsID and NYO.EmployersID = NYP.EmployersID 
							and NYO.OptionsID = @intOptionsID and NYO.ProductsID = @intProductsID and NYO.EmployersID = @employerID	
						End
					End
					Fetch next from curOpt into @intOptionsID
				End
				Close curOpt
				Deallocate curOpt	
			End
			Else -- Product Not Eligible in CY 
			Begin
				-- Old Code: Product Not Eligible in CY so Product is new in NY:- check NY eligibilities for each option
				/*
				Declare curOpt cursor for
					Select	 Distinct C.OptionsID 
					from 	NextYearClassesOptions C 
						inner join NextYearoptions O on C.EmployersID = O.EmployersID 
						and C.ProductsID = O.ProductsID and C.OptionsID = O.OptionsID and C.eeClassID = @ClassID
					where 	C.EmployersID = @EmployerID 
						and C.ProductsID = @intProductsID and O.OptoutFlag = 0
				Open curOpt
				Fetch next from curOpt into @intOptionsID		
				while @@fetch_status = 0
				Begin
					exec stp_CheckNYOptionEligible @intOptionsID , @PersonsID , @EmployerID , 1, @OptionEligible OUTPUT
					exec stp_CheckOptionSalaryRangeEligable  @EmployerID, @PersonsID, @intProductsID, @intOptionsID, 0, @IsEligable output
					if @OptionEligible = 1 and @IsEligable = 1 -- Option is eligible in Next year
					Begin
						insert into #temp1 Select NYP.ProductName , NYO.OptionName, NYP.ProductsID, NYO.OptionsID 
						from NextYearProducts NYP inner join NextYearOptions NYO on NYO.ProductsID = NYP.ProductsID and NYO.EmployersID = NYP.EmployersID 
						and NYO.OptionsID = @intOptionsID and NYO.ProductsID = @intProductsID and NYO.EmployersID = @employerID	
					End
					Fetch next from curOpt into @intOptionsID
				End
				Close curOpt
				Deallocate curOpt	
				*/
				-- New Code: Product is New in NY, display product name
				insert into #Temp1 
					Select 	NextYearProducts.ProductName , "All Benefits", NextYearProducts.ProductsID, 0
					from 	NextYearProducts 
					Where 	NextYearProducts.ProductsID = @intProductsID and NextYearProducts.EmployersID = @employerID
			End
		End
	End
	Fetch next from curProd into @intProductsID
End
Close curProd
Deallocate curProd

Select * from #Temp1
Drop Table #Temp1


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_NewBenefitAvialable]  TO [eeCampus]
GO

