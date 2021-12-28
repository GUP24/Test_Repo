if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_PtekTermReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PtekTermReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO




/**********************************************************	*
*						*
*	Author :	Campus				*
*						*
*	Version 1.2				*
*						*
*	Database : Version 4.5			*	
*						*
*	Last Modified : 7/9/02			*	
*						*
************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/12/2002
-- Incorporate changes for version 4.5

-- Modified by Jchospail on 8/7/02
-- Relationship should come from custom table

CREATE PROCEDURE dbo.Rpt_PtekTermReport (@StartDate datetime, @EndDate datetime, @EmployersLocationID int, @EmployersID int,@GroupID int) AS


CREATE TABLE #Termination 
		(SSN varchar(11), 
		Name varchar(110), 
		DOB datetime, 
		[Marital Status] varchar(50), 
		Address varchar(100), 
		City varchar(30), 
		state varchar(2),
		zip varchar(10), 
		[Hire Date] datetime, 
		[Term Date] datetime,
		[Location Name] varchar(100),
		Benefit varchar (50), 
		[Coverage Type] varchar(300), 
		[Employer Name] varchar(50), 
		[Cov. Begin Date] datetime, 
		[Cov. End Date] datetime, 
		[Dependent's Name] varchar(100), 
		[Dep. DOB] datetime,
		Relationship varchar(50), 
		[Dep. Cov. Begin Date] datetime, 
		[Dep. Cov. End Date] datetime )


INSERT INTO 	#Termination
SELECT 	Persons.SSN, 
		Persons.LastName + ', ' + Persons.FirstName AS 'Name' ,
		Persons.DateOfBirth AS 'DOB',
		eeMaritalStatus.MaritalStatusName AS 'Marital Status',
		Persons.Address  AS 'Address',
		Persons.City AS 'City', --jchospail 5/15/2002 
		Persons.State AS 'State',
		Persons.Zip,
		Persons.HireDate AS 'Hire Date',
		Persons.TerminationDate AS 'Term Date',
		EmployersLocation.Name AS 'Location Name',
		Products.ProductName AS 'Benefit',
	
		[Coverage Type] = 
				CASE Products.eeProductTypeID
					WHEN 7 THEN 	CASE 
						WHEN Options.OptOutFlag = 1 THEN 'Opt-Out'
							ELSE
								CASE PersonCoverage.TaxFlag WHEN '1' THEN
									  '$' + CAST(PersonCoverage.PayPeriodCostPre AS VarChar)
								ELSE
									  '$' + CAST(PersonCoverage.PayPeriodCostPost AS VarChar)
								END
							END
					WHEN 2 THEN 
						CASE 
							WHEN   Options.OptOutFlag = 1 THEN 'Opt-Out' 
								ELSE Options.OptionName  + ' - '  + OptionsCoverageLevels.Coveragename --jchospail 7/2/2002 ttweb 1829
						END
             				END,
		Employers.Name AS 'Employer Name',
		[Cov. Begin Date] = 	
				CASE Options.OptOutFlag
					WHEN 1 THEN NULL
					ELSE 	PersonCoverage.CoverageBeginDate
				END,

		[Cov. End Date] = 
				CASE Options.OptOutFlag
					WHEN 1 THEN NULL
					ELSE PersonCoverage.CoverageEndDate
					END,
		Dependents.Lastname + ', ' + Dependents.FirstName AS "Dependent's Name",
		Dependents.DateOfBirth AS 'Dep. DOB',
		--eeDependentRelation.RelationShipName AS 'Relationship',
		ED.RelationShipName AS 'Relationship',
		DependentCoverage.CoverageBeginDate AS 'Dep. Cov. Begin Date',
		DependentCoverage.CoverageEndDate AS 'Dep. Cov. End Date'

FROM Persons   INNER JOIN eeMaritalStatus ON Persons.eeMaritalStatusID = eeMaritalStatus.eeMaritalStatusID 
		INNER JOIN PersonCoverage ON  PersonCoverage.PersonsID = Persons.PersonsID 
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID 
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID
		INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = PersonCoverage.EmployersID
		LEFT OUTER  JOIN OptionsCoverageLevels ON OptionsCoverageLevels.eeCoverageLevelsID = PersonCoverage.eeCoverageLevelsID 
		AND OptionsCoverageLevels.OptionsID = Options.OptionsID -- jchospail 7/2/2002 ttweb 1829
		LEFT OUTER JOIN	(DependentCoverage 
					INNER  JOIN Dependents ON DependentCoverage.DependentsID = Dependents.DependentsID
					--INNER JOIN eeDependentRelation ON eeDependentRelation.eeDependentRelationID = Dependents.eeDependentRelationID
					INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = Dependents.eeDependentRelationID -- 8/7/02
					)
		ON PersonCoverage.PersonsCoverageID = DependentCoverage.PersonsCoverageID
		AND ED.EmployersID = PersonCoverage.EmployersID

WHERE 	Persons.EmployersLocationID = @EmployersLocationID 
		AND @StartDate <= Persons.TerminationDate 
		AND @EndDate >= Persons.TerminationDate 
		AND Persons.TerminationDate IS NOT NULL  
		AND Persons.eePersonStatusID = 1
		AND Products.COBRA_Flag = 1
                          AND PersonCoverage.EmployersID = @EmployersID

ORDER BY 	Persons.EmployersLocationID, 
		Persons.LastName, 
		Persons.FirstName, 
		Persons.SSN,  
		PersonCoverage.ProductsID, 
		Dependents.DependentOrder

SELECT 	* 
FROM 		#Termination

DROP TABLE 	#Termination























GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PtekTermReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PtekTermReport]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PtekTermReport]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PtekTermReport]  TO [configuser]
GO

