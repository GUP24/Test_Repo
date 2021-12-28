/**************************************************************************************************
FOR:		Missing Dependent SSN
CAMPUS VERSION:	4.5 
DATE CREATED:	[6/21/2002] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	list all campus dependents who dont have a valid SSN
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure.
8/7/02		Jchospail	Person status should come from custom table
9/5/2002	Jchospail	ttweb #2451
3/30/2003	sdarisipudi	Modified for Ver5.0 
9/16/2009	Carlis		Converting to DE
10/20/2009	Carlis		QC #10201 - Adding employee address & which dependents are covered.
***************************************************************************************************/

CREATE PROCEDURE stage.DE_MissingDependentSSN 
	@AdminID int, 
	@EmployersID int, 
	@GroupID int

AS

SET NOCOUNT ON

SELECT	EmployersLocation.Name AS Location,
		ES.PersonStatusName AS Status,
		CASE WHEN P.MiddleName IS NULL THEN P.LastName + ', ' + P.FirstName
			ELSE P.LastName +  ', ' + P.FirstName + ', '+ P.MiddleName 
		END AS EmployeeName,
		P.Address,P.Address2,P.City,P.State,P.Zip,
		P.SSN AS EmployeeSSN,
		P.Email,
		CASE WHEN D.MiddleName IS NULL THEN D.LastName + ', ' + D.FirstName
			ELSE D.LastName +  ', ' + D.FirstName + ', '+ D.MiddleName 
		END AS [Dep/Bene Name],
		D.SSN AS DependentSSN,
		CASE D.IsBeneficiary 
			WHEN 1 THEN 'Beneficiary'
			WHEN 2 THEN 'Dependent'
			WHEN 3 THEN 'Both'
			ELSE 'None'
		END AS [Dependent or Beneficiary],
		'No 'AS Covered,
		D.DependentsID
INTO #Temp
FROM    Persons P INNER JOIN Dependents D	ON P.PersonsID = D.PersonsID
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID 
			AND ES.EmployersID = P.EmployersID 
		INNER JOIN EmpLocationAdmin ON EmplocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation  ON EmployersLocation.EmployersLocationID = EmpLocationAdmin.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
WHERE	D.SSN IS NULL
		AND P.TerminationDate IS NULL
		AND EmplocationAdmin.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID

UPDATE	t
SET		Covered = 'Yes'
FROM	#Temp t
		INNER JOIN DependentCoverage c on t.DependentsID = c.DependentsID
WHERE	(CoverageEndDate IS NULL OR CoverageEndDate > getdate())

UPDATE	t
SET		Covered = 'Yes'
FROM	#Temp t
		INNER JOIN AppDependentCoverage c on t.DependentsID = c.DependentsID
WHERE	(CoverageEndDate IS NULL OR CoverageEndDate > getdate())
		AND Covered = 'No'

UPDATE	t
SET		Covered = 'Yes'
FROM	#Temp t
		INNER JOIN NextYearDependentCoverage c on t.DependentsID = c.DependentsID
WHERE	(CoverageEndDate IS NULL OR CoverageEndDate > getdate())
		AND Covered = 'No'

ALTER TABLE #Temp Drop Column DependentsID

SELECT * FROM #Temp
DROP Table #Temp