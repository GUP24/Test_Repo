/**************************************************************************************************
FOR:		To List Beneficiary Allocation
CAMPUS VERSION:	4.5 
DATE CREATED:	[7/19/02] 
AUTHOR: 	[JChospail]
DESCRIPTION:	To list employees with their beneficiary allocation information
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/9/2002	JChospail	Incorporate changes for version 4.5
				Add parameters employersID and GroupId . PayPeriodCost is divided into Pre and Post based on the TaxFlag.
				Person status should come from custom table.
4/12/2003	sdarisipudi	Modified for Ver5.0 
2/7/2008	Subhash		Exclude Ex-Spouse Relation from the results (TD#8194)
10/20/2009	Carlis		Convert to DE
***************************************************************************************************/


CREATE PROCEDURE stage.DE_OverageCoveredDependents  
	@AdminID int, 
	@EmployersID int

AS

SELECT	P.LastName + ', ' + P.FirstName AS EmployeeName,
		P.Address, P.Address2, P.City, P.State, P.Zip,
		P.SSN,
		D.LastName + ', ' + D.FirstName AS DependentName,
		D.DependentsID,
		ER.RelationshipName As Relation,
		ES.DependentStatusName,
		D.DateOfBirth AS DOB,
		P.Email,
		CASE 	WHEN ((DATEPART(mm, D.DateOfBirth) > DATEPART(mm, GETDATE()))) OR ((DATEPART(mm, D.DateOfBirth) = DATEPART(mm, GETDATE())) AND (DATEPART(dd, D.DateOfBirth) > DATEPART(dd, GETDATE()))) -- if birthday has not yet occured
				THEN (SELECT DATEDIFF(yyyy, D.DateOfBirth, DATEADD(yyyy, -1, GETDATE())))
					ELSE (SELECT DATEDIFF(yyyy, D.DateOfBirth, GETDATE()) )
			END AS CurrentAgeOfDependent,
		Products.ProductName AS Benefit,
		Options.OptionName AS OptionName,
		OC.CoverageName AS CoverageLevel,
		PC.Volume AS Volume,
		CASE 	PC.TaxFlag
			WHEN '1' THEN PayPeriodCostPre
			ELSE PayPeriodCostPost 
			END AS PPC,
		CASE 	DC.OverageCoverageFlag			
			WHEN '1' THEN 'Overage'
			WHEN '2' THEN 'Approaching'
			WHEN '3' THEN 'Approaching with email sent * '
		END AS OverageStatus,
		EL.Name	
FROM	EmployersLocation EL INNER JOIN EmpLocationAdmin EA ON EL.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN Persons P ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Dependents D ON P.PersonsID = D.PersonsID
		INNER JOIN DependentCoverage DC ON DC.PersonsCoverageID = PC.PersonsCoverageID
			AND DC.DependentsID = D.DependentsID
		INNER JOIN eeDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
		INNER JOIN EmployerDependentRelation ER ON ER.eeDependentRelationID = D.eeDependentRelationID -- 8/7/02
			AND ER.EmployersID = P.EmployersID
		INNER JOIN eeDependentStatus ES ON ES.eeDependentStatusID = D.eeDependentStatusID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
			AND OC.OptionsID = Options.OptionsID
WHERE	EA.AdministrationID = @AdminID
		AND DC.OverageCoverageFlag IN (1,2,3)
		AND ED.eeDependentRelationID NOT IN (84)
		AND ED.RelationType IN (4,5)
		AND (DC.CoverageEndDate IS NULL OR DC.CoverageEndDate >=GetDate())
		AND P.EmployersID = @EmployersID