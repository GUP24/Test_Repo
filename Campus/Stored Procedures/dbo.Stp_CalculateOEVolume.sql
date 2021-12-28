
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE Procedure Stage.Stp_CalculateOEVolume
(
    @EmployersID int,
    @ProductsID int ,
    @PersonsID int,
    @NewHireDefaultOptionsID int , 
    @CovLevelID int,
    @EventsID int ,
    @Age int ,	
    @CalculateVolFlag int,
    @GivenVolume decimal(18,8),
    @NewVolume decimal(18,8) output,
    @EOIFlag int output,
    @OriginalVolume int = 0 Output
)

as
--=============== Verified for Campus 4.5 -- Logic OK -- PK =====================
/********************************************************************************
FOR:		CalculateOEVolume
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
01/16/2003	tamara		Changed Float to Decimal 
03/26/2004	yogesh		Age Reduction could also be based upon flat amount, made changes to the stored 
							procedure to handle those cases.
04/11/2004	Subhash		OptionsID passed into GI amount procedure
04/20/2004	yogesh		based on the AgeReductionTimingFlag the reduction should be applied.
06/24/2004	yogesh		added new parameters to the "Stp_GetGuaranteedIssueAmount" to handle Age Reduction Processing
10/03/2005	yogesh		TD 4589 -- for MaxCombinedID, this procedure is looking at CY while it should be looking at NY. 
02/13/2007	Subhash		Minimum volume evaluated for salary multiples, TD 6393
********************************************************************************/

--select @EmployersID ,    @ProductsID  ,    @PersonsID ,    @NewHireDefaultOptionsID  ,     @CovLevelID ,    @EventsID  ,    @Age ,    @CalculateVolFlag ,    @GivenVolume 

--Declare @EmployersID int,
--    	@ProductsID int ,
--    	@PersonsID int,
--    	@NewHireDefaultOptionsID int , 
--    	@EventsID int ,
--	@EffDate SmallDatetime ,
--	@EventDate SmallDatetime ,
--    	@CalculateVolFlag int,
--    	@GivenVolume float(8),
--    	@NewVolume float(8) ,
--    	@EOIFlag int 

--Set Nocount on
declare @SalaryMultiple decimal(18,8)
declare @Salary1Value decimal(18,8)
declare @Salary2Value decimal(18,8)
declare @Salary3Value decimal(18,8)
declare @SalaryTypesID int
declare @Salary decimal(18,8)
declare @ApplyMaxSalaryFlag int
declare @MaxSalary decimal(18,8)
declare @RoundingSalaryRuleID int
declare @RoundingVolumeRuleID int
declare @Volume1 decimal(18,8)
declare @FlatAmount decimal(18,8)
declare @MaxProdVolumeCombinedID int
declare @CoverageBeginDate smalldatetime
declare @CoverageChangeDate smalldatetime
declare @CoverageEndDate smalldatetime
declare @Volume2 decimal(18,8)
declare @MaxVolume decimal(18,8)
declare @AgeReduceRuleID int
declare @CurrentYearPlanStartDate smalldatetime
declare @DateofBirth smalldatetime
declare @AgeCost decimal(18,8)
declare @TempVolume decimal(18,8)
declare @BaseDateID int
declare @GI decimal(18,8)
declare @AgeReductionTImingFlag tinyint
declare @RRVolumeRuleID int
declare @MinimumVolume decimal(18,8)

--Set @EmployersID =1
--Set @ProductsID =5
--Set @PersonsID =42
--Set @NewHireDefaultOptionsID =11
--Set @EventsID = 2
--Set @CalculateVolFlag = 1
--Set @GivenVolume = 250000
--Set @Age = 33

--Set @NewVolume float(8) ,
--Set @EOIFlag int 



Set @EOIFlag = 0
Set @MaxVolume = 0
Set @GI = 0
select @SalaryMultiple = SalaryMultiple, @FlatAmount = FlatAmount, @AgeReduceRuleID = AgeReduceRuleID  
from NextYearOptions 
where optionsID = @NewHireDefaultOptionsID
--select '@AgeReduceRuleID',@AgeReduceRuleID
select @SalaryTypesID  = SalaryTypesID,@ApplyMaxSalaryFlag = ApplyMaxSalaryFlag, @MaxSalary = cast (MaxSalary as decimal(18,8)), @MinimumVolume = MinimumVolume,
	@RoundingSalaryRuleID = RoundingSalaryRuleID, @RoundingVolumeRuleID = RoundingVolumeRuleID, @MaxProdVolumeCombinedID = MaxProdVolumeCombinedID, 
	@BaseDateID = BaseDateForCostAgeCalculationID, @AgeReductionTImingFlag =AgeReductionTimingFlag,@RRVolumeRuleID = RoundingReducedVolumeRuleID  from NextYearProducts where productsID = @ProductsID

if @AgeReductionTimingFlag in (1,2)
	BEGIN
		If Not Exists (Select * from NextYearEmployersWaitingRule Where productiD = @ProductsID and eeEventID = 81)
			Set @AgeReductionTimingFlag = 0
	END

Set @NewVolume = 0
Set @Salary = 0
if @CalculateVolFlag = 0 
	begin
	--Select '1'
	if (@SalaryMultiple > 0)
		begin
		--Select 'Sal', @SalaryMultiple
		exec dbo.STP_GetSalaryValueBySalaryType @PersonsID, @SalaryTypesID , 1 , @Salary output
		--Select 'Salary', @Salary
		if @ApplyMaxSalaryFlag = 1 
			Begin
			if @MaxSalary < @Salary
				set @Salary = @MaxSalary			
			end
		if (@RoundingSalaryRuleID is not null) and (@RoundingSalaryRuleID > 0) 
			begin
			exec Stp_RoundingValue @Salary, @RoundingSalaryRuleID, @Salary output
			end
		else
			set @Salary = round(@Salary,2)
		set @Volume1 = (@SalaryMultiple * @Salary)

		If (@MinimumVolume is not null) and (@MinimumVolume > @Volume1)
			begin
				set @Volume1 = @MinimumVolume
			end
		--Select '@Volume1', @Volume1 ,'@SalaryMultiple ',@SalaryMultiple 
		if (@RoundingVolumeRuleID is not null) and (@RoundingVolumeRuleID > 0)
			begin
			exec Stp_RoundingValue @Volume1, @RoundingVolumeRuleID, @TempVolume output
			set @Volume1 = @TempVolume
			end
		else
			begin
			set @Volume1 = round(@Volume1,2)
			end
		set @NewVolume = @Volume1
		--Select 'CalVol', @NewVolume
		end
	else
		begin
		--Select 'FA', @FlatAmount
		set @NewVolume = @FlatAmount
		end
	end
else
	Begin
	set @NewVolume = round(@GivenVolume,2)				
--	Select 'Given VOl', @NewVolume
	End
set @Volume1 = @NewVolume
if not  (@NewVolume  = -1)
	begin
	if @AgeReductionTimingFlag in (1,2)  -- included this clause
		BEGIN
			--Select '@AgeReduceRuleID', @AgeReduceRuleID
			if (@AgeReduceRuleID is not null) and  (@AgeReduceRuleID > 0)
				begin
				Set @OriginalVolume = @NewVolume
				exec stp_CalculateAgeCost @AgeReduceRuleID,@Age, @CovLevelID ,@EmployersID,2, @AgeCost output
				--Select 'Age' , @Age, 'AgeCost', @AgeCost
					if @AgeCost > 1 -- flat amount based rule for reduction
						BEGIN
							if @AgeCost < @NewVolume
								Set @NewVolume = @AgeCost	
						END
					Else
						set @NewVolume = ((1 - @AgeCost) *  @NewVolume)
						
					if @AgeCost != 0						
						exec Stp_RoundingValue @NewVolume, @RRVolumeRuleID, @NewVolume output
					else
						set @NewVolume = round(@NewVolume,2)				
				end
		END
	Else
		BEGIN
			Set @OriginalVolume = Null
			Set @NewVolume = round(@NewVolume,2)
		END
	
	set @Volume1 = @NewVolume
		
	if (@MaxProdVolumeCombinedID is not null) and (@MaxProdVolumeCombinedID > 0) 
		begin
		select   @Volume2 = Volume, @CoverageChangeDate = CoverageChangeDate, @CoverageEndDate =  CoverageEndDate from NextYearPersonCoverage
			where ProductsID = @MaxProdVolumeCombinedID and EmployersID = @EmployersID and PersonsID = @PersonsID and CoverageEndDate is NULL
			/**and datediff(dd,CoverageChangeDate, getdate())> = 0 and (datediff(dd,CoverageEndDate,getdate())<=0 or (CoverageEndDate is null))**/
		/**if (@Volume2 is null)
			select   @Volume2 = Volume,@CoverageChangeDate = CoverageChangeDate,@CoverageEndDate =  CoverageEndDate from AppPersonCoverage

				where ProductsID = @MaxProdVolumeCombinedID and EmployersID = @EmployersID and PersonsID = @PersonsID
				and eeApprovalFlagID <> 4 and datediff(dd,CoverageChangeDate, getdate())> = 0 
				and (datediff(dd,CoverageEndDate,getdate())<=0 or (CoverageEndDate is null))	
				**/
		end
	if (@Volume2 is not null) and (@Volume2 > 0)
		begin
		set @NewVolume = round(@Volume1 + @Volume2,2)
		end
	--Calculate Max volume Based on Event, Sal multiple and Flat Max Volume
	exec Stp_GetMaximumVolume @EmployersID, @ProductsID, @PersonsID, @EventsID, 1, @MaxVolume output
--	Select 'EmpID',@EmployersID, 'ProdID', @ProductsID, 'PerID', @PersonsID, 'EvtID', @EventsID, 'RetVolum', @MaxVolume
	--Select 'MaxVol', @MaxVolume
	if (@MaxVolume is not null) and  @MaxVolume > 0 
		Begin
		if  @NewVolume >  @MaxVolume		
			begin
			set @NewVolume = @MaxVolume	
			end
		End
	if (@MaxProdVolumeCombinedID is not null) and (@MaxProdVolumeCombinedID > 0)
		begin
		if @Volume2 is not null
			set @NewVolume = round(@NewVolume - @Volume2,2)
		end
	--Calculate GI  Based on Event, Sal multiple and Flat GI Amount
	if @AgeCost > 0
		exec Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @NewHireDefaultOptionsID, @PersonsID, @EventsID, 1, @GI output,
		null,null,@Age,@CovLevelID,0
	Else
		exec Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @NewHireDefaultOptionsID, @PersonsID, @EventsID, 1, @GI output,
		null,null,0,@CovLevelID,0
		
--	Select 'EmpID',@EmployersID, 'ProdID', @ProductsID, 'PerID', @PersonsID, 'EvtID', @EventsID, 'RetVolum', @GI
--	Select 'GI', @GI
	if @GI is null or @GI = 0 
		set @EOIFlag = 0
	else
		Begin
		if  @NewVolume > @GI
			set @EOIFlag = 1
		else
			set @EOIFlag =  0
		end
	end
--	Select 'Final Value', @NewVolume, 'EOI', @EOIFlag
	if (@OriginalVolume > @MaxVolume) and @AgeReductionTimingFlag in (2,3)
		Set @OriginalVolume = @MaxVolume

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

