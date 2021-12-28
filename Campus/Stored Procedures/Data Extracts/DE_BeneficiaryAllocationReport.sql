/**************************************************************************************************
FOR:		To List Beneficiary Allocation
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[11/20/2002] 
AUTHOR: 	[JChospail]
DESCRIPTION:	To list employees with their beneficiary allocation information
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
_________________________________________________________________________________
12/13/2002	JChospail	Show Only beneficiaries who are primary or contingent
3/19/2003	sdarisipudi	Modified for Ver5.0 
4/2/2003	sdarisipudi	ttweb #4194; considering 'No alloction' beneficiaries also.
4/13/2003	sdarisipudi	ttweb #4317; BC Datachangedate changed to AssignmentDate
9/17/2009	Carlis		Convert to data extract.
***************************************************************************************************/


CREATE PROCEDURE stage.DE_BeneficiaryAllocationReport 
	@WhichYear int, 
	@LocationID int, 
	@AdminID int, 
	@EmployersID int

AS

SET NOCOUNT ON

CREATE TABLE #BeneficiaryAllocation(
	[Employee Name] varchar(102),
	SSN char(11),
	Email varchar(50),
	[Benefit Plan] varchar(50),
	[Marital Status] varchar(50),
	[Effective Date] smalldatetime,
	Beneficiary varchar(102),
	Relation varchar(50),
	[Percent] varchar(20),
	Allocation varchar(13),
	[Allocation Date] smalldatetime)

IF @WhichYear = 1  -- Current Year
	BEGIN
		INSERT INTO #BeneficiaryAllocation
		SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
				P.SSN,
				P.Email,
				Products.ProductName,
				ES.MaritalStatusName,
				PC.CoverageChangeDate AS [Effective Date],
				D.LastName + ', ' + D.FirstName AS [Beneficiary] ,
				ED.RelationShipName,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS Percentage,
				CASE	BC.IsPrimary
					WHEN '0'	THEN 'Primary'
					WHEN '1'	THEN 'Contingent'	
					ELSE	'No allocation'
				END AS Allocation,
				BC.AssignmentDate AS [Allocation Date]
		FROM		
				Persons	P
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN eeMaritalStatus ES ON ES.eeMaritalStatusID = P.eeMaritalStatusID	
				INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				INNER JOIN BeneficiaryCoveragePercents BC ON BC.PersonsID = P.PersonsID AND BC.ProductsID = PC.ProductsID	
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID AND D.DependentsID = BC.DependentsID
				INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID AND ED.EmployersID = P.EmployersID
		WHERE
				P.EmployersLocationID = @LocationID
				AND P.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND DATEDIFF(DD,CoverageChangeDate,GetDate()) >= 0
				AND (DATEDIFF(DD,GetDate(),CoverageEndDate) >= 0 OR CoverageEndDate IS NULL)
				AND (DATEDIFF(DD,GetDate(),P.TerminationDate) >= 0 OR P.TerminationDate IS NULL)
				AND Options.OptOutFlag = 0

		INSERT INTO #BeneficiaryAllocation
		SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
				P.SSN,
				P.Email,
				Products.ProductName,
				ES.MaritalStatusName,
				PC.CoverageChangeDate AS [Effective Date],
				P.LastName + ', ' + P.FirstName AS [Beneficiary] ,
				'Self',
				CONVERT(char,CONVERT(int,BC.Percentage)) AS Percentage,
				CASE	BC.IsPrimary
					WHEN '0'	THEN 'Primary'
					WHEN '1'	THEN 'Contingent'	
					ELSE	'No allocation'
				END AS Allocation,
				BC.AssignmentDate AS [Allocation Date]	
		FROM		
				Persons	P
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN eeMaritalStatus ES ON ES.eeMaritalStatusID = P.eeMaritalStatusID	
				INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				INNER JOIN BeneficiaryCoveragePercents BC ON BC.PersonsID = P.PersonsID AND BC.ProductsID = PC.ProductsID AND BC.dependentsID = 0
		WHERE
				P.EmployersLocationID = @LocationID
				AND P.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID	
				AND DATEDIFF(DD,CoverageChangeDate,GetDate()) >= 0
				AND (DATEDIFF(DD,GetDate(),CoverageEndDate) >= 0 OR CoverageEndDate IS NULL)
				AND (DATEDIFF(DD,GetDate(),P.TerminationDate) >= 0 OR P.TerminationDate IS NULL)
				AND Options.OptOutFlag = 0
	END	

ELSE	-- Next Year

	BEGIN
		INSERT INTO #BeneficiaryAllocation
		SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
				P.SSN,
				P.Email,
				NextYearProducts.ProductName,
				ES.MaritalStatusName,
				PC.CoverageChangeDate AS [Effective Date],
				D.LastName + ', ' + D.FirstName AS [Beneficiary] ,
				ED.RelationShipName,
				CONVERT(char,CONVERT(int,BC.Percentage)) AS Percentage,
				CASE	BC.IsPrimary
					WHEN '0'	THEN 'Primary'
					WHEN '1'	THEN 'Contingent'
					ELSE	'No allocation'	
				END AS Allocation,
				BC.AssignmentDate AS [Allocation Date]	
		FROM		
				Persons	P
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN eeMaritalStatus ES ON ES.eeMaritalStatusID = P.eeMaritalStatusID	
				INNER JOIN NextYearPersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				INNER JOIN NextYearBenCvgPer BC ON BC.PersonsID = P.PersonsID AND BC.ProductsID = PC.ProductsID	
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID AND D.DependentsID = BC.DependentsID
				INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID AND ED.EmployersID = P.EmployersID
		WHERE
				P.EmployersLocationID = @LocationID
				AND P.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) 
				AND (DATEDIFF(DD,GetDate(),P.TerminationDate) >= 0 OR P.TerminationDate IS NULL)
				AND NextYearOptions.OptOutFlag = 0

		INSERT INTO #BeneficiaryAllocation
		SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
				P.SSN,
				P.Email,
				NextYearProducts.ProductName,
				ES.MaritalStatusName,
				PC.CoverageChangeDate AS [Effective Date],
				P.LastName + ', ' + P.FirstName AS [Beneficiary] ,
				'Self',
				CONVERT(char,CONVERT(int,BC.Percentage)) AS Percentage,
				CASE	BC.IsPrimary
					WHEN '0'	THEN 'Primary'
					WHEN '1'	THEN 'Contingent'
					ELSE	'No allocation'
				END AS Allocation,
				BC.AssignmentDate AS [Allocation Date]	
		FROM		
				Persons	P
				INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN eeMaritalStatus ES ON ES.eeMaritalStatusID = P.eeMaritalStatusID	
				INNER JOIN NextYearPersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				INNER JOIN NextYearBenCvgPer BC ON BC.PersonsID = P.PersonsID AND BC.ProductsID = PC.ProductsID AND BC.dependentsID = 0
		WHERE
				P.EmployersLocationID = @LocationID
				AND P.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID	
				AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) 
				AND (DATEDIFF(DD,GetDate(),P.TerminationDate) >= 0 OR P.TerminationDate IS NULL)
				AND NextYearOptions.OptOutFlag = 0
	END	

SELECT * FROM #BeneficiaryAllocation
DROP TABLE #BeneficiaryAllocation
GO
