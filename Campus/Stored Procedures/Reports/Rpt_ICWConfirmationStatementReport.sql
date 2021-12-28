/**************************************************************************************************
FOR:		ICW Confirmation Statement Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[10/28/2002] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Dispalys Confirmation of Statement for all employees for a location
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
12/9/2002	Jchospail 	Make the Beneficiary Percentage as varchar Add logic for Self Beneficiaries.
12/12/2002	Jchospail	Made changes according to spec version 2
12/16/2002	Jchospail	Made changes according to spec version 3
12/17/2002	Jchospail	Made changes according to spec version 4. Added field Employer Premium Per Pay Period.
12/17/2002	Jchospail	If Premium is 0 the Employer Premium Per Pay Period should be made 0.
04/15/2003	sdarisipudi	Changed for Campus5.0; and ttweb #3900
06/23/2003	sdarisipudi	Included future effective date records ttweb #3682
07/15/2003	pphillips	Replace NULL Dependent's MiddleName value with empty string.
07/15/2003	pphillips	Added MiddleName field to the self beneficiary name.
07/21/2003	pphillips	Added Dependents with future effective dates.
07/24/2003	pphillips	Added DependentsID to #PERSONS table to prevent duplicate records
12/09/2004	Carlis Knight	Added an order by clause on final select
3/18/2005	subhash		New change request included to filter hidden dependents TD # 2923
10/27/2005	Carlis		TD 4974 - Records were being filtered out where only DC was terminated.
12/4/20006	Subhash		Made changes as per the request in TD 6604
**************************************************************************************************/

CREATE PROCEDURE stage.Rpt_ICWConfirmationStatementReport  
(@FromDate DateTime, @ToDate DateTime, @NextYear int, @LocationID int, @AdminID int, @EmployersID int, @GroupID int )
AS
-- Begin Test Data
--Declare @FromDate DateTime, @ToDate DateTime, @NextYear int, @LocationID int, @AdminID int, @EmployersID int, @GroupID int
--Select @FromDate="11/1/2006", @ToDate="12/4/2006", @NextYear=2, @LocationID=116, @AdminID=105, @EmployersID=25, @GroupID=12
-- End Test Data

SET NOCOUNT ON

CREATE TABLE #PERSONS
		(
		Pending int,
		PersonsID int,
		Flag int,  -- 0 - Employee benefit records, 1 - Cost Info Records, 2 - Dependent Info records
		FirstName varchar(50),
		LastName varchar(50),
		Address varchar(100),
		Address2 varchar(100),
		CityCode  varchar(50),
		ProductOrder int,
		ProductName varchar(100), 
		eeProductTypeID int,
		DependentFlag int,
		BeneficiaryFlag int,
		OptionName varchar(255),
		CoverageName varchar(150),
		[Employer Premium Per Pay Period] float,
		[Total Premium Per Pay Period] float,
		[Employee Premium Per Pay Period] float,
		[Pre-Tax Cost] float,
		[Post-Tax Cost] float,
		[Dep Name] varchar(100),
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
		DepInfoName varchar(100),
		DepInfoDOB DateTime,
		DepInfoRelation varchar(100),
		DepInfoGender varchar(10),
		PersonPCP varchar(100), -- 12/12/2002
		DepPCP varchar(100),
		CoverageChangeDate DateTime,
		DependentsID int	-- 07/24/2003 Added to prevent duplicate bene and dependent records PP
		)

CREATE TABLE #TmpDependents
		(
		Pending int,
		DependentsID int,
		DependentCoveragesID int,
		PersonsCoverageID int,
		PCPName1 varchar(100),
		CoverageEndDate DateTime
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
		PersonPCP varchar(100)
		)

SELECT	1 AS Pending, *
INTO 		#TEMP
FROM 		PendingPersCoverage	AP
WHERE	AP.PendingPersRecordID = (SELECT MAX(PendingPersRecordID) 
				FROM 	PendingPersCoverage
				WHERE PersonsID =  AP.PersonsID 
				AND EmployersID = @EmployersID
				AND ProductsID = AP.ProductsID
				)
		AND AP.EmployersID =  @EmployersID

INSERT INTO 	#TmpConsolidated
SELECT	0,
		PC.PersonsID,
		PersonsCoverageID,
		ProductsID,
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
		PCPName1 -- 12/12/2002 
FROM
		PersonCoverage PC
		INNER JOIN Persons P ON P.PersonsID = PC.PersonsID

WHERE	PC.EmployersID = @EmployersID
		AND P.EmployersLocationID = @LocationID


DELETE FROM	#TmpConsolidated
WHERE	EXISTS
			(
				SELECT	 * 
				FROM 		#TEMP
				WHERE	PersonsID = #TmpConsolidated.PersonsID
						AND ProductsID = #TmpConsolidated.ProductsID
			)		

INSERT INTO	#TmpConsolidated
SELECT	Pending,
		PersonsID,
		PersonsCoverageID,
		ProductsID,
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
		PCPName1 -- 12/12/2002 
FROM		
		#TEMP

-- Start: future effective date records 6/20/2003, SD 

SELECT	2 AS Pending, *
INTO 		#TEMP1
FROM 		AppPersonCoverage	AP
WHERE	AP.AppPersonRecordID = (SELECT MAX(AppPersonRecordID) 
				FROM 	AppPersonCoverage
				WHERE PersonsID =  AP.PersonsID 
				AND EmployersID = @EmployersID
				AND ProductsID = AP.ProductsID
				AND AppPersonCoverage.eeApprovalFlagID = 1
				)
		AND AP.EmployersID =  @EmployersID
		AND AP.eeApprovalFlagID = 1


DELETE FROM	#TmpConsolidated
WHERE	EXISTS
			(
				SELECT	 * 
				FROM 		#TEMP1
				WHERE	PersonsID = #TmpConsolidated.PersonsID
						AND ProductsID = #TmpConsolidated.ProductsID
			)

INSERT INTO	#TmpConsolidated
SELECT	Pending,
		PersonsID,
		PersonsCoverageID,
		ProductsID,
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
		PCPName1 -- 12/12/2002 
FROM		
		#TEMP1	

-- End: future effective date records

-- Start: current dependent coverage records 07/18/2003 PP

INSERT INTO #TmpDependents

SELECT 0,
	DC.DependentsID,
	DC.DependentCoveragesID,
	DC.PersonsCoverageID,
	DC.PCPName1,
	DC.CoverageEndDate
FROM
		Persons P
		INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
		INNER JOIN DependentCoverage DC ON DC.PersonsCoverageID = PC.PersonsCoverageID

WHERE	PC.EmployersID = @EmployersID
	AND P.EmployersLocationID = @LocationID

-- End Current dependent coverage records

-- Start: future dependent effective date records 7/18/2003, PP 

SELECT	2 AS Pending, DP.*
INTO 		#TEMP2
FROM 		AppPersonCoverage	AP
INNER JOIN AppDependentCoverage DP ON DP.AppPersonRecordID = AP.AppPersonRecordID

WHERE	AP.AppPersonRecordID = (SELECT MAX(AppPersonRecordID) 
				FROM 	AppPersonCoverage
				WHERE PersonsID =  AP.PersonsID 
				AND EmployersID = @EmployersID
				AND ProductsID = AP.ProductsID
				AND AppPersonCoverage.eeApprovalFlagID = 1
				)
		AND AP.EmployersID =  @EmployersID
		AND AP.eeApprovalFlagID = 1


DELETE FROM	#TmpDependents
WHERE	EXISTS
			(
				SELECT	 * 
				FROM 		#TEMP2
				WHERE	DependentsID = #TmpDependents.DependentsID
			)

INSERT INTO	#TmpDependents
SELECT	Pending,
		DependentsID,
		DependentCoveragesID,
		PersonsCoverageID,
		PCPName1,
		CoverageEndDate
FROM		
		#TEMP2

-- End: future Dependent effective date records

			
 IF @NextYear = 1  -- CurrentYear

	BEGIN
		-- Select all employee benefit records where the product allows  dependents
		INSERT INTO 	#PERSONS
	
		SELECT	PC.Pending,
				P.PersonsID, 
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip ,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				OC.CoverageName AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks , -- 12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks 
				END,
				(PC.MonthlyPremium  * 12)/PayCycle.NbOfPayChecks , -- 12/11/2002
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END ,
				--PC.MonthlyCostPre,
				--PC.MonthlyCostPost ,
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,''),
				NULL ,
				NULL ,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,GetDate()) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				PC.PersonPCP,
				DC.PCPName1,
				PC.CoverageChangeDate,	
				D.DependentsID
		
		FROM		Persons  P
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN	Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN	OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID

		-- Start Change to use #TmpDependents table PP
				LEFT JOIN 	(Dependents D 
						INNER JOIN  #TmpDependents DC ON DC.DependentsID = D.DependentsID
						) ON D.PersonsID = P.PersonsID	AND DC.PersonsCoverageID = PC.PersonsCoverageID
							AND (DATEDIFF(DD,DC.CoverageEndDate,GetDate()) <=  0 OR DC.CoverageEndDate IS NULL)

--				LEFT JOIN 	(Dependents D 
--						INNER JOIN	DependentCoverage DC ON DC.DependentsID = D.DependentsID
--						) ON D.PersonsID = P.PersonsID	AND DC.PersonsCoverageID = PC.PersonsCoverageID
		-- End Change to use #TmpDependents table  PP
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( Products.DependentFlag  = 1 ) -- Only products with dependents
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
				AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
				--AND (DATEDIFF(DD,DC.CoverageEndDate,GetDate()) <=  0 OR DC.CoverageEndDate IS NULL) --12/16/2002

		UNION

		-- Select all employee benefit records where the product allows  beneficiaries
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END)) * 12)/PayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks 
				END,
				(PC.MonthlyPremium  * 12)/PayCycle.NbOfPayChecks , -- 12/11/2002
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,'')  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					--ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,GetDate()) ,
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
				PC.CoverageChangeDate,
				D.DependentsID	

		FROM		Persons  P
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	Products ON Products.ProductsID = PC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				INNER JOIN	Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN 	(Dependents D 	
						INNER  JOIN 	BeneficiaryCoveragePercents BC ON BC.DependentsID = D.DependentsID
						) ON D.PersonsID = P.PersonsID 	
						AND BC.ProductsID = PC.ProductsID	
						
					
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
				AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
		UNION

		-- Select all employee benefit records where the product allows self  beneficiaries -- 12/9/2002
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				Products.ProductOrder,
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks 
				END,
				(PC.MonthlyPremium  * 12)/PayCycle.NbOfPayChecks , -- 12/11/2002
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				P.LastName + ', ' + P.FirstName + ' '+ ISNULL(P.MiddleName, '')+' '+' (self)'  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					--ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate, 			
				DATEPART(YYYY,GetDate()) ,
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
				PC.CoverageChangeDate,
				NULL

		FROM		Persons  P
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
							AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	Products ON Products.ProductsID = PC.ProductsID
						AND Products.BeneficiaryFlag  = 1 -- Only Products with Beneficiaries	
				INNER JOIN	Options ON Options.OptionsID = PC.OptionsID
				INNER JOIN 	 BeneficiaryCoveragePercents BC ON  BC.personsid = P.PersonsID
						AND BC.ProductsID = PC.ProductsID	
						AND BC.DependentsID = 0
					
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
				AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002

		UNION

		-- Select all employee benefit records where the product doesnt allow beneficiary or dependent
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,	
				Products.ProductOrder,	
				Products.ProductName, 
				Products.eeProductTypeID,
				Products.DependentFlag,
				Products.BeneficiaryFlag,
				Options.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks 
				END,
				(PC.MonthlyPremium  * 12)/PayCycle.NbOfPayChecks , -- 12/11/2002
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				NULL AS [Dep Name],
				NULL AS IsPrimary,
				NULL AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,GetDate()) ,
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
				PC.CoverageChangeDate,
				NULL 			
	
		FROM		Persons  P
				INNER JOIN 	PayCycle ON PayCycle.PayCycleID = P.PayCycleID
					AND PayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
					INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID

				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN	Options ON Options.OptionsID = PC.OptionsID
						
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( Products.DependentFlag  = 0  AND Products.BeneficiaryFlag = 0) -- Products with no dependents or beneficiaries
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
				AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002

		UNION		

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
				D.LastName + ', ' +D.FirstName  + ' ' + ISNULL(D.MiddleName,'') AS [DepInfoName],
				D.DateOfBirth AS [DepInfoDOB],
				RelationShipName AS Relation,
				CASE D.eeGenderID
					WHEN '1' THEN 'Male'
					WHEN '2' THEn 'Female'
					ELSE NULL
				END	AS Gender,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				D.DependentsID 	
				
		FROM		Persons		P
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				AND D.IsBeneficiary IN (2,3)
				INNER JOIN EmployerDependentRelation ED ON D.eeDependentRelationID = ED.eeDependentRelationID
					AND ED.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID	
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
				AND D.HideUnhideFlag = 0 --#2923
		UNION		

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
					SELECT 	SUM	(
									CASE PC.MonthlyPremium 
										WHEN 0 THEN 0
										ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/PayCycle.NbOfPayChecks
									END
								) -- Field Added on 12/17/2002
					FROM		#TmpConsolidated PC 
							INNER JOIN Persons P1 ON PC.PersonsID = P1.PersonsID
							INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
					WHERE	P1.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
				) ,
				(				
					SELECT 	SUM	((PC.MonthlyPremium   * 12)/PayCycle.NbOfPayChecks)
					FROM		#TmpConsolidated PC 
							INNER JOIN Persons P1 ON PC.PersonsID = P1.PersonsID
							INNER JOIN PayCycle ON P1.PayCycleID = PayCycle.PayCycleID
					WHERE	P1.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
				) ,
				(
					SELECT	ISNULL(SUM 	(PC.PayPeriodCostPre) ,0)
					FROM		#TmpConsolidated PC
					WHERE	PC.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
							AND PC.TaxFlag = 1
				),
				(
					SELECT	ISNULL(SUM 	(PC.PayPeriodCostPost) ,0)
					FROM		#TmpConsolidated PC
					WHERE	PC.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
							AND PC.TaxFlag = 0
				),
				(	SELECT	SUM	 (CASE PC.TaxFlag
									WHEN	'1' THEN PC.PayPeriodCostPre
									ELSE	PC.PayPeriodCostPost
								END)
					FROM		#TmpConsolidated PC
					WHERE	PC.PersonsID = P.PersonsID
							AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
				), 
				NULL,
				NULL,
				NULL,
				NULL,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				NULL	
				
		FROM		Persons		P
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID	
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND DATEDIFF(DD,P.HireDate,@FromDate) <= 0 
				AND DATEDIFF(DD,P.HireDate,@ToDate) >= 0
		

		SELECT 	#PERSONS.* , EL.EmployersLocationID, rtrim(ltrim(ofv.OrgFieldValue)) Name, P.Department
		FROM 		#PERSONS
			Inner Join Persons P on #PERSONS.PersonsID = P.PersonsID
			Left Join PersonOrgValue pov on #PERSONS.PersonsID = pov.PersonsID
			Left Join OrgFieldsValues ofv on P.EmployersID = ofv.EmployersID and pov.OrgField1ID = ofv.OrgFieldID
			Inner Join EmployersLocation EL on P.EmployersLocationID = EL.EmployersLocationID
		WHERE	EXISTS
			(
				SELECT	*
				FROM		PersonCoverage PC
				WHERE	PC.PersonsID = #PERSONS.PersonsID
						AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002

				
			)
			OR EXISTS
			(
				SELECT	*
				FROM		AppPersonCoverage PC
				WHERE	PC.PersonsID = #PERSONS.PersonsID
						AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
		
			)	
			OR EXISTS
			(
				SELECT	*
				FROM		PendingPersCoverage PC
				WHERE	PC.PersonsID = #PERSONS.PersonsID
						AND (DATEDIFF(DD,PC.CoverageEndDate,GetDate()) <=  0 OR PC.CoverageEndDate IS NULL) --12/16/2002
		
			)
		Order by EL.Name, P.Department, #PERSONS.LastName, #PERSONS.FirstName, Flag

	
	END

ELSE -- Next Year
	BEGIN
		
		DELETE 	
		FROM
		#TmpConsolidated
	
		DELETE
		FROM
		#Persons

		SELECT	1 AS Pending, *
		INTO 		#NextYearTEMP
		FROM 		NextYearPendingPersCoverage	AP
		WHERE	EmployersID = @EmployersID
				
		
		INSERT INTO 	#TmpConsolidated
		SELECT	0,
				PC.PersonsID,
				PersonsCoverageID,
				ProductsID,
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
				PCPName1 
		FROM
				NextYearPersonCoverage PC
				INNER JOIN Persons P ON P.PersonsID = PC.PersonsID

		WHERE	PC.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID


		DELETE FROM	#TmpConsolidated
		WHERE	EXISTS
					(
						SELECT	 * 
						FROM 		#NextYearTEMP
						WHERE	PersonsID = #TmpConsolidated.PersonsID
								AND ProductsID = #TmpConsolidated.ProductsID
					)		

		INSERT INTO	#TmpConsolidated
		SELECT	Pending,
				PersonsID,
				PersonsCoverageID,
				ProductsID,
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
				PCPName1 
		FROM		
				#NextYearTEMP		
		

		INSERT INTO 	#PERSONS
		
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip ,
				NextYearProducts.ProductOrder,
				NextYearProducts.ProductName, 
				NextYearProducts.eeProductTypeID,
				NextYearProducts.DependentFlag,
				NextYearProducts.BeneficiaryFlag,
				NextYearOptions.OptionName,
				OC.CoverageName AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks , --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks
				END,
				(PC.MonthlyPremium  * 12 )/NextYearPayCycle.NbOfPayChecks , -- 12/11/2002	
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END ,
				--PC.MonthlyCostPre,
				--PC.MonthlyCostPost ,
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,'') ,
				NULL ,
				NULL ,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,DATEADD(YYYY,1,GetDate())) ,
				NULL,
				NULL,	
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				NULL,
				PC.PersonPCP,
				DC.PCPName1,
				PC.CoverageChangeDate,
				D.DependentsID	
		
		FROM		Persons  P
				LEFT JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P.PersonsID
				LEFT JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
							AND NextYearPayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN	NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				LEFT JOIN	 NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
							AND OC.OptionsID = NextYearOptions.OptionsID
				LEFT JOIN 	(Dependents D 
						INNER JOIN	NextYearDependentCoverage DC ON DC.DependentsID = D.DependentsID
						) ON D.PersonsID = P.PersonsID	AND DC.PersonsCoverageID = PC.PersonsCoverageID
							AND (( DC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR DC.CoverageEndDate IS NULL)
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( NextYearProducts.DependentFlag  = 1 ) -- Only products with dependents
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND (( PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				--AND (( DC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR DC.CoverageEndDate IS NULL) -- 12/16/2002
		UNION

		
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				NextYearProducts.ProductOrder,
				NextYearProducts.ProductName, 
				NextYearProducts.eeProductTypeID,
				NextYearProducts.DependentFlag,
				NextYearProducts.BeneficiaryFlag,
				NextYearOptions.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) 	) * 12	)/NextYearPayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks
				END,
				(PC.MonthlyPremium  * 12 )/NextYearPayCycle.NbOfPayChecks , -- 12/11/2002	
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				D.LastName + ', ' + D.FirstName + ' ' + ISNULL(D.MiddleName,'') AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					--ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,DATEADD(YYYY,1,GetDate())) AS ConfirmationYear,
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
				PC.CoverageChangeDate,
				D.DependentsID

		FROM		Persons  P
				LEFT JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P.PersonsID
				LEFT JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
							AND NextYearPayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
						AND NextYearProducts.BeneficiaryFlag = 1 
				INNER JOIN	NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				LEFT JOIN 	(Dependents D 	
						INNER  JOIN 	NextYearBenCvgPer BC ON BC.DependentsID = D.DependentsID
						) ON D.PersonsID = P.PersonsID 	
						AND BC.ProductsID = PC.ProductsID	
					
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
		
		UNION
				-- Select all employee benefit records where the product allows self  beneficiaries -- 12/9/2002
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,
				NextYearProducts.ProductOrder,
				NextYearProducts.ProductName, 
				NextYearProducts.eeProductTypeID,
				NextYearProducts.DependentFlag,
				NextYearProducts.BeneficiaryFlag,
				NextYearOptions.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks
				END,
				(PC.MonthlyPremium  * 12 )/NextYearPayCycle.NbOfPayChecks , -- 12/11/2002	
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				P.LastName + ', ' + P.FirstName + ' '+ISNULL(P.MiddleName,'') + ' '+' (self)'  AS [Dep Name],
				CASE BC.IsPrimary
					WHEN '0' THEN 'Primary' 
					WHEN '1' THEN 'Contingent'
					--ELSE 'No allocation'
				END AS IsPrimary,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,DATEADD(YYYY,1,GetDate())) AS ConfirmationYear,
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
				PC.CoverageChangeDate,
				NULL

		FROM		Persons  P
				LEFT JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P.PersonsID
				LEFT JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
							AND NextYearPayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
						AND NextYearProducts.BeneficiaryFlag = 1 
				INNER JOIN	NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				INNER JOIN 	 NextYearBenCvgPer BC ON  BC.personsid = P.PersonsID
						AND BC.ProductsID = PC.ProductsID	
						AND BC.DependentsID = 0
					
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
		UNION
		
		
		SELECT	Pending,
				P.PersonsID,
				0,
				P.FirstName,
				P.LastName,
				P.Address,
				P.Address2,
				rtrim(ltrim(P.City)) + ', ' + P.State + ' '+ P.Zip AS CityCode,	
				NextYearProducts.ProductOrder,	
				NextYearProducts.ProductName, 
				NextYearProducts.eeProductTypeID,
				NextYearProducts.DependentFlag,
				NextYearProducts.BeneficiaryFlag,
				NextYearOptions.OptionName,
				NULL AS CoverageName,
				--((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks AS [Company Per Payroll Cost], --12/17/2002
				CASE PC.MonthlyPremium 
					WHEN 0 THEN 0
					ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks
				END,
				(PC.MonthlyPremium  * 12 )/NextYearPayCycle.NbOfPayChecks , -- 12/11/2002	
				CASE PC.TaxFlag
					WHEN	'1' THEN PC.PayPeriodCostPre
					ELSE	PC.PayPeriodCostPost
				END AS [Your Payroll Deduction],
				--PC.MonthlyCostPre AS [Pre-Tax Cost],
				--PC.MonthlyCostPost AS [Post-Tax Cost],
				PC.PayPeriodCostPre, -- 12/17/2002
				PC.PayPeriodCostPost,	--12/17/2002
				NULL AS [Dep Name],
				NULL AS IsPrimary,
				NULL AS BenePercent,
				PC.Volume,
				P.DateOfBirth,
				P.HireDate,
				DATEPART(YYYY,DATEADD(YYYY,1,GetDate())) AS ConfirmationYear,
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
				PC.CoverageChangeDate,
				NULL
	
		FROM		Persons  P
				LEFT JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P.PersonsID
				LEFT JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
							AND NextYearPayCycle.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	#TmpConsolidated PC ON PC.PersonsID = P.PersonsID
				INNER JOIN	NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN	NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
						
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID
				AND ( NextYearProducts.DependentFlag  = 0  AND NextYearProducts.BeneficiaryFlag = 0) -- Products with no dependents or beneficiaries
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
		UNION		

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
				NULL, --12/17/2002
				NULL,
				D.LastName + ', ' +D.FirstName + ' ' + ISNULL(D.MiddleName,'') AS [DepInfoName],
				D.DateOfBirth AS [DepInfoDOB],
				RelationShipName AS Relation,
				CASE D.eeGenderID
					WHEN '1' THEN 'Male'
					WHEN '2' THEn 'Female'
					ELSE NULL
				END	AS Gender,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				D.DependentsID 	
				
		FROM		Persons		P
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				AND D.IsBeneficiary IN (2,3)
				INNER JOIN EmployerDependentRelation ED ON D.eeDependentRelationID = ED.eeDependentRelationID
					AND ED.EmployersID = P.EmployersID
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID	
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
				AND D.HideUnhideFlag = 0 -- #2923
		UNION		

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
					SELECT 	SUM	(
									CASE PC.MonthlyPremium 
										WHEN 0 THEN 0
										ELSE ((PC.MonthlyPremium - (CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost END) ) * 12)/NextYearPayCycle.NbOfPayChecks
									END	
								)  -- Field Added on 12/17/2002
					FROM		#TmpConsolidated PC 
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002
							INNER JOIN Persons P1 ON PC.PersonsID = P1.PersonsID
							INNER JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P1.PersonsID
							INNER JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
								AND NextYearPayCycle.EmployersID = P.EmployersID
					WHERE	P1.PersonsID = P.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				) ,
				(					
					SELECT 	SUM	((PC.MonthlyPremium * 12)/NextYearPayCycle.NbOfPayChecks) --12/11/2002
					FROM		#TmpConsolidated PC 
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002
							INNER JOIN Persons P1 ON PC.PersonsID = P1.PersonsID
							INNER JOIN	NextYearSalaries ON NextYearSalaries.PersonsID = P1.PersonsID
							INNER JOIN 	NextYearPayCycle ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID
								AND NextYearPayCycle.EmployersID = P.EmployersID
					WHERE	P1.PersonsID = P.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				) ,
				(
					SELECT	ISNULL(SUM 	(PC.PayPeriodCostPre) ,0)
					FROM		#TmpConsolidated PC
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002
					WHERE	PC.PersonsID = P.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
							AND PC.TaxFlag = 1
				),
				(
					SELECT	ISNULL(SUM 	(PC.PayPeriodCostPost) ,0)
					FROM		#TmpConsolidated PC
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002
					WHERE	PC.PersonsID = P.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
							AND PC.TaxFlag = 0
				),
				(	SELECT	SUM	 (CASE PC.TaxFlag
									WHEN	'1' THEN PC.PayPeriodCostPre
									ELSE	PC.PayPeriodCostPost
								END)
					FROM		#TmpConsolidated PC
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002

					WHERE	PC.PersonsID = P.PersonsID
							AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				), 
				NULL,
				NULL,
				NULL,
				NULL,
				NULL, -- 12/12/2002
				NULL,
				NULL,
				NULL	
				
		FROM		Persons		P
				INNER JOIN	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE	
				EA.AdministrationID = @AdminID
				AND P.EmployersID = @EmployersID
				AND P.EmployersLocationID = @LocationID	
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) <0 OR  DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)	

		SELECT 	#PERSONS.* , EL.EmployersLocationID, rtrim(ltrim(ofv.OrgFieldValue)) Name, P.Department
		FROM 		#PERSONS
			Inner Join Persons P on #PERSONS.PersonsID = P.PersonsID
			Left Join PersonOrgValue pov on #PERSONS.PersonsID = pov.PersonsID
			Left Join OrgFieldsValues ofv on P.EmployersID = ofv.EmployersID and pov.OrgField1ID = ofv.OrgFieldID
			Inner Join EmployersLocation EL on P.EmployersLocationID = EL.EmployersLocationID
		WHERE	EXISTS
				(
					SELECT	*
					FROM		NextYearPersonCoverage PC
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002
					WHERE	PC.PersonsID = #PERSONS.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				)	
				OR 
				EXISTS
				(
					SELECT	*
					FROM		NextYearPendingPersCoverage PC
							INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID -- 12/16/2002	
					WHERE	PC.PersonsID = #PERSONS.PersonsID
							AND ((PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 12/16/2002
				)	
		Order by EL.Name, P.Department, #PERSONS.LastName, #PERSONS.FirstName, Flag

		DROP TABLE 	#NextYearTEMP
		
	END	

		
DROP TABLE 	#PERSONS
DROP TABLE 	#TEMP
DROP TABLE 	#TmpConsolidated
DROP TABLE 	#TmpDependents
DROP TABLE 	#TEMP1
DROP TABLE 	#TEMP2
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
