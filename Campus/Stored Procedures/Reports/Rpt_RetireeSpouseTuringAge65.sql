if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_RetireeSpouseTuringAge65]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_RetireeSpouseTuringAge65]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_RetireeSpouseTuringAge65
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Detail report listing retirees and or spouses turning age 65 within the specified quarter
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/18/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure.
03/02/2003	Sdarisipudi	Included Classes EmployerKey according to modified specifications (10,11,17,18)
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_RetireeSpouseTuringAge65 
(@AdministrationID int, @Quarter int, @Year int,@EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SET NOCOUNT ON

DECLARE @QuarterBeginDate DateTime
DECLARE @QuarterEndDate DateTime


IF @Quarter = 1 

BEGIN 
	SET @QuarterBeginDate = '1/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '3/31/' + CAST(@Year AS VarChar)
END

IF @Quarter = 2

BEGIN 
	SET @QuarterBeginDate = '4/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '6/30/' + CAST(@Year AS VarChar)
END

IF @Quarter = 3

BEGIN 
	SET @QuarterBeginDate = '7/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '9/30/' + CAST(@Year AS VarChar)
END

IF @Quarter = 4

BEGIN 
	SET @QuarterBeginDate = '10/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '12/31/' + CAST(@Year AS VarChar)
END


CREATE TABLE #RetireeSpouseTurning65 (SSN VarChar(11), LastName VarChar(30), FirstName VarChar(30), DOB DateTime, RetireeSpouse VarChar(30), MedOption VarChar(40), MedLevel VarChar(40), DentOption VarChar(40), DentLevel VarChar(40))

INSERT INTO #RetireeSpouseTurning65
SELECT	DISTINCT P.SSN,
	P.LastName, 
	P.FirstName,
	P.DateOfBirth,
	'Retiree' AS Retiree,
	(SELECT Options.OptionName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		INNER JOIN Options ON PC.OptionsID = Options.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 1 AND Options.Employerkey not in (12,13)), --jchospail filter out decline and waive options
	(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 1),
	(SELECT Options.OptionName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		INNER JOIN Options ON PC.OptionsID = Options.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 2 AND Options.Employerkey not in (5,6)), --jchospail filter out decline and waive options
	(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage PC
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 2)

FROM 	Persons P 
	INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Classes ON Classes.eeClassID = P.eeClassID  AND Classes.EmployersID = P.EmployersID
	INNER JOIN Products ON Products.EmployersID = P.EmployersID
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
	AND DATEADD(yyyy, 65, CAST(P.DateOfBirth AS VarChar)) BETWEEN @QuarterBeginDate AND @QuarterEndDate  --  Subscriber becomes 62 years old within the specified quarter and year
	AND Products.EmployerKey IN ('1','2')	 --  Product is "Medical" and/or "Dental"
	AND Classes.EmployerKey IN ('5','6','12','13','14','15','16','19','20','10','11','17','18')  --  Class is in "Direct Pay" or any Retiree class 
	AND P.EmployersID = @EmployersID -- Count coverages for the specific employer for the administrator
	AND Exists (Select * from PersonCoverage PCov where PCov.PersonsID = P.PersonsID AND PCov.ProductsID = Products.ProductsID
			AND (PCov.CoverageEndDate IS NULL OR PCov.CoverageEndDate >= @QuarterEndDate))


INSERT INTO #RetireeSpouseTurning65
SELECT	DISTINCT P.SSN,
	Dependents.LastName, 
	Dependents.FirstName,
	Dependents.DateOfBirth,
	'Spouse' AS Spouse,
	(SELECT Options.OptionName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		INNER JOIN Options ON PC.OptionsID = Options.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 1 AND Options.Employerkey not in (12,13)), --jchospail filter out decline and waive options
	(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 1),
	(SELECT Options.OptionName FROM PersonCoverage PC 
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		INNER JOIN Options ON PC.OptionsID = Options.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 2 AND Options.Employerkey not in (5,6)), --jchospail filter out decline and waive options
	(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage PC
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID 
		WHERE PC.PersonsID = P.PersonsID AND Products.EmployerKey = 2)

FROM 	Persons P INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID
	INNER JOIN Products ON Products.EmployersID = P.EmployersID
	INNER JOIN Dependents ON Dependents.PersonsID = P.PersonsID
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
	AND DATEADD(yyyy, 65, CAST(Dependents.DateOfBirth AS VarChar)) BETWEEN @QuarterBeginDate AND @QuarterEndDate  --  Subscriber becomes 62 years old within the specified quarter and year
	AND Products.EmployerKey IN ('1','2')	 --  Product is "Medical" and/or "Dental"
	AND Dependents.eeDependentRelationID = 2 --  The relationship of the dependent to the subscriber is that of a "Spouse"
	AND Classes.EmployerKey IN ('5','6','12','13','14','15','16','19','20','10','11','17','18')  --  Class is in "Direct Pay" or any Retiree class
	AND P.EmployersID = @EmployersID -- Count coverages for the specific employer for the administrator	
	AND Exists (Select * from PersonCoverage PCov where PCov.PersonsID = P.PersonsID AND PCov.ProductsID = Products.ProductsID
			AND (PCov.CoverageEndDate IS NULL OR PCov.CoverageEndDate >=@QuarterEndDate))

DELETE FROM  #RetireeSpouseTurning65 
WHERE MedOption IS NULL AND DentOption IS NULL -- jchospail filter out waive and decline options for medical and dental 5/13/2002

SELECT 		*  ,
			@QuarterBeginDate AS BeginDate,
			@QuarterEndDate AS EndDate
FROM 		#RetireeSpouseTurning65
ORDER BY 	#RetireeSpouseTurning65.LastName,
		#RetireeSpouseTurning65.FirstName,
		#RetireeSpouseTurning65.SSN,
		#RetireeSpouseTurning65.DOB ASC --Added by Ron Samardar to incorprate the sort ordering by data of birth ascending


DROP TABLE #RetireeSpouseTurning65

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeSpouseTuringAge65]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeSpouseTuringAge65]  TO [Campus_Reports]
GO

