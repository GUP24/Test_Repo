SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
SET ANSI_WARNINGS OFF
GO
/**************************************************************************************************
FOR:		Generic Benefits Summary
CAMPUS VERSION:	5.0 
DATE CREATED:	[08/21/2003] 
AUTHOR: 	[Paul Phillips]
DESCRIPTION:	Provides data required to support the Generic Benefit Summary Report
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
10/10/03 	P.Phillips	Changed logic to calculate ER/EE Costs.  Previous logic stated
				TC.Pending <> 1.  Now it is TC.Pending = 0

10/10/03	P.Phillips	Changed logic in the select statement that gathers info. for 
				products that allow dependents so that the join between 
				#TmpConsolidated and #TmpDependents tables is based on 
				AppPersonRecordID.  

10/27/2003	P. Phillips 	Changed the concatenated 'City, State, Zip' fields so that the
				city informaiton would not cause the rest of the concatenation 
				to fail by exceeding the space available.  Used LEFT and RTRIM 
				string functions.

10/28/2003	P. Phillips	TTWEB #5201.  Changed sub query that generates TotalEmployerCost
				and TotalPremium values so that it tied back to the outer query
				using PersonsID.

11/3/2003	P. Phillips	TTWEB 5235.  Changed size of DepInfoName field to avoid truncation
				error.

11/4/2003 	P. Phillips	TTWEB 5254.  Added MonthlyPremium to the recordset that is returned.
				This value was needed by the report code.

11/11/2003	P. Phillips	TTWEB 5262.  Changed logic for calculating Total Employee Cost.

11/11/2003	P. Phillips	TTWEB 5253.  Changed logic for calculating Total Employer Cost.

11/19/2003	P. Phillips	TTWEB 5390.  Added ProductView field as part of where clause
					     when determining person and dependent benefits.
					     This prevents hidden products from being included
					     in cost calculations.

11/20/2003	P. Phillips	TTWEB 5428.  Include Sort on Lastname and firstname.

11/21/2003	P. Phillips	TTWEB 5389.  Get the Dependent.HideUnhideFlag so that dependent 
					     information can be shown in the report based on its
					     value.

11/26/2003	P. Phillips 	TTWEB 5437.  Changed the data type on PayPeriodPremium to Decimal(18,8).
					     Changed the PayPeriodPremium calculations.

11/26/2003	P. Phillips	Added sort on Volume field to ensure that when volume is the only
				thing varying within a product/option combination the grouping of
				the records would allow for sequential processing by the report. 

12/2/2003	P. Phillips	TTWEB #5467.  Revised the way Dependents are returned so that all
				Dependents appear for products that support dependents.

3/30/2004	C. Knight	TestDirector #241.  Total Employer Cost  should include the emplyer's 
				cost of a  product whose tax status is "N/A". 

3/31/2004	C. Knight 	TestDirector #37.  If only future coverage exist, or all current coverage
				records are hidden, display future coverage costs.

7/8/2004	C. Knight	TD #1142 and #1158.  The spec calls for the Coverage Dates to be CoverageChangeDate 
				through CoverageEndDate.  However, the report was using CoverageBeginDate instead of
				CoverageChangeDate.  I left the create temporary table defs the same so I wouldn't have
				to change the report itself, but I populate CoverageBeginDate with CoverageChangeDate.  I
				checked the spec and CoverageBeginDate is not referenced anywhere in the spec.

8/24/2004	C. Knight	TD #1409.  The report was showing "Not Covered" on dependents that had coverage in the
				next year version of the report.  Selection was being made from dependentCoverage instead
				of nextYearDependentCoverage.

4/5/2005	Subhash		TD # 3652 Dependent Coverages are duplicated for future effective benefits

10/16/2008	Leland		Corrected a problem with nulling a record set instead of nulling a join.

10/24/2008	Leland		Additional correction related to the one on 10/16/2008 for NY

11/24/2008	Carlis		Added ability to run next year report by date.
3/17/2009	Carlis		Changing definition of ConfirmationYear to use ProductPlanStartDate
6/10/2009	Carlis		Adding dependent verification
7/10/2009	Carlis		Adding coverage assignment date
_________________________________________________________________________________________________
**************************************************************************************************/
CREATE PROCEDURE stage.rpt_ConfirmationStatementWithAssignmentDate  
(@FromDate DateTime, @ToDate DateTime, @NextYear int, @LocationID int, @AdminID int, @EmployersID int, @GroupID int, @SSN char(11), @DateField int = 0)

AS

SET NOCOUNT ON

declare @current int -- 0=Current 1=Future
declare @currentCount int

IF @LocationID = 0 
   SET @LocationID = NULL

IF ISDATE(@FromDate) = 0
	BEGIN
		SET @FromDate = NULL
		SET @ToDate = NULL
		SET @DateField = 2
	END

IF @SSN = '          '
   SET @SSN = NULL

CREATE TABLE #PERSONS
		(
		Pending int,
		PersonsID int,
		Flag int,  -- 0 - Employee benefit records, 1 - Cost Info Records, 2 - Dependent Info records
		FirstName varchar(50),
		LastName varchar(50),
		Address varchar(100),
		Address2 varchar(100),
		CityCode  varchar(66),
		ProductOrder int,
		ProductName varchar(100), 
		eeProductTypeID int,
		DependentFlag int,
		BeneficiaryFlag int,
		OptionName varchar(255),
		CoverageName varchar(150),
		MonthlyCostPre float,
		PayPeriodPremium decimal(18,8),
		MonthlyCostPost float,
		PayPeriodCostPre float,
		PayPeriodCostPost float,
		[Dep Name] varchar(118),
		IsPrimary varchar(20),
		BenePercent varchar(5), -- 12/9/2002 changed from float to varchar
		Volume float,
		DateOfBirth DateTime,
		HireDate DateTime,
		ConfirmationYear int,
		[Total Employer Cost] float,
		[Total Premium]  float,
		TotalPreCost float,
		TotalPostCost float,
		[Total Employee Cost] float,
		DepInfoName varchar(118),
		DepInfoDOB DateTime,
		DepInfoRelation varchar(100),
		DepInfoGender varchar(10),
		PersonPCP1Name varchar(100), 
		DepPCP1Name varchar(100),
		CoverageChangeDate DateTime,
		DependentsID int,	-- 07/24/2003 Added to prevent duplicate bene and dependent records PP
		ShowPremiumCostFlag tinyint,
		ProductView	tinyint,
		ViewCostFlag	tinyint,
		ShowVolumeFlag	tinyint,
		EmpLocationName  varchar(50),
		EmpLocationAddress  varchar(50),
		EmpLocationAddress2  varchar(50),
		EmpLocationCityCode  varchar(66),
		EmployerName varchar(50),
		PersonEstPatient1 tinyint,
		PersonEstPatient2 tinyint,
		PersonPCP2Name varchar(100),
		DepEstPatient1 tinyint,
		DepEstPatient2 tinyint,
		DepPCP2Name varchar(100),
		EmpLocationID int,
		ProofDocument varchar(100),
		ProofRequiredDate smalldatetime,
		DepCoverageChangeDate DateTime,
		DepCoverageEndDate DateTime,
		ApprovalFlag int,
		ProofRequiredFlag int,
		DepCoverageBeginDate DateTime,
		CoverageEndDate DateTime,
		CoverageBeginDate DateTime,
		TaxStatusFlag tinyint,
		TaxFlag tinyint,
		BeneAssignmentDate SmallDateTime,
		Disclaimer varchar(3000),
		Premium float,
		DependentHideUnhideFlag tinyint,
		OptOutFlag tinyint,
		ProductsID int,
		EmployerContribution decimal(9,2),
		VerificationFlag tinyint,
		AssignmentDate smalldatetime
		)

CREATE TABLE #TmpDependents
		(
		Pending int,
		DependentsID int,
		DependentCoveragesID int,
		PersonsCoverageID int,
		PCPName1 varchar(100),
		CoverageEndDate DateTime,
		PCPName2 varchar(100),
		EstPatient1 tinyint,
		EstPatient2 tinyint,
		CoverageChangeDate DateTime,
		eeApprovalFlagID int,
		ProofDocument varchar(100),
		CoverageBeginDate DateTime,
		AppPersonRecordID int
		)

CREATE TABLE #TmpConsolidated
		(
		Pending int,		
		PersonsID int,
		PersonsCoverageID int,
		ProductsID int,
		OptionsID int,
		eeCoverageLevelsID int,
		MonthlyPremium float,
		MonthlyCostPre float,
		MonthlyCostPost float,
		PayPeriodCostPre float,
		PayPeriodCostPost float,
		Volume float,
		TaxFlag int,
		CoverageChangeDate DateTime,
		CoverageEndDate DateTime,
		PersonPCP1Name varchar(100),
		PersonPCP2Name varchar(100),
		PersonEstPatient1 tinyint,
		PersonEstPatient2 tinyint,
		eeApprovalFlagID int,
		ProofDocument varchar(100),
		ProofRequiredFlag int,
		ProofRequiredDate smalldatetime,
		AppPersonRecordID int,
		CoverageBeginDate DateTime,
		ShowPremiumCost tinyint,
		AssignmentDate smalldatetime
		)

CREATE TABLE #PersonsIncluded (
		PersonsID int)

IF @NextYear = 1 --Current Year
BEGIN

If (@SSN IS NOT NULL)
	BEGIN
		INSERT INTO #PersonsIncluded
		SELECT	PersonsID
		FROM	Persons	
		WHERE	EmployersID = @EmployersID
				AND SSN = @SSN
				AND (TerminationDate > getdate() OR TerminationDate IS NULL)
	END
Else If (@DateField = 0)
	BEGIN
		INSERT INTO #PersonsIncluded
		SELECT	PersonsID
		FROM	Persons	
		WHERE	EmployersID = @EmployersID
				AND HireDate BETWEEN @FromDate AND @ToDate
				AND (TerminationDate > getdate() OR TerminationDate IS NULL)
	END
Else If (@DateField = 1)
	BEGIN
		INSERT INTO #PersonsIncluded
		SELECT	DISTINCT PersonsID
		FROM	PersonCoverage	
		WHERE	EmployersID = @EmployersID
				AND CoverageChangeDate BETWEEN @FromDate AND @ToDate
				AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)

		INSERT INTO #PersonsIncluded
		SELECT	DISTINCT pc.PersonsID
		FROM	AppPersonCoverage pc LEFT OUTER JOIN #PersonsIncluded p on pc.PersonsID = p.PersonsID	
		WHERE	EmployersID = @EmployersID
				AND CoverageChangeDate BETWEEN @FromDate AND @ToDate
				AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
				AND p.PersonsID IS NULL

		INSERT INTO #PersonsIncluded
		SELECT	DISTINCT pc.PersonsID
		FROM	PendingPersCoverage pc LEFT OUTER JOIN #PersonsIncluded p on pc.PersonsID = p.PersonsID	
		WHERE	EmployersID = @EmployersID
				AND CoverageChangeDate BETWEEN @FromDate AND @ToDate
				AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
				AND p.PersonsID IS NULL
	END
Else
	BEGIN
		INSERT INTO #PersonsIncluded
		SELECT	PersonsID
		FROM	Persons	
		WHERE	EmployersID = @EmployersID
				AND (TerminationDate > getdate() OR TerminationDate IS NULL)
	END

INSERT INTO 	#TmpConsolidated
SELECT	0,
		PC.PersonsID,
		PersonsCoverageID,
		PC.ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		MonthlyPremium,
		MonthlyCostPre ,
		MonthlyCostPost ,
		PayPeriodCostPre ,
		PayPeriodCostPost,
		Volume ,
		TaxFlag ,
		CoverageChangeDate ,
		CoverageEndDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		NULL,
		NULL,
		EmployersEvents.ProofRequired,
		NULL,
		NULL,
		CoverageChangeDate,
		E.ShowPremiumCostFlag,
		AssignmentDate
FROM
		Persons P
		INNER JOIN #PersonsIncluded inc on P.PersonsID = inc.PersonsID
		INNER JOIN Employers E ON E.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN EmployersEvents ON EmployersEvents.EmployersID = @EmployersID 
			and EmployersEvents.eeEventsID = PC.eeEventID

WHERE
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND P.EmployersLocationID IN (Coalesce(@LocationID,P.EmployersLocationID))
		AND (P.TerminationDate > getdate() OR P.TerminationDate IS NULL)
		AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
		AND Products.ProductView IN (1,2) 
order by PC.ProductsID, PC.OptionsID

Select @currentCount=count(*)
From #tmpConsolidated TC join products p on TC.productsID=p.productsID
where pending=0 and productView in (1,2)

if @currentCount>0
	Set @current=0 -- non-hidden current coverages exists
else
	Set @current=1 -- no current coverages exists that are not hidden

INSERT INTO 	#TmpConsolidated
SELECT	1,
		AP.PersonsID,
		PersonsCoverageID,
		AP.ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		MonthlyPremium,
		MonthlyCostPre ,
		MonthlyCostPost ,
		PayPeriodCostPre ,
		PayPeriodCostPost,
		Volume ,
		TaxFlag ,
		CoverageChangeDate ,
		CoverageEndDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		eeApprovalFlagID,
		ProofDocument,
		EmployersEvents.ProofRequired As ProofRequiredFlag,
		ProofRequiredDate,
		NULL,
		CoverageChangeDate,
		E.ShowPremiumCostFlag,
		AssignmentDate
		
FROM		Persons P
		INNER JOIN #PersonsIncluded inc on P.PersonsID = inc.PersonsID
		INNER JOIN Employers E ON E.EmployersID = P.EmployersID
		INNER JOIN PendingPersCoverage AP ON AP.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = AP.ProductsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN EmployersEvents ON EmployersEvents.EmployersID = @EmployersID 
			and EmployersEvents.eeEventsID = AP.eeEventID

WHERE	EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND P.EmployersLocationID IN (Coalesce(@LocationID,P.EmployersLocationID))
		AND (P.TerminationDate > getdate() OR P.TerminationDate IS NULL)
		AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
		AND Products.ProductView IN (1,2)

order by AP.ProductsID,AP.OptionsID
-- Start: future effective date records 6/20/2003, SD 
INSERT INTO	#TmpConsolidated
SELECT	2,
		AP.PersonsID,
		PersonsCoverageID,
		AP.ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		MonthlyPremium,
		MonthlyCostPre ,
		MonthlyCostPost ,
		PayPeriodCostPre ,
		PayPeriodCostPost,
		Volume ,
		TaxFlag ,
		CoverageChangeDate ,
		CoverageEndDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		eeApprovalFlagID,
		ProofDocument,
		EmployersEvents.ProofRequired,
		ProofRequiredDate,
		AP.AppPersonRecordID,
		CoverageChangeDate,
		E.ShowPremiumCostFlag,
		AssignmentDate

FROM		Persons P
		INNER JOIN #PersonsIncluded inc on P.PersonsID = inc.PersonsID
		INNER JOIN Employers E ON E.EmployersID = P.EmployersID
		INNER JOIN APPPersonCoverage AP ON AP.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = AP.ProductsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN EmployersEvents ON EmployersEvents.EmployersID = @EmployersID 
			and EmployersEvents.eeEventsID = AP.eeEventID

WHERE	AP.eeApprovalFlagID IN (1,2)
		AND EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND P.EmployersLocationID IN (Coalesce(@LocationID,P.EmployersLocationID))
		AND (P.TerminationDate > getdate() OR P.TerminationDate IS NULL)
		AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
		AND Products.ProductView IN (1,2)

order by AP.ProductsID, AP.OptionsID
-- End: future effective date records

-- Start: current dependent coverage records 07/18/2003 PP

INSERT INTO #TmpDependents

SELECT 0,
	D.DependentsID,
	DC.DependentCoveragesID,
	DC.PersonsCoverageID,
	DC.PCPName1,
	DC.CoverageEndDate,
	DC.PCPName2,
	DC.EstPCP1Patient,
	DC.EstPCP2Patient,
	DC.CoverageChangeDate,
	NULL,
	NULL,
	DC.CoverageChangeDate,
	NULL

FROM
		Persons P
		INNER JOIN #TmpConsolidated TC ON TC.PersonsID = P.PersonsID
		INNER JOIN Dependents D ON D.PersonsID = P.PersonsID 
		INNER JOIN DependentCoverage DC ON DC.DependentsID = D.DependentsID
		AND DC.PersonsCoverageID = TC.PersonsCoverageID 

WHERE	
	D.IsBeneficiary IN (2, 3)
	AND TC.Pending = 0

-- End Current dependent coverage records

-- Start: future dependent effective date records 7/18/2003, PP 

INSERT INTO #TmpDependents

SELECT  2,
	D.DependentsID,
	DP.DependentCoveragesID,
	DP.PersonsCoverageID,
	DP.PCPName1,
	DP.CoverageEndDate,
	DP.PCPName2,
	DP.EstPCP1Patient,
	DP.EstPCP2Patient,
	DP.CoverageChangeDate,
	DP.eeApprovalFlagID,
	DP.ProofDocument,
	DP.CoverageChangeDate,
	DP.AppPersonRecordID

	FROM #TmpConsolidated TC
	INNER JOIN AppPersonCoverage AP ON AP.AppPersonRecordID = TC.AppPersonRecordID
	INNER join Dependents D ON D.PersonsID = TC.PersonsID
	LEFT JOIN AppDependentCoverage DP ON DP.AppPersonRecordID = AP.AppPersonRecordID
		AND D.DependentsID = DP.DependentsID -- 04/05/05, SD

	WHERE	TC.Pending = 2
		AND D.IsBeneficiary IN (2, 3)

-- End: future Dependent effective date records

		-- Select all employee benefit records where the product allows  dependents
		INSERT INTO 	#PERSONS
		SELECT	TC.Pending,
				P.PersonsID, 
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip ,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				OC.CoverageName AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,''),
				NULL ,
				NULL ,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				TC.PersonPCP1Name,
				DC.PCPName1,
				TC.CoverageChangeDate,	
				D.DependentsID,
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' ' +EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				TC.PersonEstPatient1,
				TC.PersonEstPatient2,
				TC.PersonPCP2Name,
				DC.EstPatient1,
				DC.EstPatient2,
				DC.PCPName2,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				DC.CoverageChangeDate,
				DC.CoverageEndDate,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				DC.CoverageChangeDate,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				NULL,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				D.HideUnhideFlag,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	Products ON Products.ProductsID = TC.ProductsID
				INNER JOIN	Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				LEFT JOIN	OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = TC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID

		-- Start Change to use #TmpDependents table PP
				LEFT JOIN Dependents D ON D.PersonsID = P.PersonsID and D.IsBeneficiary in (2,3)
				LEFT JOIN  #TmpDependents DC ON DC.DependentsID = D.DependentsID 
					and DC.PersonsCoverageID = TC.PersonsCoverageID and DC.Pending = TC.Pending

		WHERE	
				EA.AdministrationID = @AdminID
				AND ( Products.DependentFlag  = 1 ) -- Only products with dependents


		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product allows  beneficiaries
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				OC.CoverageName AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + ISNULL(D.FirstName, '') + ' ' + ISNULL(D.MiddleName,'')  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL, -- 12/12/2002
				NULL, 
				NULL,
				TC.CoverageChangeDate,
				D.DependentsID,	
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				BC.AssignmentDate,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				D.HideUnhideFlag,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate

		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN 	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	Products ON Products.ProductsID = TC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				INNER JOIN	Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN	OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = TC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
						LEFT JOIN Dependents D ON D.PersonsID = P.PersonsID AND D.isBeneficiary in (1, 3)
						LEFT  JOIN BeneficiaryCoveragePercents BC ON BC.DependentsID = D.DependentsID
						AND BC.ProductsID = TC.ProductsID AND BC.PersonsID = P.PersonsID
					
		WHERE	
				EA.AdministrationID = @AdminID

		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product allows self  beneficiaries -- 12/9/2002
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				P.LastName + ', ' + P.FirstName + ' '+ ISNULL(P.MiddleName, '')+' '+' (self)'  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL,
				NULL,	
				NULL, -- 12/12/2002
				NULL,
				NULL,
				TC.CoverageChangeDate,
				NULL,
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				BC.AssignmentDate,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				NULL,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
 				INNER JOIN	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	Products ON Products.ProductsID = TC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				INNER JOIN	Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				INNER JOIN 	 BeneficiaryCoveragePercents BC ON  BC.personsid = P.PersonsID
						AND BC.ProductsID = TC.ProductsID	
						AND BC.DependentsID = 0
					
		WHERE	
				EA.AdministrationID = @AdminID

		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product doesnt allow beneficiary or dependent
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,	
				Products.ProductOrder,	
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				NULL AS [Dep Name],
				NULL AS IsPrimary,
				NULL AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL, -- 12/12/2002
				NULL,
				NULL,
				TC.CoverageChangeDate,
				NULL, 			
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				NULL,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				NULL,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
					AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID

				INNER JOIN	Products ON Products.ProductsID = TC.ProductsID
				INNER JOIN	Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
						
		WHERE	
				EA.AdministrationID = @AdminID
				AND ( Products.DependentFlag  = 0  AND Products.BeneficiaryFlag = 0) -- Products with no dependents or beneficiaries


		INSERT INTO 	#PERSONS
		-- Select all dependent information for all employees. Note that the Flag is set to 2 which will be used to distinguish these records as dependent records
		SELECT	NULL,
				P.PersonsID,
				2,
				P.FirstName,
				P.LastName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL, -- 12/17/2002
				NULL,
				D.LastName + ', ' +ISNULL(D.FirstName, '')  + ' ' + ISNULL(D.MiddleName,'') AS [DepInfoName],
				ISNULL(D.DateOfBirth, '') AS [DepInfoDOB],
				RelationShipName AS Relation,
				CASE D.eeGenderID
					WHEN '1' THEN 'Male'
					WHEN '2' THEn 'Female'
					ELSE NULL
				END	AS Gender,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				D.DependentsID,
				NULL,
				NULL,
				NULL,
				NULL, 	
				EL.Name, 	
				NULL, 	
				NULL, 	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				D.HideUnhideFlag,
				Null,
				Null,
				Null,
				D.VerificationFlag,
				Null
		FROM		#TmpConsolidated TC	
				INNER JOIN Persons P ON P.PersonsID = TC.PersonsID
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				AND D.IsBeneficiary IN (2,3)
				INNER JOIN EmployerDependentRelation ED ON D.eeDependentRelationID = ED.eeDependentRelationID
					AND ED.EmployersID = P.EmployersID


		-- Select all cost information for all employees. Note that the Flag is set to 1 which will be used to distinguish these records as employee cost info records

	     	IF (select @current)=0
	            BEGIN	
					INSERT INTO #persons
					SELECT	Distinct NULL,
							P.PersonsID,
							1,
							P.FirstName,
							P.LastName,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL, 
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,					
							(
								SELECT 	SUM (CASE WHEN Products.ViewCostFlag > 0 THEN
										CASE TC.ShowPremiumCost 
										WHEN '0' THEN 0
										WHEN '1' THEN
											CASE  
											   WHEN TC.MonthlyPremium <= 0 THEN 0 								
											   ELSE TC.MonthlyPremium
											END
										WHEN '2' THEN
				 						 CASE WHEN TC.MonthlyPremium > 0 THEN 
											CASE 
								 			WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
											WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
					     						ELSE 
											   CASE WHEN Products.RoundingCostRuleID > 0 THEN
			      			      						CASE eeRoundingDirections.Name
				 		 	 					   WHEN 'UP' THEN
													  CASE	
							    							 WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
		     												convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
													 ELSE 0 
													 END
							 					   WHEN 'DOWN' THEN
													  CASE
							    							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
													 ELSE 0 
													 END
							 					   WHEN 'NEAREST' THEN
													  CASE
							    							 WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
														convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
													 ELSE 0 
													 END
							 					   WHEN 'EMPLOYERNEAREST' THEN
							     						  CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
								 							 CASE 
														WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
														ELSE 0 
														END
							     						  ELSE
								 						 CASE 
														WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
														ELSE 0
														END
				     			    						  END
							  		 			   WHEN 'DO NOTHING' THEN
													  CASE							     	   	    	 
													 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
													 ELSE 0
													 END
				  		  	 					END																
				   		    						ELSE
												CASE
				   		       						   WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) > 0 THEN
													  convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
												   ELSE 0 
												   END
						    						END
											END
		   	             							ELSE 0 							    
		     	             						END  
										WHEN '3' THEN
		  									CASE 
											WHEN TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)  <= 0 THEN 0
		  									ELSE TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)
											END
										WHEN '4' THEN
											 CASE WHEN TC.MonthlyPremium > 0 THEN 
													CASE WHEN TC.TaxFlag = 0 THEN
												CASE WHEN TC.MonthlyCostPost = TC.MonthlyPremium THEN TC.PayPeriodCostPost - TC.PayPeriodCostPost
												   ELSE
										   			CASE WHEN Products.RoundingCostRuleID > 0 THEN
				      			      						   CASE eeRoundingDirections.Name
					 		 	 						  WHEN 'UP' THEN
														 CASE
								    								WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
															ELSE 0 
															END
	   							 						  WHEN 'DOWN' THEN
														CASE
								    							   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
								 						  WHEN 'NEAREST' THEN
														CASE
														   WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
							    				         			convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
							 							  WHEN 'EMPLOYERNEAREST' THEN
							     								 CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
															CASE
								 	                				   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															  convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
															ELSE 0
															END
							     			      					  ELSE
															 CASE			
								 		        					WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
															ELSE 0
															END
				     			    			      					  END
							  		 	   				  WHEN 'DO NOTHING' THEN
														CASE
														   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
								     	   	    	 				  convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
				  		  	 							  END																
				   		    			    				   ELSE
														  CASE
				   		       									 WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost
														 ELSE 0 
	 													 END
						    			    				   END
														END
													ELSE
									 				   CASE WHEN TC.MonthlyCostPre = TC.MonthlyPremium THEN TC.PayPeriodCostPre - TC.PayPeriodCostPre
							     						   ELSE 
														  CASE WHEN Products.RoundingCostRuleID > 0 THEN
			      					      						   CASE eeRoundingDirections.Name
				 				 	 						  WHEN 'UP' THEN
															CASE
							    									   WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
																  convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
															   ELSE 0 
															   END
							 								  WHEN 'DOWN' THEN
															CASE
									    							  WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre												  
															  ELSE 0 
															  END
									 						  WHEN 'NEAREST' THEN
															CASE
									    							  WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
															  ELSE 0 
															  END
									 						  WHEN 'EMPLOYERNEAREST' THEN
							     									 CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
								 	                					CASE
																WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
																ELSE 0 
																END
									     							 ELSE
															   CASE
										 							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN 
																convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
																 ELSE 0 
																 END
				     					    							 END
									  		 				  WHEN 'DO NOTHING' THEN
															CASE
								     			   	    			  WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
															  ELSE 0 
															  END 
						  		  	 						  END																
						   		    							 ELSE
														   CASE
						   		       							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre
															 ELSE 0 
															 END
								    							 END
		     	             										   END 
													END
														 ELSE 0
															  END
												  END
												 ELSE 0
												 END)
								FROM	#TmpConsolidated TC 
								INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
								INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
								INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								LEFT JOIN eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
								LEFT JOIN eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
								WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
								AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
								AND TC.Pending = 0
							) ,
							(				
								SELECT 	SUM	((TC.MonthlyPremium   * 12)/PayCycle.NbOfPayChecks)
								FROM		#TmpConsolidated TC 
										INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
										INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
								WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
									AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
									AND TC.Pending = 0
							) ,
							(
								SELECT	ISNULL(SUM (CASE TC.TaxFlag
										WHEN '1' THEN 
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
											  ELSE TC.PayPeriodCostPre
							  			   END 
										WHEN '3' THEN 
										   CASE 
											  WHEN Products.ViewCostFlag IN ('1', '2') 
											  THEN CASE
											   WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre
											   ELSE 0
											   END
							  				  END 
											END) ,0)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE	TC.PersonsID = P.PersonsID 
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
										AND TC.Pending = 0
							),
							(
								SELECT	ISNULL(SUM (CASE TC.TaxFlag
											WHEN '0' THEN
											   CASE 
												  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
												  ELSE TC.PayPeriodCostPost
								  			   END 
											WHEN '3' THEN 
											   CASE 
												  WHEN Products.ViewCostFlag IN ('1', '2') 
								      				  THEN CASE
									   			  WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost
									   			  ELSE 0
												   END
							  					  END 
										END) ,0)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE	TC.PersonsID = P.PersonsID
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
										AND TC.Pending = 0
							),
							(	SELECT	SUM (CASE WHEN Products.ViewCostFlag IN ('1', '2') THEN
										CASE TC.TaxFlag
										WHEN '0' THEN
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
											  ELSE TC.PayPeriodCostPost
							  			   END 
										WHEN '1' THEN 
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
											  ELSE TC.PayPeriodCostPre
							  			   END 
										WHEN '3' THEN 
										   CASE 
											  WHEN Products.ViewCostFlag IN ('1', '2') 
											  THEN 
											   (CASE WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre ELSE 0 END) + (CASE WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost ELSE 0 END)
											  ELSE 0
	  										  END
										   END
										END)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE		TC.PersonsID = P.PersonsID
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
										AND TC.Pending = 0
							), 
							NULL,
							NULL,
							NULL,
							NULL,
							NULL, -- 12/12/2002
							NULL,
							NULL,
							NULL,	
							NULL,
							NULL,
							NULL,	
							NULL,
							EL.Name,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							P.EmployersLocationID,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,  
							NULL,
							NULL,
							NULL,
							NULL,
							Message,
							NULL,
							NULL,
							NULL,
							NULL,
							Null,
							Null,
							Null
					FROM		#TmpConsolidated TC
							INNER JOIN 	Persons	P ON P.PersonsID = TC.PersonsID
							INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
							LEFT OUTER JOIN	EmployersCustomizeMessage ECM ON ECM.EmployersID = @EmployersID
								AND ECM.eeASPPageID = 7 and ECM.eeASPSectionID = 3
	      	     END
	     	ELSE
	      	     BEGIN
					INSERT INTO #persons
						SELECT	Distinct NULL,
							P.PersonsID,
							1,
							P.FirstName,
							P.LastName,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL, 
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,					
							(
								SELECT 	SUM (CASE WHEN Products.ViewCostFlag > 0 THEN
										CASE TC.ShowPremiumCost 
										WHEN '0' THEN 0
										WHEN '1' THEN
											CASE  
											   WHEN TC.MonthlyPremium <= 0 THEN 0 								
											   ELSE TC.MonthlyPremium
											END
										WHEN '2' THEN
				 						 CASE WHEN TC.MonthlyPremium > 0 THEN 
											CASE 
								 			WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
											WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
					     						ELSE 
											   CASE WHEN Products.RoundingCostRuleID > 0 THEN
			      			      						CASE eeRoundingDirections.Name
				 		 	 					   WHEN 'UP' THEN
													  CASE	
							    							 WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
		     												convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
													 ELSE 0 
													 END
							 					   WHEN 'DOWN' THEN
													  CASE
							    							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
													 ELSE 0 
													 END
							 					   WHEN 'NEAREST' THEN
													  CASE
							    							 WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
														convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
													 ELSE 0 
													 END
							 					   WHEN 'EMPLOYERNEAREST' THEN
							     						  CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
								 							 CASE 
														WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
														ELSE 0 
														END
							     						  ELSE
								 						 CASE 
														WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
														ELSE 0
														END
				     			    						  END
							  		 			   WHEN 'DO NOTHING' THEN
													  CASE							     	   	    	 
													 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
														convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
													 ELSE 0
													 END
				  		  	 					END																
				   		    						ELSE
												CASE
				   		       						   WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) > 0 THEN
													  convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
												   ELSE 0 
												   END
						    						END
											END
		   	             							ELSE 0 							    
		     	             						END  
										WHEN '3' THEN
		  									CASE 
											WHEN TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)  <= 0 THEN 0
		  									ELSE TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)
											END
										WHEN '4' THEN
											 CASE WHEN TC.MonthlyPremium > 0 THEN 
													CASE WHEN TC.TaxFlag = 0 THEN
												CASE WHEN TC.MonthlyCostPost = TC.MonthlyPremium THEN TC.PayPeriodCostPost - TC.PayPeriodCostPost
												   ELSE
										   			CASE WHEN Products.RoundingCostRuleID > 0 THEN
				      			      						   CASE eeRoundingDirections.Name
					 		 	 						  WHEN 'UP' THEN
														 CASE
								    								WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
															ELSE 0 
															END
	   							 						  WHEN 'DOWN' THEN
														CASE
								    							   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
								 						  WHEN 'NEAREST' THEN
														CASE
														   WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
							    				         			convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
							 							  WHEN 'EMPLOYERNEAREST' THEN
							     								 CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
															CASE
								 	                				   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															  convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
															ELSE 0
															END
							     			      					  ELSE
															 CASE			
								 		        					WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
															   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
															ELSE 0
															END
				     			    			      					  END
							  		 	   				  WHEN 'DO NOTHING' THEN
														CASE
														   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
								     	   	    	 				  convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
														   ELSE 0 
														   END
				  		  	 							  END																
				   		    			    				   ELSE
														  CASE
				   		       									 WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost
														 ELSE 0 
	 													 END
						    			    				   END
														END
													ELSE
									 				   CASE WHEN TC.MonthlyCostPre = TC.MonthlyPremium THEN TC.PayPeriodCostPre - TC.PayPeriodCostPre
							     						   ELSE 
														  CASE WHEN Products.RoundingCostRuleID > 0 THEN
			      					      						   CASE eeRoundingDirections.Name
				 				 	 						  WHEN 'UP' THEN
															CASE
							    									   WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
																  convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
															   ELSE 0 
															   END
							 								  WHEN 'DOWN' THEN
															CASE
									    							  WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre												  
															  ELSE 0 
															  END
									 						  WHEN 'NEAREST' THEN
															CASE
									    							  WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
															  ELSE 0 
															  END
									 						  WHEN 'EMPLOYERNEAREST' THEN
							     									 CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
								 	                					CASE
																WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
																ELSE 0 
																END
									     							 ELSE
															   CASE
										 							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN 
																convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
																 ELSE 0 
																 END
				     					    							 END
									  		 				  WHEN 'DO NOTHING' THEN
															CASE
								     			   	    			  WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
																 convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
															  ELSE 0 
															  END 
						  		  	 						  END																
						   		    							 ELSE
														   CASE
						   		       							 WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre > 0 THEN
															convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre
															 ELSE 0 
															 END
								    							 END
		     	             										   END 
													END
														 ELSE 0
															  END
												  END
												 ELSE 0
												 END)
								FROM	#TmpConsolidated TC 
								INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
								INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
								INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								LEFT JOIN eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
								LEFT JOIN eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
								WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
								AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							) ,
							(				
								SELECT 	SUM	((TC.MonthlyPremium   * 12)/PayCycle.NbOfPayChecks)
								FROM		#TmpConsolidated TC 
										INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
										INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
								WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
									AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							) ,
							(
								SELECT	ISNULL(SUM (CASE TC.TaxFlag
										WHEN '1' THEN 
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
											  ELSE TC.PayPeriodCostPre
							  			   END 
										WHEN '3' THEN 
										   CASE 
											  WHEN Products.ViewCostFlag IN ('1', '2') 
											  THEN CASE
											   WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre
											   ELSE 0
											   END
							  				  END 
											END) ,0)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE	TC.PersonsID = P.PersonsID 
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							),
							(
								SELECT	ISNULL(SUM (CASE TC.TaxFlag
											WHEN '0' THEN
											   CASE 
												  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
												  ELSE TC.PayPeriodCostPost
								  			   END 
											WHEN '3' THEN 
											   CASE 
												  WHEN Products.ViewCostFlag IN ('1', '2') 
								      				  THEN CASE
									   			  WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost
									   			  ELSE 0
												   END
							  					  END 
										END) ,0)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE	TC.PersonsID = P.PersonsID
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							),
							(	SELECT	SUM (CASE WHEN Products.ViewCostFlag IN ('1', '2') THEN
										CASE TC.TaxFlag
										WHEN '0' THEN
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
											  ELSE TC.PayPeriodCostPost
							  			   END 
										WHEN '1' THEN 
										   CASE 
											  WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
											  ELSE TC.PayPeriodCostPre
							  			   END 
										WHEN '3' THEN 
										   CASE 
											  WHEN Products.ViewCostFlag IN ('1', '2') 
											  THEN 
											   (CASE WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre ELSE 0 END) + (CASE WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost ELSE 0 END)
											  ELSE 0
	  										  END
										   END
										END)
								FROM		#TmpConsolidated TC
										INNER JOIN Products ON Products.ProductsID = TC.ProductsID
								WHERE		TC.PersonsID = P.PersonsID
										AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							), 
							NULL,
							NULL,
							NULL,
							NULL,
							NULL, 
							NULL,
							NULL,
							NULL,	
							NULL,
							NULL,
							NULL,	
							NULL,
							EL.Name,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							P.EmployersLocationID,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,
							NULL,  
							NULL,
							NULL,
							NULL,
							NULL,
							Message,
							NULL,
							NULL,
							NULL,
							NULL,
							Null,
							Null,
							NULL
					FROM		#TmpConsolidated TC
							INNER JOIN 	Persons	P ON P.PersonsID = TC.PersonsID
							INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
							LEFT OUTER JOIN	EmployersCustomizeMessage ECM ON ECM.EmployersID = @EmployersID
								AND ECM.eeASPPageID = 7 and ECM.eeASPSectionID = 3
	     		END
END
ELSE
BEGIN
	If (@SSN IS NOT NULL)
		BEGIN
			INSERT INTO #PersonsIncluded
			SELECT	PersonsID
			FROM	Persons	
			WHERE	EmployersID = @EmployersID
					AND SSN = @SSN
					AND (TerminationDate > getdate() OR TerminationDate IS NULL)
		END
	Else If (@SSN IS NULL AND @FromDate IS NULL)
		BEGIN
			INSERT INTO #PersonsIncluded
			SELECT	PersonsID
			FROM	Persons	
			WHERE	EmployersID = @EmployersID
					AND (TerminationDate > getdate() OR TerminationDate IS NULL)
		END
	Else If (@DateField = 0)
		BEGIN
			INSERT INTO #PersonsIncluded
			SELECT	PersonsID
			FROM	Persons	
			WHERE	EmployersID = @EmployersID
					AND HireDate BETWEEN @FromDate AND @ToDate
					AND (TerminationDate > getdate() OR TerminationDate IS NULL)
		END
	Else If (@DateField = 1)
		BEGIN
			INSERT INTO #PersonsIncluded
			SELECT	DISTINCT PersonsID
			FROM	NextYearPersonCoverage	
			WHERE	EmployersID = @EmployersID
					AND CoverageChangeDate BETWEEN @FromDate AND @ToDate
					AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)

			INSERT INTO #PersonsIncluded
			SELECT	DISTINCT pc.PersonsID
			FROM	NextYearPendingPersCoverage pc LEFT OUTER JOIN #PersonsIncluded p on pc.PersonsID = p.PersonsID	
			WHERE	EmployersID = @EmployersID
					AND CoverageChangeDate BETWEEN @FromDate AND @ToDate
					AND (CoverageEndDate > getdate() OR CoverageEndDate IS NULL)
					AND p.PersonsID IS NULL
		END
	Else
		BEGIN
			INSERT INTO #PersonsIncluded
			SELECT	PersonsID
			FROM	Persons	
			WHERE	EmployersID = @EmployersID
					AND (TerminationDate > getdate() OR TerminationDate IS NULL)
		END

	INSERT INTO #TmpConsolidated
	SELECT	0,
		PC.PersonsID,
		PersonsCoverageID,
		PC.ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		MonthlyPremium,
		MonthlyCostPre ,
		MonthlyCostPost ,
		PayPeriodCostPre ,
		PayPeriodCostPost,
		Volume ,
		TaxFlag ,
		CoverageChangeDate ,
		CoverageEndDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		NULL,
		NULL,
		EmployersEvents.ProofRequired,
		NULL,
		NULL,
		CoverageChangeDate,
		E.ShowPremiumCostFlag,
		AssignmentDate		
	FROM
		Persons P
		INNER JOIN #PersonsIncluded inc on P.PersonsID = inc.PersonsID
		INNER JOIN Employers E ON E.EmployersID = P.EmployersID
		INNER JOIN NextYearProducts NYP ON NYP.EmployersID = E.EmployersID
		INNER JOIN NextYearPersonCoverage PC ON PC.PersonsID = P.PersonsID and NYP.ProductsID = PC.ProductsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersEvents ON EmployersEvents.EmployersID = @EmployersID 
			and EmployersEvents.eeEventsID = PC.eeEventID

	WHERE
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND P.EmployersLocationID IN (Coalesce(@LocationID,P.EmployersLocationID))
		AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR P.TerminationDate IS NULL)
		AND (DATEDIFF(DD,PC.CoverageEndDate,NYP.ProductPlanStartDate) <=  0 OR PC.CoverageEndDate IS NULL)
		AND P.SSN IN (Coalesce(@SSN, P.SSN))
		AND NYP.ProductView > 0 
		AND NYP.ProductView < 3

		order by PC.ProductsID, PC.OptionsID

	INSERT INTO 	#TmpConsolidated
	SELECT	1,
		AP.PersonsID,
		PersonsCoverageID,
		AP.ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		MonthlyPremium,
		MonthlyCostPre ,
		MonthlyCostPost ,
		PayPeriodCostPre ,
		PayPeriodCostPost,
		Volume ,
		TaxFlag ,
		CoverageChangeDate ,
		CoverageEndDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		eeApprovalFlagID,
		ProofDocument,
		EmployersEvents.ProofRequired As ProofRequiredFlag,
		ProofRequiredDate,
		NULL,
		CoverageChangeDate,
		E.ShowPremiumCostFlag,		
		AssignmentDate
	FROM	Persons P
		INNER JOIN #PersonsIncluded inc on P.PersonsID = inc.PersonsID
		INNER JOIN Employers E ON E.EmployersID = P.EmployersID
		INNER JOIN NextYearProducts NYP ON NYP.EmployersID = E.EmployersID
		INNER JOIN NextYearPendingPersCoverage AP ON AP.PersonsID = P.PersonsID and AP.ProductsID = NYP.ProductsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN EmployersEvents ON EmployersEvents.EmployersID = @EmployersID 
			and EmployersEvents.eeEventsID = AP.eeEventID

	WHERE	AP.PersonsCoverageID IN (SELECT PersonsCoverageID
					FROM 	NextYearPendingPersCoverage NYPC
					WHERE PersonsID =  AP.PersonsID 
					AND EmployersID = @EmployersID
					AND NYP.ProductsID = AP.ProductsID
					)
		AND EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND P.EmployersLocationID IN (Coalesce(@LocationID,P.EmployersLocationID))
		AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR P.TerminationDate IS NULL)
		AND (DATEDIFF(DD,AP.CoverageEndDate,NYP.ProductPlanStartDate) <=  0 OR AP.CoverageEndDate IS NULL) --12/16/2002
		AND P.SSN IN (Coalesce(@SSN, P.SSN))
		AND NYP.ProductView > 0 
		AND NYP.ProductView < 3
		order by AP.ProductsID, AP.OptionsID


-- Start: current dependent coverage records 07/18/2003 PP

	INSERT INTO #TmpDependents

	SELECT 0,
		DC.DependentsID,
		DC.DependentCoveragesID,
		DC.PersonsCoverageID,
		DC.PCPName1,
		DC.CoverageEndDate,
		DC.PCPName2,
		DC.EstPCP1Patient,
		DC.EstPCP2Patient,
		DC.CoverageChangeDate,
		NULL,
		NULL,
		DC.CoverageChangeDate,
		NULL

	FROM 	Persons P
		INNER JOIN #TmpConsolidated TC ON TC.PersonsID = P.PersonsID
		INNER JOIN Dependents D ON D.PersonsID = P.PersonsID 
		INNER JOIN nextYearDependentCoverage DC ON DC.DependentsID = D.DependentsID
		AND DC.PersonsCoverageID = TC.PersonsCoverageID 

	WHERE	D.IsBeneficiary IN (2, 3)
		AND TC.Pending = 0

-- End Current dependent coverage records

-- Select all employee benefit records where the product allows  dependents
	INSERT INTO 	#PERSONS
	
	SELECT	TC.Pending,
				P.PersonsID, 
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip ,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				OC.CoverageName AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,''),
				NULL ,
				NULL ,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				TC.PersonPCP1Name,
				DC.PCPName1,
				TC.CoverageChangeDate,	
				D.DependentsID,
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' ' +EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				TC.PersonEstPatient1,
				TC.PersonEstPatient2,
				TC.PersonPCP2Name,
				DC.EstPatient1,
				DC.EstPatient2,
				DC.PCPName2,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				DC.CoverageChangeDate,
				DC.CoverageEndDate,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				DC.CoverageChangeDate,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				NULL,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				D.HideUnhideFlag,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN 	NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	NextYearProducts Products ON Products.ProductsID = TC.ProductsID
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN 	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				INNER JOIN	NextYearOptions Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN	NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = TC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID

		-- Start Change to use #TmpDependents table PP
				LEFT JOIN Dependents D ON D.PersonsID = P.PersonsID and D.IsBeneficiary in (2,3)
				LEFT JOIN  #TmpDependents DC ON DC.DependentsID = D.DependentsID 
					and DC.Pending = TC.Pending and DC.PersonsCoverageID = TC.PersonsCoverageID
						  

		WHERE	
				EA.AdministrationID = @AdminID
				AND (Products.DependentFlag  = 1 ) -- Only products with dependents


		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product allows  beneficiaries
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				OC.CoverageName AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + ISNULL(D.FirstName, '') + ' ' + ISNULL(D.MiddleName,'')  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL, -- 12/12/2002
				NULL, 
				NULL,
				TC.CoverageChangeDate,
				D.DependentsID,	
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				BC.AssignmentDate,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				D.HideUnhideFlag,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN 	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN 	NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	NextYearProducts Products ON Products.ProductsID = TC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				LEFT JOIN 	eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN 	eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				INNER JOIN	NextYearOptions Options ON Options.OptionsID = TC.OptionsID
				LEFT JOIN	NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = TC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID
				LEFT JOIN Dependents D ON D.PersonsID = P.PersonsID and D.isBeneficiary in (1, 3)
				LEFT  JOIN NextYearBenCvgPer BC ON BC.DependentsID = D.DependentsID
				AND BC.ProductsID = TC.ProductsID AND BC.PersonsID = P.PersonsID
					
		WHERE	
				EA.AdministrationID = @AdminID


		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product allows self  beneficiaries -- 12/9/2002
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				P.LastName + ', ' + P.FirstName + ' '+ ISNULL(P.MiddleName, '')+' '+' (self)'  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL,
				NULL,	
				NULL, -- 12/12/2002
				NULL,
				NULL,
				TC.CoverageChangeDate,
				NULL,
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				BC.AssignmentDate,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				NULL,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN 	Persons  P ON P.PersonsID = TC.PersonsID
 				INNER JOIN	Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN 	NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN 	NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN	NextYearProducts Products ON Products.ProductsID = TC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				LEFT JOIN eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				INNER JOIN	NextYearOptions Options ON Options.OptionsID = TC.OptionsID
				INNER JOIN 	 NextYearBenCvgPer BC ON  BC.personsid = P.PersonsID
						AND BC.ProductsID = TC.ProductsID	
						AND BC.DependentsID = 0
					
		WHERE	
				EA.AdministrationID = @AdminID


		INSERT INTO 	#PERSONS
		-- Select all employee benefit records where the product doesnt allow beneficiary or dependent
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				RTRIM(P.City) + ', ' + P.State + ' '+ P.Zip AS CityCode,	
				Products.ProductOrder,	
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				TC.MonthlyCostPre,
				 CASE WHEN TC.MonthlyPremium > 0 THEN 
				    CASE 
				 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
					WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
	     				ELSE 
					   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      CASE eeRoundingDirections.Name
			 		 	 WHEN 'UP' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'DOWN' THEN
			    			    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			 			 WHEN 'NEAREST' THEN
			    			    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
			 			 WHEN 'EMPLOYERNEAREST' THEN
			     			    CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
				 	               convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    ELSE
				 		       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			     			    END
			  		 	 WHEN 'DO NOTHING' THEN
			     	   	    	    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
			  		  	 END																
			   		    ELSE
			   		       convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
					    END
					END
	   	             ELSE 0 							    
	     	             END,  
				TC.MonthlyCostPost,
				TC.PayPeriodCostPre, -- 12/17/2002
				TC.PayPeriodCostPost,	--12/17/2002
				NULL AS [Dep Name],
				NULL AS IsPrimary,
				NULL AS BenePercent,
				TC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,Products.ProductPlanStartDate) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,	
				NULL, -- 12/12/2002
				NULL,
				NULL,
				TC.CoverageChangeDate,
				NULL, 			
				E.ShowPremiumCostFlag,		
				Products.ProductView,
				Products.ViewCostFlag,
				Products.ShowVolumeFlag,
				EL.Name,
				EL.Address,
				EL.Address2,
				RTRIM(EL.City) + ', '+EL.State+ ' '+EL.Zip As EmpLocationCityCode,
				E.Name As EmployerName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				TC.ProofDocument,
				TC.ProofRequiredDate,
				NULL,
				NULL,
				TC.eeApprovalFlagID,
				TC.ProofRequiredFlag,
				NULL,
				TC.CoverageEndDate,
				TC.CoverageChangeDate,
				E.TaxStatusFlag,
				TC.TaxFlag,
				NULL,
				NULL,
				ISNULL(TC.MonthlyPremium, 0),
				NULL,
				Options.OptOutFlag,
				Products.ProductsID,
				Null,
				Null,
				TC.AssignmentDate
		FROM		#TmpConsolidated TC
				INNER JOIN Persons  P ON P.PersonsID = TC.PersonsID
				INNER JOIN Employers E ON E.EmployersID = P.EmployersID
				INNER JOIN NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER JOIN NextYearProducts Products ON Products.ProductsID = TC.ProductsID
				LEFT JOIN eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
				LEFT JOIN eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
				INNER JOIN NextYearOptions Options ON Options.OptionsID = TC.OptionsID
						
		WHERE	
				EA.AdministrationID = @AdminID
				AND ( Products.DependentFlag  = 0  AND Products.BeneficiaryFlag = 0) -- Products with no dependents or beneficiaries


		INSERT INTO 	#PERSONS
		-- Select all dependent information for all employees. Note that the Flag is set to 2 which will be used to distinguish these records as dependent records
		SELECT	NULL,
				P.PersonsID,
				2,
				P.FirstName,
				P.LastName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL, -- 12/17/2002
				NULL,
				D.LastName + ', ' +ISNULL(D.FirstName, '')  + ' ' + ISNULL(D.MiddleName,'') AS [DepInfoName],
				ISNULL(D.DateOfBirth, '') AS [DepInfoDOB],
				RelationShipName AS Relation,
				CASE D.eeGenderID
					WHEN '1' THEN 'Male'
					WHEN '2' THEn 'Female'
					ELSE NULL
				END	AS Gender,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				D.DependentsID,
				NULL,
				NULL,
				NULL,
				NULL, 	
				EL.Name, 	
				NULL, 	
				NULL, 	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				D.HideUnhideFlag,
				Null,
				NULL,
				Null,
				D.VerificationFlag,
				Null			
		FROM		#TmpConsolidated TC	
				INNER JOIN Persons P ON P.PersonsID = TC.PersonsID
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				AND D.IsBeneficiary IN (2,3)
				INNER JOIN EmployerDependentRelation ED ON D.eeDependentRelationID = ED.eeDependentRelationID
					AND ED.EmployersID = P.EmployersID


		INSERT INTO 	#PERSONS
		-- Select all cost information for all employees. Note that the Flag is set to 1 which will be used to distinguish these records as employee cost info records
		SELECT	NULL,
				P.PersonsID,
				1,
				P.FirstName,
				P.LastName,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,					
				(
					SELECT 	SUM (CASE WHEN Products.ViewCostFlag > 0 THEN
							CASE TC.ShowPremiumCost 
							WHEN '0' THEN 0
							WHEN '1' THEN
								CASE  
								   WHEN TC.MonthlyPremium <= 0 THEN 0 								
								   ELSE TC.MonthlyPremium
								END
							WHEN '2' THEN
			 				 CASE WHEN TC.MonthlyPremium > 0 THEN 
							    CASE 
							 	WHEN (TC.TaxFlag = 0) AND (TC.MonthlyCostPost = TC.MonthlyPremium) THEN TC.PayPeriodCostPost
								WHEN (TC.TaxFlag > 0) AND (TC.MonthlyCostPre = TC.MonthlyPremium) THEN TC.PayPeriodCostPre
				     				ELSE 
								   CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      			      				CASE eeRoundingDirections.Name
			 		 	 			   WHEN 'UP' THEN
									      CASE	
						    			         WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
	     									    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
										 ELSE 0 
										 END
						 			   WHEN 'DOWN' THEN
									      CASE
						    			         WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
										    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
										 ELSE 0 
										 END
						 			   WHEN 'NEAREST' THEN
									      CASE
						    			         WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) > 0 THEN
										    convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))
										 ELSE 0 
										 END
						 			   WHEN 'EMPLOYERNEAREST' THEN
						     			      CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
							 	                 CASE 
										    WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
										       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
										    ELSE 0 
										    END
						     			      ELSE
							 		         CASE 
										    WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
										       convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
										    ELSE 0
										    END
			     			    			      END
						  		 	   WHEN 'DO NOTHING' THEN
									      CASE							     	   	    	 
										 WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) > 0 THEN
										    convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))
										 ELSE 0
										 END
			  		  	 			END																
			   		    			    ELSE
									CASE
			   		       				   WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) > 0 THEN
									      convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))
									   ELSE 0 
									   END
					    			    END
								END
	   	             				    ELSE 0 							    
	     	             				END  
							WHEN '3' THEN
	  							CASE 
								WHEN TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)  <= 0 THEN 0
	  							ELSE TC.MonthlyPremium - (CASE  WHEN TC.TaxFlag IN ('1', '3') THEN TC.MonthlyCostPre ELSE TC.MonthlyCostPost END)
								END
							WHEN '4' THEN
								 CASE WHEN TC.MonthlyPremium > 0 THEN 
							            CASE WHEN TC.TaxFlag = 0 THEN
									CASE WHEN TC.MonthlyCostPost = TC.MonthlyPremium THEN TC.PayPeriodCostPost - TC.PayPeriodCostPost
									   ELSE
									   	CASE WHEN Products.RoundingCostRuleID > 0 THEN
			      			      				   CASE eeRoundingDirections.Name
				 		 	 			      WHEN 'UP' THEN
											 CASE
							    			            WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
												convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
											    ELSE 0 
											    END
   							 			      WHEN 'DOWN' THEN
											CASE
							    			           WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
												convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
											   ELSE 0 
											   END
							 			      WHEN 'NEAREST' THEN
											CASE
											   WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost > 0 THEN
						    				         	convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))) - TC.PayPeriodCostPost
											   ELSE 0 
											   END
						 				      WHEN 'EMPLOYERNEAREST' THEN
						     				         CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
											    CASE
							 	                	       WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
												  convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
												ELSE 0
												END
						     			      	          ELSE
											     CASE			
							 		        	        WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
												   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
												ELSE 0
												END
			     			    			      	          END
						  		 	   	      WHEN 'DO NOTHING' THEN
											CASE
											   WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost > 0 THEN
							     	   	    	 	      convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))) - TC.PayPeriodCostPost
											   ELSE 0 
											   END
			  		  	 				      END																
			   		    			    		   ELSE
										      CASE
			   		       					         WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost > 0 THEN
											    convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2)) - TC.PayPeriodCostPost
											 ELSE 0 
 											 END
					    			    		   END
									        END
									    ELSE
								 	       CASE WHEN TC.MonthlyCostPre = TC.MonthlyPremium THEN TC.PayPeriodCostPre - TC.PayPeriodCostPre
						     				   ELSE 
										      CASE WHEN Products.RoundingCostRuleID > 0 THEN
		      					      				   CASE eeRoundingDirections.Name
			 				 	 			      WHEN 'UP' THEN
												CASE
						    					           WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
												      convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))+((convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/100)*49),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
												   ELSE 0 
												   END
						 					      WHEN 'DOWN' THEN
												CASE
								    			          WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
												     convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre												  
												  ELSE 0 
												  END
								 			      WHEN 'NEAREST' THEN
												CASE
								    			          WHEN convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre > 0 THEN
												     convert(Decimal(18, 5),(round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision)))))- TC.PayPeriodCostPre
												  ELSE 0 
												  END
								 			      WHEN 'EMPLOYERNEAREST' THEN
						     					         CASE WHEN convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))) >= 0.0 THEN
							 	                		    CASE
													WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
													   convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
													ELSE 0 
													END
								     			         ELSE
												   CASE
									 		             WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN 
													convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks)))-(convert(Decimal(18,5),eeRoundingRules.RoundingPrecision)/2),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
												     ELSE 0 
												     END
			     					    			         END
								  		 	      WHEN 'DO NOTHING' THEN
												CASE
							     			   	    	  WHEN convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre > 0 THEN
												     convert(Decimal(18, 5),round(convert(Decimal(18, 5), (((TC.MonthlyPremium * 12)/PayCycle.NbOfPayChecks))),  -log10(convert(Decimal(18,5), eeRoundingRules.RoundingPrecision))))- TC.PayPeriodCostPre
												  ELSE 0 
												  END 
					  		  	 			      END																
					   		    			         ELSE
											   CASE
					   		       				     WHEN convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre > 0 THEN
												convert(Decimal(18, 5),round(convert(Decimal(18,5), ((TC.MonthlyPremium *12)/ PayCycle.NbOfPayChecks)), 2))- TC.PayPeriodCostPre
											     ELSE 0 
											     END
							    			         END
	     	             						           END 
										END
								             ELSE 0
						                          END
								      END
							         ELSE 0
						             END)
					FROM	#TmpConsolidated TC 
					INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
					INNER JOIN NextYearSalaries NYS ON NYS.PersonsID = P1.PersonsID
					INNER JOIN NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
					INNER JOIN NextYearProducts Products ON Products.ProductsID = TC.ProductsID
					LEFT JOIN eeRoundingRules ON eeRoundingRules.eeRoundingRulesID = Products.RoundingCostRuleID
					LEFT JOIN eeRoundingDirections ON eeRoundingDirections.eeRoundingDirectionsID = eeRoundingRules.eeRoundingDirectionsID
					WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
					AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
					AND TC.Pending = 0
				) ,
				(				
					SELECT 	SUM	((TC.MonthlyPremium   * 12)/PayCycle.NbOfPayChecks)
					FROM		#TmpConsolidated TC 
							INNER JOIN Persons P1 ON TC.PersonsID = P1.PersonsID
							INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
					WHERE	P.PersonsID = TC.PersonsID --TTWEB #5201
						AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
						AND TC.Pending = 0
				) ,
				(
					SELECT	ISNULL(SUM (Case TC.TaxFlag
								WHEN '1' THEN 
									CASE					
								           WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
									   ELSE TC.PayPeriodCostPre
									END
								WHEN '3' THEN
								        CASE 
									   WHEN NYP.ViewCostFlag IN ('1', '2') 
									   THEN 
									   	(CASE WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre ELSE 0 END) + (CASE WHEN TC.PayPEriodCostPost > 0 THEN TC.PayPeriodCostPost ELSE 0 END)
									   ELSE 0
									   END
							   	END), 0) 
					FROM		#TmpConsolidated TC
							INNER JOIN NextYearProducts NYP ON NYP.ProductsID = TC.ProductsID
					WHERE	TC.PersonsID = P.PersonsID 
							AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							AND TC.Pending = 0
				),
				(
					SELECT	ISNULL(SUM (CASE TC.TaxFlag
								WHEN '0' THEN
							   	   CASE 
							      	      WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
							              ELSE TC.PayPeriodCostPost
						  	           END 
								WHEN '2' THEN
							   	   CASE 
							      	      WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
							              ELSE TC.PayPeriodCostPost
						  	           END 
								WHEN '3' THEN 
							   	    CASE 
							      	       WHEN NYP.ViewCostFlag IN ('1', '2') 
							               THEN CASE
								   	       WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost
								   	       ELSE 0
								   	END
						  	      	END 
							END) ,0)
					FROM		#TmpConsolidated TC
							INNER JOIN NextYearProducts NYP ON NYP.ProductsID = TC.ProductsID
					WHERE	TC.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							AND TC.Pending = 0
				),
				(	SELECT	SUM (CASE TC.TaxFlag
							WHEN '0' THEN
							   CASE 
							      WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
							      ELSE TC.PayPeriodCostPost
						  	   END 
							WHEN '1' THEN 
							   CASE 
							      WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPre
							      ELSE TC.PayPeriodCostPre
						  	   END 
							WHEN '2' THEN 
							   CASE 
							      WHEN TC.ShowPremiumCost IN ('1', '3', '5') THEN TC.MonthlyCostPost
							      ELSE TC.PayPeriodCostPost
						  	   END 
							WHEN '3' THEN 
							   CASE 
							      WHEN NYP.ViewCostFlag IN ('1', '2') 
							      THEN CASE
								   WHEN TC.PayPeriodCostPre > 0 THEN TC.PayPeriodCostPre
								   WHEN TC.PayPeriodCostPost > 0 THEN TC.PayPeriodCostPost
								   ELSE 0
								   END
						  	      END 
							END)
					FROM		#TmpConsolidated TC
							INNER JOIN NextYearProducts NYP ON NYP.ProductsID = TC.ProductsID
					WHERE	TC.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,TC.CoverageEndDate,GetDate()) <=  0 OR TC.CoverageEndDate IS NULL) --12/16/2002
							AND TC.Pending = 0
				), 
				NULL,
				NULL,
				NULL,
				NULL,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,	
				NULL,
				EL.Name,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				P.EmployersLocationID,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				Message,
				NULL,
				NULL,
				NULL,
				NULL,
				Null,
				Null,
				Null				
		FROM		#TmpConsolidated TC
				INNER JOIN Persons P ON P.PersonsID = TC.PersonsID
				LEFT OUTER JOIN EmployersCustomizeMessage ECM ON ECM.EmployersID = @EmployersID AND ECM.eeASPPageID = 17 and ECM.eeASPSectionID = 3
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN NextYearSalaries NYS ON NYS.PersonsID = P.PersonsID
				INNER JOIN NextYearPayCycle PayCycle ON PayCycle.PayCycleID = NYS.PayCycleID
							AND PayCycle.EmployersID = NYS.EmployersID

END

UPDATE	p
SET		p.EmployerContribution = h.EmployerContribution
FROM	#Persons p
		INNER JOIN PersonsHSAContribution h
			ON p.PersonsID = h.PersonsID 
			AND p.ProductsID = h.ProductsID
			AND p.ConfirmationYear = h.CalendarYear

SELECT	DISTINCT p.*,E.AllowDependentVerificationFlag
FROM	#Persons p,Employers E
WHERE	E.EmployersID = @EmployersID
ORDER BY EmpLocationName, LastName, FirstName, PersonsID, Flag, ProductOrder, ProductName, Pending, Volume, IsPrimary

Drop Table #PersonsIncluded
Drop Table #TmpConsolidated
Drop Table #TmpDependents
DROP Table #Persons

SET QUOTED_IDENTIFIER  OFF   SET ANSI_NULLS  ON 
GO