
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_CalculateGuaranteedIssueAmountForDependency]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_CalculateGuaranteedIssueAmountForDependency]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Calculate GI Amount based on Dependency Product selection
CAMPUS VERSION: 5.5
DATE CREATED:	[4/11/2004]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
5/24/2004	yogesh				always round down to the next increment.
5/27/2004	yogesh			added the nY processing logic for this 
9/28/2004	Subhash		new GI is returned as "-1" when the vol elg results 0 cov amount
				this is to offset to avoid the condition GI=0 results EOI to false in calnewvolume stp
________________________________________________________________________________

********************************************************************************/

CREATE Procedure dbo.Stp_CalculateGuaranteedIssueAmountForDependency
@EmployersID int, @ProductsID int, @OptionsID int, @PersonsID int, @EventID int, @intNextYearFlag int, @OrginalGI Decimal(18,8), @NewGI Decimal(18,8) output
AS

Declare @DepProdFlag int
Declare @DProductsID int
Declare @DOptionsID int
Declare @DPercentage Decimal(18,4)
Declare @DProductName varchar(100)
Declare @DOptionsName varchar(100)
Declare @PCID int
Declare @PEventID int
Declare @PAppFlagID int
Declare @POptionsID  int
Declare @PCOveLevelID int
Declare @PVolume Decimal(18,2)
Declare @P1Volume Decimal(18,2)
Declare @R1Volume Decimal(18,2)
declare @RoundScale decimal(18,5)
Set nocount on

Set @NewGI = @OrginalGI -- default set

If @intNextYearFlag = 0 
Begin
	Select @DepProdFlag = DependencyProductFlag from Options where Employersid = @EmployersID and Productsid = @ProductsID and Optionsid = @OptionsID
	
	if @DepProdFlag = 1 -- Option Dependency
	Begin
		Declare optndep_csr cursor FAST_FORWARD for 
			SELECT DependencyProducts.DependencyProductID, DependencyProducts.DependencyOptionsID
			FROM DependencyProducts 
			INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID 
			LEFT OUTER JOIN Options ON DependencyProducts.DependencyOptionsID = Options.OptionsID 
			WHERE (DependencyProducts.PrimaryProductID = @ProductsID) AND  (DependencyProducts.EmployersID = @EmployersID)
		Open optndep_csr
		Fetch Next From optndep_csr into @DProductsID, @DOptionsID
		While @@Fetch_Status = 0
		Begin
			If Exists (Select * from PersonCoverage Where PersonsID = @PersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
				OR Exists (Select * from AppPersonCoverage Where PersonsID = @PersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
			Begin
				--Original GI
				break
			End
			Else if Exists (Select * from PendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
			Begin
				-- Election should be EOI as the parent is pending
				Set @NewGI = 0
			End
			Fetch Next From optndep_csr into @DProductsID, @DOptionsID
		End
		close optndep_csr
		deallocate optndep_csr

	End
	else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare voldep_csr cursor FAST_FORWARD for 
			SELECT DependencyProducts.DependencyProductID, Products.ProductName,  DependencyProducts.DependencyOptionsID , Options.OptionName , DependencyProducts.DependencyPercentage
			FROM DependencyProducts INNER JOIN Products ON DependencyProducts.DependencyProductID = Products.ProductsID LEFT OUTER JOIN Options ON 
			DependencyProducts.DependencyOptionsID = Options.OptionsID WHERE (DependencyProducts.PrimaryProductID = @ProductsID) AND  (DependencyProducts.EmployersID = @EmployersID)
		Open voldep_csr
		Fetch Next From voldep_csr into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		While @@Fetch_Status = 0
		Begin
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
			Set @R1Volume  = (@DPercentage * @P1Volume)/100
			
			if @PCID > 0 and (@R1Volume < @OrginalGI)
				set @NewGI = @R1Volume

			drop table #temp3
			Fetch Next From voldep_csr into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		End
		close voldep_csr
		deallocate voldep_csr
	End

	select @RoundScale = SalaryMultiple from Options where OptionsID = @OptionsID
	If @RoundScale > 0
	BEGIN
		Set @NewGI = floor(convert(decimal(18,4),@NewGI)/@RoundScale) * @RoundScale
	END

End -- end current year GI
Else 
BEGIN
	Select @DepProdFlag = DependencyProductFlag from NextYearOptions where Employersid = @EmployersID and Productsid = @ProductsID and Optionsid = @OptionsID

	if @DepProdFlag = 1 -- Option Dependency
	Begin
		Declare optndep_csr cursor FAST_FORWARD for 
			SELECT NextYearDependencyProducts.DependencyProductID, NextYearDependencyProducts.DependencyOptionsID 
			FROM NextYearDependencyProducts INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID 
			LEFT OUTER JOIN NextYearOptions ON NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID 
			WHERE (NextYearDependencyProducts.PrimaryProductID = @ProductsID) AND (NextYearDependencyProducts.EmployersID = @EmployersID)
		Open optndep_csr
		Fetch Next From optndep_csr into @DProductsID, @DOptionsID
		While @@Fetch_Status = 0
		Begin
			If Exists (Select * from NextYearPersonCoverage Where PersonsID = @PersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
			Begin
				--Original GI
				break
			End
			Else if Exists (Select * from NextYearPendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @DProductsID and OptionsID = @DOptionsID and CoverageEndDate is NULL)
			Begin
				-- Election should be EOI as the parent is pending
				Set @NewGI = 0
			End
			Fetch Next From optndep_csr into @DProductsID, @DOptionsID
		End
		close optndep_csr
		deallocate optndep_csr

	End
	Else if @DepProdFlag = 3  -- Volume Eligibility
	Begin
		Declare voldep_csr cursor FAST_FORWARD for 
			SELECT NextYearDependencyProducts.DependencyProductID, NextYearProducts.ProductName,  NextYearDependencyProducts.DependencyOptionsID , NextYearOptions.OptionName , NextYearDependencyProducts.DependencyPercentage
			FROM NextYearDependencyProducts INNER JOIN NextYearProducts ON NextYearDependencyProducts.DependencyProductID = NextYearProducts.ProductsID LEFT OUTER JOIN NextYearOptions ON 
			NextYearDependencyProducts.DependencyOptionsID = NextYearOptions.OptionsID WHERE (NextYearDependencyProducts.PrimaryProductID = @ProductsID) AND  (NextYearDependencyProducts.EmployersID = @EmployersID)
		Open voldep_csr
		Fetch Next From voldep_csr into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage

		While @@Fetch_Status = 0
		Begin
			Select  @PCID = PersonsCoverageID , @PVolume = Volume
					from NextYearPersonCoverage Where personsiD = @PersonsID and productsID = @DProductsID 

			Set @R1Volume  = (@DPercentage * @PVolume)/100
			
			if @PCID > 0 and (@R1Volume < @OrginalGI)
				set @NewGI = @R1Volume

			Fetch Next From voldep_csr into @DProductsID, @DProductName , @DOptionsID, @DOptionsName , @DPercentage
		End
		close voldep_csr
		deallocate voldep_csr
	END

	select @RoundScale = SalaryMultiple from NextYearOptions where OptionsID = @OptionsID
	If @RoundScale > 0
	BEGIN
		Set @NewGI = floor(convert(decimal(18,4),@NewGI)/@RoundScale) * @RoundScale
	END

END

If @NewGI = 0 and (@DepProdFlag = 3 or @DepProdFlag = 1)
	set @NewGI = -1

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



