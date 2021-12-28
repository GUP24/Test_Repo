if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_TerminateInEligibleBenefits_ForNextYear]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_TerminateInEligibleBenefits_ForNextYear]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_TerminateInEligibleBenefits_ForNextYear

AS

/********************************************************************************
FOR:		[To Terminate ineligible Benefits due to zip code/Salary Change for Next Year]
CAMPUS VERSION: [5.0]
DATE CREATED:	[03/11/2003]
AUTHOR: 	[sdarisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
2/12/2004	yogesh		added flex related changes to the stored procedure
********************************************************************************/

DECLARE @RefDate smalldatetime, @PersonsID int, @OptionsID int, @EmployersID int, @eeClassID int, @ProductsID int, @EvtID int, @CCD smalldatetime, @CED smalldatetime, 
	@ProdElg int, @OptionEligible int, @IsOptnSalRngEligable int 
Declare @CreditProcessFlag tinyint

SET @RefDate = dateadd(dd,-1,getdate())
SET @EvtID = 67

-- select person details whose details have been changed on previous day (i.e. datachangedate) as this job runs at 12:00 midnight
Declare curPersons cursor for
	SELECT	P.PersonsID, P.EmployersID, P.eeClassID 
	FROM	Persons P 
		LEFT OUTER JOIN	NextYearSalaries NS ON NS.PersonsID = P.PersonsID AND NS.EmployersID = P.EmployersID 
	WHERE	DATEDIFF(dd, P.DataChangeDate, @RefDate) = 0 
		OR DATEDIFF(dd, NS.DataChangeDate, @RefDate) = 0
OPEN curPersons
FETCH NEXT FROM curPersons INTO @PersonsID, @EmployersID, @eeClassID

WHILE (@@FETCH_STATUS = 0)
BEGIN
	Set @CreditProcessFlag = 0
	-- select Persons Automatic coverages for nextyear
	Declare curProducts cursor for
		SELECT	NPC.ProductsID, NPC.OptionsID, NPC.CoverageChangeDate 
		FROM	NextYearPersonCoverage NPC
			INNER JOIN  NextYearProducts NP ON NPC.ProductsID = NP.ProductsID AND NPC.EmployersID = NP.EmployersID 
		WHERE	NP.IsAutomatic = 1 
			AND NP.EmployersID = @EmployersID 
			AND NPC.PersonsID = @PersonsID
			AND NP.eeProductTypeID NOT IN (12,13)
	OPEN curProducts
	FETCH NEXT FROM curProducts INTO @ProductsID, @OptionsID, @CCD  

	WHILE (@@FETCH_STATUS = 0)
	Begin
		-- terminate the coverage if product is not configured for his class
		If NOT EXISTS (Select * from NextYearClassesOptions where eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID)
			GOTO TerminateCoverage 

		-- exec stp_ProductEligible PersID, EmpID, ProdID, EventID, EventDate, PositionID, ProdElg OUTPUT 
		exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, @EvtID, @RefDate, 1, @ProdElg OUTPUT
		If @ProdElg = 0	-- not eligible, TerminateCoverage
			GOTO TerminateCoverage 
		Else If @ProdElg = 1	-- Product Eligible
		begin
			-- terminate the coverage if the option is not configured for his class
			If NOT EXISTS (Select * from NextYearClassesOptions where OptionsID = @OptionsID and eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID)
				GOTO TerminateCoverage 
			Else
			Begin	
				--dbo.stp_CheckNYOptionEligible @OptionsID int, @PersonsID int, @EmployersID int, @CYNYFlag int, @OptionEligible int OUTPUT
				SET @OptionEligible = 0
				exec stp_CheckNYOptionEligible @OptionsID, @PersonsID, @EmployersID, 1, @OptionEligible OUTPUT
				If @OptionEligible = 0 -- terminate the coverage as Option is not eligible due to some eligibility criteria like zip, location etc.
					GOTO TerminateCoverage 
				Else If @OptionEligible = 1 -- option eligible
				begin
					SET @IsOptnSalRngEligable = 0
					-- exec stp_CheckOptionSalaryRangeEligable (@EmpID, @PersID, @ProdID, @OptnID, @ThisYear = 1, @IsEligable output
					exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @OptionsID, 0, @IsOptnSalRngEligable OUTPUT
					If @IsOptnSalRngEligable = 0  -- terminate the coverage as Option salary is not eligible 
						GOTO TerminateCoverage 
					Else If @IsOptnSalRngEligable = 1 -- Option Salary Range also eligible, do nothing.. go to next product
						GOTO FetchNextProduct 
				end
			End
		end

		TerminateCoverage:
		If EXISTS (SELECT * from NextYearPersonCoverage Where PersonsID = @PersonsID AND EmployersID = @EmployersID AND ProductsID = @ProductsID)
		Begin
			Set @CreditProcessFlag = 1
			SET @CED = @RefDate 
			If @CED < @CCD 
				SET @CED = @CCD 
			UPDATE NextYearPersonCoverage SET CoverageEndDate = @CED, eeEventID = 67, EventDate = @RefDate, AuditLogonID = -5 Where PersonsID = @PersonsID AND EmployersID = @EmployersID AND ProductsID = @ProductsID
		End

	FetchNextProduct:
	FETCH NEXT FROM curProducts INTO @ProductsID, @OptionsID, @CCD 	
	End

	Deallocate curProducts
	
	-- Flex Credit Processing Start
		if exists (Select * from NextYearProducts p INNER JOIN Employers e ON p.EmployersID = e.EmployersID
					Where e.FlexCreditUsageFlag in (2,3) and e.FlexUpdateFlag > 0 and e.FlexSysProcessFlag = 2
					and (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) and @CreditProcessFlag = 1)
			exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
	-- Flex Credit Processing End
FETCH NEXT FROM curPersons INTO @PersonsID, @EmployersID, @eeClassID
END

Deallocate curPersons

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
