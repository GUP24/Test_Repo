
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.stp_P_ResetPersonsHSAContribution
@PersonsID int, 
@EmployersID int, 
@ProductsID int, 
@CED smalldatetime,
@CYNYFlag tinyint,
@TableFlag tinyint,
@AuditLogonID int,
@AppPersonRecordID int = NULL

AS
/********************************************************************************
FOR:		Recalculate persons HSA contribution with termination
CAMPUS VERSION: [10.02]
DATE CREATED:	[1/28/2010]
AUTHOR: 	[Subhash Darisipudi]
DESCRIPTION	: This procedure will validate any current and future HSA coverages
			and recalculates the monthly buckets

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
*******************************************************************************/
/*
--Flag Definitions:
@CYNYFlag: 0 - Current Year; 1 - Next Year 
@TableFlag: 0 - PC; 1 - APC
*/

Declare @ProductPlanEndDate smalldatetime, @ProductPlanStartDate smalldatetime

IF @CYNYFlag = 0 -- CY
begin
	select @ProductPlanStartDate = ProductPlanStartDate, @ProductPlanEndDate = ProductPlanEndDate
	from products
	where productsid = @productsid

	If @TableFlag = 1
	begin
		--select '@ProductPlanStartDate', @ProductPlanStartDate, '@ProductPlanEndDate', @ProductPlanEndDate
		--set monthly contributions to zero for the reminder of the year in that plan year
		Update AppPersonsHSAContribution 
		set MaxContributionMonth1 = case When (Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth1 End,
		MaxContributionMonth2 = case When (Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth2 End,
		MaxContributionMonth3 = case When (Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth3 End,
		MaxContributionMonth4 = case When (Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth4 End,
		MaxContributionMonth5 = case When (Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth5 End,
		MaxContributionMonth6 = case When (Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth6 End,
		MaxContributionMonth7 = case When (Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth7 End,
		MaxContributionMonth8 = case When (Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth8 End,
		MaxContributionMonth9 = case When (Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth9 End,
		MaxContributionMonth10 = case When (Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth10 End,
		MaxContributionMonth11 = case When (Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth11 End,
		MaxContributionMonth12 = case When (Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth12 End,
		AuditLogonID = @AuditLogonID
		where AppPersonRecordID = @AppPersonRecordID and PersonsID = @PersonsID and ProductsID = @ProductsID
			and CalendarYear between Year(@ProductPlanStartDate) and Year(@ProductPlanEndDate)

	end --End AppPersonCoverage Termination
	Else	
	begin
		--select '@ProductPlanStartDate', @ProductPlanStartDate, '@ProductPlanEndDate', @ProductPlanEndDate
		--set monthly contributions to zero for the reminder of the year in that plan year
		Update PersonsHSAContribution 
		set MaxContributionMonth1 = case When (Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth1 End,
		MaxContributionMonth2 = case When (Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth2 End,
		MaxContributionMonth3 = case When (Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth3 End,
		MaxContributionMonth4 = case When (Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth4 End,
		MaxContributionMonth5 = case When (Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth5 End,
		MaxContributionMonth6 = case When (Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth6 End,
		MaxContributionMonth7 = case When (Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth7 End,
		MaxContributionMonth8 = case When (Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth8 End,
		MaxContributionMonth9 = case When (Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth9 End,
		MaxContributionMonth10 = case When (Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth10 End,
		MaxContributionMonth11 = case When (Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth11 End,
		MaxContributionMonth12 = case When (Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
										Else MaxContributionMonth12 End,
		AuditLogonID = @AuditLogonID
		where PersonsID = @PersonsID and ProductsID = @ProductsID
			and CalendarYear between Year(@ProductPlanStartDate) and Year(@ProductPlanEndDate)

	end --@TableFlag
end
ELSE --NY
begin
	select @ProductPlanStartDate = ProductPlanStartDate, @ProductPlanEndDate = ProductPlanEndDate
	from nextyearproducts
	where productsid = @productsid
	--select '@ProductPlanStartDate', @ProductPlanStartDate, '@ProductPlanEndDate', @ProductPlanEndDate
	--set monthly contributions to zero for the reminder of the year in that plan year
	Update PersonsHSAContribution 
	set MaxContributionMonth1 = case When (Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('1/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth1 End,
	MaxContributionMonth2 = case When (Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('2/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth2 End,
	MaxContributionMonth3 = case When (Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('3/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth3 End,
	MaxContributionMonth4 = case When (Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('4/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth4 End,
	MaxContributionMonth5 = case When (Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('5/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth5 End,
	MaxContributionMonth6 = case When (Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('6/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth6 End,
	MaxContributionMonth7 = case When (Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('7/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth7 End,
	MaxContributionMonth8 = case When (Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('8/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth8 End,
	MaxContributionMonth9 = case When (Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('9/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth9 End,
	MaxContributionMonth10 = case When (Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('10/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth10 End,
	MaxContributionMonth11 = case When (Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('11/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth11 End,
	MaxContributionMonth12 = case When (Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) > @CED AND Cast('12/1/'+ltrim(CalendarYear) as smalldatetime) < @ProductPlanEndDate) Then 0
									Else MaxContributionMonth12 End,
	AuditLogonID = @AuditLogonID
	where PersonsID = @PersonsID and ProductsID = @ProductsID
		and CalendarYear between Year(@ProductPlanStartDate) and Year(@ProductPlanEndDate)
 
end