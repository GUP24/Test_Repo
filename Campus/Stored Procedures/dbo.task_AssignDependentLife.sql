if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_AssignDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_AssignDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_AssignDependentLife

AS

/***********************************************************************************
MODIFICATION HISTORY

    10/18/2002    kbeke    Custom Script to assign the dependent life automatic product to 
            Persons for ICW 
    RULES:  For persons with dependents (any combination), give the default option.
            For all other persons, give the opt out option
    
    	04/03/2003    	kbeke  	v5.0
	05/19/2005	Carlis	v6.6 - Rewrote for new CampusTask structure
exec ICW_stp_AssignDependentLife
***********************************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @tblCustom Table(
	PersonsID int, 
	eeClassID int, 
	HireDate smalldatetime, 
	LastTerminationDate smalldatetime, 
	OptionsID int,
	EmployersID int,
	ProductsID int)
-- End variable declaration section

INSERT 	INTO @tblCustom (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID, EmployersID, ProductsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, 
	Case 	When (p.EmployersID = 25 and p.EmployersLocationID in (116,117)) Then (Select OptionsID from Options Where EmployersID = 25 and EmployerKey = '3' and ProductsID = prod.ProductsID)
		When (p.EmployersID = 25 and p.EmployersLocationID not in (116,117)) Then (Select OptionsID from Options Where EmployersID = 25 and EmployerKey = '4' and ProductsID = prod.ProductsID)
		When p.EmployersID = 6 Then o.OptionsID 
	End As OptionsID,
	p.EmployersID, prod.ProductsID
FROM	Persons p 
	INNER JOIN Dependents d ON p.PersonsID = d.PersonsID
        INNER JOIN eeDependentRelation edr ON d.eeDependentRelationID = edr.eeDependentRelationID 
	INNER JOIN Products prod ON p.EmployersID = prod.EmployersID
	INNER JOIN Options o ON prod.ProductsID = o.ProductsID
	INNER JOIN Options o2 ON prod.ProductsID = o2.ProductsID
	INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID
		AND o.OptionsID = co.OptionsID
	LEFT OUTER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID
		AND prod.ProductsID = pc.ProductsID
		AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())
	LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
		AND prod.ProductsID = apc.ProductsID
		AND (apc.CoverageEndDate IS Null OR apc.CoverageEndDate >= getdate())
WHERE 	edr.RelationType IN (2,3,4,5) 
	AND d.IsBeneficiary IN (2,3)   
        AND p.EmployersID IN (6,25) 
	AND p.eePersonStatusID IN (4,14)
	AND prod.EmployerKey = 	CASE prod.EmployersID
					WHEN 6 	THEN '6'
					WHEN 25 THEN '17'
				END
	AND o.EmployerKey = '1' 
	AND (o.OptionTerminationAppFlag = 0 OR (o.OptionTerminationAppFlag = 1 and o.OptionTerminationDate > getdate()))
	AND o2.OptOutFlag = 1
	AND (o2.OptionTerminationAppFlag = 0 OR (o2.OptionTerminationAppFlag = 1 and o2.OptionTerminationDate > getdate()))
        AND ((pc.PersonsCoverageID IS Null AND apc.PersonsCoverageID IS Null)    -- not in either pc or apc
		OR (pc.OptionsID = o2.OptionsID AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate()))
            	OR (apc.OptionsID = o2.OptionsID AND (apc.CoverageEndDate IS Null OR apc.CoverageEndDate >= getdate())))


INSERT 	INTO @tblCustom (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID, EmployersID, ProductsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, o.OptionsID, p.EmployersID, prod.ProductsID
FROM 	Persons p
	INNER JOIN Products prod ON p.EmployersID = prod.EmployersID
	INNER JOIN Options o ON prod.ProductsID = o.ProductsID
	INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID
		AND o.OptionsID = co.OptionsID
	LEFT OUTER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID 
		AND pc.ProductsID = prod.ProductsID
		AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())
	LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID 
		AND apc.ProductsID = prod.ProductsID
		AND (apc.CoverageEndDate IS Null OR apc.CoverageEndDate >= getdate())
	LEFT OUTER JOIN @tblCustom t ON p.PersonsID = t.PersonsID
WHERE 	p.EmployersID IN (6,25) 
	AND o.OptOutFlag = 1
	AND prod.EmployerKey = 	CASE prod.EmployersID
					WHEN 6 	THEN '6'
					WHEN 25 THEN '17'
				END
	AND p.eePersonStatusID IN (4,14)
	AND t.PersonsID IS Null
        AND pc.PersonsCoverageID IS Null 
	AND apc.PersonsCoverageID IS Null  

SELECT 	PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID, EmployersID, ProductsID
FROM 	@tblCustom


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

