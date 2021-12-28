
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.stp_CheckProdOptionEligibility

@PersonsID int,
@ProductsID int,
@OptionsID int,
@ClassID int,
@EmployersID int,
@EventsID int,
@EventDate smalldatetime,
@CYNYFlag int, --0:CY, 1:NY
@BenEligibleFlag int OUTPUT

AS

/**************************************************************************************************
FOR:		[Validate Product and Option eligibilities for the event and event date]
CAMPUS VERSION: [5.5]
DATE CREATED:	[03/18/2004]
AUTHOR: 	[sdarisipudi]
FOR:		To validate the product and option before reinstatement process

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
8/24/2004	yogesh			added Class ELigibility check for NY
___________________________________________________________________________________________________

**************************************************************************************************/

DECLARE @ProdElg int, @OptionEligible int, @IsOptnSalRngEligable int, @OptionDatesEligible int, @EffDate smalldatetime, 
	@PositionID int, @ThisYear int
--@CYNYFlag: 0-CY, 1-NY

Set @BenEligibleFlag = 1

If @ClassID = 0 -- validate and get persons classid from persons or personprofileprocessing table for classchange
	Begin
	If Exists (select * from personprofileprocessing where PersonsID = @PersonsID and EmployersID = @EmployersID and eeEventsID = 22 and ProcessFlag = 0)
		Select @ClassID = NewValue from personprofileprocessing where PersonsID = @PersonsID and EmployersID = @EmployersID and eeEventsID = 22 and ProcessFlag = 0
	Else
		Select @ClassID = eeClassID from Persons where PersonsID = @PersonsID and EmployersID = @EmployersID
	End
--select "stp_CheckProdOptionEligibility", "@EventsID", @EventsID, "@EventDate", @EventDate, "@ClassID",@ClassID 
if @CYNYFlag = 0
	Begin
		If NOT EXISTS (Select * from ClassesOptions where eeClassID =  @Classid and EmployersID = @EmployersID and ProductsID = @ProductsID)
			Begin
				Set @BenEligibleFlag = 0
				return
			End
	End
Else
	Begin
		If NOT EXISTS (Select * from NextYearClassesOptions where eeClassID =  @Classid and EmployersID = @EmployersID and ProductsID = @ProductsID)
			Begin
				Set @BenEligibleFlag = 0
				return
			End
	End

-- product eligibility check
If @CYNYFlag = 0
	Set @PositionID = 2
Else
	Set @PositionID = 1
exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate,@PositionID, @ProdElg OUTPUT
If @ProdElg = 0	-- Product not eligible, return
	Begin
	Set @BenEligibleFlag = 0
	return
	End 
Else 	-- Product Eligible
	Begin
		SET @OptionEligible = 0
		If @CYNYFlag = 0
			exec stp_CheckOptionEligible @OptionsID, @PersonsID, @EmployersID, 0, @OptionEligible OUTPUT
		Else
			exec stp_CheckNYOptionEligible @OptionsID, @PersonsID, @EmployersID, 1, @OptionEligible OUTPUT

		If @OptionEligible = 0 -- Option is not eligible due to location, zip.. return.
			Begin
			Set @BenEligibleFlag = 0
			return
			End 
		Else 	-- location, zip eligible
			Begin
			SET @IsOptnSalRngEligable = 0
			If @CYNYFlag = 0
				Set @ThisYear = 1
			Else
				Set @ThisYear = 0

			exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @OptionsID, @ThisYear, @IsOptnSalRngEligable OUTPUT
			If @IsOptnSalRngEligable = 0 -- option salary range not eligible, return
				Begin
				Set @BenEligibleFlag = 0
				return
				End 
			Else 	-- option salary range eligible
				Begin
				Set @OptionDatesEligible = 0
				If @CYNYFlag = 0
					exec dbo.stp_GetEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, Null, @EffDate OUTPUT, @OptionsID
				Else
					exec dbo.stp_GetNextYearEffectiveDate @PersonsID, @EmployersID, @ProductsID, @EventsID, @EventDate, Null, @EffDate OUTPUT, @OptionsID
				
				Set @EffDate = cast(@EffDate as SmallDateTime)
				exec stp_CheckOptionStartTerminationRangeEligable @EmployersID,@ProductsID,@OptionsID, @EffDate, @ThisYear, @OptionDatesEligible OUTPUT
				--select "stp_CheckProdOptionEligibility", "@EffDate", @EffDate, "@OptionDatesEligible", @OptionDatesEligible
				If @OptionDatesEligible = 0 -- option dates not eligible, return
					Begin
					Set @BenEligibleFlag = 0
					return
					End 
				Else	-- eligibility conditions met.. return
					Begin
					Set @BenEligibleFlag = 1
					return
					End 
				End --Option Salary Range Elegibility
			End -- end options eligibility
	End --end product eligibility
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

