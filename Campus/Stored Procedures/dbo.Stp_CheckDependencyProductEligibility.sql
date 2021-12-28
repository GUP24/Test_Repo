

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		CheckDependencyProductEligibility
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
06/24/02	pk		Delete Logic to calculate effdate, Now EventDate 
				passed is going to work as effdate
01/09/03	Pradeep		Change Float to decimal
9/29/2004	Subhash		date logic changed to consider effective date and not to consider event
1/14/2005	subhash		Dependency TD #2889 (#2066)
4/28/2009	Subhash		Option Dependency rewrite for Multiple products/options Release 9.05
********************************************************************************/

CREATE Procedure stage.Stp_CheckDependencyProductEligibility
(
@EmployersID int,@SelPersonsID int ,@SelProductsID int  , @SelOptionsID int , @SelCovLevelID int, @SelVolume Decimal(18,2), 
@EventDate smalldatetime, @EventID int, @bDepProductFlag int output
)
as

Declare @DepProdFlag int
Declare @DProductsID int
Declare @DOptionsID int
Declare @DPercentage Decimal(18,4)
Declare @DProductName varchar(100)
Declare @DOptionsName varchar(100)
Declare @EffDate smalldatetime
Declare @Count1 int
Declare @MaxDate smalldatetime
Declare @PCID int
Declare @PEventID int
Declare @PAppFlagID int
Declare @POptionsID  int
Declare @PCOveLevelID int
Declare @PVolume Decimal(18,2)
Declare @RVolume Decimal(18,2)
Declare @ClassID int
Declare @IntDays int
Declare @P1Volume Decimal(18,2)
Declare @R1Volume Decimal(18,2)
Declare @tblDependencyProductOptions table(ProductsID int, OptionsID int, ProcessProductFlag int)
Declare @tblDependencyCoverageOptions table(OptionsID int)
Declare @DPcount int
Declare @DCovCount int
Declare @i int
set @i =0


Set nocount on

--Set @EffDate = @Eventdate
exec dbo.stp_GetEffectiveDate @SelPersonsID, @EmployersID, @SelProductsID, @EventID, @EventDate, NULL, @EffDate output, @SelOptionsID

set @bDepProductFlag= 1
Select @DepProdFlag = DependencyProductFlag from options where employersid = @EmployersID   and productsid = @SelProductsID and optionsid = @SelOptionsID
--select 'PF',@DepProdFlag, 'EffDate', @EffDate
if @DepProdFlag = 0 -- No Dependency Eligibility
	Begin
		set @bDepProductFlag = 1
	End
else if @DepProdFlag = 1  -- OptionDependency Eligibility
	Begin
		Insert into @tblDependencyProductOptions
		SELECT DependencyProducts.DependencyProductID,  DependencyProducts.DependencyOptionsID, 0 
		FROM DependencyProducts 
		INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID 
		LEFT OUTER JOIN Options ON DependencyProducts.DependencyOptionsID = Options.OptionsID 
		WHERE (DependencyProducts.PrimaryProductID = @SelProductsID) 
			AND (DependencyProducts.PrimaryOptionsID = @SelOptionsID) 
			AND  (DependencyProducts.EmployersID = @EmployersID)
		Order by DependencyProducts.DependencyProductID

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
				From PersonCoverage
				Where personsid = @SelPersonsID 
						and productsid = @DProductsID 
						and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))
				insert into @tblDependencyCoverageOptions
				select OptionsID
				From AppPersonCoverage
				Where personsid = @SelPersonsID 
						and productsid = @DProductsID 
						and datediff(day,@EffDate, coverageChangeDate) <=1 
						and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))
				insert into @tblDependencyCoverageOptions
				select OptionsID
				From PendingPersCoverage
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
		Declare depProd1 cursor for 
				SELECT DependencyProducts.DependencyProductID, Products.ProductName,  DependencyProducts.DependencyOptionsID , Options.OptionName , DependencyProducts.DependencyPercentage
				FROM DependencyProducts INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID LEFT OUTER JOIN Options ON 
				DependencyProducts.DependencyOptionsID = Options.OptionsID WHERE (DependencyProducts.PrimaryProductID = @SelProductsID) AND  (DependencyProducts.EmployersID = @EmployersID)
		Open DepProd1
		Fetch Next From DepProd1 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin
				Select PersonsCoverageID, PersonsID, ProductsID, OptionsID,  EmployersID, eeCoverageLevelsID, CoverageBeginDate,  CoverageChangeDate, CoverageEndDate, eeEventID, 
    					EventDate, eeApprovalFlagID, SaveOrder  into #temp2  FROM AppPersonCoverage where 1 =0
				Insert into #temp2   Select PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
					eeEventID,  EventDate  , 1, -1 FROM PersonCoverage where personsid = @SelPersonsID and productsid = @DProductsID and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))

				Insert into #temp2   SELECT PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
					CoverageEndDate, eeEventID, EventDate , eeApprovalFlagID, SaveOrder  FROM AppPersonCoverage where personsid = @SelPersonsID and productsid = @DProductsID  
					and datediff(day,@EffDate, coverageChangeDate) <1 and ((CoverageEndDate is null ) or (CoverageEndDate > @EffDate))

--				Select @MaxDate = max(coverageChangeDate) from #temp2
				Select  Top 1 @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  
						from #Temp2 order by SaveOrder Desc			--where datediff(day,@MaxDate,CoverageChangeDate)=0
				if @PCID > 0
					Begin

						if @PCOveLevelID = @SelCovLevelID 
							Begin
							set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
							Break
							End
						Else 
							Begin
								set @bDepProductFlag = 0 -- Dependency Product Eligibility is False
								-- Select 'False'
/*								if @PAppFlagID = 1 and @PCOveLevelID = @SelCovLevelID
									Begin 
									set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
									break
									end
								Else
									Begin
										-- Dependency Product Eligibility is False
										set @bDepProductFlag = 0
--										Select 'False'
									End */		
							End

					End
				else
					Begin
						set @bDepProductFlag = 0 -- Dependency Product Eligibility is False
--						Select 'False'
					End
				drop table #Temp2
				Fetch Next From DepProd1 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
			End
		close DepProd1
		deallocate DepProd1
	End
else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare depProd2 cursor for 
				SELECT DependencyProducts.DependencyProductID, Products.ProductName,  DependencyProducts.DependencyOptionsID , Options.OptionName , DependencyProducts.DependencyPercentage
				FROM DependencyProducts INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID LEFT OUTER JOIN Options ON 
				DependencyProducts.DependencyOptionsID = Options.OptionsID WHERE (DependencyProducts.PrimaryProductID = @SelProductsID) AND  (DependencyProducts.EmployersID = @EmployersID)
		Open DepProd2
		Fetch Next From DepProd2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin
				Select PersonsCoverageID, PersonsID, ProductsID, OptionsID,  EmployersID, eeCoverageLevelsID, CoverageBeginDate,  CoverageChangeDate, CoverageEndDate, eeEventID, 
    					EventDate, eeApprovalFlagID , Volume, SaveOrder  into #temp3  FROM AppPersonCoverage where 1 =0
				--Select 'DPROD', @DproductsID, @EffDate

				Insert into #temp3   Select PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
					eeEventID,  EventDate  , 1 , Volume , -1 FROM PersonCoverage where personsid = @SelPersonsID and productsid = @DProductsID and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate))
				--Select * from #Temp3	

				Insert into #temp3   SELECT PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
					CoverageEndDate, eeEventID, EventDate , eeApprovalFlagID , Volume, SaveOrder FROM AppPersonCoverage where personsid = @SelPersonsID and productsid = @DProductsID  
					and datediff(day,@EffDate, coverageChangeDate) <1 and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate)) order by saveorder Desc
				--select 'EffDate', @EffDate, @DProductsID
				--Select @MaxDate = max(coverageChangeDate) from #temp3
				--Select * from #Temp3	

				Select  top 1 @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  , @PVolume = Volume
						from #Temp3 order by saveOrder Desc --where datediff(day,@MaxDate,CoverageChangeDate)=0
				Set @P1Volume = @PVolume
				if exists (Select * from PendingPersCoverage where personsid = @SelPersonsID and productsid = @DProductsID) --and datediff(day,@MaxDate,CoverageChangeDate)=0)
					Begin
						--select '1'
						Select   top 1 @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  , @PVolume = Volume
						from PendingPersCoverage where personsid = @SelPersonsID and productsid = @DProductsID --and datediff(day,@MaxDate,CoverageChangeDate)=0

					end

				Set @R1Volume  = (@DPercentage * @P1Volume)/100
				set @RVolume = (@DPercentage * @PVolume)/100
				--Select 'RVol', @RVolume 
				if @PCID > 0
					Begin
						if @SelVolume <= @RVolume  
							Begin
							set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
							Break
							End
						Else 
							Begin
								if @SelVolume <= @R1Volume 
									Begin 
									set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
									break
									end
								Else
									Begin
										set @bDepProductFlag = 0 -- Dependency Product Eligibility is False
										--Select 'False'
									End					
							End
					End
				else
					Begin
						set @bDepProductFlag = 0 -- Dependency Product Eligibility is False
						--Select 'False'
					End

				drop table #temp3
				Fetch Next From DepProd2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
			End
		close DepProd2
		deallocate DepProd2
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



