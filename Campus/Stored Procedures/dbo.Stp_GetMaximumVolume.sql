if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetMaximumVolume]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetMaximumVolume]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		GetMaximumVolume
CAMPUS VERSION: 4.5
DATE CREATED:	02/07/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	Subhash		Procedure Encrypted
02/07/03	Pradeep		Change Float to decimal
07/15/2004	yogesh			changed certain processing for optimization
********************************************************************************/
CREATE Procedure dbo.Stp_GetMaximumVolume
(
@intEmployersID int,@intProductsID int , @intPersonsID int , @intEventID int,@intNextYearFlag int , @fCoverageAmount Decimal(18,8) output
)

as

/** Test Code
declare @intEmployersID int,@intProductsID int , @intPersonsID int , @intEventID int,@intNextYearFlag int , @fCoverageAmount Decimal(18,8) 

select @intEmployersID  = 24,@intProductsID  = 310 , @intPersonsID = 111701, @intEventID  = 29,@intNextYearFlag  = 0 
**/
Declare @SalaryTypesID  int 
Declare @fMaxVolSalaryMultiple Decimal(18,8)
Declare @fMaximumVolume Decimal(18,8)
Declare @intRoundingSalaryRuleID int
Declare @intRoundingVolumeRuleID int
Declare @fVolume Decimal(18,8)
Declare @Salary Decimal(18,8)

Set @fCoverageAmount = 0
Set @Salary = 0

BEGIN

	Set NOCOUNT ON 
	
	if @intNextYearFlag = 0 -- From Products Table
		Begin
			select @SalaryTypesID  = SalaryTypesID, 
			@fMaxVolSalaryMultiple = Case When (@intEventID in (1,34)) then NewHireMaxVolSalMultiple Else MaxVolSalMultiple End,
			@fMaximumVolume = Case When (@intEventID in (1,34)) then NewHireMaxVolume Else MaximumVolume End,
			@intRoundingSalaryRuleID = RoundingSalaryRuleID , @intRoundingVolumeRuleID = RoundingVolumeRuleID from 
			Products where ProductsID  = @intProductsID and EmployersID = @intEmployersID
--		Select 'S ', @SalaryTypesID ,'2 ' ,  @fMaxVolSalaryMultiple , '3', @fMAximumVolume 
		End
	else  -- NextYearProductsTable
		Begin
			select @SalaryTypesID  = SalaryTypesID ,
			@fMaxVolSalaryMultiple = Case When (@intEventID in (1,34)) then NewHireMaxVolSalMultiple Else MaxVolSalMultiple End,
			@fMaximumVolume = Case When (@intEventID in (1,34)) then NewHireMaxVolume Else MaximumVolume End,
	 		@intRoundingSalaryRuleID = RoundingSalaryRuleID , @intRoundingVolumeRuleID = RoundingVolumeRuleID from 
			NextYearProducts where ProductsID  = @intProductsID and EmployersID = @intEmployersID
	--	Select 'S ', @SalaryTypesID ,'2 ' ,  @fMaxVolSalaryMultiple , '3', @fMAximumVolume , '4', @fNewHireMaximumVolume , '5', @fNewHireMaxVolSalMultiple 
		End
	
	exec dbo.STP_GetSalaryValueBySalaryType @intPersonsID, @SalaryTypesID, @intNextYearFlag, @Salary output
--	Select 'Salary', @Salary
	
	if (@intRoundingSalaryRuleID > 0) and (@intRoundingSalaryRuleID is not null )
		exec Stp_RoundingValue @Salary,@intRoundingSalaryRuleID, @Salary output
	else
		set @Salary = round(@Salary,2)
	
	
	Select @fVolume = @fMaxVolSalaryMultiple * @Salary

--	select 'fVolume', @fVolume

	if @fVolume  > 0 
		Begin
			if (@intRoundingVolumeRuleID > 0 )
				exec Stp_RoundingValue @fVolume,@intRoundingVolumeRuleID,@fVolume output
			else
				set @fVolume = round(@fVolume,2)
	
			if @fMaximumVolume < @fVolume
				Set @fCoverageAmount = @fMaximumVolume
			else
				Set @fCoverageAmount = @fVolume
		end
	Else
		Select @fCoverageAmount = @fMaximumVolume

--select @fCoverageAmount

END

/**
-------------------------------------------------OLD CODE  TO BE REMOVED BEFORE RELEASE-----------------------------------------------
Declare @SalaryTypesID  int 
Declare @fMaxVolSalaryMultiple Decimal(18,8)
Declare @fMaximumVolume Decimal(18,8)
Declare @fNewHireMaximumVolume Decimal(18,8)
Declare @fNewHireMaxVolSalMultiple Decimal(18,8) 
Declare @intRoundingSalaryRuleID int
Declare @intRoundingVolumeRuleID int
Declare @fVolume Decimal(18,8)
Declare @Salary Decimal(18,8)

Set Nocount on 
Set @fCoverageAmount = 0
Set @Salary = 0
if @intNextYearFlag = 0 -- From Products Table
	Begin
	select @SalaryTypesID  = SalaryTypesID, @fMaxVolSalaryMultiple = MaxVolSalMultiple, @fMAximumVolume = MaximumVolume , @fNewHireMaximumVolume = NewHireMaxVolume, 
	@fNewHireMaxVolSalMultiple = NewHireMaxVolSalMultiple , @intRoundingSalaryRuleID = RoundingSalaryRuleID , @intRoundingVolumeRuleID = RoundingVolumeRuleID from 
	Products where ProductsID  = @intProductsID and EmployersID = @intEmployersID
--	Select 'S ', @SalaryTypesID ,'2 ' ,  @fMaxVolSalaryMultiple , '3', @fMAximumVolume , '4', @fNewHireMaximumVolume , '5', @fNewHireMaxVolSalMultiple 
	End
else  -- NextYearProductsTable
	Begin
	select @SalaryTypesID  = SalaryTypesID , @fMaxVolSalaryMultiple = MaxVolSalMultiple, @fMaximumVolume = MaximumVolume , @fNewHireMaximumVolume = NewHireMaxVolume, 
	@fNewHireMaxVolSalMultiple = NewHireMaxVolSalMultiple , @intRoundingSalaryRuleID = RoundingSalaryRuleID , @intRoundingVolumeRuleID = RoundingVolumeRuleID from 
	NextYearProducts where ProductsID  = @intProductsID and EmployersID = @intEmployersID
--	Select 'S ', @SalaryTypesID ,'2 ' ,  @fMaxVolSalaryMultiple , '3', @fMAximumVolume , '4', @fNewHireMaximumVolume , '5', @fNewHireMaxVolSalMultiple 
	End
exec dbo.STP_GetSalaryValueBySalaryType @intPersonsID, @SalaryTypesID, @intNextYearFlag, @Salary output
--Select 'Salary', @Salary
if (@intRoundingSalaryRuleID > 0) and (@intRoundingSalaryRuleID is not null )
	begin
	exec Stp_RoundingValue @Salary,@intRoundingSalaryRuleID, @Salary output
	end
else
	set @Salary = round(@Salary,2)


if @intEventID = 1 or @intEventID = 34
	Begin
	Set @fVolume =  @fNewHireMaxVolSalMultiple * @Salary
--	Select 'Vol', @fVolume
	if @fVolume  > 0 
		Begin
		if (@intRoundingVolumeRuleID > 0 ) and (@intRoundingVolumeRuleID is not null)
			begin
			exec Stp_RoundingValue @fVolume,@intRoundingVolumeRuleID,@fVolume output
			end
		else
			begin
			set @fVolume = round(@fVolume,2)
			end
--		Select 'NHMV', @fNewHireMaximumVolume
		if @fNewHireMaximumVolume < @fVolume
			Set @fCoverageAmount = @fNewHireMaximumVolume
		else
			Set @fCoverageAmount = @fVolume
--		Select 'MaxVol', @fCoverageAmount	
		End
	else
		Set @fCoverageAmount = @fNewHireMaximumVolume
	End
Else
	Begin
	Set @fVolume =  @fMaxVolSalaryMultiple * @Salary
--	Select 'Vol', @fVolume
	If @fVolume > 0
		Begin
		if (@intRoundingVolumeRuleID > 0 ) and (@intRoundingVolumeRuleID is not null)
			begin
			exec Stp_RoundingValue @fVolume,@intRoundingVolumeRuleID,@fVolume output
			end
		else
			begin
			set @fVolume = round(@fVolume,2)
			end
--		Select 'NHMV', @fMAximumVolume
		if @fMaximumVolume  < @fVolume

			Set @fCoverageAmount = @fMaximumVolume
		else
			Set @fCoverageAmount = @fVolume
		End
	Else
		Set @fCoverageAmount = @fMaximumVolume
	End
--	Select 'MaxVol', @fCoverageAmount	


**/
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


