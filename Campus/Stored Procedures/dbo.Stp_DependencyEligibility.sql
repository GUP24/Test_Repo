
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_DependencyEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_DependencyEligibility]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Check Dependency Eligibility
CAMPUS VERSION: 5.5
DATE CREATED:	[4/11/2004]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

CREATE Procedure dbo.Stp_DependencyEligibility
@EmployersID int, @PersonsID int,@ProductsID int, @OptionsID int, @EventID int, @Volume Decimal(18,2), @intNextYearFlag int, @bDepProductFlag int output
AS

Declare @DepProdFlag int, @DProductsID int, @DOptionsID int, @DPercentage Decimal(18,4), @DProductName varchar(100), @DOptionsName varchar(100) 
Declare	@EffDate smalldatetime, @Count1 int, @MaxDate smalldatetime, @PCID int, @PEventID int, @PAppFlagID int, @POptionsID  int, @PCOveLevelID int
Declare	@PVolume Decimal(18,2), @RVolume Decimal(18,2), @ClassID int, @IntDays int, @P1Volume Decimal(18,2), @R1Volume Decimal(18,2)
Declare @fCoverageAmount decimal(18,2), @fCurrAppVolume Decimal(18,2)

Set nocount on

exec Stp_GetProductGuaranteedIssueAmount @EmployersID, @ProductsID, @PersonsID, @EventID, @intNextYearFlag, @fCoverageAmount output
If @intNextYearFlag = 0 
Begin
	Select @DepProdFlag = DependencyProductFlag from Options where Employersid = @EmployersID and Productsid = @ProductsID and Optionsid = @OptionsID

	If @DepProdFlag = 0 
	Begin
		Set @bDepProductFlag = 0
	End
	else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare depProd2 cursor for 
			SELECT DependencyProducts.DependencyProductID, Products.ProductName,  DependencyProducts.DependencyOptionsID , Options.OptionName , DependencyProducts.DependencyPercentage
			FROM DependencyProducts INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID LEFT OUTER JOIN Options ON 
			DependencyProducts.DependencyOptionsID = Options.OptionsID WHERE (DependencyProducts.PrimaryProductID = @ProductsID) AND  (DependencyProducts.EmployersID = @EmployersID)
		Open DepProd2
		Fetch Next From DepProd2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin

				Select @fCurrAppVolume = Volume from PersonCoverage where PersonsID = @PersonsID and ProductsID = @ProductsID and OptionsID = @OptionsID
				If (Select top 1 Volume from AppPersonCoverage where PersonsID = @PersonsID and ProductsID = @ProductsID and OptionsID = @OptionsID and eeApprovalFlagID = 1 Order by SaveOrder desc) > @fCurrAppVolume
					Select top 1 @fCurrAppVolume = Volume from AppPersonCoverage where PersonsID = @PersonsID and ProductsID = @ProductsID and OptionsID = @OptionsID and eeApprovalFlagID = 1 Order by SaveOrder desc

				Select PersonsCoverageID, PersonsID, ProductsID, OptionsID,  EmployersID, eeCoverageLevelsID, CoverageBeginDate,  CoverageChangeDate, CoverageEndDate, eeEventID, 
						EventDate, eeApprovalFlagID , Volume, SaveOrder  into #temp3  FROM AppPersonCoverage where 1 =0
	
				Insert into #temp3   Select PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
					eeEventID,  EventDate  , 1 , Volume , -1 FROM PersonCoverage where personsid = @PersonsID and productsid = @DProductsID and CoverageEndDate is null
	
				Insert into #temp3   SELECT PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
					CoverageEndDate, eeEventID, EventDate , eeApprovalFlagID , Volume, SaveOrder FROM AppPersonCoverage where personsid = @PersonsID and productsid = @DProductsID  
					and CoverageEndDate is null order by saveorder Desc
	
				Select  top 1 @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID, @PVolume = Volume
						from #Temp3 order by saveOrder Desc 

				Set @P1Volume = @PVolume
				if exists (Select * from PendingPersCoverage where personsid = @PersonsID and productsid = @DProductsID) 
					Begin
						Select   top 1 @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  , @PVolume = Volume
						from PendingPersCoverage where personsid = @PersonsID and productsid = @DProductsID 
					end

				Set @R1Volume  = (@DPercentage * @P1Volume)/100
				set @RVolume = (@DPercentage * @PVolume)/100
				--Select 'RVol', @RVolume 
				if @PCID > 0
					Begin
						if @PEventID = @EventID and  @Volume <= @RVolume 
							Begin
								If  @Volume > @R1Volume and @fCoverageAmount > @fCurrAppVolume
									set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
								else
									set @bDepProductFlag = 2
								Break
							End
						Else 
							Begin
								if @Volume > @R1Volume and @fCoverageAmount > @fCurrAppVolume
									Begin 
										set @bDepProductFlag = 1 -- Dependency Product Eligibility is True
										break
									end
								Else
									Begin
										-- Dependency Product Eligibility is False
										set @bDepProductFlag = 2
										--Select 'False'
									End					
							End
					End
				else
					Begin
						-- Dependency Product Eligibility is False
						set @bDepProductFlag = 0
						--Select 'False'
					End

				drop table #temp3
				Fetch Next From DepProd2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
			End
		close DepProd2
		deallocate DepProd2
	End
	else
	Begin
		Set @bDepProductFlag = 0
	End

End 
Else
Begin

	Select @DepProdFlag = DependencyProductFlag from NextYearOptions where Employersid = @EmployersID and Productsid = @ProductsID and Optionsid = @OptionsID

	If @DepProdFlag = 0 
	Begin
		Set @bDepProductFlag = 0
	End
	else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare depProdNY2 cursor for 
				SELECT NextYearDependencyProducts.DependencyProductID, NextYearProducts.ProductName,  NextYearDependencyProducts.DependencyOptionsID , NextYearOptions.OptionName , NextYearDependencyProducts.DependencyPercentage
				FROM NextYearDependencyProducts INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID LEFT OUTER JOIN NextYearOptions ON 
				NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID WHERE (NextYearDependencyProducts.PrimaryProductID = @ProductsID) AND  (NextYearDependencyProducts.EmployersID = @EmployersID)
		Open DepProdNY2
		Fetch Next From DepProdNY2 into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
			Begin

				Select @fCurrAppVolume = Volume from NextYearPersonCoverage where PersonsID = @PersonsID and ProductsID = @ProductsID and OptionsID = @OptionsID

				Select  @PCID = PersonsCoverageID , @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID , @PVolume = Volume from NextYearPersonCoverage 
				where personsid = @PersonsID and productsid = @DProductsID and ((CoverageEndDate is null) or (CoverageEndDate > @EffDate))
				set @P1Volume = @PVolume
				if exists (Select * from NextYearPendingPersCoverage where PersonsCoverageID = @PCID)
					Begin
						--select '1'
						Select   @POptionsID = OptionsID , @PCOveLevelID = eeCoverageLevelsID, @PEventID = eeEventID, @PAppFlagID = eeApprovalFlagID  , @PVolume = Volume
						from NextYearPendingPersCoverage where PersonsCoverageID = @PCID
					end
				set @RVolume = (@DPercentage * @PVolume)/100
				Set @R1Volume = (@DPercentage * @P1Volume)/100
				--Select 'RVol', @RVolume , 'sLEvOL', @Volume
				if @PCID > 0
					Begin
						if (@Volume > @RVolume  OR @Volume > @R1Volume) and @fCoverageAmount > isnull(@fCurrAppVolume,0)
							Begin
								Set @bDepProductFlag   = 1 -- Dependency Product Eligibility is True
								break
							End
						Else 
							Begin
								Set @bDepProductFlag  = 2  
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
	else
	Begin
		Set @bDepProductFlag = 0
	End


End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


