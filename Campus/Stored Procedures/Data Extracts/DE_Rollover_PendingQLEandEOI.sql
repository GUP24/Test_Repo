if exists (SELECT * FROM dbo.sysobjects WHERE id = object_id(N'[dbo].[DE_Rollover_PendingQLEandEOI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_Rollover_PendingQLEandEOI]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


CREATE PROCEDURE dbo.DE_Rollover_PendingQLEandEOI 
	@EmployersID int,
	@AdministrationID int
AS

/*************************************************************************************
Year End RollOver - Reporting 
Current Year pending QLE and EOI

Carlis Knight	1/10/2005	Convert to a data extract
***************************************************************************************/
SET NOCOUNT ON

CREATE TABLE #Pending(
	PendingType varchar(25),
	RecordID int,
	PersonsCoverageID int,
	DependentCoveragesID int,
	PersonsID int,
	DependentsID int,
	PersonFirstName varchar(50),
	PersonLastName varchar(50),
	PersonSSN varchar(11),
	Location varchar(50),
	PersonStatus varchar(40),
	Class varchar(50),
	DependentFirstName varchar(50),
	DependentLastName varchar(50),
	ProductName varchar(50),
	OptionName varchar(255),
	CoverageName varchar(50),
	CoverageBeginDate smalldatetime,
	CoverageChangeDate smalldatetime,
	CoverageEndDate smalldatetime,
	EventName varchar(100),
	StatusDescription varchar(50),
	ProofDocument varchar(100),
        ProofRequiredDate smalldatetime, 
        PendingVolume decimal(18,2), 
        ApprovedVolume decimal(18,2), 
        PendingOptionsID int, 
        ApprovedOptionsID int)

INSERT	INTO #Pending (PendingType,RecordID,PersonsCoverageID,PersonsID,PersonFirstName,PersonLastName,PersonSSN,
	Location,PersonStatus,Class,ProductName,OptionName,CoverageName,CoverageBeginDate,CoverageChangeDate,
	CoverageEndDate,EventName,StatusDescription,ProofDocument)
SELECT 	'Pending QLE',
	AppPersonCoverage.AppPersonRecordID,
	AppPersonCoverage.PersonsCoverageID,
	Persons.PersonsID,
	Persons.FirstName,
	Persons.LastName,
	Persons.SSN,
	EmployersLocation.Name,
	eePersonStatus.Description,
	eeClasses.Name,
	Products.ProductName,
	Options.OptionName,
	OptionsCoverageLevels.CoverageName,
	AppPersonCoverage.CoverageBeginDate,
	AppPersonCoverage.CoverageChangeDate,
	AppPersonCoverage.CoverageEndDate,
	eeEvents.EventName,
	eeApprovalFlag.Description,
	AppPersonCoverage.ProofDocument
FROM 	AppPersonCoverage 	
	INNER JOIN Products ON Products.ProductsID = AppPersonCoverage.ProductsID 
	INNER JOIN Options ON Options.OptionsID = AppPersonCoverage.OptionsID 
	LEFT JOIN OptionsCoverageLevels ON AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID 
			AND OptionsCoverageLevels.OptionsID = AppPersonCoverage.OptionsID 
	LEFT JOIN eeEvents ON eeEvents.eeEventsID = AppPersonCoverage.eeEventID
	INNER JOIN eeApprovalFlag ON eeApprovalFlag.eeApprovalFlagID = AppPersonCoverage.eeApprovalFlagID
	INNER JOIN Persons ON AppPersonCoverage.PersonsID = Persons.PersonsID
	INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID 
	INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID 
	INNER JOIN eeClasses ON eeClasses.eeClassID = Persons.eeClassID
	INNER JOIN EmpLocationAdmin ela ON EmployersLocation.EmployersLocationID = ela.EmployersLocationID
WHERE 	AppPersonCoverage.EmployersID = @EmployersID
	AND AppPersonCoverage.eeApprovalFlagID = 2
	AND AppPersonCoverage.eeEventID NOT IN (2,31)
	AND Persons.TerminationDate IS NULL
	AND ela.AdministrationID = @AdministrationID

INSERT	INTO #Pending (PendingType,RecordID,PersonsCoverageID,DependentCoveragesID,PersonsID,DependentsID,
	PersonFirstName,PersonLastName,PersonSSN,Location,PersonStatus,Class,DependentFirstName,DependentLastName,
	CoverageBeginDate,CoverageChangeDate,CoverageEndDate,ProductName,OptionName,CoverageName,EventName,
	StatusDescription,ProofDocument)
SELECT 	'Pending QLE Dependents',
	AppDependentCoverage.AppDepRecordID,
	AppDependentCoverage.PersonsCoverageID,
	AppDependentCoverage.DependentCoveragesID,
	Persons.PersonsID,	
	AppDependentCoverage.DependentsID,
	Persons.FirstName,
	Persons.LastName,
	Persons.SSN,
	EmployersLocation.Name,
	eePersonStatus.Description,
	eeClasses.Name,
	Dependents.FirstName,
	Dependents.LastName,
	AppDependentCoverage.CoverageBeginDate,
	AppDependentCoverage.CoverageChangeDate,
	AppDependentCoverage.CoverageEndDate,
	prod.ProductName,
	o.OptionName,
	ocl.CoverageName,
	eeEvents.EventName,
	eeApprovalFlag.Description,
	AppDependentCoverage.ProofDocument
FROM 	Persons 
	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID 
	INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID 
	INNER JOIN eeClasses ON eeClasses.eeClassID = Persons.eeClassID
	INNER JOIN Dependents ON Dependents.PersonsID = Persons.PersonsID
	INNER JOIN AppDependentCoverage ON Dependents.DependentsID = AppDependentCoverage.DependentsID 
	INNER JOIN eeApprovalFlag ON eeApprovalFlag.eeApprovalFlagID = AppDependentCoverage.eeApprovalFlagID 
	LEFT JOIN eeEvents ON eeEvents.eeEventsID = AppDependentCoverage.eeEventID
	INNER JOIN AppPersonCoverage apc on AppDependentCoverage.PersonsCoverageID = apc.PersonsCoverageID
	INNER JOIN Products prod on apc.ProductsID = prod.ProductsID
	INNER JOIN Options o on apc.OptionsID = o.OptionsID
	LEFT JOIN OptionsCoverageLevels ocl ON apc.eeCoverageLevelsID = ocl.eeCoverageLevelsID and apc.OptionsID = ocl.OptionsID
	INNER JOIN EmpLocationAdmin ela ON EmployersLocation.EmployersLocationID = ela.EmployersLocationID
WHERE 	EmployersLocation.EmployersID = @EmployersID
	AND AppDependentCoverage.eeApprovalFlagID = 2
	AND AppDependentCoverage.eeEventID NOT IN (2,31)
	AND Persons.TerminationDate IS NULL
	AND ela.AdministrationID = @AdministrationID

INSERT	INTO #Pending (PendingType,RecordID,PersonsCoverageID,PersonsID,PersonFirstName,PersonLastName,PersonSSN,
	Location,PersonStatus,Class,ProductName,OptionName,CoverageName,CoverageBeginDate,CoverageChangeDate,
	CoverageEndDate,EventName,StatusDescription,ProofDocument,ProofRequiredDate,PendingVolume,ApprovedVolume, 
        PendingOptionsID,ApprovedOptionsID)
SELECT 	'Pending EOI',
	PendingPersCoverage.PendingPersRecordID,
	PendingPersCoverage.PersonsCoverageID,
	Persons.PersonsID,
	Persons.FirstName,
	Persons.LastName,
	Persons.SSN,
	EmployersLocation.Name,
	eePersonStatus.Description,
	eeClasses.Name,
	Products.ProductName,
	Options.OptionName,
	OptionsCoverageLevels.CoverageName,
	PendingPersCoverage.CoverageBeginDate,
	PendingPersCoverage.CoverageChangeDate,
	PendingPersCoverage.CoverageEndDate,
	eeEvents.EventName,
	eeApprovalFlag.Description,
	PendingPersCoverage.ProofDocument, 
       	PendingPersCoverage.ProofRequiredDate, 
        PendingPersCoverage.Volume,
        pc.Volume,
        PendingPersCoverage.OptionsID,
        pc.OptionsID
FROM 	PendingPersCoverage 	
	INNER JOIN Products ON Products.ProductsID = PendingPersCoverage.ProductsID 
	INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID 
	LEFT JOIN OptionsCoverageLevels ON PendingPersCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID 
		AND OptionsCoverageLevels.OptionsID = PendingPersCoverage.OptionsID 
	LEFT JOIN eeEvents ON eeEvents.eeEventsID = PendingPersCoverage.eeEventID
	INNER JOIN eeApprovalFlag ON eeApprovalFlag.eeApprovalFlagID = PendingPersCoverage.eeApprovalFlagID
	INNER JOIN Persons ON PendingPersCoverage.PersonsID = Persons.PersonsID
	INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID 
	INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID 
	INNER JOIN eeClasses ON eeClasses.eeClassID = Persons.eeClassID
        INNER JOIN PersonCoverage pc on PendingPErsCoverage.PersonsCoverageID = pc.PersonsCoverageID
	INNER JOIN EmpLocationAdmin ela ON EmployersLocation.EmployersLocationID = ela.EmployersLocationID
WHERE 	PendingPersCoverage.EmployersID = @EmployersID
	AND PendingPersCoverage.eeApprovalFlagID = 2
	AND ela.AdministrationID = @AdministrationID

SELECT	*
FROM	#Pending
ORDER BY 
	PendingType,
	PersonLastName, 
	PersonFirstName, 
	DependentLastName,
	DependentFirstName

DROP TABLE #Pending
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
