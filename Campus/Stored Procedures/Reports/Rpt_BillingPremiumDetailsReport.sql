if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_BillingPremiumDetailsReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BillingPremiumDetailsReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


CREATE PROCEDURE dbo.Rpt_BillingPremiumDetailsReport
(@BillingCycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdministratorID int, @EmployersID int, @GroupID int)

AS

-- Begin Test Data
--Declare @BillingCycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdministratorID int, @EmployersID int, @GroupID int
--Select @BillingCycleDate = '8/3/2004', @CycleID = 12, @OptionsList = "1521,1940", @LocationID = 0, @AddTermList = 5, @AdministratorID = 122, @EmployersID = 26, @GroupID = 40
-- End Test Data

SET NOCOUNT ON

Declare @Count int
set @Count = 0
Declare @ProductsID int,@OptionsID int,@CoverageBeginDate smalldatetime,@CoverageChangeDate smalldatetime
Declare @CoverageEndDate smalldatetime, @AssignmentDate smalldatetime, @TerminationAssignmentDate smalldatetime
Declare @Premium decimal(18,8)
Declare @BillingCycleStartDate smalldatetime
Declare @MainOptionsID int
Declare @PersonsCoverageID int
Declare @ProratedPercentage decimal(18,2),@NewPremium decimal(18,8)
Declare @PreBillingCycleDate smalldatetime,@MainPreBillingCycleDate smalldatetime
Declare @AdjustmentStartDate smalldatetime,@AdjustmentEndDate smalldatetime
Declare @iProcess tinyint
Declare @Age int, @CostAgeReduceRuleID int, @AgeFieldID int, @BaseDate smalldatetime, @PersonsID int, @EventDate smalldatetime, 
	@ProductPlanStartDate smalldatetime, @blnAgeField bit, @PreBillingCycleDisplayDate smalldatetime, @ProdID int
Declare @rowcnt int

Declare @LenT int,@i int,@Pt int,@i1 int,@CommaT varchar(10),@StrProcessFlag tinyint

Set @LenT = len(@OptionsList)
Set @i = 0
Set @Pt = 0
set @blnAgeField = 0

Set @iProcess = 0

Create Table #Tmp_Details(Name varchar(200),SSN char(11),Gender varchar(50),BirthDate smalldatetime,HireDate smalldatetime,
TermDate smalldatetime, CoverageEffectiveDate smalldatetime,CoverageEndDate smalldatetime,JobTitle varchar(50),OptionName varchar(50), ProductName varchar(50), ProductTypeID int,
CoverageLevel varchar(50),Rate decimal(18,8),Premium decimal(18,8),Volume decimal(18,2),AdjustmentStartDate smalldatetime,AdjustmentEndDate smalldatetime, 
Age int, AgeField bit, EmployerName varchar(100), LocationID int, LocationName varchar(100), BeginDate smalldatetime, EndDate smalldatetime)

Exec stp_GetBillingCycleStartDate @CycleID ,@EmployersID,@BillingCycleDate,@BillingCycleStartDate output
If Not (@BillingCycleStartDate is NULL)
begin
	Set @MainPreBillingCycleDate = @BillingCycleStartDate
	Set @PreBillingCycleDisplayDate = dateadd(day,1, @MainPreBillingCycleDate)
end
Else
	goto error_handler

While @i <= @LenT
BEGIN

		Set @Pt = CharIndex(',',@OptionsList,@i)
		Select @i1 = Case @i When  0 then 1 Else @i End

		If @Pt = 0
			GOTO OneLoop
		Set @CommaT =  Substring(@OptionsList,@i1, @Pt-@i1)
		GOTO Increment
	Loop:
		Set @CommaT=  Substring(@OptionsList,@Pt+ 1 , len(@OptionsList))

	Increment:
		Set @MainOptionsID = convert(int,@CommaT)

	select @ProdID = ProductsID from Options where OptionsID = @MainOptionsID
	set @BillingCycleStartDate = @MainPreBillingCycleDate

	If @LocationID = 0
		DECLARE Csr_PersonInformation Cursor Fast_Forward For
		SELECT 	pc.PersonsCoverageID, pc.ProductsID, pc.OptionsID, pc.CoverageBeginDate, pc.CoverageChangeDate, pc.CoverageEndDate, 
			pc.AssignmentDate, pc.TerminationAssignmentDate, MonthlyPremium, pc.PersonsID, pc.EventDate, prod.ProductPlanStartDate, 
			O.CostAgeReduceRuleID, prod.BaseDateForCostAgeCalculationID
		FROM	PersonCoverage pc
			INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
			INNER JOIN Products prod ON pc.ProductsID = prod.ProductsID 
			INNER JOIN Options O ON pc.optionsID = O.optionsID 
			INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		WHERE	pc.EmployersID = @EmployersID AND pc.OptionsID = @MainOptionsID AND ela.AdministrationID = @AdministratorID 
			AND ( 
				(pc.CoverageChangeDate <= @BillingCycleStartDate AND pc.AssignmentDate between dateadd(day,1,@BillingCycleStartDate) AND @BillingCycleDate)
				OR
				(pc.CoverageEndDate <= @BillingCycleStartDate AND pc.TerminationAssignmentDate between dateadd(day,1,@BillingCycleStartDate) AND @BillingCycleDate)
			)
	Else
		DECLARE Csr_PersonInformation Cursor Fast_Forward For
		SELECT 	pc.PersonsCoverageID, pc.ProductsID, pc.OptionsID, pc.CoverageBeginDate, pc.CoverageChangeDate, pc.CoverageEndDate, 
			pc.AssignmentDate, pc.TerminationAssignmentDate, MonthlyPremium, pc.PersonsID, pc.EventDate, prod.ProductPlanStartDate, 
			O.CostAgeReduceRuleID, prod.BaseDateForCostAgeCalculationID
		FROM	PersonCoverage pc
			INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
			INNER JOIN Products prod ON pc.ProductsID = prod.ProductsID 
			INNER JOIN Options O ON pc.optionsID = O.optionsID 
			INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		WHERE	pc.EmployersID = @EmployersID AND pc.OptionsID = @MainOptionsID AND ela.AdministrationID = @AdministratorID 
			AND ( 
				(pc.CoverageChangeDate <= @BillingCycleStartDate AND pc.AssignmentDate between dateadd(day,1,@BillingCycleStartDate) AND @BillingCycleDate)
				OR
				(pc.CoverageEndDate <= @BillingCycleStartDate AND pc.TerminationAssignmentDate between dateadd(day,1,@BillingCycleStartDate) AND @BillingCycleDate)
			)
			AND p.EmployersLocationID = @LocationID

	Open Csr_PersonInformation

	Fetch Next from Csr_PersonInformation into  	@PersonsCoverageID,@ProductsID,@OptionsID,@CoverageBeginDate,@CoverageChangeDate, @CoverageEndDate,
							@AssignmentDate,@TerminationAssignmentDate,@Premium, @PersonsID, @EventDate, @ProductPlanStartDate, @CostAgeReduceRuleID, @AgeFieldID
	
	While @@Fetch_Status = 0
		BEGIN
			Set @iProcess = 0
			Set @BillingCycleStartDate = ""
			Set @Count = 0
			Set @PreBillingCycleDate = @MainPreBillingCycleDate
			Set @NewPremium = 0

			If ((@CoverageChangeDate <= @PreBillingCycleDate) AND (@AssignmentDate >= @PreBillingCycleDisplayDate AND @AssignmentDate <= @BillingCycleDate))
				BEGIN
					While (@CoverageChangeDate <= @PreBillingCycleDate)
						BEGIN
							Exec stp_GetBillingCycleStartDate @CycleID ,@EmployersID,@PreBillingCycleDate,@BillingCycleStartDate output
							Set @PreBillingCycleDate = @BillingCycleStartDate
					
							If @iProcess > 0
								Set @Count = @Count + 1
									
							Set @iProcess = 2
							Set @AdjustmentStartDate = @BillingCycleStartDate
							Set @BillingCycleStartDate = ""
						END

					Select @ProratedPercentage = ProratedPercentage 
					from EmployersBillingRule ebr INNER JOIN BillingRuleValue brv
						ON ebr.EffectiveBillingRuleID = brv.BillingRuleID 
					Where ebr.OptionsID = @OptionsID and ebr.EmployersID = @EmployersID
						and ebr.ProductsID = @ProductsID 
						and datepart(day,@CoverageChangeDate) between brv.FromDay and brv.ToDay

					Set @NewPremium = (@Count * @Premium) + (@Premium * (@ProratedPercentage/100))
				END
			Else
				BEGIN
					While (@CoverageEndDate <= @PreBillingCycleDate)
						BEGIN
							Exec stp_GetBillingCycleStartDate @CycleID ,@EmployersID,@PreBillingCycleDate,@BillingCycleStartDate output
							Set @PreBillingCycleDate = @BillingCycleStartDate
							
							If @iProcess > 0
								Set @Count = @Count + 1
							
							Set @iProcess = 2
							Set @AdjustmentStartDate = @BillingCycleStartDate
							Set @BillingCycleStartDate = ""
						END

					Select @ProratedPercentage = ProratedPercentage 
					from EmployersBillingRule ebr INNER JOIN BillingRuleValue brv
						ON ebr.TerminatedBillingRuleID = brv.BillingRuleID 
					Where ebr.OptionsID = @OptionsID and ebr.EmployersID = @EmployersID
						and ebr.ProductsID = @ProductsID 
						and datepart(day,@CoverageEndDate) between brv.FromDay and brv.ToDay

					Set @NewPremium = ((@Count * @Premium) + (@Premium * (1-(@ProratedPercentage/100)))) * -1
				END

			IF (@CostAgeReduceRuleID > 0 AND @AgeFieldID IS NOT NULL)
			begin
				SET 	@blnAgeField = 1
				SET 	@Age = 0

				EXEC 	Util_AgeCalculate @EmployersID, @PersonsID, @ProductsID, @OptionsID, @EventDate, @CoverageChangeDate, 0, 0, @Age Output 

			end

			INSERT INTO #Tmp_Details (
				Name,SSN,Gender,BirthDate,HireDate,TermDate,CoverageEffectiveDate,CoverageEndDate,
				JobTitle,OptionName,ProductName,ProductTypeID,CoverageLevel,Rate,Premium,Volume,
				AdjustmentStartDate,AdjustmentEndDate,Age,AgeField,EmployerName,LocationID,LocationName, 
				BeginDate,EndDate )
			SELECT 	p.LastName + ', ' + p.FirstName as Name,p.SSN,eeg.GenderName as Gender,
				p.DateofBirth as BirthDate,p.HireDate,p.TerminationDate as TermDate,
				pc.CoverageChangeDate,pc.CoverageEndDate,p.Title as JobTitle,left(o.OptionName,50),
				products.productname, products.eeProductTypeID,ocl.CoverageName as CoverageLevel,
				pc.Rate,@NewPremium,pc.Volume,dateadd(day,1,@AdjustmentStartDate),
				@MainPreBillingCycleDate,@Age,@blnAgeField,E.Name,EL.EmployersLocationID,EL.Name, 
				@PreBillingCycleDisplayDate,@BillingCycleDate
			FROM 	PersonCoverage pc 
				INNER JOIN (Persons p INNER JOIN eeGender eeg ON p.eeGenderID  = eeg.eeGenderID) 
					ON p.PersonsID = pc.PersonsID 
				INNER JOIN Options o ON pc.OptionsID = o.OptionsID
				INNER JOIN Products ON Products.ProductsID = O.ProductsID 
				INNER JOIN Employers E ON P.EmployersID = E.EmployersID 
				INNER JOIN EmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
				LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.OptionsID = ocl.OptionsID 
					AND pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
			WHERE 	pc.PersonsCoverageID  = @PersonsCoverageID 
				AND pc.ProductsID = @ProductsID 
				AND pc.OptionsID = @OptionsID
	
	Fetch Next from Csr_PersonInformation into  	@PersonsCoverageID,@ProductsID,@OptionsID,@CoverageBeginDate,@CoverageChangeDate, @CoverageEndDate,
							@AssignmentDate,@TerminationAssignmentDate,@Premium, @PersonsID, @EventDate, @ProductPlanStartDate, @CostAgeReduceRuleID, @AgeFieldID

	END
	
	Close Csr_PersonInformation
	Deallocate Csr_PersonInformation

	If @StrProcessFlag = 1
		Break
	Set @i =  @Pt + 1

	OneLoop:
	If Charindex(',',@OptionsList,@i) = 0
		BEGIN
			Set @StrProcessFlag = 1
			GOTO Loop
		END
END

If (SELECT Count(*) FROM #Tmp_Details) = 0 -- no coverage records for the option
	BEGIN
		If @LocationID = 0
			INSERT INTO #Tmp_Details(
				Name,SSN,Gender,BirthDate,HireDate,TermDate,CoverageEffectiveDate,CoverageEndDate,
				JobTitle,OptionName,ProductName,ProductTypeID, CoverageLevel,Rate,Premium,Volume,
				AdjustmentStartDate,AdjustmentEndDate,Age,AgeField,EmployerName,LocationID,LocationName, 
				BeginDate,EndDate )
			SELECT 	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,left(O.OptionName,50),products.productname, 
				products.eeProductTypeID, NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,E.Name, 
				EL.EmployersLocationID,EL.Name,@PreBillingCycleDisplayDate,@BillingCycleDate 
			FROM 	Employers E
				INNER JOIN Options O ON E.EmployersID = O.EmployersID 
				INNER JOIN Products ON Products.ProductsID = O.ProductsID 
				INNER JOIN (EmployersLocation EL 
					INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
						AND EA.EmployersID = EL.EmployersID) 
					ON EL.EmployersID = E.EmployersID 
			WHERE 	EA.AdministrationID = @AdministratorID 
				AND O.OptionsID = @MainOptionsID 
				AND E.EmployersID = @EmployersID 
		Else
			INSERT INTO #Tmp_Details(
				Name,SSN,Gender,BirthDate,HireDate,TermDate,CoverageEffectiveDate,CoverageEndDate,
				JobTitle,OptionName,ProductName,ProductTypeID, CoverageLevel,Rate,Premium,Volume,
				AdjustmentStartDate,AdjustmentEndDate,Age,AgeField,EmployerName,LocationID,LocationName, 
				BeginDate,EndDate )
			SELECT 	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,left(O.OptionName,50),products.productname, 
				products.eeProductTypeID, NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,E.Name, 
				EL.EmployersLocationID,EL.Name,@PreBillingCycleDisplayDate,@BillingCycleDate 
			FROM 	Employers E
				INNER JOIN Options O ON E.EmployersID = O.EmployersID 
				INNER JOIN Products ON Products.ProductsID = O.ProductsID 
				INNER JOIN (EmployersLocation EL 
					INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
						AND EA.EmployersID = EL.EmployersID) 
					ON EL.EmployersID = E.EmployersID 
			WHERE 	EA.AdministrationID = @AdministratorID 
				AND O.OptionsID = @MainOptionsID 
				AND E.EmployersID = @EmployersID 
				AND EL.EmployersLocationID = @LocationID

	end

IF (SELECT BaseDateForCostAgeCalculationID FROM Products WHERE productsID = @prodID) Is Not Null
	Update #Tmp_Details set AgeField = 1	

error_handler:
	
ReturnResult:

EndProcess: 
	--goto ReturnResult


Select * from #Tmp_Details Order by Name


Drop table #Tmp_Details	
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


