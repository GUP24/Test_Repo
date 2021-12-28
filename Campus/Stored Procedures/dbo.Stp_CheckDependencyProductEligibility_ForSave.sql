SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Stp_CheckDependencyProductEligibility_ForSave
CAMPUS VERSION: 5.6
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

CREATE Procedure stage.Stp_CheckDependencyProductEligibility_ForSave
(
@EmployersID int, @SelPersonsID int, @SelProductsID int, @SelOptionsID int, @SelCovLevelID int, @SelVolume Decimal(18,2), @EventDate smalldatetime, 
@EventID int, @defAppVolume Decimal(18,2), @intNextYearFlag int, @DepProductFlag int output, @NewAppVolume Decimal(18,2) output, @DepEOIFlag int output
)
as

/*-- Test Code
Declare @EmployersID int, @SelPersonsID int, @SelProductsID int, @SelOptionsID int, @SelCovLevelID int, @SelVolume Decimal(18,2), @EventDate smalldatetime, 
@EventID int, @defAppVolume Decimal(18,2), @intNextYearFlag int, @DepProductFlag int, @NewAppVolume Decimal(18,2), @DepEOIFlag int 

Select 	@EmployersID =, 
	@SelPersonsID =, 
	@SelProductsID =,
	@SelOptionsID =,
	@SelCovLevelID =,
	@SelVolume =,
	@EventDate =, 
	@EventID =,
	@defAppVolume =, 
	@intNextYearFlag =
*/


Declare @DProductsID int
Declare @DOptionsID int
Declare @DPercentage int
Declare @EffDate smalldatetime
Declare @DependencyType int
Declare @PCID int
Declare @PEventID int
Declare @PAppFlagID int
Declare @POptionsID  int
Declare @PCOveLevelID int
Declare @PVolume Decimal(18,2)
Declare @RVolume Decimal(18,2)
Declare @P1Volume Decimal(18,2)
Declare @R1Volume Decimal(18,2)
Declare @SalaryMultiple Decimal(18,2)
Declare @FlatAmount Decimal(18,2)
Declare @SelProdType int
Set nocount on
/*
@DepProductFlag
0 -- no dependency
1 -- insert new dependency record
2 -- insert as Pending Dependency EOI
3 -- insert as regular EOI
*/

set @DepEOIFlag = 0

If @intNextYearFlag = 0 -- CY
Begin
	Select 	@DependencyType = DependencyProductFlag 
	from 	Options 
	where 	Employersid = @EmployersID 
		and Productsid = @SelProductsID 
		and Optionsid = @SelOptionsID

	If @DependencyType = 0 or @DependencyType = 2 
		begin
			set @DepProductFlag = 0 --No Dependency EOI
		end
	Else If @DependencyType = 1 -- Option Dependency
		begin
			SELECT 	@DProductsID = DependencyProducts.DependencyProductID, 
				@DOptionsID = DependencyProducts.DependencyOptionsID, 
				@DPercentage = DependencyProducts.DependencyPercentage,
				@SelProdType = Products.eeProductTypeID
			FROM 	DependencyProducts 
				INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID 
				INNER JOIN Options ON DependencyProducts.DependencyOptionsID = Options.OptionsID 
			WHERE 	DependencyProducts.PrimaryProductID = @SelProductsID
				AND DependencyProducts.PrimaryOptionsID = @SelOptionsID
				AND DependencyProducts.EmployersID = @EmployersID

			If @DProductsID IS NOT NULL AND @DProductsID > 0
				Begin
					--Select 'PersonsID =', @SelPersonsID,' and ProductsID =', @DProductsID,' and OptionsID =', @DOptionsID
					If @SelProdType in (3,4,5)
						Begin
							If Exists (Select * from PersonCoverage Where PersonsID = @SelPersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
								OR Exists (Select * from AppPersonCoverage Where PersonsID = @SelPersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
								Begin
									--select 'A'
									set @DepProductFlag = 0
								End
							Else if Exists (Select * from PendingPersCoverage Where PersonsID = @SelPersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
								Begin
									--select 'B'
									set @DepProductFlag = 2
								End
							Else
								Begin
									--select 'C'
									set @DepProductFlag = 3
								End
						End
					Else
						set @DepProductFlag = 0 --No Dependency EOI
				End
			Else
				set @DepProductFlag = 0 --No Dependency EOI
		end
	Else if @DependencyType = 3 -- Vol Dependency
		begin
			SELECT 	@DProductsID = DependencyProducts.DependencyProductID, 
				@DPercentage = DependencyProducts.DependencyPercentage,
				@SelProdType = Products.eeProductTypeID
			FROM 	DependencyProducts 
				INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID 
			WHERE 	DependencyProducts.PrimaryProductID = @SelProductsID
				AND DependencyProducts.EmployersID = @EmployersID

			If @DProductsID IS NOT NULL AND @DProductsID > 0
				Begin
					exec dbo.stp_GetEffectiveDate @SelPersonsID, @EmployersID, @SelProductsID, @EventID, @EventDate, NULL, @EffDate output, @SelOptionsID
		
					Create Table #temp3 (PersonsCoverageID int, Volume decimal(18,2), SaveOrder int )
		
					Insert into #temp3 
						Select PersonsCoverageID, Volume , -1 
						FROM PersonCoverage 
						where personsid = @SelPersonsID 
							and productsid = @DProductsID 
							and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate))
		
					Insert into #temp3 
						SELECT PersonsCoverageID, Volume, SaveOrder 
						FROM AppPersonCoverage 
						where personsid = @SelPersonsID 
							and productsid = @DProductsID  
							and datediff(day,@EffDate, coverageChangeDate) <1 and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate)) 
						order by saveorder Desc
					--Select * from #Temp3	
		
					Select top 1 @PCID = PersonsCoverageID, @P1Volume = Volume
					from #Temp3 
					order by saveOrder Desc
		
					Set @R1Volume  = (@DPercentage * @P1Volume)/100
		
					if @PCID > 0 -- Approved election
						Begin
							if @defAppVolume > @R1Volume 
								Begin 
									Select @SalaryMultiple = SalaryMultiple, @FlatAmount = FlatAmount From Options Where OptionsID = @SelOptionsID
									If @SalaryMultiple > 0
										set @NewAppVolume = Convert(int, (@R1Volume/@SalaryMultiple)) * @SalaryMultiple -- Adjusting the Approved to Volume to nearest increment below EOI
									Else
										set @NewAppVolume = @R1Volume
		
									If @SelVolume = @defAppVolume
										set @DepProductFlag=2
									Else
										set @DepProductFlag = 1
								end
							Else -- defApproved is <= %vol of parent
								Begin
									set @NewAppVolume = @defAppVolume
									set @DepProductFlag = 0 
									If @SelVolume > @R1Volume 
										begin
											set @DepEOIFlag = 1
										end
								End
						End
					else -- No Approved, Pend the current election for EOI
						Begin
							set @DepProductFlag = 3 
						End
		
					drop table #temp3
				End -- end of @DProductsID > 0
			Else
				 set @DepProductFlag = 0
		end -- end of vol dependency
End -- end of CY
Else --@intNextYearFlag = 1 -- NY
Begin
	Select 	@DependencyType = DependencyProductFlag 
	from 	NextYearOptions 
	where 	Employersid = @EmployersID 
		and Productsid = @SelProductsID 
		and Optionsid = @SelOptionsID

	If @DependencyType = 0 or @DependencyType = 2 --No Dependency EOI
		begin
			set @DepProductFlag = 0
		end
	Else If @DependencyType = 1 -- Option Dependency
		begin
			SELECT @DProductsID = NextYearDependencyProducts.DependencyProductID, 
				@DOptionsID = NextYearDependencyProducts.DependencyOptionsID, 
				@DPercentage = NextYearDependencyProducts.DependencyPercentage,
				@SelProdType = NextYearProducts.eeProductTypeID
			FROM 	NextYearDependencyProducts 
				INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID 
				INNER JOIN NextYearOptions ON NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID 
			WHERE 	NextYearDependencyProducts.PrimaryProductID = @SelProductsID
				AND NextYearDependencyProducts.PrimaryOptionsID = @SelOptionsID
				AND NextYearDependencyProducts.EmployersID = @EmployersID

			If @DProductsID IS NOT NULL AND @DProductsID > 0
				Begin
					If @SelProdType in (3,4,5)
						Begin 
							If Exists (Select * from NextYearPersonCoverage Where PersonsID = @SelPersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
								Begin
									set @DepProductFlag = 0
								End
							Else if Exists (Select * from NextYearPendingPersCoverage Where PersonsID = @SelPersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
								Begin
									set @DepProductFlag = 2
								End
							Else
								Begin
									set @DepProductFlag = 3
								End
						End
					Else
						set @DepProductFlag = 0 --No Dependency EOI
				End
			Else
				set @DepProductFlag = 0 --No Dependency EOI	

		end
	Else if @DependencyType = 3 -- Vol Dependency
		begin
			SELECT 	@DProductsID = NextYearDependencyProducts.DependencyProductID, 
				@DPercentage = NextYearDependencyProducts.DependencyPercentage,
				@SelProdType = NextYearProducts.eeProductTypeID
			FROM 	NextYearDependencyProducts 
				INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID 
			WHERE 	NextYearDependencyProducts.PrimaryProductID = @SelProductsID
				AND NextYearDependencyProducts.EmployersID = @EmployersID

			If @DProductsID IS NOT NULL AND @DProductsID > 0
				Begin
					exec dbo.stp_GetEffectiveDate @SelPersonsID, @EmployersID, @SelProductsID, @EventID, @EventDate, NULL, @EffDate output, @SelOptionsID
		
					Select @PCID = PersonsCoverageID, @P1Volume = Volume
					FROM NextYearPersonCoverage 
					where personsid = @SelPersonsID 
						and productsid = @DProductsID 
						and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate))
		
					Set @R1Volume  = (@DPercentage * @P1Volume)/100
		
					if @PCID > 0 -- Approved election
						Begin
							if @defAppVolume > @R1Volume 
								Begin 
									Select @SalaryMultiple = SalaryMultiple, @FlatAmount = FlatAmount From NextYearOptions Where OptionsID = @SelOptionsID
									If @SalaryMultiple > 0
										set @NewAppVolume = Convert(int, (@R1Volume/@SalaryMultiple)) * @SalaryMultiple -- Adjusting the Approved to Volume to nearest increment below EOI
									Else
										set @NewAppVolume = @R1Volume
		
									If @SelVolume = @defAppVolume
										set @DepProductFlag=2
									Else
										set @DepProductFlag = 1
								end
							Else -- defApproved is <= %vol of parent
								Begin
									set @NewAppVolume = @defAppVolume
									set @DepProductFlag = 0 
									If @SelVolume > @R1Volume 
										begin
											set @DepEOIFlag = 1
										end
								End
						End
					else -- No Approved, Pend the current election for EOI
						Begin
							set @DepProductFlag = 3 
						End
				End
			Else
				 set @DepProductFlag = 0
	end -- end vol dependency
End -- end of NY



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO