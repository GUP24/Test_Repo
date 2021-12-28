if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_CUTXBeneficiaryReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CUTXBeneficiaryReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**********************************************************************
*							*
*	AUTHOR :		Campus			*
*							*
*	VERSION :		4.5.03			*
*							*
*	DATABASE :		4.5			*	
*							*
*	CREATED ON :		9/16/02		*	
*							*
*	DESCRIPTION:		Displays employees who	*
*				have spouses that are     * 
*				not 100% Primary bene	*
*				for 401k or Pension	*	
*							*
**********************************************************************/

/********* MODIFICATION HISTORY*******/	

CREATE PROCEDURE dbo.Rpt_CUTXBeneficiaryReport @AdminID int, @EmployersID int, @GroupID int AS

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
		EM.MaritalStatusName,
		PC.EventDate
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
		--Check if spouse is not 100% primary beneficiary
		AND NOT EXISTS(
					SELECT * 
					FROM Dependents D1 
					LEFT JOIN BeneficiaryCoveragePercents BC1  ON D1.DependentsID = BC1.DependentsID
					WHERE D1.DependentsID = Dependents.DependentsID
					AND  (BC1.IsPrimary = 0 AND BC1.Percentage = 100)
				   )
		AND Products.EmployerKey IN (51,49)
		AND Products.BeneficiaryFlag = 1 -- show only products that allow beneficiaries
		AND ((Dependents.DependentsID IS NULL AND Persons.eeMaritalStatusID = 2) OR (Dependents.DependentsID IS NOT NULL )) -- If no spouse then should be married














































GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CUTXBeneficiaryReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CUTXBeneficiaryReport]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CUTXBeneficiaryReport]  TO [Config]
GO

