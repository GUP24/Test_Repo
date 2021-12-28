
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetGuaranteedIssueAmount]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetGuaranteedIssueAmount]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/***********************************************************************************************
FOR:		GetGuaranteedIssueAmount
VERSION CREATED:4.5
DATE CREATED:	06/01/2002
AUTHOR: 	Pradeep Kumar
DESCRIPTION	wILL RETURN gi AMOUNT FOR NEXT YEAR AND CURRENT YEAR FOR PRODUCT 
		BASED ON fLAT AND sALRY MULTIPLE AND EVENT.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/06/02	Subhash		Procedure Encrypted
01/17/2003	Tamara		Changed float to decimal
04/11/04	Subhash		Final GI is evaluated against dependency product, new optionsid
				parameter included, encryption removed
06/23/2004	yogesh			added new paramters to the stored procedure to handle Age Reduction issues				
								if @ProcessFlag = 0 Evaluate Dependency (default)
02/21/2005	yogesh			commenting the Dependency stuff as it is not used in this procedure anymore.								
************************************************************************************************/
CREATE Procedure dbo.Stp_GetGuaranteedIssueAmount
@intEmployersID int, 
@intProductsID int,
@intOptionsID int,
@intPersonsID int,
@intEventID int,
@intNextYearFlag int,
@fCoverageAmount decimal(18,8) output,
@datEventDate smalldatetime = null,@datEffDate smalldatetime = null, @intAge int = 0,@CoverageLevelsID int = 0,@ProcessFlag tinyint = 0
AS


Declare @SalaryTypesID  int 
Declare @fGISalaryMultiple decimal(18,8)
Declare @fGuaranteedIssue decimal(18,8)
Declare @fNewHireGI decimal(18,8)
Declare @fNewHireGISalMultiple decimal(18,8)
Declare @intRoundingSalaryRuleID int
Declare @intRoundingVolumeRuleID int
Declare @fVolume decimal(18,8)
Declare @Salary decimal(18,8)
Declare @RRVolumeRuleID int,@AgeCost decimal(18,4),@NewVolume decimal(18,4),@AgeReduceRuleID int,@VolumeAge int
Declare @AgeReductionTimingFlag tinyint

Set @fCoverageAmount = 0
Set @Salary = 0

BEGIN
	Set NOCOUNT ON
	
	if @intNextYearFlag = 0 -- From Products Table
		Begin
		select 	@SalaryTypesID  = SalaryTypesID,
			@fGISalaryMultiple = Case When (@intEventID in (1,34)) Then NewHireGISalMultiple Else GuaranteedIssueSalMultiple End,
			@fGuaranteedIssue = Case When (@intEventID in (1,34)) Then  NewHireGI Else GuaranteedIssue End, 
			@intRoundingSalaryRuleID = RoundingSalaryRuleID , 
			@intRoundingVolumeRuleID = RoundingVolumeRuleID,@RRVolumeRuleID = RoundingReducedVolumeRuleID,
			@AgeReductionTimingFlag  = AgeReductionTimingFlag
		from 	Products 
		where 	ProductsID  = @intProductsID and EmployersID = @intEmployersID
		End
	else  -- NextYearProductsTable
		Begin
		select 	@SalaryTypesID  = SalaryTypesID ,
				@fGISalaryMultiple = Case When (@intEventID in (1,34)) Then NewHireGISalMultiple Else GuaranteedIssueSalMultiple End,
				@fGuaranteedIssue = Case When (@intEventID in (1,34)) Then  NewHireGI Else GuaranteedIssue End, 
				@intRoundingSalaryRuleID = RoundingSalaryRuleID , 
				@intRoundingVolumeRuleID = RoundingVolumeRuleID,@RRVolumeRuleID = RoundingReducedVolumeRuleID,
				@AgeReductionTimingFlag  = AgeReductionTimingFlag
		from 	NextYearProducts 
		where 	ProductsID  = @intProductsID and EmployersID = @intEmployersID
		End

	exec dbo.STP_GetSalaryValueBySalaryType @intPersonsID, @SalaryTypesID, @intNextYearFlag, @Salary output
	--Select 'Salary', @Salary

	if (@intRoundingSalaryRuleID > 0) and (@intRoundingSalaryRuleID is not null )
		begin
		--	Select 'f', @Salary	
			exec Stp_RoundingValue @Salary,@intRoundingSalaryRuleID, @Salary output
		end
	else
		set @Salary = round(@Salary,2)

	Select @fVolume = @fGISalaryMultiple * @Salary

	if @fVolume > 0
		Begin
			if (@intRoundingVolumeRuleID > 0 ) and (@intRoundingVolumeRuleID is not null)
				exec Stp_RoundingValue @fVolume,@intRoundingVolumeRuleID,@fVolume output
			else
				set @fVolume = round(@fVolume,2)

			if @fGuaranteedIssue < @fVolume
				Set @fCoverageAmount = @fGuaranteedIssue
			else
				Set @fCoverageAmount = @fVolume
		End
	Else
		Set @fCoverageAmount = @fGuaranteedIssue

	-- commenting this code as it is no longer used.-- yogesh---2/21/2005
	-- adjust GI if any dependency product exists
	--if @ProcessFlag != 1
	--	exec Stp_CalculateGuaranteedIssueAmountForDependency @intEmployersID, @intProductsID, @intOptionsID, @intPersonsID, @intEventID, @intNextYearFlag, @fCoverageAmount, @fCoverageAmount output

	-- Do not do any of this processing if Age Reduction is not configured at all
	If (@intNextYearFlag = 0 and @AgeReductionTimingFlag in (1,3)) OR (@intNextYearFlag = 1 and @AgeReductionTimingFlag in (1,2))
		BEGIN
			-- Code for Age Reduced Volume
			if (@intAge  = 0 OR @intAge is NULL) and @datEffDate is not null and @datEventDate is not null
				exec Util_AgeCalculate @intEmployersID , @intPersonsID , @intProductsID , @intOptionsID , @datEventDate , @datEffDate , @intNextYearFlag ,1, @VolumeAge  output 
			Else if @intAge > 0
				Set @VolumeAge = @intAge

			Set @CoverageLevelsID = isnull(@CoverageLevelsID,0)

			if @VolumeAge > 0
				BEGIN
					if exists	(Select  * from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
							INNER JOIN Products pr ON e.EmployersID = p.EmployersID INNER JOIN Options o ON pr.ProductsID = o.ProductsID
							INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
							INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
							INNER JOIN EmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
							Where pr.AgeReductionTimingFlag in (1,3) and pr.ProductsID = @intProductsID and p.PersonsID = @intPersonsID and o.OptionsID = @intOptionsID
							and e.EmployersID = @intEmployersID and apc.AgeCalculationFlag  = 1 and
							((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
							Age <= (@VolumeAge - 1) Order by Age Desc),0)
							!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
							OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0)) and (@intNextYearFlag = 0)
							BEGIN
								Select @AgeReduceRuleID = AgeReduceRuleID from Options Where OptionsID = @intOptionsID
								exec stp_CalculateAgeCost @AgeReduceRuleID,@VolumeAge, @CoverageLevelsID ,@intEmployersID,2, @AgeCost output

								if @AgeCost <= 1
									BEGIN
										set @NewVolume = ((1 - @AgeCost) *  @fCoverageAmount)
										exec Stp_RoundingValue @NewVolume, @RRVolumeRuleID, @NewVolume output
										Set @fCoverageAmount = @NewVolume
									END
							END

					if exists	(Select  * from Employers e INNER JOIN Persons p ON  e.EmployersID = p.EmployersID
							INNER JOIN NextYearProducts pr ON e.EmployersID = p.EmployersID INNER JOIN NextYearOptions o ON pr.ProductsID = o.ProductsID
							INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
							INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
							INNER JOIN NextYearEmployersWaitingRule ewr ON pr.ProductsID = ewr.productID and ewr.eeEventID = 81
							Where pr.AgeReductionTimingFlag in (1,2) and pr.ProductsID = @intProductsID and p.PersonsID = @intPersonsID and o.OptionsID = @intOptionsID
							and e.EmployersID = @intEmployersID and apc.AgeCalculationFlag =1 and
							((isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and 
							Age <= (@VolumeAge - 1) Order by Age Desc),0)
							!= isnull((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = arr.AgeReduceRulesID and Age <= @VolumeAge Order by Age Desc),0))
							OR (Select count(*) from AgeReduceValues where AgeReduceRulesID  = arr.AgeReduceRulesID and Age <= @VolumeAge) > 0)) AND (@intNextYearFlag = 1)
							BEGIN
								Select @AgeReduceRuleID = AgeReduceRuleID from Options Where OptionsID = @intOptionsID
								exec stp_CalculateAgeCost @AgeReduceRuleID,@VolumeAge, @CoverageLevelsID ,@intEmployersID,2, @AgeCost output

								if @AgeCost <= 1
									BEGIN
										set @NewVolume = ((1 - @AgeCost) *  @fCoverageAmount)
										exec Stp_RoundingValue @NewVolume, @RRVolumeRuleID, @NewVolume output
										Set @fCoverageAmount = @NewVolume
									END
							END
				END
		END						
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


