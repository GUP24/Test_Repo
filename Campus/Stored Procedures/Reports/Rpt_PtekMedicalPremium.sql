if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_PtekMedicalPremium]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PtekMedicalPremium]
GO

SET QUOTED_IDENTIFIER  OFF 
GO
SET ANSI_NULLS  ON
GO


/**************************************************************************************************
FOR:		Ptek Medical Premium Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[7/26/2002] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Show Medical Premiums for Cigna and Metlife 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________

8/8/2002	Jchospail 	Added parameters EmployersID and GroupID. 
10/30/2002	Jchospail	Added Location group and removed optouts as per spec version 1.1
1/7/2003	sdarisipudi	Product EmployerKey updated for changed BAFF codes ttweb #3442; old (9) to new (1)
				Admin Fee (Fee) HMO:$69.96 -PPO:$84.17 -OOA:$84.17 -Dental EE only:$27.17 -Dental EE+1:$60.11 -Dental Family:$95.71
				as per document on shared folder on engineering/report spec/ptek/.
3/28/2003	sdarisipudi	Modified for Ver5.0 
12/4/2003	sdarisipudi	Option Rates are updated for 2004 as of #5482
12/22/2004	sdarisipudi	Rates updated for 2005 as of TD #2540
				EPP:$68.84 PPO:$94.33 OOA:$90.23 Dental EE only:$29.65 Dental EE+1:$65.61 Dental Family:$104.46
**************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_PtekMedicalPremium
(@RunDate DateTime, @AdminID int, @EmployersID int, @GroupID int)

AS

SET NOCOUNT ON

CREATE TABLE #TEMP
			(ProductName varchar(150), 
			Carrier varchar(150),
			Location varchar(100), 
			OptionName varchar (100), 
			Coverage varchar(100),
			Num int, 
			Fee varchar (15),
			Premium float, 
			EmployerName varchar(150)
			)
INSERT INTO #TEMP
SELECT Products.ProductName, 
	Carriers.Name,
	EL.Name AS Location, -- 10/30/2002
	Options.OptionName,
	OC.CoverageName,
	Count(PC.PersonsCoverageID) ,
	CASE 	Options.EmployerKey
		WHEN '17' THEN  '$68.84'
		WHEN '18' THEN  '$94.33'
		WHEN '19' THEN  '$90.23'
		WHEN '20' THEN  '$29.65'
	END ,
	CASE Options.EmployerKey 
		WHEN '17' THEN  COUNT(PC.PersonsCoverageID) * 68.84
		WHEN '18' THEN  COUNT(PC.PersonsCoverageID) * 94.33
		WHEN '19' THEN  COUNT(PC.PersonsCoverageID) * 90.23
		WHEN '20' THEN  COUNT(PC.PersonsCoverageID) * 29.65
	END ,
	Employers.Name 
FROM 	PersonCoverage PC 
	INNER JOIN Persons P ON P.personsID = PC.PersonsID
	INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID	
	INNER JOIN Options ON Options.OptionsID = PC.OptionsID AND Options.EmployersID = PC.EmployersID
	INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID -- 10/30/2002
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID
WHERE 
	Products.Employerkey = '1' --Medical/Dental/Vision
	AND Options.EmployerKey IN ('17','18','19','20')	
	AND EA.AdministrationID = @AdminID
	--AND PC.CoverageChangeDate <= @RunDate
	--AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	AND (DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) > 0 OR  DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) = 0)
	AND (DATEDIFF(DD,PC.CoverageEndDate , @RunDate) < 0 OR  DATEDIFF(DD,PC.CoverageEndDate , @RunDate) = 0 OR PC.CoverageEndDate IS NULL) -- 10/30/2002
	AND Options.OptOutFlag <> 1 -- 10/30/2002 exclude optouts
	AND Options.CarriersID = 1
	AND PC.EmployersID = @EmployersID	-- 8/8/02

GROUP BY
	Employers.Name,
	Products.ProductName,
	Carriers.Name,
	EL.Name,
	Options.OptionName,
	Options.EmployerKey,
	OC.CoverageName
	
INSERT INTO #TEMP
SELECT 
	Products.ProductName, 
	'Metlife' ,
	EL.Name AS Location, -- 10/30/2002
	'Dental Coverage Only',
	OC.CoverageName,
	COUNT(PersonsCoverageID) ,
	CASE 	OC.eeCoverageLevelsID -- 1/7/2003
		WHEN '1' THEN  '$29.65'
		WHEN '4' THEN  '$65.61'
		WHEN '15' THEN  '$65.61'
		WHEN '5' THEN  '$104.46'
		WHEN '12' THEN '$65.61'
		WHEN '51' THEN '$104.46'
	END ,
	CASE OC.eeCoverageLevelsID 
		WHEN '1' THEN  COUNT(PC.PersonsCoverageID) * 29.65
		WHEN '4' THEN  COUNT(PC.PersonsCoverageID) * 65.61
		WHEN '15' THEN  COUNT(PC.PersonsCoverageID) * 65.61
		WHEN '5' THEN  COUNT(PC.PersonsCoverageID) * 104.46
		WHEN '12' THEN  COUNT(PC.PersonsCoverageID) * 65.61
		WHEN '51' THEN  COUNT(PC.PersonsCoverageID) * 104.46
	END ,
	Employers.Name
FROM 	PersonCoverage PC 
	INNER JOIN Persons P ON P.personsID = PC.PersonsID
	INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID	
	INNER JOIN Options ON Options.OptionsID = PC.OptionsID AND Options.EmployersID = PC.EmployersID
	INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID -- 10/30/2002
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID
WHERE 
	Products.Employerkey = '1' --Medical/Dental/Vision
	AND Options.EmployerKey IN ('17','18','19','20')	
	AND EA.AdministrationID = @AdminID
	--AND PC.CoverageChangeDate <= @RunDate
	--AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	AND (DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) > 0 OR  DATEDIFF(DD,PC.CoverageChangeDate , @RunDate) = 0)
	AND (DATEDIFF(DD,PC.CoverageEndDate , @RunDate) < 0 OR  DATEDIFF(DD,PC.CoverageEndDate , @RunDate) = 0 OR PC.CoverageEndDate IS NULL) -- 10/30/2002
	AND Options.OptOutFlag <> 1 -- 10/30/2002 exclude optouts 
--	AND Options.CarriersID = @CarrierID 

GROUP BY
	Employers.Name,
	Products.ProductName,
	Carriers.Name,
	EL.Name,
	Options.OptionName,
	OC.eeCoverageLevelsID,
	OC.CoverageName

SET NOCOUNT OFF

SELECT * FROM #TEMP
DROP 	TABLE	#TEMP









SET QUOTED_IDENTIFIER  OFF 
GO
SET ANSI_NULLS  ON
GO






