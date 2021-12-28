
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetProductGuaranteedIssueAmount]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetProductGuaranteedIssueAmount]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/***********************************************************************************************
FOR:		Get Products Evaluated Guaranteed Issue Amount
VERSION CREATED:4.5
DATE CREATED:	06/01/2002
AUTHOR: 	Pradeep Kumar
DESCRIPTION	wILL RETURN gi AMOUNT FOR NEXT YEAR AND CURRENT YEAR FOR PRODUCT 
		BASED ON fLAT AND sALRY MULTIPLE AND EVENT.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

************************************************************************************************/
CREATE Procedure dbo.Stp_GetProductGuaranteedIssueAmount
@intEmployersID int, @intProductsID int, @intPersonsID int, @intEventID int, @intNextYearFlag int, @fCoverageAmount decimal(18,8) output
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

Set nocount on 
Set @fCoverageAmount = 0
Set @Salary = 0
if @intNextYearFlag = 0 -- From Products Table
	Begin
	select 	@SalaryTypesID  = SalaryTypesID, @fGISalaryMultiple = GuaranteedIssueSalMultiple, @fGuaranteedIssue = GuaranteedIssue , 
		@fNewHireGI = NewHireGI, @fNewHireGISalMultiple = NewHireGISalMultiple , @intRoundingSalaryRuleID = RoundingSalaryRuleID , 
		@intRoundingVolumeRuleID = RoundingVolumeRuleID 
	from 	Products 
	where 	ProductsID  = @intProductsID and EmployersID = @intEmployersID
	End
else  -- NextYearProductsTable
	Begin
	select 	@SalaryTypesID  = SalaryTypesID , @fGISalaryMultiple = GuaranteedIssueSalMultiple, @fGuaranteedIssue = GuaranteedIssue , 
		@fNewHireGI = NewHireGI, @fNewHireGISalMultiple = NewHireGISalMultiple , @intRoundingSalaryRuleID = RoundingSalaryRuleID , 
		@intRoundingVolumeRuleID = RoundingVolumeRuleID 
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
if @intEventID = 1 or @intEventID = 34
	Begin
	Set @fVolume =  @fNewHireGISalMultiple * @Salary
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
		if @fNewHireGI < @fVolume
			Set @fCoverageAmount = @fNewHireGI
		else
			Set @fCoverageAmount = @fVolume
		End
	Else
		Set @fCoverageAmount = @fNewHireGI
	End
Else
	Begin
	Set @fVolume =  @fGISalaryMultiple * @Salary
	--Select @fVolume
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
		if @fGuaranteedIssue  < @fVolume
			Set @fCoverageAmount = @fGuaranteedIssue
		else
			Set @fCoverageAmount = @fVolume
		End
	Else
		Set @fCoverageAmount = @fGuaranteedIssue

	End


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


