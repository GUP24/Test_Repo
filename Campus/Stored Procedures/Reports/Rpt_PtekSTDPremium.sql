if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PtekSTDPremium]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PtekSTDPremium]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO




/**************************************************************************************************
FOR:		Rpt_PtekSTDPremium
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[02/26/2003] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Show STD Premiums
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/8/2002	Jchospail 	Added parameters EmployersID and GroupID.
10/30/2002	Jchospail	Added Location group and excluded optouts as per spec version 1.1
1/3/2002	sdarisipudi	Product EmployerKey updated for changed BAFF codes ttweb #3442; old (6) to new (5)
				Admin Fee (Fee) NJ: 1.8 + 17. 05 -NY Male: 1.8 + 3.55 -NY Female: 1.8 + 7.25 -All other states: 1.8
				as per document on shared folder on engineering/report spec/ptek/.
4/22/2003	sdarisipudi	Changed to V5.0
12/31/2004	sdarisipudi	Admin Fee changed: New rate for 2005: NJ: 0.42 per $10 +2.03 NY Male: 4.2 +2.03 = 6.23
				NY Female: 8.6 +2.03 = 10.63 All other states: 2.03
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PtekSTDPremium 
(@RunDate DateTime, @AdminID int , @EmployersID int, @GroupID int)

AS

SET NOCOUNT ON

SELECT Products.ProductName, 
	Carriers.Name AS Carrier,
	EL.Name AS Division,	-- 10/30/2002
	Options.OptionName,
	COUNT(PC.PersonsCoverageID) AS  Num,
	( CASE P.State 
			WHEN 'NJ' THEN    '0.42/$10 + 2.03'
			WHEN 'NY' THEN CASE P.eeGenderID WHEN '1' THEN '$6.23'
					    ELSE '$10.63'
					    END
			END ) 
	AS [Fee],	
	( CASE P.State 
			WHEN 'NJ' THEN 	(0.42* SUM(PC.Volume)/10) + (2.03 * COUNT(PC.PersonsCoverageID))
			WHEN 'NY' THEN CASE P.eeGenderID WHEN '1' THEN (6.23) * COUNT(PC.PersonsCoverageID)
					    ELSE (10.63) * COUNT(PC.PersonsCoverageID)
					    END
			END )
	AS Premium,
	CASE P.State 
		WHEN 'NJ' THEN 'NJ'
		WHEN 'NY' THEN 'NY'
	END AS State,
	CASE P.eeGenderID 
		WHEN '1' THEN 'M'
		WHEN '2' THEN 'F'
		WHEN '0' THEN 'Unknown'
	END AS Gender,		
	Employers.Name AS EmployerName,
	SUM(PC.Volume) AS Volume 
FROM 	
	PersonCoverage PC 
	INNER JOIN Persons P ON P.personsID = PC.PersonsID
	INNER JOIN Products ON Products.ProductsID = PC.ProductsID
	AND Products.EmployersID = PC.EmployersID	
	INNER JOIN Options ON Options.OptionsID = PC.OptionsID
	AND Options.EmployersID = PC.EmployersID
	INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID -- 10/30/2002
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
WHERE 
	Products.EmployerKey = '5' --STD
	AND EA.AdministrationID = @AdminID
	--AND PC.CoverageChangeDate <= @RunDate
	--AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	AND (DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) > 0 OR  DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) = 0)
	AND (DATEDIFF(DD,PC.CoverageEndDate , @RunDate) < 0 OR  DATEDIFF(DD,PC.CoverageEndDate , @RunDate) = 0 OR PC.CoverageEndDate IS NULL) -- 10/30/2002
	AND Options.OptOutFlag <> 1 -- 10/30/2002 exclude optouts
	AND PC.EmployersID = @EmployersID -- 8/8/2002
	AND P.State in ('NJ', 'NY')
GROUP BY
	Employers.Name,
	Products.ProductName,
	Carriers.Name,
	EL.Name,
	Options.OptionName,
	P.State,
	P.eeGenderID
UNION
SELECT Products.ProductName, 
	Carriers.Name AS Carrier,
	EL.Name AS Division,	-- 10/30/2002
	Options.OptionName,
	COUNT(PC.PersonsCoverageID) AS  Num,
	'$2.03' AS [Fee],	
	2.03 * COUNT(PC.PersonsCoverageID) AS Premium,
	'All Other States' AS State,
	CASE P.eeGenderID 
		WHEN '1' THEN 'M'
		WHEN '2' THEN 'F'
		WHEN '0' THEN 'Unknown'
	END AS Gender,		
	Employers.Name AS EmployerName,
	SUM(PC.Volume) AS Volume 
FROM 	
	PersonCoverage PC 
	INNER JOIN Persons P ON P.personsID = PC.PersonsID
	INNER JOIN Products ON Products.ProductsID = PC.ProductsID
	AND Products.EmployersID = PC.EmployersID	
	INNER JOIN Options ON Options.OptionsID = PC.OptionsID
	AND Options.EmployersID = PC.EmployersID
	INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID -- 10/30/2002
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
WHERE 
	Products.EmployerKey = '5' --STD
	AND EA.AdministrationID = @AdminID
	--AND PC.CoverageChangeDate <= @RunDate
	--AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	AND (DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) > 0 OR  DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) = 0)
	AND (DATEDIFF(DD,PC.CoverageEndDate , @RunDate) < 0 OR  DATEDIFF(DD,PC.CoverageEndDate , @RunDate) = 0 OR PC.CoverageEndDate IS NULL) -- 10/30/2002
	AND Options.OptOutFlag <> 1 -- 10/30/2002 exclude optouts
	AND PC.EmployersID = @EmployersID -- 8/8/2002
	AND P.State not in ('NJ', 'NY')
GROUP BY
	Employers.Name,
	Products.ProductName,
	Carriers.Name,
	EL.Name,
	Options.OptionName,
	P.eeGenderID

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


