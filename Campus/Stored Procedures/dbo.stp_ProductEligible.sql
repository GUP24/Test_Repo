SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_ProductEligible]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_ProductEligible]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_ProductEligible
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
03/04/2003	sdarisipudi	Product Plan Start Date validated against effective date
07/08/2003    kbeke    ttweb 4721 - Product Avialability Month eligibility compare against effective date
4/22/2004	subhash		Product Avialability month eligibility compare against getdate()
8/11/2004	yogesh			separated the product termination and grandfather product logic, cleaned the code
8/25/2004	yogesh			added calculation of effective date for NY, previously it was using the same logic as that for CY
9/8/2004	yogesh			if product is terminated and termination date is in the future, check whether the product is grandfathered
								if yes then check whether the ee has a current election for that product, if not present do not present the product 
										TD 1481
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_ProductEligible]
(
	@intPersonID	INT,
	@intEmployersID	INT,
	@intProductsID	INT,
	@intEventID	INT,
	@datEventDate	DATETIME,
	@intPositionID	TINYINT,
	@blnProdElg	TINYINT OUTPUT 
)

AS
SET NOCOUNT ON
/*
@intPositionID ----          	1 - Next Year Eligibility
				2 - Current Year Eligibility
*/

DECLARE @datEffDate 		SMALLDATETIME,
	@datNYPStartDate 	SMALLDATETIME,
	@intPStartFlag		TINYINT,
	@intPTermFlag		TINYINT,
	@datProdStartDate	SMALLDATETIME,
	@datProdTermDate	SMALLDATETIME,
	@intGFatherProd		TINYINT,
	@csrCursor		CURSOR,
	@intVar1		INT,
	@BaseDatePAID		int,
	@PAYear			int,
	@BaseDate		SMALLDATETIME,
	@datPPlanStartDate	SMALLDATETIME, -- SD
	@inteeProductTypeID int,
	@dtHDCBD smalldatetime
	
Set @blnProdElg = 0

	--Select 'Eff Date', @datEffDate
if @intPositionID = 2 -- Current Year
	SELECT 	@intPStartFlag = ProductStartAppFlag,
			@intPTermFlag = ProductTerminationAppFlag,
			@datProdStartDate = ProductStartDate,
			@datProdTermDate = ProductTerminationDate,
			@intGFatherProd = GrandFatherProductFlag,
			@datNYPStartDate = ProductPlanEndDate,
			@BaseDatePAID = BaseDateForProductAvailibilityID,
			@PAYear = ProductAvailibilityYears,
			@datPPlanStartDate = ProductPlanStartDate,
			@inteeProductTypeID = eeProductTypeID
	FROM Products  WHERE ProductsID = @intProductsID
Else if @intPositionID = 1 -- Next Year
	SELECT 	@intPStartFlag = ProductStartAppFlag,
			@intPTermFlag = ProductTerminationAppFlag,
			@datProdStartDate = ProductStartDate,
			@datProdTermDate = ProductTerminationDate,
			@intGFatherProd = GrandFatherProductFlag,
			@datNYPStartDate = ProductPlanEndDate,
			@BaseDatePAID = BaseDateForProductAvailibilityID,
			@PAYear = ProductAvailibilityYears,
			@datPPlanStartDate = ProductPlanStartDate,
			@inteeProductTypeID = eeProductTypeID
	FROM NextYearProducts  WHERE ProductsID = @intProductsID
	
If (@inteeProductTypeID = 14)
	Begin
		Exec stp_GetHSAEffectiveDate @intPersonID, @intEmployersID, @intProductsID,	@intEventID, @datEventDate, @intPositionID, null, @datEffDate OUTPUT
	End		
Else
	Begin
		if @intPositionID = 2 -- Current Year
			EXEC stp_GetEffectiveDate @intPersonID, @intEmployersID, @intProductsID, @intEventID, @datEventDate,null, @datEffDate OUTPUT
		Else if @intPositionID = 1 -- Next Year
			EXEC stp_GetNextYearEffectiveDate @intPersonID, @intEmployersID, @intProductsID, @intEventID, @datEventDate,null, @datEffDate OUTPUT
	End

if @BaseDatePAID > 0 
	Begin -- Product Avialability Month eligibility 
		if @BaseDatePAID = 1
			Select @BaseDate = HireDate from Persons where PersonsID = @intPersonID
		Else if @BaseDatePAID = 2
			Select @BaseDate = AdjustedHireDate from Persons where PersonsID = @intPersonID
			
		If dateDiff(Day,dateAdd(month,@PAYear,@BaseDate),getdate()) < 0
			Begin
				Set @blnProdElg = 0 -- False
				return
			End
		Else
			Set @blnProdElg = 1 -- True
	End
Else
	Set @blnProdElg = 1 -- True

--SELECT '1', @blnProdElg
if @datNYPStartDate is not null
	Begin -- Product plan Start date eligibility 
		if datediff(day, @datNYPStartDate , getdate()) >0
			Begin
				Set @blnProdElg = 0 -- False
				return
			End
		Else
			Set @blnProdElg = 1 -- True
	End
Else
	Set @blnProdElg = 1 -- True

--SELECT '2', @blnProdElg
IF @intPositionID <> 1 -- Current Year
	BEGIN

		IF DATEDIFF(day, @datNYPStartDate, @datEffDate) >= 0
			Begin
				Set @blnProdElg = 0 -- False
				return
			End
		ELSE
        		Set @blnProdElg = 1 -- True
	END
	
--SELECT '3', @blnProdElg
IF @intPStartFlag = 1
	BEGIN
		IF @datProdStartDate <= @datEffDate
			begin
				If ((@datPPlanStartDate is null) or (@datPPlanStartDate <= @datEffDate)) --SD, 3/4/2003
					Set @blnProdElg = 1 -- True
				else
					Begin
						Set @blnProdElg = 0 -- False
						return
					End
			end
		Else
			Begin
				Set @blnProdElg = 0 -- False
				return
			End
	END
ELSE
	Set @blnProdElg = 1 -- True

IF @intPTermFlag = 1 
	BEGIN
	IF @datProdTermDate >  @datEffDate
		Begin
		--Select '4a'
		if @intGFatherProd = 1  -- if grandfathered with future date then the ee should not be allowed to enroll if he\she doesn't have an election
			begin
				EXEC Stp_GetCurrentYearPersonBenefit_ProdEligable @intPersonID, @intProductsID, @intEmployersID, @datEffDate, @intVar1 OUTPUT
				IF @intVar1 = 1
					Begin
					--Select '4d'
					SELECT @blnProdElg = 1 -- True
					End
				ELSE
					Begin
				--	Select '4e'
					SELECT @blnProdElg = 0 -- False
					return
					End
			end
		else	
			SELECT @blnProdElg = 1 -- True
		End
	ELSE
		Begin
		--Select '4b'
		IF @intGFatherProd = 1
			BEGIN
			--Select '4c'
			EXEC Stp_GetCurrentYearPersonBenefit_ProdEligable @intPersonID, @intProductsID, @intEmployersID, @datEffDate, @intVar1 OUTPUT
			IF @intVar1 = 1
				Begin
				--Select '4d'
				SELECT @blnProdElg = 1 -- True
				End
			ELSE
				Begin
			--	Select '4e'
				SELECT @blnProdElg = 0 -- False
				return
				End
			END
		ELSE
			Begin
			--Select '4f'
			SELECT @blnProdElg = 0 -- False
			return
			end
		END
	END
ELSE
	SELECT @blnProdElg = 1 -- True

If @inteeProductTypeID <> 14
	Begin
		--SELECT '5', @blnProdElg
		Set @intVar1 = 0
		EXEC stp_SalaryEligable @intPersonID, @intProductsID, @intPositionID, @intVar1 OUTPUT

		IF @intVar1 = 1
			Set @blnProdElg = 1 -- True
		ELSE
			Set @blnProdElg = 0 -- False
	End
--SELECT '6', @blnProdElg
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
