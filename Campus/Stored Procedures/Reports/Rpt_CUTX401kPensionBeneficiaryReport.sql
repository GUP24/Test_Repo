if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_CUTX401kPensionBeneficiaryReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CUTX401kPensionBeneficiaryReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/**********************************************************************
*							*
*	AUTHOR :		Campus			*
*							*
*	VERSION :		4.5.06			*
*							*
*	DATABASE :		4.5			*	
*							*
*	CREATED ON :		10/9/02		*	
*							*
*	DESCRIPTION:		Displays employees who	*
*				have spouses that are     * 
*				not 100% Primary bene	*
*				for 401k or Pension	*	
*							*
**********************************************************************/

CREATE PROCEDURE dbo.Rpt_CUTX401kPensionBeneficiaryReport @AdminID int, @EmployersID int, @GroupID int AS

SELECT	Persons.LastName + ', '+ Persons.FirstName AS Employee,
		Persons.SSN,
		Persons.Email,
		Dependents.LastName + ', ' + Dependents.FirstName AS Spouse,
		ED.relationshipname AS [Dep Relation],
		Products.ProductName AS Benefit,
		PC.CoverageChangeDate AS [Effective Date],
		EE.EmployersEventName   AS Event, 
		A.LastName + ', ' + A.FirstName AS Beneficiary,
		ES.relationshipname AS [Bene Rel],
		ISNULL(BC.Percentage,0)  AS [Beneficiary Percent],
		CASE BC.IsPrimary
			WHEN '0' THEN 'Primary' 
			WHEN '1' THEN 'Contingent'
			ELSE 'No allocation'
		END AS [Beneficiary Allocation],
		PC.EventDate,
		Employers.Name As [Employer],
		EM.MaritalStatusName
		
FROM		
		(Persons
		LEFT JOIN (Dependents -- Join for Spouse
		INNER JOIN EmployerDependentRelation ED ON ED.eedependentrelationid = Dependents.eedependentrelationid
		AND Dependents.eedependentrelationid = 2 
		)
		ON Persons.Personsid = Dependents.Personsid
		AND ED.EmployersID = Persons.EmployersID
		)
		INNER JOIN eeMaritalStatus EM ON EM.eeMaritalStatusID = Persons.eeMaritalStatusID
		INNER JOIN Dependents A ON A.Personsid = Persons.Personsid -- Join for dependent
		AND A.Isbeneficiary IN (1,3) -- Check that dependent is beneficiary
		INNER JOIN PersonCoverage PC ON PC.PersonsID = Persons.PersonsID
		INNER JOIN Products ON Products.Productsid = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		INNER JOIN EmployerDependentRelation ES ON ES.eedependentrelationid = A.eedependentrelationid
		AND ES.EmployersID = Persons.EmployersID
		LEFT JOIN BeneficiaryCoveragePercents BC ON BC.DependentsID = A.DependentsID
		AND PC.Productsid = BC.Productsid
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
		AND EE.EmployersID = Persons.EmployersID
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = Persons.EmployersLocationID
		
WHERE	
		Persons.Employersid = @EmployersID
		AND EA.AdministrationID = @AdminID
		AND Options.OptOutFlag <> 1
		AND (DATEDIFF(dd,Persons.TerminationDate,GetDate()) < 0 OR Persons.TerminationDate IS NULL )
		AND (DATEDIFF(DD,PC.CoverageChangeDate, GetDate())  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,GetDate()) > 0 ) 
		AND (DATEDIFF(DD,PC.CoverageEndDate, GetDate())  = 0 OR DATEDIFF(DD, GetDate(),PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
		AND Products.EmployerKey IN (51,49) -- only 401(k) and Money Purchase Pension Plans
		AND Products.BeneficiaryFlag = 1 -- show only products that allow beneficiaries
		











































GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CUTX401kPensionBeneficiaryReport]  TO [Dev4_Reports]
GO

