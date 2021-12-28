if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_WheelsAnnualOptOutReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_WheelsAnnualOptOutReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_WheelsAnnualOptOutReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[9/23/02] 
AUTHOR: 	[Sdarisipudi]
DESCRIPTION:	This Report lists out all employees who	had opted out of medical throughout a given period .
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/11/2002	Jchospail	Include Hire Date on report  ttweb #2749
10/22/2002	Jchospail	Modified as per spec version 4.5.05
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/
 
CREATE PROCEDURE dbo.Rpt_WheelsAnnualOptOutReport 
(@FromDate DateTime, @ToDate DateTime , @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS


SELECT	
		Persons.LastName + ', ' + Persons.FirstName AS [Name],
		Persons.SSN,
		Persons.Address,
		Persons.Address2,
		Persons.City,
		Persons.State,
		Persons.Zip,
		CASE Persons.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		Options.OptionName,
		OC.CoverageName,
		Employers.Name AS Employer,
		Classes.ClassName,
		Persons.HireDate		

FROM		Persons
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID
			AND Classes.EmployersID = Persons.EmployersID
		INNER JOIN PersonCoverage PC ON PC.PersonsID = Persons.PersonsID
		INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = Persons.EmployersLocationID	
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID 
			AND OC.OptionsID = Options.OptionsID
WHERE	
		EA.AdministrationID = @AdminID
		AND Persons.EmployersID = @EmployersID
		AND
			(
				(
					 Persons.PersonsID NOT IN	(
									SELECT	PersonsID
									FROM		PersonCoverageHistory PH
											INNER JOIN Options  ON Options.OptionsID = PH.OptionsID
											INNER JOIN Products  ON Products.ProductsID = PH.ProductsID 
									WHERE
											Products.ProductsID  = PR.ProductsID
											AND Options.OptOutFlag  <> 1
											--AND (DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) = 0) -- 10/22/2002
											--AND (DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) = 0) 
											AND (DATEDIFF(DD,@FromDate,PH.CoverageChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PH.CoverageChangeDate) = 0) 
											AND (DATEDIFF(DD,@ToDate,PH.CoverageChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PH.CoverageChangeDate) = 0) 
											AND PH.EmployersID = @EmployersID
											AND PH.PersonsID = Persons.PersonsID
											AND PH.PersonsCoverageID = PC.PersonsCoverageID
									)
	
					AND EXISTS			( 
									SELECT 	*
									FROM 		PersonCoverageHistory 
									WHERE 	PersonCoverageHistory.ProductsID  = PR.ProductsID
											--AND (DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) = 0) --10/22/2002
											--AND (DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) = 0) 
											AND (DATEDIFF(DD,@FromDate,PersonCoverageHistory.CoverageChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PersonCoverageHistory.CoverageChangeDate) = 0) 
											AND (DATEDIFF(DD,@ToDate,PersonCoverageHistory.CoverageChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PersonCoverageHistory.CoverageChangeDate) = 0) 
											AND PersonCoverageHistory.EmployersID = @EmployersID
											AND PersonCoverageHistory.PersonsID = Persons.PersonsID
											AND PersonCoverageHistory.PersonsCoverageID = PC.PersonsCoverageID
									)
				)
				OR
				(
					Persons.PersonsID IN		(
									SELECT	PersonsID
									FROM		PersonCoverage PC
											INNER JOIN Options O ON O.OptionsID = PC.OptionsID
									WHERE	(DATEDIFF(DD,PC.CoverageEndDate,@ToDate ) < 0 OR DATEDIFF(DD,PC.CoverageEndDate,@FromDate ) = 0  OR PC.CoverageEndDate IS NULL)
											AND 	(	
													( DATEDIFF(DD,Persons.HireDate , @FromDate) < 0 AND DATEDIFF(DD,PC.CoverageChangeDate , Persons.HireDate) = 0  ) 
													OR ( DATEDIFF(DD,PC.CoverageChangeDate ,@FromDate) > 0 OR DATEDIFF(DD,PC.CoverageChangeDate ,@FromDate) = 0 )
												)
											AND PC.ProductsID = PR.ProductsID
											AND PC.EmployersID = @EmployersID
											AND O.OptOutFlag = 1
								)
					AND NOT EXISTS			( 
									SELECT 	*
									FROM 		PersonCoverageHistory 
									WHERE 	PersonCoverageHistory.ProductsID  = PR.ProductsID
											--AND (DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PH.HistoryDataChangeDate) = 0) --10/22/2002
											--AND (DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PH.HistoryDataChangeDate) = 0) 		
											AND (DATEDIFF(DD,@FromDate,PersonCoverageHistory.CoverageChangeDate) > 0 OR DATEDIFF(DD,@FromDate,PersonCoverageHistory.CoverageChangeDate) = 0) 
											AND (DATEDIFF(DD,@ToDate,PersonCoverageHistory.CoverageChangeDate) < 0 OR DATEDIFF(DD,@ToDate,PersonCoverageHistory.CoverageChangeDate) = 0) 
											AND PersonCoverageHistory.EmployersID = @EmployersID
											AND PersonCoverageHistory.PersonsID = Persons.PersonsID
											AND PersonCoverageHistory.PersonsCoverageID = PC.PersonsCoverageID
									)
				) 
		     	 )	
		AND PR.EmployerKey = 1 -- Only Medical benefit
		














































GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WheelsAnnualOptOutReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WheelsAnnualOptOutReport]  TO [Campus_Reports]
GO

