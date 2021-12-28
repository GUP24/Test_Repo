if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_CheckHSAoptoutEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckHSAoptoutEligibility]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_CheckHSAoptoutEligibility
	@intPersonID int,
	@intEmployersID int,
	@intProductsID int,
	@dtEffectiveDate smalldatetime,
	@intCYNYFlag int,
	@blnOptionElg int OUTPUT
AS

/********************************************************************************
PURPOSE:	To Check HSA optout option Eligibility
CAMPUS VERSION: 9.05 
DATE CREATED:	[0/29/2009]
AUTHOR: 	Subhash 
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
***********************************************************************************/

SET NOCOUNT ON

/*--Test data
Declare @intPersonID int,
	@intEmployersID int,
	@intProductsID int,
	@intEventID int,
	@dtEventDate smalldatetime, 
	@blnOptionElg int

Select @intPersonID = 202725,
	@intEmployersID = 24,
	@intProductsID = 2633,
	@intEventID = 1,
	@dtEventDate = '4/1/2009'
	

--End Test data
*/
/*
@intCYNYFlag - 1 or NY; else CY
*/

Declare @tblHDoptions table(ProcessOrder int identity(1,1), ProductsID int, OptionsID int)
Declare @intRecordCount int
Declare @intRecordPosition int
Declare @intHDProductsID int
Declare @intHDOptionID int

set @blnOptionElg = 0
set @intRecordPosition = 1


-- CHECK HD OPTION ELIGIBILITY
If @intCYNYFlag = 1 -- NY
BEGIN
	--Get the HD option(s) from DependencyProducts table
	Insert into @tblHDoptions
	select o.ProductsID, o.OptionsID
	From NextYearDependencyProducts dp
		Inner Join NextYearOptions o on dp.DependencyOptionsID = o.OptionsID
	Where dp.PrimaryProductID = @intProductsID
		and o.HighdeductibleFlag = 1

	Select @intRecordCount = count(*) from @tblHDoptions
	While @intRecordPosition <= @intRecordCount
	Begin
		Select @intHDProductsID = ProductsID, @intHDOptionID = OptionsID
		From @tblHDoptions
		Where ProcessOrder = @intRecordPosition

		--Check Location/State/Zip Eligibility
		EXEC stp_CheckOptionEligible @intHDOptionID, @intPersonID, @intEmployersID, 1, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTNYHDOPTION

		--Check Option Salary eligible
		EXEC stp_CheckOptionSalaryRangeEligable @intEmployersID, @intPersonID, @intHDProductsID, @intHDOptionID, 2, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTNYHDOPTION

		--Check Option Start/End dates eligible
		EXEC stp_CheckOptionStartTerminationRangeEligable @intEmployersID,@intHDProductsID,@intHDOptionID, @dtEffectiveDate, 2, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTNYHDOPTION

		if @blnOptionElg = 1
			break

		NEXTNYHDOPTION:
		SET @intRecordPosition = @intRecordPosition + 1
	End
END
ELSE
BEGIN
	--Get the HD option(s) from DependencyProducts table
	Insert into @tblHDoptions
	select o.ProductsID, o.OptionsID
	From DependencyProducts dp
		Inner Join Options o on dp.DependencyOptionsID = o.OptionsID
	Where dp.PrimaryProductID = @intProductsID
		and o.HighdeductibleFlag = 1

	Select @intRecordCount = count(*) from @tblHDoptions
	While @intRecordPosition <= @intRecordCount
	Begin
		Select @intHDProductsID = ProductsID, @intHDOptionID = OptionsID
		From @tblHDoptions
		Where ProcessOrder = @intRecordPosition

		--Check Location/State/Zip Eligibility
		EXEC stp_CheckOptionEligible @intHDOptionID, @intPersonID, @intEmployersID, 0, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTHDOPTION

		--Check Option Salary eligible
		EXEC stp_CheckOptionSalaryRangeEligable @intEmployersID, @intPersonID, @intHDProductsID, @intHDOptionID, 1, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTHDOPTION

		--Check Option Start/End dates eligible
		EXEC stp_CheckOptionStartTerminationRangeEligable @intEmployersID,@intHDProductsID,@intHDOptionID, @dtEffectiveDate, 1, @blnOptionElg OUTPUT
		If @blnOptionElg = 0 -- False
			GOTO NEXTHDOPTION

		if @blnOptionElg = 1
			break

		NEXTHDOPTION:
		SET @intRecordPosition = @intRecordPosition + 1
	End
END
-- END HD OPTION ELIGIBILITY
