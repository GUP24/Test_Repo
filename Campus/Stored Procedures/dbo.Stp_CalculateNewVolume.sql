
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure stage.Stp_CalculateNewVolume
(
    @EmployersID int,
    @ProductsID int ,
    @PersonsID int,
    @NewHireDefaultOptionsID int , 
    @CovLevelID int,
    @EventsID int ,
    @Age Int,	
    @CalculateVolFlag int,
    @GivenVolume Decimal(18,8),
    @NewVolume Decimal(18,8) output,
    @EOIFlag int output,
    @OriginalVolume decimal(18,8) Output
)

as
--=============== Verified for Campus 4.5 -- Logic OK -- PK =====================
/********************************************************************************
FOR:		CalculateNewVolume
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
01/14/2003	Tamara		Changed Float to Decimal 
02/26/2004	yogesh		added a new field as an output to the stored procedure
03/26/2004	yogesh		the age reduction can also be based on a flat amount, 
						made changes to the stored procedure to handle the case.
04/11/2004	Subhash		OptionsID passed into GI amount procedure
04/20/2004	yogesh		based on the AgeReductionTimingFlag, the volume should be reduced.
06/24/2004	yogesh		added new parameters to the "stp_GetGuaranteedAmount" for Age Reduction processing
02/13/2007	Subhash		Minimum volume evaluated for salary multiples, TD 6393
08/20/2008	Leland		Added logic to reset @Volume1 if and after age reduction occurs
********************************************************************************/

--Declare @EmployersID int,
--    	@ProductsID int ,
--    	@PersonsID int,
--    	@NewHireDefaultOptionsID int , 
--    	@EventsID int ,
--    	@CalculateVolFlag int,
--    	@GivenVolume float(8),
--    	@NewVolume float(8) ,
--    	@EOIFlag int 

--Set Nocount on
declare @SalaryMultiple decimal(18,8)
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
declare @AgeReductionTimingFlag tinyint
declare @RRVolumeRuleID int
declare @MinimumVolume decimal(18,8)
--Set @EmployersID =1
--Set @ProductsID =5
--Set @PersonsID =42
--Set @NewHireDefaultOptionsID =11
--Set @EventsID = 29
--Set @CalculateVolFlag = 1
--Set @GivenVolume = 250000
--Set @Age = 33
--Set @NewVolume float(8) ,
--Set @EOIFlag int 



Set @EOIFlag = 0
Set @MaxVolume = 0
Set @GI = 0
select @SalaryMultiple = SalaryMultiple, @FlatAmount = FlatAmount, @AgeReduceRuleID = AgeReduceRuleID  
from options 
where optionsID = @NewHireDefaultOptionsID

select @SalaryTypesID  = SalaryTypesID,@ApplyMaxSalaryFlag = ApplyMaxSalaryFlag, @MaxSalary = cast (MaxSalary as float(8)), @MinimumVolume = MinimumVolume,
	@RoundingSalaryRuleID = RoundingSalaryRuleID, @RoundingVolumeRuleID = RoundingVolumeRuleID, @MaxProdVolumeCombinedID = MaxProdVolumeCombinedID, 
	@BaseDateID = BaseDateForCostAgeCalculationID,@AgeReductionTimingFlag = AgeReductionTimingFlag, @RRVolumeRuleID = RoundingReducedVolumeRuleID  from Products where productsID = @ProductsID

if @AgeReductionTimingFlag in (1,3)
	BEGIN
		If Not Exists (Select * from EmployersWaitingRule Where productiD = @ProductsID and eeEventID = 81)
			Set @AgeReductionTimingFlag = 0
	END


Set @NewVolume = 0
Set @OriginalVolume = 0
Set @Salary = 0.0
if @CalculateVolFlag = 0 
	begin
	--Select '1'
	if (@SalaryMultiple > 0)
		begin
		--Select 'Sal', @SalaryMultiple
		exec dbo.STP_GetSalaryValueBySalaryType @PersonsID, @SalaryTypesID , 0 , @Salary output
		--Select 'Salary', @Salary, @SalaryTypesID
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

		if (@MinimumVolume is not null) and (@MinimumVolume > @Volume1)
			begin
				set @Volume1 = @MinimumVolume
			end
		--Select 'SalVol', @Volume1
		if (@RoundingVolumeRuleID is not null) and (@RoundingVolumeRuleID > 0)
			begin
			exec Stp_RoundingValue @Volume1, @RoundingVolumeRuleID, @TempVolume output
			set @Volume1 = @TempVolume
--			Select 'RuleID', @RoundingVolumeRuleID, 'Vol', @Volume1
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
	--Select 'Given VOl', @NewVolume
	End
set @Volume1 = @NewVolume
if not  (@NewVolume  = -1)
	begin
	if @AgeReductionTimingFlag in (1,3) -- added if clause
		BEGIN
			if (@AgeReduceRuleID is not null) and (@AgeReduceRuleID > 0)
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
					Else
						set @NewVolume = round(@NewVolume,2)				
				end
		END
	Else
		BEGIN
			Set @OriginalVolume = Null
			set @NewVolume = round(@NewVolume,2)
		END
	
	set @Volume1 = @NewVolume
		
	if (@MaxProdVolumeCombinedID is not null) and (@MaxProdVolumeCombinedID > 0) 
		begin
			select top 1 @Volume2 = Volume,@CoverageChangeDate = CoverageChangeDate,@CoverageEndDate =  CoverageEndDate 
			from AppPersonCoverage
			where ProductsID = @MaxProdVolumeCombinedID and EmployersID = @EmployersID and PersonsID = @PersonsID
				and eeApprovalFlagID <> 4 
				and (datediff(dd,CoverageEndDate,getdate())<=0 or (CoverageEndDate is null))
			order by saveorder desc

			if (@Volume2 is null)
				select @Volume2 = Volume, @CoverageChangeDate = CoverageChangeDate, @CoverageEndDate =  CoverageEndDate 
				from PersonCoverage
				where ProductsID = @MaxProdVolumeCombinedID and EmployersID = @EmployersID and PersonsID = @PersonsID
					and datediff(dd,CoverageChangeDate, getdate())> = 0 
					and (datediff(dd,CoverageEndDate,getdate())<=0 or (CoverageEndDate is null))
		end
	if (@Volume2 is not null) and (@Volume2 > 0)
		begin
		set @NewVolume = round(@Volume1 + @Volume2,2)
		end
	--Calculate Max volume Based on Event, Sal multiple and Flat Max Volume
	exec Stp_GetMaximumVolume @EmployersID, @ProductsID, @PersonsID, @EventsID, 0, @MaxVolume output
--	Select 'EmpID',@EmployersID, 'ProdID', @ProductsID, 'PerID', @PersonsID, 'EvtID', @EventsID, 'RetVolum', @MaxVolume
	--Select 'MaxVol', @MaxVolume
	if (@MaxVolume is not null) and @MaxVolume > 0 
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
		exec Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @NewHireDefaultOptionsID, @PersonsID, @EventsID, 0, @GI output,
			null,null,@Age,@CovLevelID,0
	Else
		exec Stp_GetGuaranteedIssueAmount @EmployersID, @ProductsID, @NewHireDefaultOptionsID, @PersonsID, @EventsID, 0, @GI output,
			null,null,0,@CovLevelID,0
			
--	Select 'EmpID',@EmployersID, 'ProdID', @ProductsID, 'PerID', @PersonsID, 'EvtID', @EventsID, 'RetVolum', @GI
	--Select 'GI', @GI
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
	
	if (@OriginalVolume > @MaxVolume) and @AgeReductionTimingFlag in (1,3)
		Set @OriginalVolume = @MaxVolume
		
	--Select 'Final Value', @NewVolume, 'EOI', @EOIFlag

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


