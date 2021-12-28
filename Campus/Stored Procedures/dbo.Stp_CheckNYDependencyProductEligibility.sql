SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		For Volume, Option and Coverage Level dependency check in Next Year
CAMPUS VERSION: 4.5
DATE CREATED:	Pradeep
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will validate the dependecy logic defined in NextYearDependencyproduct table
		for Person and Product.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
06/24/02	PK		Change the Logic for Calculate effdate.
01/09/03	Pradeep		Change Float to decimal
4/28/2009	Subhash		Option Dependency rewrite for Multiple products/options Release 9.05
********************************************************************************/
CREATE Procedure stage.Stp_CheckNYDependencyProductEligibility
(
@EmployersID int,@SelPersonsID int ,@SelProductsID int  , @SelOptionsID int , 
@SelCovLevelID int, @SelVolume Decimal(18,2) , @EventID int, @bDepProductFlag int output
)
as

Declare @DepProdFlag int
Declare @DProductsID int
Declare @DOptionsID int
Declare @DPercentage Decimal(18,4)
Declare @DProductName varchar(100)
Declare @DOptionsName varchar(100)
Declare @EffDate smalldatetime
Declare @HireDate smalldatetime
Declare @Count1 int
Declare @MaxDate smalldatetime
Declare @PCID int
Declare @PEventID int
Declare @PAppFlagID int
Declare @POptionsID  int
Declare @PCOveLevelID int
Declare @PVolume Decimal(18,2)
Declare @RVolume Decimal(18,2)
Declare @NHEffDate smalldatetime
Declare @ClassID int
Declare @IntDays int

Declare @tblDependencyProductOptions table(ProductsID int, OptionsID int, ProcessProductFlag int)
Declare @tblDependencyCoverageOptions table(OptionsID int)
Declare @DPcount int
Declare @DCovCount int
Declare @i int
set @i =0



Set nocount on
Set @bDepProductFlag = 1

Select @HireDate = HireDate from Persons where PersonsID = @SelPersonsID
-- ************************************Calculate Coverage Effective Date
exec dbo.stp_GetEffectiveDate 	@SelPersonsID ,	@EmployersID, @SelProductsID, 1, @HireDate, NULL, @NHEffDate OUTPUT, @SelOptionsID

Select @EffDate = ProductPlanStartDate from NextYearProducts where ProductsID = @SelProductsID

if dateDiff(day, @EffDate, @NHEffDate) > 0 
	set @EffDate = @NHEffDate
else
	set @EffDate = @EffDate
-- ******************** End Coverage Effective Date

Select @DepProdFlag = DependencyProductFlag from NextYearoptions where employersid = @EmployersID   and productsid = @SelProductsID and optionsid = @SelOptionsID
--select 'PF',@DepProdFlag, 'EffDate', @EffDate
if @DepProdFlag = 0 -- No Dependency Eligibility
	Begin
		Set @bDepProductFlag = 1
	End
else if @DepProdFlag = 1  -- OptionDependency Eligibility
	Begin
		Insert into @tblDependencyProductOptions
		SELECT NextYearDependencyProducts.DependencyProductID,  NextYearDependencyProducts.DependencyOptionsID, 0
		FROM NextYearDependencyProducts 
		INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID 
		LEFT OUTER JOIN NextYearOptions ON NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID 
		WHERE (NextYearDependencyProducts.PrimaryProductID = @SelProductsID) 
			AND (NextYearDependencyProducts.PrimaryOptionsID = @SelOptionsID) 
			AND  (NextYearDependencyProducts.EmployersID = @EmployersID)
		Order by NextYearDependencyProducts.DependencyProductID

		select @DPcount = count(*) from @tblDependencyProductOptions
		if  (@DPcount > 0)
		begin
			While (@i <= @DPcount)
			begin
				if not exists(select * from @tblDependencyProductOptions where ProcessProductFlag= 0)
					break

				select top 1 @DProductsID = ProductsID from @tblDependencyProductOptions where ProcessProductFlag= 0

				insert into @tblDependencyCoverageOptions
				select OptionsID
				From NextYearPersonCoverage
				Where personsid = @SelPersonsID 
						and productsid = @DProductsID 
						and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))
				insert into @tblDependencyCoverageOptions
				select OptionsID
				From NextYearPendingPersCoverage
				Where personsid = @SelPersonsID 
						and productsid = @DProductsID 
						and datediff(day,@EffDate, coverageChangeDate) <=1 
						and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))
				
				select @DCovCount = count(*) from @tblDependencyCoverageOptions
				If (@DCovCount = 0 or @DCovCount is NULL)
				begin
					set @bDepProductFlag = 0 
					--select 'no eligble product coverage'
					break
				end
				else
				begin
					If Not Exists (select * from @tblDependencyProductOptions tdo 
								inner join @tblDependencyCoverageOptions tco on tdo.optionsid = tco.optionsid)
					begin
						set @bDepProductFlag = 0
						--select 'no eligble option coverage'
						break
					end
					else
					begin
						update @tblDependencyProductOptions 
						set ProcessProductFlag = 1
						where ProductsID = @DProductsID
						
						delete from @tblDependencyCoverageOptions
					end
				end
				set @i = @i + 1
			end -- (@i <= @DPcount)
		end --(@DPcount > 0)
	End
else if @DepProdFlag = 2  -- Consistency (Coverage) Eligibility
	Begin
		Declare depProdNY1 cursor for 
				SELECT NextYearDependencyProducts.DependencyProductID, NextYearProducts.ProductName,  NextYearDependencyProducts.DependencyOptionsID , NextYearOptions.OptionName , NextYearDependencyProducts.DependencyPercentage
				FROM NextYearDependencyProducts INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID LEFT OUTER JOIN NextYearOptions ON 
				NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID WHERE (NextYearDependencyProducts.PrimaryProductID = @SelProductsID) AND  (NextYearDependencyProducts.EmployersID = @EmployersID)
		Open DepProdNY1
		Fetch Next From DepProdNY1 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin
				Select  @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID from NextYearPersonCoverage 
				where personsid = @SelPersonsID and productsid = @DProductsID and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))

				if @PCID > 0
					Begin
						if @PCOveLevelID = @SelCovLevelID 
							Begin
								Set @bDepProductFlag = 1  -- Dependency Product Eligibility is True
								break
							End
						Else 
							Begin
								Set @bDepProductFlag = 0  -- Dependency Product Eligibility is False
							End
					End
				else
					Begin
						Set @bDepProductFlag = 0  -- Dependency Product Eligibility is False
					End
				Fetch Next From DepProdNY1 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
			End
		close DepProdNY1
		deallocate DepProdNY1
	End
else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare depProdNY2 cursor for 
				SELECT NextYearDependencyProducts.DependencyProductID, NextYearProducts.ProductName,  NextYearDependencyProducts.DependencyOptionsID , NextYearOptions.OptionName , NextYearDependencyProducts.DependencyPercentage
				FROM NextYearDependencyProducts INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID LEFT OUTER JOIN NextYearOptions ON 
				NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID WHERE (NextYearDependencyProducts.PrimaryProductID = @SelProductsID) AND  (NextYearDependencyProducts.EmployersID = @EmployersID)
		Open DepProdNY2
		Fetch Next From DepProdNY2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin

				Select  @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID , @PVolume = Volume from NextYearPersonCoverage 
				where personsid = @SelPersonsID and productsid = @DProductsID and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate))
				if exists (Select * from NextYearPendingPersCoverage where PersonsCoverageID = @PCID)
					Begin
						--select '1'

						Select   @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  , @PVolume = Volume
						from NextYearPendingPersCoverage where PersonsCoverageID = @PCID

					end
				set @RVolume = (@DPercentage * @PVolume)/100
				--Select 'RVol', @RVolume , 'sLEvOL', @SelVolume
				if @PCID > 0
					Begin
						if @SelVolume <= @RVolume  
							Begin
								Set @bDepProductFlag   = 1 -- Dependency Product Eligibility is True
								break
							End
						Else 
							Begin
								Set @bDepProductFlag  = 0  -- Dependency Product Eligibility is false
							End
					End
				else
					Begin
						Set @bDepProductFlag  = 0  -- Dependency Product Eligibility is false
					End
				Fetch Next From DepProdNY2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
			End
		--Select '1'
		close DepProdNY2
		deallocate DepProdNY2
	End
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


