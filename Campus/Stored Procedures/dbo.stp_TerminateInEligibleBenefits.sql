if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_TerminateInEligibleBenefits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_TerminateInEligibleBenefits]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_TerminateInEligibleBenefits

AS

/**************************************************************************************************
FOR:		[To Terminate ineligible Benefits due to zip code/Salary Change]
CAMPUS VERSION: [5.0]
DATE CREATED:	[03/11/2003]
AUTHOR: 	[sdarisipudi]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/16/2003	sdarisipudi	Termination date calculated through termination waiting rule for 67
2/12/2004	yogesh		updated procedure for flex related changes
7/1/2004	sdarisipudi	Dependent coverages are terminated for automatic products when person coverage is terminated.
8/16/2004	sdarisipudi	Product elig is replaced with Prod salary range elig on current benefits.
**************************************************************************************************/

DECLARE @RefDate smalldatetime, @PersonsID int, @OptionsID int, @EmployersID int, @eeClassID int, @ProductsID int, @EvtID int, @CCD smalldatetime, @CED smalldatetime, 
	@ProdElg int, @OptionEligible int, @IsOptnSalRngEligable int, @eeWaitingRulesID int, @EffDate smalldatetime , @CovEndDate smalldatetime, @StrNull varchar(4),
	@PCID int, @APRID int, @ProdSalElg int

Declare @CreditProcessFlag tinyint
SET @StrNull = NULL
SET @RefDate = dateadd(dd,-1,getdate())
SET @EvtID = 67

-- select person details whose details have been changed on previous day (i.e. datachangedate) as this job runs at 12:00 midnight
Declare curPersons cursor for
	SELECT	P.PersonsID, P.EmployersID, P.eeClassID 
	FROM	Persons P 
		LEFT OUTER JOIN	PersonSalaryValue PS ON PS.PersonsID = P.PersonsID AND PS.EmployersID = P.EmployersID 
	WHERE	DATEDIFF(dd, P.DataChangeDate, @RefDate) = 0 
		OR DATEDIFF(dd, PS.DataChangeDate, @RefDate) = 0
	ORDER BY P.EmployersID
OPEN curPersons
FETCH NEXT FROM curPersons INTO @PersonsID, @EmployersID, @eeClassID

WHILE (@@FETCH_STATUS = 0)
BEGIN
	Set @CreditProcessFlag = 0
	-- select Persons Automatic coverages for current year
	Declare curProducts cursor for
		SELECT	PC.PersonsCoverageID, PC.ProductsID, PC.OptionsID, PC.CoverageChangeDate, -1
		FROM	PersonCoverage PC
			INNER JOIN  Products P ON PC.ProductsID = P.ProductsID AND PC.EmployersID = P.EmployersID 
		WHERE	P.IsAutomatic = 1 
			AND P.EmployersID = @EmployersID 
			AND PC.PersonsID = @PersonsID
			AND p.eeProductTypeID not in (12,13)
			AND PC.CoverageEndDate is NULL
		UNION
		SELECT	APC.PersonsCoverageID, APC.ProductsID, APC.OptionsID, APC.CoverageChangeDate, APC.AppPersonRecordID
		FROM	AppPersonCoverage APC
			INNER JOIN Products P ON APC.ProductsID = P.ProductsID AND APC.EmployersID = P.EmployersID 
		WHERE	P.IsAutomatic = 1 
			AND P.EmployersID = @EmployersID 
			AND APC.PersonsID = @PersonsID
			AND p.eeProductTypeID not in (12,13)
			AND APC.CoverageEndDate is NULL
	OPEN curProducts
	FETCH NEXT FROM curProducts INTO @PCID, @ProductsID, @OptionsID, @CCD, @APRID

	WHILE (@@FETCH_STATUS = 0)
	Begin
		-- hold termination waiting rule for system loss and gain
		SET @eeWaitingRulesID = 0 
		SELECT 	@eeWaitingRulesID = TerminateWaitingRuleID 
		FROM 	EmployersWaitingRule 
		WHERE	EmployersID = @EmployersID AND ProductID = @ProductsID AND eeEventID = @EvtID
			AND TerminateFlag = 1

		-- terminate the coverage if product is not configured for his class
		If NOT EXISTS (Select * from ClassesOptions where eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID)
			GOTO TerminateCoverage 

		EXEC stp_SalaryEligable @PersonsID, @ProductsID, 2, @ProdSalElg OUTPUT
		--exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, @EvtID, @RefDate, 2, @ProdElg OUTPUT
		If @ProdSalElg = 0	-- not eligible, insert a record into DefaultCoverageProcessing table
			GOTO TerminateCoverage 
		Else If @ProdSalElg = 1	-- Product Eligible
		begin
			-- terminate the coverage if the option is not configured for his class
			If NOT EXISTS (Select * from ClassesOptions where OptionsID = @OptionsID and eeClassID =  @eeClassid and EmployersID = @EmployersID and ProductsID = @ProductsID)
				GOTO TerminateCoverage 
			Else
			Begin	
				--dbo.stp_CheckOptionEligible @OptionsID int, @PersonsID int, @EmployersID int, @CYNYFlag int, @OptionEligible int OUTPUT
				SET @OptionEligible = 0
				exec stp_CheckOptionEligible @OptionsID, @PersonsID, @EmployersID, 0, @OptionEligible OUTPUT
				If @OptionEligible = 0 -- terminate the coverage as Option is not eligible due to some eligibility criteria like zip, location etc.
					GOTO TerminateCoverage 
				Else If @OptionEligible = 1
				begin
					SET @IsOptnSalRngEligable = 0
					exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @OptionsID, 1, @IsOptnSalRngEligable OUTPUT
					If @IsOptnSalRngEligable = 0 -- terminate the coverage as Option salary is not eligible 
						GOTO TerminateCoverage 
					Else If @IsOptnSalRngEligable = 1 -- Option Salary Range also eligible, do nothing.. go to next product
						GOTO FetchNextProduct 
				end
			End
		end

		TerminateCoverage:
		--dbo.stp_CalculateBeginandChangeDate  @eeWaitingRulesID int, @HireDate smalldatetime, @EffDate smalldatetime output
		exec dbo.stp_CalculateBeginandChangeDate @eeWaitingRulesID, @RefDate, @EffDate output
		SET @CED = ISNULL(@EffDate,@RefDate)

		If NOT EXISTS (SELECT * FROM DefaultCoverageProcessing WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID) 
		Begin
			INSERT INTO DefaultCoverageProcessing (PersonsID, ProductsID, LevelFlag, AuditLogonID) Values(@PersonsID, @ProductsID, 1, -5) 
		End
		If EXISTS (SELECT * from PersonCoverage Where PersonsCoverageID = @PCID And CoverageEndDate IS NULL)
		Begin
			Set @CreditProcessFlag = 1 -- Flex
			If @CED < @CCD 
				SET @CED = @CCD 
			UPDATE 	PersonCoverage SET CoverageEndDate = @CED, eeEventID = 67, EventDate = @RefDate, AuditLogonID = -5 
			WHERE 	PersonsCoverageID = @PCID And CoverageEndDate IS NULL

			UPDATE 	DependentCoverage SET CoverageEndDate = @CED, TerminationAssignmentDate = getdate(), eeEventID = 67, EventDate = @RefDate, AuditLogonID = -5
			WHERE 	PersonsCoverageID = @PCID AND CoverageEndDate IS NULL
		End
		If EXISTS (SELECT * from AppPersonCoverage Where PersonsCoverageID = @PCID AND OptionsID = @OptionsID AND CoverageEndDate IS NULL)
		Begin
			Set @CreditProcessFlag = 1
			If @CED < @CCD 
				SET @CED = @CCD 
			UPDATE 	AppPersonCoverage SET CoverageEndDate = @CED, eeEventID = 67, EventDate = @RefDate, AuditLogonID = -5 
			WHERE 	PersonsCoverageID = @PCID And OptionsID = @OptionsID AND CoverageEndDate IS NULL

			UPDATE 	AppDependentCoverage SET CoverageEndDate = @CED, TerminationAssignmentDate = getdate(), eeEventID = 67, EventDate = @RefDate, AuditLogonID = -5
			WHERE 	PersonsCoverageID = @PCID AND AppPersonRecordID = (SELECT AppPersonRecordID FROM AppPersonCoverage WHERE PersonsCoverageID = @PCID And OptionsID = @OptionsID)
				AND CoverageEndDate IS NULL
		End

	FetchNextProduct:
	FETCH NEXT FROM curProducts INTO @PCID, @ProductsID, @OptionsID, @CCD, @APRID
	End

	Deallocate curProducts
	
	-- Flex Credit Processing Start
	If exists (Select * from Employers e INNER JOIN Products p ON e.EmployersID = p.EmployersID 
			Where e.FlexCreditUsageFlag in (2,3) and e.FlexUpdateFlag > 0 and e.FlexSysProcessFlag = 2 and
				(p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) and @CreditProcessFlag = 1)
		Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID
	-- Flex Credit Processing End
	
FETCH NEXT FROM curPersons INTO @PersonsID, @EmployersID, @eeClassID
END

Deallocate curPersons



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
