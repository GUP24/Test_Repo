/**************************************************************************************************
FOR:		Finding Duplicates 
CAMPUS VERSION:	x.x 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	Shows employee and dependent records for employees with multiple sets of records due 
		to miskeyed Soc Sec #. Records are considered duplicate if the name and DOB fields match.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
_________________________________________________________________________________
4/2/2002	kbeke		To fix ttweb 1230 - This is supposed to be specific to PTEK, 
				but it is pulling duplicates from other companies as well.
3/19/2003	sdarisipudi	Modified for Ver5.0 and configured to Standard Report and Division replaced with Location Name
3/21/2006	Carlis		TD #5690 - Showing other clients when person active with multiple clients.
2/17/2010	Carlis		QC #10465 - Give error message when no records are present.
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_FindDuplicates 
	@AdministrationID int , 
	@EmployersID int, 
	@GroupID int

AS

SET NOCOUNT ON 

CREATE TABLE #DuplicateTemp 
		(FirstName VarChar(50), 
		LastName VarChar(50), 
		DateOfBirth DateTime)

CREATE TABLE #DuplicateTempResults 
		(DependentsID int, 
		PersonsID int, 
		SSN VarChar(11), 
		RecordType VarChar(3), 
		SubscriberFirstName VarChar(50), 
    		SubscriberLastName VarChar(50), 
		DependentFirstName VarChar(50), 
		DependentLastName VarChar(50), 
		EmployeeName VarChar(100), 
		DateOfBirth DateTime, 
    		Address VarChar(50), 
		City VarChar(40), 
		State Char(2), 
		Zip VarChar(10), 
		EmployerName varchar(50), 
		Division VarChar(50), 
		DateOfLastChange DateTime)

INSERT 	INTO #DuplicateTemp
SELECT 	Persons.FirstName, 
		Persons.LastName, 
		Persons.DateOfBirth
FROM 		Persons 
WHERE	Persons.EmployersID = @EmployersID 
GROUP BY	Persons.LastName, 
		Persons.FirstName, 
		Persons.DateOfBirth
HAVING 	COUNT(Persons.FirstName) > 1
		AND COUNT(Persons.LastName) > 1
		AND COUNT(Persons.DateOfBirth) > 1

INSERT	INTO 	#DuplicateTempResults
SELECT	DISTINCT	Null,
		A.PersonsID,
		A.SSN, 
		'Emp',
		A.FirstName, 
		A.LastName,
		Null,
		Null,
		A.LastName + ', ' + A.FirstName, 
		A.DateOfBirth, 
		A.Address,
		A.City, 
		A.State, 
		A.Zip, 
		e.Name, 
		EL.Name, 
		A.DataChangeDate
FROM 		Persons A 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = A.EmployersLocationID AND EL.EmployersID = A.EmployersID 
		INNER JOIN #DuplicateTemp ON A.FirstName = #DuplicateTemp.FirstName AND A.LastName = #DuplicateTemp.LastName 
                           AND A.DateOfBirth = #DuplicateTemp.DateOfBirth
               	INNER JOIN Employers e ON a.EmployersID = e.EmployersID
WHERE		A.EmployersID = @EmployersID
ORDER BY 	A.LastName,
		A.FirstName, 
		A.SSN


INSERT INTO #DuplicateTempResults
SELECT 	A.DependentsID,
		A.PersonsID,
		A.SSN,
		'Dep',
		(SELECT Persons.FirstName FROM Persons WHERE Persons.PersonsID = A.PersonsID),
		(SELECT Persons.LastName FROM Persons WHERE Persons.PersonsID = A.PersonsID),
		A.FirstName,
		A.LastName,
		A.LastName + ', ' + A.FirstName,
		A.DateOfBirth,
		A.Address,
		A.City,
		A.State,
		A.Zip,
		e.Name, 
		EL.Name,
		A.DataChangeDate
FROM 		Dependents A 
		INNER JOIN #DuplicateTempResults ON A.PersonsID = #DuplicateTempResults.PersonsID
		INNER JOIN Persons p ON a.PersonsID = p.PersonsID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = p.EmployersLocationID AND EL.EmployersID = p.EmployersID 
       		INNER JOIN Employers e ON p.EmployersID = e.EmployersID
WHERE		p.EmployersID = @EmployersID

SELECT  	#DuplicateTempResults.PersonsID,
		#DuplicateTempResults.SubscriberLastName, 
		#DuplicateTempResults.SubscriberFirstName, 
		#DuplicateTempResults.DependentLastName, 
		#DuplicateTempResults.DependentFirstName,
		#DuplicateTempResults.SSN,
		#DuplicateTempResults.RecordType,
		#DuplicateTempResults.EmployeeName,
		#DuplicateTempResults.DateOfBirth,
		#DuplicateTempResults.Address,
		#DuplicateTempResults.City,
		#DuplicateTempResults.State,
		#DuplicateTempResults.Zip,
       		#DuplicateTempResults.EmployerName,
		#DuplicateTempResults.Division,
		#DuplicateTempResults.DateOfLastChange,
		(SELECT COUNT(#DuplicateTempResults.RecordType) FROM #DuplicateTempResults WHERE #DuplicateTempResults.RecordType = 'Emp') AS NumberOfEmployees, 
		(SELECT COUNT(#DuplicateTempResults.RecordType) FROM #DuplicateTempResults WHERE #DuplicateTempResults.RecordType = 'Dep') AS NumberOfDependents 
INTO	#DuplicateFinal
FROM 		#DuplicateTempResults 

ORDER BY 	#DuplicateTempResults.SubscriberLastName, 
		#DuplicateTempResults.SubscriberFirstName, 
		#DuplicateTempResults.PersonsID, 
		#DuplicateTempResults.RecordType DESC, 
		#DuplicateTempResults.DependentLastName, 
		#DuplicateTempResults.DependentFirstName

If ((SELECT COUNT(*) FROM #DuplicateFinal) = 0)
	INSERT INTO #DuplicateFinal (EmployerName) Values ('No Data To Report')

SELECT * FROM #DuplicateFinal

DROP TABLE 	#DuplicateTemp
DROP TABLE 	#DuplicateTempResults
DROP TABLE #DuplicateFinal
