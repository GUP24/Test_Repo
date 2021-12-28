
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Product Type 11 -- Incremental Level
CAMPUS VERSION: [5.0]
DATE CREATED:	[11/26/2002]
AUTHOR: 	[Pradeep Kumar]
DESCRIPTION:	Will return Sub level information for level defined for Product tyep 11
MODIFICATION HISTORY:
DATE	MODIFIED BY	DESCRIPTION
________________________________________________________________________________
1/5/04	subhash		declaration of @MaximumVolume_Sal is changed from (18,2) to (18,8) to hold the value greater than 0.. #5029
3/5/2004	SD	volume rounding included for 5.5
5/7/2004	yogi	added NewHire Min and Max Volume to the return resultset.
5/20/2008	Subhash	MaxVolSalMultiple data type changed from (18,4) to (18,8) QC # 8799
********************************************************************************/

CREATE PROCEDURE stage.Stp_GetDeatilForIncrementalLevel
(
@intEmployersID int,
@intProductsID int,
@intOptionsID int,
@intPersonsID int,
@intLevelFlag int,
@intNextYearFlag int  -- 0 - Current Year , 1- Next Year

)

AS

Declare @MaximumVolume decimal(18,2), @MinimumVolume Decimal(18,2), @IncrementalAmount decimal(18,2), @MaxVolSalMultiple decimal(18,8),
	@LevelName varchar(50), @intSalaryTypeID int, @OptionsLevelsID int, @fltSalaryValue decimal(18,2), @MaximumVolume_Sal decimal(18,8),
	@LevelProcessOrder int, @intVolRuleID int, @IsNewHire int, @NewHireMaximumVolume decimal(18,2), @NewHireMinimumVolume Decimal(18,2)

If @intNextYearFlag = 0
	Begin
	--select * from products where 0=1
	-- Grab Salary type used for this product
	Select @intSalaryTypeID = SalaryTypesID, @intVolRuleID = RoundingVolumeRuleID from Products where ProductsID = @intProductsID and EmployersID = @intEmployersID
	-- Grab all details from Options Levels
	Select 	@OptionsLevelsID = OptionsLevelsID, @LevelName = LevelName, @LevelProcessOrder = LevelProcessOrder, 
	@MinimumVolume = MinimumVolume, @MaximumVolume = MaximumVolume, @MaxVolSalMultiple = MaxVolSalMultiple, 
	@NewHireMinimumVolume = NewHireMinimumVolume, @NewHireMaximumVolume = NewHireMaximumVolume, @IncrementalAmount = IncrementalAmount 
	from OptionsLevels where OptionsID = @intOptionsID and ProductsID = @intProductsID 
	and EmployersID = @intEMployersID and LevelFlag = @intLevelFlag
	End	
else if @intNextYearFlag = 1
	Begin
	-- Grab Salary type used for this product
	Select @intSalaryTypeID = SalaryTypesID, @intVolRuleID = RoundingVolumeRuleID from NextYearProducts where ProductsID = @intProductsID and EmployersID = @intEmployersID
	-- Grab all details from Options Levels
	Select 	@OptionsLevelsID = OptionsLevelsID, @LevelName = LevelName, @LevelProcessOrder = LevelProcessOrder, 
	@MinimumVolume = MinimumVolume, @MaximumVolume = MaximumVolume, @MaxVolSalMultiple = MaxVolSalMultiple, 
	@NewHireMinimumVolume = NewHireMinimumVolume, @NewHireMaximumVolume = NewHireMaximumVolume, @IncrementalAmount = IncrementalAmount 
	from NextYearOptionsLevels where OptionsID = @intOptionsID and ProductsID = @intProductsID 
	and EmployersID = @intEMployersID and LevelFlag = @intLevelFlag
	End

exec Stp_IsNewHire @intPersonsID, @IsNewHire OUTPUT
If @IsNewHire = 1 --new hire
	Begin
	Set @MinimumVolume = @NewHireMinimumVolume
	Set @MaximumVolume = @NewHireMaximumVolume
	End
-- Get actual Salary for person based on Salary type used for Product
if @MaxVolSalMultiple > 0 
	Begin
	exec dbo.STP_GetSalaryValueBySalaryType @intPersonsID, @intSalaryTypeID, @intNextYearFlag, @fltSalaryValue output
	-- Get salary based Maximum Volumn
	Set @MaximumVolume_Sal = @MaxVolSalMultiple * @fltSalaryValue
	if (@intVolRuleID is not null) and (@intVolRuleID> 0) 
		begin
			exec Stp_RoundingValue @MaximumVolume_Sal, @intVolRuleID, @MaximumVolume_Sal output
		end
	else
		begin
			set @MaximumVolume_Sal = round(@MaximumVolume_Sal,2)
		end
	end
if @MaximumVolume_Sal >= 0
	Begin
	if @MaximumVolume_Sal < @MaximumVolume
		Begin
		Set @MaximumVolume = @MaximumVolume_Sal
		End
	End
Select @OptionsLevelsID as OptionsLevelsID, @LevelName as LevelName, @LevelProcessOrder as LevelProcessOrder, 
	@MinimumVolume as MinimumVolume, @MaximumVolume as MaximumVolume, @IncrementalAmount as IncrementalAmount, 
	@NewHireMinimumVolume as NewHireMinimumVolume,@NewHireMaximumVolume as NewHireMaximumVolume
GO
