/**************************************************************************************************
FOR:		New, Changed & Terminated Enrollments Reports
CAMPUS VERSION:	1.2
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	List any Life Events initiated by employee or census file		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/17/2002	Jchospail	version 4.5; Incorporate logic for selecting records from personcoverage 
				and apppersoncoverage similar to Employee Benefits Enrollment report.
8/7/2002	Jchospail	eventname and relationship should come form custom tables.
10/18/2002	Jchospail	Modified as of Version 1.3
3/28/2003	sdarisipudi	Modified for Ver5.0, included future covered date ranged benefits.
7/5/2005	Carlis Knight	TD #4254 - Don't include eeApprovalFlagID=2 records.
10/30/2009	Carlis		Taking care of empty record sets
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_CoverageInforceX1 
(		@BeginDate as smallDateTime,
		@Enddate as SmallDatetime,
		@AdminID int,
		@ProductsID int,
		@OptionsID int,
		@EmployersID int,
		@GroupID int
)
AS

SET NOCOUNT ON

CREATE TABLE #Tmp 
		(Firstname varchar(50), 
		LastName varchar(50), 
		Gender char, 
		SSN varchar(11), 
		Dateofbirth smalldateTime,
		Address varchar(50), 
		address2 varchar(50),
		city varchar(40),
		State varchar(2), 
		zip varchar(10),
		personsID int not null, 
		ProductsID int not null, 
		CoverageBeginDate smalldateTime,
		CoverageEndDate smalldateTime, 
		ClassName varchar(50), 
		DepCoverageBeginDate smalldateTime, 
		DepCoverageChangeDate smalldateTime,
		DepCoverageEndDate smalldateTime, 
		EventName varchar(100), 
		depFirstName varchar(50), 
		depLastName varchar(50), 
		depGender char, 
		depSSN varchar(11),
		DepDOB smalldateTime, 
		RelationShipName varchar(50), 
		CoverageChangeDate smalldateTime, 
		CoverageName varchar(50),
	 	OPtionsID int not null, 
		OptionName varchar(255), 
		EmployersID int, 
		EmployerName varchar(50), 
		CarrierID int, 
		CarrierName varchar(50), 
		Memberflag varchar(40),
		ProductTypeID int,
		Allocation varchar(50)
		)

INSERT INTO	#Tmp
 
SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName, 
		CASE Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F'
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address, 
		Persons.Address2, 
		Persons.City, 
		Persons.State, 	
		Persons.Zip, 
    		PersonCoverage.PersonsID, 
		PersonCoverage.ProductsID, 
		PersonCoverage.CoverageBeginDate, 
		PersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageEndDate,
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F'
		END, 
		Dependents.SSN , 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		PersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
		PersonCoverage.OptionsID, 
		Options.OptionName, 	
		Employers.EmployersID, 
		Employers.Name, 
		Options.CarriersID, 
		Carriers.Name, 
		'New Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		PersonCoverage 
		INNER JOIN Persons ON PersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON PersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID --jchospail 6/25/2002
     		INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID 
		AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID 
		AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PersonCoverage.eeEventID -- 8/7/02
		AND EE.EmployersID = PersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID
     		AND PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
     		AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	( Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)
		ON PersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID
		AND ED.EmployersID = PersonCoverage.EmployersID
		
WHERE 	
		(PersonCoverage.CoverageBeginDate >= @BeginDate) AND (PersonCoverage.CoverageBeginDate <= @EndDate) -- jchospail 5/7/2002
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @EndDate) -- jchospail 4/23/02  ttweb 1429
		AND  (Personcoverage.CoverageBeginDate = PersonCoverage.CoverageChangeDate)
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND PersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND PersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND PersonCoverage.EmployersID = @EmployersID 


INSERT INTO	#Tmp

SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName, 
		CASE Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F'
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address, 
		Persons.Address2, 
		Persons.City, 
		Persons.State, 	
		Persons.Zip, 
    		AppPersonCoverage.PersonsID, 
		AppPersonCoverage.ProductsID, 
		AppPersonCoverage.CoverageBeginDate, 
		AppPersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageEndDate,
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F'
		END, 
		Dependents.SSN , 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		AppPersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
		AppPersonCoverage.OptionsID, 
		Options.OptionName, 	
		Employers.EmployersID, 
		Employers.Name, 
		Options.CarriersID, 
		Carriers.Name, 
		'New Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		AppPersonCoverage 
		INNER JOIN Persons ON AppPersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON AppPersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = AppPersonCoverage.ProductsID 
     		INNER JOIN Options ON AppPersonCoverage.OptionsID = Options.OptionsID AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = AppPersonCoverage.eeEventID AND EE.EmployersID = AppPersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID AND AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID 
     			AND AppPersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	( Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)
		ON AppPersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID AND ED.EmployersID = AppPersonCoverage.EmployersID
		
WHERE 	
		(AppPersonCoverage.CoverageBeginDate >= @BeginDate) AND (AppPersonCoverage.CoverageBeginDate <= @EndDate) -- jchospail 5/7/2002
		AND (AppPersonCoverage.CoverageEndDate IS NULL OR AppPersonCoverage.CoverageEndDate >= @EndDate) 
		AND (AppPersoncoverage.CoverageBeginDate = AppPersonCoverage.CoverageChangeDate)
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND AppPersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND AppPersonCoverage.EmployersID = @EmployersID 
		AND AppPersonCoverage.eeApprovalFlagID != 2


	
INSERT INTO #Tmp 

SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName,  
		CASE Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address,  
		Persons.Address2, 
		Persons.City, 
		Persons.State, 
		Persons.Zip,  
		PersonCoverage.PersonsID, 
		PersonCoverage.ProductsID,  
		PersonCoverage.CoverageBeginDate,  
		PersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
    		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageEndDate, 
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
		Dependents.SSN , 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		PersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
		PersonCoverage.OptionsID, 
		Options.OptionName,  
		Employers.EmployersID, 
		Employers.Name,  
		Options.CarriersID, 
		Carriers.Name, 
		'Changed Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		PersonCoverage 
		INNER JOIN Persons ON PersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON PersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID --jchospail 6/25/2002
     		INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID 
		AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID 
		AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PersonCoverage.eeEventID -- 8/7/02
		AND EE.EmployersID = PersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID
 	    	AND PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
   	  	AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	(Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)
		ON PersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID
		AND ED.EmployersID = PersonCoverage.EmployersID
WHERE 
		(PersonCoverage.CoverageChangeDate >= @BeginDate) AND (PersonCoverage.CoverageChangeDate <= @EndDate) --jchospail 5/7/2002
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @EndDate) --jchospail 4/25/02 ttweb 1429
		AND (Personcoverage.CoverageBeginDate <> PersonCoverage.CoverageChangeDate)
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND PersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND PersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND PersonCoverage.EmployersID = @EmployersID

INSERT INTO #Tmp 

SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName,  
		CASE Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address,  
		Persons.Address2, 
		Persons.City, 
		Persons.State, 
		Persons.Zip,  
		AppPersonCoverage.PersonsID, 
		AppPersonCoverage.ProductsID,  
		AppPersonCoverage.CoverageBeginDate,  
		AppPersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
    		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageEndDate, 
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
		Dependents.SSN , 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		AppPersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
		AppPersonCoverage.OptionsID, 
		Options.OptionName,  
		Employers.EmployersID, 
		Employers.Name,  
		Options.CarriersID, 
		Carriers.Name, 
		'Changed Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		AppPersonCoverage 
		INNER JOIN Persons ON AppPersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON AppPersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = AppPersonCoverage.ProductsID 
     		INNER JOIN Options ON AppPersonCoverage.OptionsID = Options.OptionsID AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = AppPersonCoverage.eeEventID AND EE.EmployersID = AppPersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID
			AND AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
			AND AppPersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	(Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)
		ON AppPersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID
		AND ED.EmployersID = AppPersonCoverage.EmployersID
WHERE 
		(AppPersonCoverage.CoverageChangeDate >= @BeginDate) AND (AppPersonCoverage.CoverageChangeDate <= @EndDate) --jchospail 5/7/2002
		AND (AppPersonCoverage.CoverageEndDate IS NULL OR AppPersonCoverage.CoverageEndDate >= @EndDate) 
		AND (AppPersoncoverage.CoverageBeginDate <> AppPersonCoverage.CoverageChangeDate)
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND AppPersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND AppPersonCoverage.EmployersID = @EmployersID
		AND AppPersonCoverage.eeApprovalFlagID != 2


INSERT INTO	 #Tmp 

SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName,  
		CASE  Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address, 
		Persons.Address2, 
		Persons.City, 
		Persons.State, 
		Persons.Zip, 
    		PersonCoverage.PersonsID, 
		PersonCoverage.ProductsID, 
		PersonCoverage.CoverageBeginDate, 
		PersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageEndDate, 
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END,
		Dependents.SSN, 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		PersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
	    	PersonCoverage.OptionsID, 
		Options.OptionName, 
		Employers.EmployersID, 
		Employers.Name,  
		Options.CarriersID, 
		Carriers.Name,
		'Terminated Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		PersonCoverage 
		INNER JOIN Persons ON PersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON PersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID --jchospail 6/25/2002
     		INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID 
		AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID 
		AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PersonCoverage.eeEventID -- 8/7/02
		AND EE.EmployersID = PersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID
     		AND PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
	     	AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	(Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)	
		ON PersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID
		AND ED.EmployersID = PersonCoverage.EmployersID
WHERE 	
		(PersonCoverage.CoverageEndDate >= @BeginDate) and 
    		(PersonCoverage.CoverageEndDate <= @Enddate) --jchospail ttweb 1429
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND PersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND PersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND PersonCoverage.EmployersID = @EmployersID


INSERT INTO	 #Tmp 

SELECT DISTINCT 
		Persons.FirstName, 
		Persons.LastName,  
		CASE  Persons.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END, 
    		Persons.SSN, 
		Persons.DateOfBirth, 
		Persons.Address, 
		Persons.Address2, 
		Persons.City, 
		Persons.State, 
		Persons.Zip, 
    		AppPersonCoverage.PersonsID, 
		AppPersonCoverage.ProductsID, 
		AppPersonCoverage.CoverageBeginDate, 
		AppPersonCoverage.CoverageEndDate, 
		Classes.ClassName, 
		DependentCoverage.CoverageBeginDate, 
		DependentCoverage.CoverageChangeDate, 
		DependentCoverage.CoverageEndDate, 
		EE.EmployersEventName AS EventName,
		Dependents.FirstName, 
		Dependents.LastName, 
		CASE Dependents.eeGenderID 
			WHEN 1 THEN 'M' 
			WHEN 2 THEN 'F' 
		END,
		Dependents.SSN, 
		Dependents.DateOfBirth, 
		ED.RelationShipName, 
		AppPersonCoverage.CoverageChangeDate, 
		OptionsCoverageLevels.CoverageName, 
	    	AppPersonCoverage.OptionsID, 
		Options.OptionName, 
		Employers.EmployersID, 
		Employers.Name,  
		Options.CarriersID, 
		Carriers.Name,
		'Terminated Enrollments',
		eeProductTypeID,
		Volume
FROM 		
		AppPersonCoverage 
		INNER JOIN Persons ON AppPersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Employers ON AppPersonCoverage.EmployersID = Employers.EmployersID 
		INNER JOIN Products ON Products.ProductsID = AppPersonCoverage.ProductsID --jchospail 6/25/2002
     		INNER JOIN Options ON AppPersonCoverage.OptionsID = Options.OptionsID AND  Employers.EmployersID = Options.EmployersID 
		INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
		INNER JOIN Classes ON  Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = AppPersonCoverage.eeEventID AND EE.EmployersID = AppPersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON Employers.EmployersID = OptionsCoverageLevels.EmployersID
	     		AND AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
		     	AND AppPersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT OUTER JOIN 	(Dependents INNER JOIN DependentCoverage ON Dependents.DependentsID = DependentCoverage.DependentsID
					INNER JOIN EmployerDependentRelation ED ON  Dependents.eeDependentRelationID = ED.eeDependentRelationID --8/7/02
					)	
		ON AppPersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID AND ED.EmployersID = AppPersonCoverage.EmployersID
WHERE 	
		(AppPersonCoverage.CoverageEndDate >= @BeginDate) AND (AppPersonCoverage.CoverageEndDate <= @Enddate) --jchospail ttweb 1429
		AND Persons.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 
		AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail 6/25/2002 
		AND AppPersonCoverage.OptionsID = @OptionsID -- jchospail 6/25/2002
		AND Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)	--jchospail 7/11/2002 
		AND AppPersonCoverage.EmployersID = @EmployersID
		AND AppPersonCoverage.eeApprovalFlagID != 2


if ((SELECT count(*) FROM #Tmp) = 0)
	BEGIN
		INSERT INTO #Tmp (EmployerName,PersonsID,ProductsID,OptionsID) Values ('No Records Found',-1,-1,-1)
		SELECT * FROM #Tmp
	END
else
	SELECT 	Firstname, 
			LastName, 
			Gender,SSN, 
			Dateofbirth,
			Address, 
			address2, 
			city, 
			State, 
			zip, 
			personsID, 
			ProductsID,
 			CoverageChangeDate, 
			CoverageEndDate, 
			ClassName, 
			DepCoverageBeginDate, 
			DepCoverageChangeDate, 
			DepCoverageEndDate,
			EventName, 
			depFirstName, 
			depLastName, 
			depGender, 
			depSSN, 
			DepDOB, 
			RelationShipName,  
			CoverageName,
			OptionsID, 
			OptionName, 
			EmployersID, 
			EmployerName, 
			CarrierID, 
			CarrierName, 
			Memberflag ,
			ProductTypeID,
			Allocation  
	FROM	#Tmp
	ORDER BY	Memberflag, SSN, depCoverageChangeDate, depDOB

DROP TABLE	#tmp
GO
