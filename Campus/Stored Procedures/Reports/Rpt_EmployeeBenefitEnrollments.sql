
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO




/**************************************************************************************************
FOR:		EmployeeBenefitEnrollments
CAMPUS VERSION:	4.5 
DATE CREATED:	[7/9/02] 
AUTHOR: 	[JChospail]
DESCRIPTION:	To list employees with their beneficiary allocation information
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/9/2002	JChospail	Incorporate changes for version 4.5
8/2/2002	JChospail	include personcoverage records with End Date >= Rundate			
8/7/02		JChospail	Person status should come from custom table
4/12/2003	sdarisipudi	Modified for Ver5.0 
3/21/2005	Carlis Knight	For version 6.5 - took out select * and replaced the column list.
				Also modified for performance incorporating update and delete statements
				into original select queries.
8/30/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE  stage.Rpt_EmployeeBenefitEnrollments 
(@RunDate SmallDateTime, @AdministrationID int, @EmployersID int, @GroupID int) 

AS

-- Begin Test Data
--DECLARE @RunDate SmallDateTime, @AdministrationID int, @EmployersID int, @GroupID int
--SELECT @RunDate = getdate(), @AdministrationID = 3, @EmployersID = 1, @GroupID = 1
-- End Test Data

DECLARE @TempRundate Smalldatetime
DECLARE @PersonsCoverageID int


SET NOCOUNT ON
 
Declare @tmp table(EmployeeName varchar(100), SSN varchar(11), DateOfBirth smalldatetime, HireDate smalldatetime, CompanyName varchar(50), PersonStatus varchar(50), BenefitName varchar(200), ProductType int, BenefitEffectiveDate smalldatetime, OptionName varchar(255), CoverageName varchar(50), CoverageAmount decimal(18,2), PayPeriodCost decimal(18,2), Location varchar(50), ClassName varchar(50))
SET @TempRunDate = DateAdd(d, 1, @Rundate)

CREATE TABLE 	#TempAppPersonCoverageDistinctTable (PersonsCoverageID int, SaveOrder int)
 
INSERT INTO 	#TempAppPersonCoverageDistinctTable
SELECT  	AppPersonCoverage.PersonsCoverageID, 
  		MAX(AppPersonCoverage.SaveOrder)
FROM   	
		AppPersonCoverage
WHERE   	
		AppPersonCoverage.eeApprovalFlagID = 1
		AND AppPersonCoverage.CoverageChangeDate < @temprundate
		AND SaveOrder IS NOT NULL
		AND AppPersonCoverage.EmployersID = @EmployersID
GROUP BY  	
		AppPersonCoverage.PersonsCoverageID

INSERT INTO 	#TempAppPersonCoverageDistinctTable
SELECT  	AppPersonCoverage.PersonsCoverageID, 
  		AppPersonCoverage.SaveOrder
FROM   	
		AppPersonCoverage
WHERE   	
		AppPersonCoverage.eeApprovalFlagID = 1
		AND AppPersonCoverage.CoverageChangeDate < @temprundate
		AND AppPersonCoverage.SaveOrder IS NULL
		AND AppPersonCoverage.PersonsCoverageID NOT IN 	(SELECT 	#TempAppPersonCoverageDistinctTable.PersonsCoverageID
									FROM 		#TempAppPersonCoverageDistinctTable
									)
		AND AppPersonCoverage.EmployersID = @EmployersID
GROUP BY  	
		AppPersonCoverage.PersonsCoverageID,AppPersonCoverage.SaveOrder


SELECT		AppPersonCoverage.PersonsCoverageID,
		PersonsID, 
		ProductsID ,
		OptionsID ,
		EmployersID ,
		eeCoverageLevelsID ,
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		TerminationAssignmentDate, 
		eeElectionTypeID ,
		eeEventID ,
		EventDate ,
		PCPName1 ,
		PCPName2 ,
		EstPCP1Patient,
		EstPCP2Patient,
		AssignmentDate, 
		PayPeriodCostPre ,
		PayPeriodCostPost, 
		GoalAmount, 
		MonthlyCostPre,
		MonthlyCostPost ,
		MonthlyPremium,
		Volume ,
		EmployerKey ,
		Rate, 
		RatePer,
		TaxFlag,
		BillingCode,
		ReasonID,
		ReasonText,
		PriorCoverageMonth,
		DataChangeDate  ,
		AuditLogonID  
INTO 		#TmpConsolidatedTable
FROM   	
		AppPersonCoverage 
		INNER JOIN #TempAppPersonCoverageDistinctTable ON AppPersonCoverage.PersonsCoverageID = #TempAppPersonCoverageDistinctTable.PersonsCoverageID 
		AND AppPersonCoverage.SaveOrder = #TempAppPersonCoverageDistinctTable.SaveOrder
WHERE  	
		AppPersonCoverage.EmployersID = @EmployersID 
	  	AND AppPersonCoverage.eeApprovalFlagID = 1 
  		AND AppPersonCoverage.CoverageBeginDate < @temprundate
		AND AppPersonCoverage.EmployersID = @EmployersID
 
CREATE TABLE  #ConsolidatedPerCoverageTemp (
		PersonsCoverageID int, 
		PersonsID int, 
		ProductsID int,
		OptionsID int ,
		EmployersID int ,
		eeCoverageLevelsID int,
		CoverageBeginDate datetime ,
		CoverageChangeDate datetime, 
		CoverageEndDate datetime, 
		TerminationAssignmentDate datetime, --
		ProductStartDate datetime,
		CarrierStartDate datetime,
		CarrierTerminationDate datetime,
		ProdOptCovTerminationDate datetime,
		CoverageCostChangeDate datetime,
		PsuedoSSN varchar(15),
		eeElectionTypeID int,
		eeEventID int,
		EventDate datetime,
		PCPName1 varchar(100),
		PCPName2 varchar(100),
		EstPCP1Patient int, --
		EstPCP2Patient int, --
		AssignmentDate smalldatetime, --
		PayPeriodCostPre float,
		PayPeriodCostPost float,
		GoalAmount float, 
		MonthlyCostPre float,
		MonthlyCostPost float,
		MonthlyPremium float,
		Volume float,
		EmployerKey varchar(30),
		Rate float, 
		RatePer float, --
		TaxFlag tinyint,
		BillingCode varchar(50), --
		ReasonID int, --
		ReasonText varchar(256), --
		PriorCoverageMonth int, --
		DataChangeDate  datetime ,
		AuditLogonID int,
		Credits float,
		OriginalVolume float,
		VolumeAge int)


INSERT INTO 	#ConsolidatedPerCoverageTemp  
SELECT 		pc.PersonsCoverageID, 
		pc.PersonsID, 
		pc.ProductsID,
		pc.OptionsID,
		pc.EmployersID,
		pc.eeCoverageLevelsID,
		pc.CoverageBeginDate,
		pc.CoverageChangeDate, 
		pc.CoverageEndDate, 
		pc.TerminationAssignmentDate,
		pc.ProductStartDate,
		pc.CarrierStartDate,
		pc.CarrierTerminationDate,
		pc.ProdOptCovTerminationDate,
		pc.CoverageCostChangeDate,
		pc.PseudoSSN,
		pc.eeElectionTypeID,
		pc.eeEventID,
		pc.EventDate,
		pc.PCPName1,
		pc.PCPName2,
		pc.EstPCP1Patient,
		pc.EstPCP2Patient,
		pc.AssignmentDate,
		IsNULL(pc.PayPeriodCostPre,0),
		IsNULL(pc.PayPeriodCostPost,0),
		pc.GoalAmount,
		pc.MonthlyCostPre,
		pc.MonthlyCostPost,
		pc.MonthlyPremium,
		pc.Volume,
		pc.EmployerKey,
		pc.Rate, 
		pc.RatePer,
		pc.TaxFlag,
		pc.BillingCode,
		pc.ReasonID,
		pc.ReasonText,
		pc.PriorCoverageMonth,
		pc.DataChangeDate,
		pc.AuditLogonID,
		pc.Credits,
		pc.OriginalVolume,
		pc.VolumeAge 
FROM 		PersonCoverage pc
		LEFT OUTER JOIN #TmpConsolidatedTable t ON pc.PersonsCoverageID = t.PersonsCoverageID
WHERE 		pc.EmployersID = @EmployersID 
		AND pc.CoverageChangeDate < @TempRunDate 
		AND t.PersonsCoverageID IS NULL

INSERT INTO  #ConsolidatedPerCoverageTemp 
		( PersonsCoverageID, PersonsID,
		ProductsID,
		OptionsID ,
		EmployersID ,
		eeCoverageLevelsID, 
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		TerminationAssignmentDate, 
		eeElectionTypeID ,
		eeEventID ,
		EventDate ,
		PCPName1 ,
		PCPName2 ,
		EstPCP1Patient,
		EstPCP2Patient,
		AssignmentDate, 
		PayPeriodCostPre,
		PayPeriodCostPost ,
		GoalAmount, 
		MonthlyCostPre,
		MonthlyCostPost ,
		MonthlyPremium,
		Volume ,
		EmployerKey ,
		Rate, 
		RatePer,
		TaxFlag,
		BillingCode,
		ReasonID,
		ReasonText,
		PriorCoverageMonth,
		DataChangeDate  ,
		AuditLogonID)

SELECT
		PersonsCoverageID,
		PersonsID, ProductsID ,
		OptionsID ,
		EmployersID ,
		eeCoverageLevelsID ,
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		TerminationAssignmentDate, 
		eeElectionTypeID ,
		eeEventID ,
		EventDate ,
		PCPName1 ,
		PCPName2 ,
		EstPCP1Patient,
		EstPCP2Patient,
		AssignmentDate, 
		IsNULL(PayPeriodCostPre,0) ,
		IsNULL(PayPeriodCostPost,0), 
		GoalAmount, 
		MonthlyCostPre,
		MonthlyCostPost ,
		MonthlyPremium,
		Volume ,EmployerKey ,
		Rate, 
		RatePer,
		TaxFlag,
		BillingCode,
		ReasonID,
		ReasonText,
		PriorCoverageMonth,
		DataChangeDate  ,
		AuditLogonID 
FROM 
		#TmpConsolidatedTable


Insert into @tmp(EmployeeName, SSN, DateOfBirth, HireDate, CompanyName, PersonStatus, BenefitName, ProductType, BenefitEffectiveDate, OptionName, CoverageName, CoverageAmount, PayPeriodCost, Location, ClassName)
SELECT	Persons.LastName + ', ' + Persons.FirstName AS EmployeeName,
		Persons.SSN,
		Persons.DateOfBirth,
		Persons.HireDate,
		(SELECT Employers.Name FROM Employers WHERE Employers.EmployersID = @EmployersID) AS CompanyName, 
		ES.PersonStatusName AS PersonStatus,
		Products.ProductName AS BenefitName,
		Products.eeProductTypeID AS ProductType,
		#ConsolidatedPerCoverageTemp.CoverageChangeDate AS BenefitEffectiveDate, --Jchospail 6/19/02 for ttweb #1787 
		Options.OptionName,
		OptionsCoverageLevels.CoverageName,
		(CASE	WHEN #ConsolidatedPerCoverageTemp.Volume = 0 THEN NULL
			ELSE #ConsolidatedPerCoverageTemp.Volume 
		 END ) 	

		AS CoverageAmount,
		CASE #ConsolidatedPerCoverageTemp.TaxFlag 
			WHEN '0'THEN #ConsolidatedPerCoverageTemp.PayPeriodCostPost
			WHEN '1'THEN #ConsolidatedPerCoverageTemp.PayPeriodCostPre
			WHEN '2'THEN #ConsolidatedPerCoverageTemp.PayPeriodCostPost--NA
		END AS 
		PayPeriodCost,
		EmployersLocation.Name AS Location,  --  Line inserted on 3/26/02.  Display location.
		Classes.ClassName    --  Line inserted on 3/26/02.  Display location.
FROM 		Persons 
		INNER JOIN EmployerPersonStatus ES ON Persons.eePersonStatusID = ES.eePersonStatusID -- 8/7/02
			AND ES.EmployersID = Persons.EmployersID
		INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID  --  Line inserted on 3/26/02.  
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID --  Line inserted on 3/26/02.  
		INNER JOIN #ConsolidatedPerCoverageTemp
		INNER JOIN Products ON #ConsolidatedPerCoverageTemp.ProductsID = Products.ProductsID INNER JOIN Options ON Options.OptionsID = #ConsolidatedPerCoverageTemp.OptionsID
		LEFT JOIN OptionsCoverageLevels ON OptionsCoverageLevels.eeCoverageLevelsID = #ConsolidatedPerCoverageTemp.eeCoverageLevelsID
		AND OptionsCoverageLevels.OptionsID = Options.OptionsID 
		ON Persons.PersonsID = #ConsolidatedPerCoverageTemp.PersonsID
WHERE 	
		Persons.EmployersLocationID IN (SELECT EmpLocationAdmin.EmployersLocationID FROM EmpLocationAdmin WHERE EmpLocationAdmin.AdministrationID = @AdministrationID)
		AND (#ConsolidatedPerCoverageTemp.CoverageEndDate IS NULL OR #ConsolidatedPerCoverageTemp.CoverageEndDate >= @RunDate) --jchospail 8/2/2002
		AND Persons.EmployersID = @EmployersID
ORDER BY 
		EmployeeName, 
		Products.ProductOrder

DROP TABLE #TmpConsolidatedTable
DROP TABLE #ConsolidatedPerCoverageTemp
DROP TABLE #TempAppPersonCoverageDistinctTable


If (select count(*) from @tmp) = 0
	Select 	''[EmployeeName], ''[SSN], ''[DateOfBirth], ''[HireDate], 'No Records Found'[CompanyName], ''[PersonStatus], ''[BenefitName], ''[ProductType], ''[BenefitEffectiveDate], ''[OptionName], ''[CoverageName], ''[CoverageAmount], ''[PayPeriodCost], ''[Location], ''[ClassName]
else
	select * from @tmp

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
