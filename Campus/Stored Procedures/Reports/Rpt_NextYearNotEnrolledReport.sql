CREATE procedure stage.Rpt_NextYearNotEnrolledReport
	@ProductsID int, 
	@AdminID int, 
	@EmployersID int, 
	@GroupID int

AS

------------------------------------------------------------------------------------------------------------------------
-- Modification History
-- Developer		Date		Description
-- ---------		----		-----------
-- Carlis Knight	12/9/2004	TD#2479 Last Select included Products instead of NextYearProducts
-- Steven Cudd		11/16/2005	Enhanced performance due to CE10 issues
-- Carlis Knight	11/23/2005	Re-written for performance
-- Carlis Knight	10/30/2009	Functionality for no records found
------------------------------------------------------------------------------------------------------------------------

-- Test Data Section
-- Declare @ProductsID int, @AdminID int, @EmployersID int, @GroupID int, @intCount int
-- Select @ProductsID=688, @AdminID=94, @EmployersID=24, @GroupID=11, @intCount=1
-- End Test Data Section

SET NOCOUNT ON

DECLARE @eeClassID int, @EmployersLocationID int, @PersonsID int, @DefaultOptionID int, 
	@EffDate smalldatetime, @HireDate smalldatetime, @TerminationDate smalldatetime,
	@datEffDate DateTIme, @ProdElg int, @IsOptnEligable int, @NYOptionEligible int,  
	@intProdCount int, @intProdPosition int, @intPerCount int, @intPerPosition int

CREATE TABLE #tblResults(
	PersonsID int, 
	ProductsID int)

CREATE TABLE #tblProducts(
	eeClassID int, 
	EmployersLocationID int, 
	ProductsID int, 	
	DefaultOptionsID int,
	RecordPosition int identity(1,1))

CREATE TABLE #tblPersons(
	PersonsID int,
	HireDate smalldatetime,
	RecordPosition int identity(1,1))

If @ProductsID = 0
	INSERT INTO #tblProducts(eeClassID,EmployersLocationID,ProductsID,DefaultOptionsID)
	SELECT DISTINCT oes.eeClassID, oes.EmployersLocationID, nyp.ProductsID, nDPC.DefaultOptionsID
	FROM 	OESchedules oes
		inner join OEScheduleProducts OESP on oes.oeschedulesid = OESP.oeschedulesid
		inner join NextYearProducts NYP ON OESP.ProductsID = NYP.ProductsID 
		inner join NextYearDefaultProductCoverage nDPC ON NYP.ProductsID =nDPC.ProductsID 
			AND NYP.EmployersID = nDPC.EmployersID
	WHERE 	(Datediff(day, BeginDate, getdate()) >= 0 -- AE Period start
		OR (Datediff(day, BeginDate, getdate() ) >= 0 and Datediff(day, EndDate, getdate()) = 1)) -- End of AE Period
		AND oes.EmployersID = @EmployersID
		and NYP.ProductPlanStartDate > GetDate()
Else
	INSERT INTO #tblProducts(eeClassID,EmployersLocationID,ProductsID,DefaultOptionsID)
	SELECT DISTINCT oes.eeClassID, oes.EmployersLocationID, nyp.ProductsID, nDPC.DefaultOptionsID
	FROM 	OESchedules oes
		inner join OEScheduleProducts OESP on oes.oeschedulesid = OESP.oeschedulesid
		inner join NextYearProducts NYP ON OESP.ProductsID = NYP.ProductsID 
		inner join NextYearDefaultProductCoverage nDPC ON NYP.ProductsID =nDPC.ProductsID 
			AND NYP.EmployersID = nDPC.EmployersID
	WHERE 	(Datediff(day, BeginDate, getdate()) >= 0 -- AE Period start
		OR (Datediff(day, BeginDate, getdate() ) >= 0 and Datediff(day, EndDate, getdate()) = 1)) -- End of AE Period
		AND oes.EmployersID = @EmployersID
		and nyp.ProductsID = @ProductsID
		and NYP.ProductPlanStartDate > GetDate()

SELECT 	@intProdCount = count(*) FROM #tblProducts
SET	@intProdPosition = 1

While @intProdPosition <= @intProdCount
	Begin
		SELECT	@eeClassID=eeClassID, @EmployersLocationID=EmployersLocationID, 
			@ProductsID=ProductsID, @DefaultOptionID=DefaultOptionsID
		FROM	#tblProducts
		WHERE	RecordPosition = @intProdPosition

		--Take One Person at a Time
		TRUNCATE TABLE #tblPersons

		INSERT INTO #tblPersons(PersonsID, HireDate)
		SELECT	DISTINCT P.personsid, P.HireDate 
		FROM 	NextYearClassesOptions NYCO 
			INNER JOIN Persons P ON NYCO.eeClassid = P.eeClassid 
			INNER JOIN EmployerPersonStatus EPS ON P.EmployersID = EPS.EmployersID 
				AND P.eePersonStatusID = EPS.eePersonStatusID 
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID 
		WHERE 	EA.AdministrationID = @AdminID 
			AND P.EmployersID = @EmployersID 
			AND P.EmployersLocationID =@EmployersLocationID
			AND NYCO.productsid = @ProductsID 
			AND NYCO.employersid = @EmployersID 
			AND P.eeClassID = @eeClassID 
			AND EPS.ReceiveDefaultFlag = 1
			AND (P.PersonsID not in (select Personsid from NextYearPersonCoverage 
						where Employersid = @EmployersID AND productsid = @ProductsID 
						AND (CoverageEndDate is null OR CoverageEndDate < getdate()) )) 
			AND (P.eeClassID in (select eeClassid from NextYearClassesOptions 
						where Employersid  =  @EmployersID AND ProductsID = @ProductsID AND OptionsID = @DefaultOptionID)) 

		SELECT 	@intPerCount = count(*) FROM #tblPersons
		SET	@intPerPosition = 1
	
		While @intPerPosition <= @intPerCount
			Begin
				SELECT	@personsID=PersonsID, @HireDate=HireDate
				FROM	#tblPersons
				WHERE	RecordPosition = @intPerPosition

				If Not Exists(SELECT * FROM #tblResults WHERE PersonsID=@PersonsID AND ProductsID=@ProductsID)
					Begin
						SET @ProdElg = 0
						-- Check Product Eligibility for this person... Added on 8/12/2002
						exec stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, 1, @HireDate, 1, @ProdElg OUTPUT
			
						If @ProdElg = 1
							Begin
								if (Select count(*) from NextYearClassesOptions where OptionsID = @DefaultOptionID and eeClassID =  @eeClassid) > 0 
									Begin
										SET @NYOptionEligible = 0
										-- Check Option Eligibility... Added on 1/14/2002
										exec dbo.stp_CheckNYOptionEligible @DefaultOptionID, @PersonsID, @EmployersID, 1, @NYOptionEligible OUTPUT
				
										If @NYOptionEligible = 1
											Begin
												SET @IsOptnEligable = 0
												-- Check Option Salary Range Eligiblity... Added on 10/01/2002
												exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @DefaultOptionID, 0, @IsOptnEligable OUTPUT
					
												If @IsOptnEligable = 1
													Insert into #tblResults Values(@PersonsID, @ProductsID)
											End
									End
							End
					End
				SET @intPerPosition = @intPerPosition + 1
			End -- End of NYDefaultProductCoverage row
	
		SET @intProdPosition = @intProdPosition + 1
	End -- End of One Product

if ((SELECT count(*) FROM #tblResults) = 0)
	SELECT	'Next Year' [CurrentYear],'' [BenefitName],'' [PersonName],'' [SSN],'' [Email],'' [ClassName],'' [EmployerLocation],'No Records Found' [EmployerName]
else
	SELECT DISTINCT 
		'Next Year' AS CurrentYear,
		Products.ProductName BenefitName,
		P.LastName + ', ' + P.FirstName AS PersonName,
		P.SSN,
		P.Email,
		Classes.ClassName,
		EmployersLocation.Name AS EmployerLocation,
		Employers.Name AS EmployerName
	FROM	Persons P
		INNER JOIN #tblResults ON P.PersonsID = #tblResults.PersonsID 
		INNER JOIN NextYearProducts Products ON #tblResults.ProductsID = Products.ProductsID
		INNER JOIN Classes ON P.eeClassID = Classes.eeClassID AND P.EmployersID = Classes.EmployersID
		INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = P.EmployersLocationID AND EmployersLocation.EmployersID = P.EmployersID 
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID

drop table #tblResults
drop table #tblProducts
drop table #tblPersons
GO
