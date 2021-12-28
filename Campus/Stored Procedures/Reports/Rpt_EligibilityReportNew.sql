
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/**************************************************************************************************
FOR:		QLE Report
CAMPUS VERSION:	3.1 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	List any Life Events initiated by employee or census file		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/17/2002	Jchospail	version 4.5; Incorporate logic for selecting records from personcoverage 
				and apppersoncoverage similar to Employee Benefits Enrollment report.
3/29/2003	sdarisipudi	Modified for Ver5.0 and converted to Standard Report.
8/19/2003	sdarisipudi	Added eeProductTypeID field to Temp table for #4825
05/13/2004	alamontagne	Add support for more multi-level information in coverage description
9/3/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/


CREATE PROCEDURE stage.Rpt_EligibilityReportNew 
(@rundate  smalldatetime, @EmployersID int, @ProductsID int, @AdminID int, @GroupID int)

AS

--Begin Test Data
--DECLARE @rundate  smalldatetime, @EmployersID int, @ProductsID int, @AdminID int, @GroupID int
--SELECT @rundate  = getdate(), @EmployersID = 1, @ProductsID = 1, @AdminID = 3, @GroupID = 1
--End Test Data

DECLARE 	@TempRundate Smalldatetime

SET NOCOUNT ON

SET 		@TempRunDate = DateAdd(d, 1, @Rundate)

Declare @Tmp TABLE 
		(EmployersiD int, 
		EmployerName varchar(150), 
		CoverageBeginDate smalldatetime, 
		ProductsID int,
		CoverageEnddate smallDatetime, 
		CoverageChangeDate smalldatetime , 
		ProductName varchar(150), 
		CoverageName varchar(150),
		FirstName varchar(150), 
		LastName varchar(150), 
		SSN varchar(11), 
		ClassID int, HireDate smalldatetime,
		OptionName varchar(255), 
		ClassName varchar(150), 
		OptionsID int ,
		PersonsID int,
		Volume float(8), 
		PayPeriodCost float(8),
		eeProductTypeID int,
		PersonsCoverageID int)

CREATE TABLE #TempAppPersonCoverageDistinctTable 
		(PersonsCoverageID int, 
		SaveOrder int)
 
INSERT INTO 	#TempAppPersonCoverageDistinctTable
SELECT  	AppPersonCoverage.PersonsCoverageID, 
  		MAX(AppPersonCoverage.SaveOrder)
FROM   	
		AppPersonCoverage
WHERE   	
		AppPersonCoverage.eeApprovalFlagID = 1
		AND AppPersonCoverage.CoverageChangeDate < @temprundate
		AND SaveOrder IS NOT NULL
		AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail on 7/24/2002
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
		AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail on 7/24/2002
GROUP BY  		
		AppPersonCoverage.PersonsCoverageID,AppPersonCoverage.SaveOrder

/*
SELECT	AppPersonCoverage.* 
INTO 		#TmpConsolidatedTable
FROM   	
		AppPersonCoverage 
		INNER JOIN #TempAppPersonCoverageDistinctTable ON AppPersonCoverage.PersonsCoverageID = #TempAppPersonCoverageDistinctTable.PersonsCoverageID 
		AND AppPersonCoverage.SaveOrder = #TempAppPersonCoverageDistinctTable.SaveOrder
WHERE  	
		AppPersonCoverage.EmployersID = @EmployersID 
	  	AND AppPersonCoverage.eeApprovalFlagID = 1 
  		AND AppPersonCoverage.CoverageChangeDate < @temprundate
*/
--Select * into #PerCov1 from PersonCoverage where 0 = 1 -- jchospail commented on 5/28/2002
CREATE TABLE #PerCov1 (
		PersonsCoverageID int, 
		PersonsID int, 
		ProductsID int ,
		OptionsID int ,
		EmployersID int,
		eeCoverageLevelsID int,
		CoverageBeginDate datetime,
		CoverageChangeDate datetime,
		CoverageEndDate datetime,
		TerminationAssignmentDate datetime,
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
		EstPCP1Patient int,
		EstPCP2Patient int, 
		AssignmentDate datetime,
		PayPeriodCostPre float ,
		PayPeriodCostPost float ,
		GoalAmount float,
		MonthlyCostPre float,
		MonthlyCostPost float,
		MonthlyPremium float,
		Volume float,
		EmployerKey varchar(30),
		Rate float, 
		RatePer float,
		TaxFlag tinyint,
		BillingCode varchar(50),
		ReasonID int,
		ReasonText varchar(256),
		PriorCoverageMonth int, 
		DataChangeDate datetime ,
		AuditLogonID int,
		Credits float,
		OriginalVolume float,
		VolumeAge int
		)

--DELETE 	FROM #PerCov1

INSERT 	INTO #PerCov1  
SELECT	 	PersonsCoverageID , 
		PersonsID , 
		ProductsID  ,
		OptionsID  ,
		EmployersID ,
		eeCoverageLevelsID ,
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		TerminationAssignmentDate ,
		ProductStartDate ,
		CarrierStartDate ,
		CarrierTerminationDate ,
		ProdOptCovTerminationDate ,
		CoverageCostChangeDate ,
		PseudoSSN ,
		eeElectionTypeID ,
		eeEventID ,
		EventDate ,
		PCPName1 ,
		PCPName2 ,
		EstPCP1Patient ,
		EstPCP2Patient , 
		AssignmentDate ,
		PayPeriodCostPre  ,
		PayPeriodCostPost  ,
		GoalAmount ,
		MonthlyCostPre ,
		MonthlyCostPost ,
		MonthlyPremium ,
		Volume ,
		EmployerKey ,
		Rate , 
		RatePer ,
		TaxFlag ,
		BillingCode ,
		ReasonID ,
		ReasonText ,
		PriorCoverageMonth , 
		DataChangeDate  ,
		AuditLogonID ,
		Credits ,
		OriginalVolume ,
		VolumeAge 
FROM		
		PersonCoverage 
WHERE	
		employersID = @EmployersID 
		AND ProductsID = @ProductsID 
		AND CoverageChangeDate <@temprundate 
		--and (CoverageEndDate is null or CoverageEndDate > @Rundate)
		AND (CoverageEndDate is null or CoverageEndDate >= @Rundate)
		and personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 

SELECT	 A.* 
INTO #TmpConsolidated1 
FROM	 	
		AppPersonCoverage A, #TempAppPersonCoverageDistinctTable T 
WHERE	
		A.EmployersID =  @EmployersID 
		and A.ProductsID = @ProductsID and A.eeApprovalFlagID = 1 
		and A.CoverageChangeDate <@temprundate 
		--and (CoverageEndDate is null or CoverageEndDate > @Rundate) 
		and (A.CoverageEndDate is null or A.CoverageEndDate >= @Rundate)
		and A.PersonsCoverageID = T.PersonsCoverageID
		and A.SaveOrder = T.SaveOrder			 
		and A.personsid in (select personsid from persons where employerslocationID in ( select employerslocationid 	from EmpLocationAdmin where administrationID = @AdminID)) 

--Select * from #TmpConsolidated order By PersonsCoverageID 
DELETE 	
FROM 		#PerCov1 
WHERE 	PersonsCoverageID in (Select PersonsCoverageID from #TmpConsolidated1) 

INSERT INTO	#PerCov1
		( PersonsCoverageID, 
		PersonsID, 
		ProductsID ,
		OptionsID ,
		EmployersID ,
		eeCoverageLevelsID ,
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		eeElectionTypeID ,
		eeEventID ,
		EventDate,
		PCPName1 ,
		PCPName2,
		PayPeriodCostPre ,
		PayPeriodCostPost ,
		MonthlyCostPre ,
		MonthlyCostPost ,
		MonthlyPremium ,
		Volume ,
		EmployerKey ,
		TaxFlag, 
		Rate, 
		DataChangeDate  ,
		AuditLogonID)	
SELECT  
		PersonsCoverageID, 
		PersonsID, 
		ProductsID ,
		OptionsID ,
		EmployersID ,
		eeCoverageLevelsID ,
		CoverageBeginDate ,
		CoverageChangeDate ,
		CoverageEndDate ,
		eeElectionTypeID ,
		eeEventID ,
		EventDate	,
		PCPName1 ,
		PCPName2	,
		PayPeriodCostPre ,
		PayPeriodCostPost ,
		MonthlyCostPre ,
		MonthlyCostPost ,
		MonthlyPremium ,
		Volume ,
		EmployerKey ,
		TaxFlag,
		Rate, 
		DataChangeDate  ,
		AuditLogonID 

FROM		#TmpConsolidated1

INSERT INTO 	@Tmp 
SELECT	
		#PerCov1.EmployersID, 
	  	Employers.Name, 
	 	#PerCov1. CoverageBeginDate, 
	 	#PerCov1.ProductsID, 
	 	#PerCov1.CoverageEndDate, 
	 	#PerCov1.CoverageChangeDate,
	 	Products.ProductName, 
	 	OptionsCoverageLevels.CoverageName, 
	 	Persons.FirstName,  
 	 	Persons.LastName, 
	 	Persons.SSN, 
	 	Persons.eeClassID, 
    	 	Persons.HireDate, 
	 	Options.OptionName, 
	 	Classes.ClassName, 
	 	#PerCov1.OptionsID, 
	 	#PerCov1.PersonsID, 
	 	#PerCov1.Volume, 
		-- #PerCov1.PayPeriodCostPre,
		--#PerCov1.PayPeriodCostPost
		CASE #PerCov1.TaxFlag WHEN '0' THEN #PerCov1.PayPeriodCostPost
				 WHEN '1' THEN #PerCov1.PayPeriodCostPre
				WHEN '2' THEN #PerCov1.PayPeriodCostPost
		END AS PayPeriodCost,
		Products.eeProductTypeID,
		#PerCov1.PersonsCoverageID
FROM 	
		OptionsCoverageLevels RIGHT OUTER JOIN  Persons 
		INNER JOIN  Classes ON  Persons.eeClassID = Classes.eeClassID 
		INNER JOIN   Products INNER JOIN  Options INNER JOIN  Employers INNER JOIN  #PerCov1 ON 
    		Employers.EmployersID = #PerCov1.EmployersID ON 
		
    		Options.OptionsID = #PerCov1.OptionsID AND 
    		Options.EmployersID = #PerCov1.EmployersID AND
     		Options.ProductsID = #PerCov1.ProductsID ON 
    		Products.ProductsID = #PerCov1.ProductsID AND
     		Products.EmployersID = #PerCov1.EmployersID
     		ON Classes.EmployersID = Employers.EmployersID AND 
    		Persons.PersonsID = #PerCov1.PersonsID ON 
    		OptionsCoverageLevels.OptionsID = #PerCov1.OptionsID
     		AND OptionsCoverageLevels.eeCoverageLevelsID = #PerCov1.eeCoverageLevelsID
     		AND OptionsCoverageLevels.EmployersID = #PerCov1.EmployersID

DECLARE @FutEff int
DECLARE @ERID int
DECLARE @PerID int
DECLARE @PerCovID int
DECLARE @ProdID int
DECLARE @OptID int
DECLARE @OptLevelID int
DECLARE @LevelName varchar(100)
DECLARE @LevelFlag int
DECLARE @CovDesc varchar(200)

-- Find all coverage records for multi-level benefits
DECLARE curMLBenefits CURSOR FAST_FORWARD FOR
SELECT 0 AS FutureEffective, EmployersID, PersonsID, PersonsCoverageID, ProductsID, OptionsID
FROM @Tmp
WHERE PersonsCoverageID IN (SELECT DISTINCT PersonsCoverageID FROM PersonsLevelCoverage)
UNION
SELECT 1 AS FutureEffective, EmployersID, PersonsID, PersonsCoverageID, ProductsID, OptionsID
FROM @Tmp
WHERE PersonsCoverageID IN (SELECT DISTINCT PersonsCoverageID FROM AppPersonsLevelCoverage)
ORDER BY EmployersID, PersonsID, PersonsCoverageID

OPEN curMLBenefits
SET @CovDesc = ''
FETCH NEXT FROM curMLBenefits 
INTO @FutEff, @ERID, @PerID, @PerCovID, @ProdID, @OptID 
WHILE @@FETCH_STATUS = 0
BEGIN

-- For each multi-level benefit build a description based on text from all but volume level
   IF @FutEff = 0
   BEGIN
      DECLARE curOptLevels CURSOR FAST_FORWARD FOR 
      SELECT DISTINCT O.LevelName, O.LevelFlag
      FROM OptionsLevels O INNER JOIN PersonsLevelCoverage P
      ON P.OptionsLevelsID = O.OptionsLevelsID
      AND P.LevelFlag = O.LevelFlag
      WHERE O.EmployersID = @ERID 
      AND O.ProductsID = @ProdID
      AND O.OptionsID = @OptID
      AND O.VolumeFlag = 0
      AND P.PersonsCoverageID = @PerCovID
      ORDER BY O.LevelFlag   
   END
   ELSE
   BEGIN
      DECLARE curOptLevels CURSOR FAST_FORWARD FOR 
      SELECT DISTINCT O.LevelName, O.LevelFlag
      FROM OptionsLevels O INNER JOIN AppPersonsLevelCoverage P
      ON P.OptionsLevelsID = O.OptionsLevelsID
      AND P.LevelFlag = O.LevelFlag
      WHERE O.EmployersID = @ERID 
      AND O.ProductsID = @ProdID
      AND O.OptionsID = @OptID
      AND O.VolumeFlag = 0
      AND P.PersonsCoverageID = @PerCovID
      ORDER BY O.LevelFlag 
   END
   OPEN curOptLevels
   FETCH NEXT FROM curOptLevels INTO @LevelName, @LevelFlag
   WHILE @@FETCH_STATUS = 0
   BEGIN
      SET @CovDesc = @CovDesc + @LevelName + '/'
      FETCH NEXT FROM curOptLevels INTO @LevelName, @LevelFlag      
   END
   IF LEN(@CovDesc) > 0
      SET @CovDesc = SUBSTRING(@CovDesc, 1, LEN(@CovDesc) - 1)
   CLOSE curOptLevels
   DEALLOCATE curOptLevels
-- update coverage description in temp table with multi-level information
  
	Update t
		set t.CoverageName = @CovDesc
	From @Tmp t
	WHERE t.EmployersID = @ERID
	   AND t.PersonsID = @PerID
	   AND t.PersonsCoverageID = @PerCovID

   SET @CovDesc = ''
   FETCH NEXT FROM curMLBenefits 
   INTO @FutEff, @ERID, @PerID, @PerCovID, @ProdID, @OptID 
END
CLOSE curMLBenefits
DEALLOCATE curMLBenefits
   

If (select count(*) from @Tmp) = 0
	SELECT
		''[EmployersID], 'No Records Found'[EmployerName], ''[CoverageChangeDate], ''[ProductsID], ''[CoverageEnddate], ''[ProductName], ''[CoverageName], ''[FirstName], ''[LastName], ''[SSN], ''[ClassID], ''[ClassName], ''[HireDate], ''[OptionsID], ''[OptionName ], ''[Volume], ''[PayPeriodCost], ''[eeProductTypeID]
else
	SELECT 	
		EmployersiD,
	 	EmployerName, 
 		--CoverageBeginDate, 
	 	CoverageChangeDate,
	 	ProductsID, 
	 	CoverageEnddate, 
	 	ProductName, 
	 	CoverageName,
	 	FirstName, 
	 	LastName, 
	 	SSN, 
	 	ClassID, 
	 	ClassName,  
	 	HireDate, 
	 	OptionsID, 
	 	OptionName  ,
	 	Volume , 
	 	PayPeriodCost,
		eeProductTypeID
	FROM 		@Tmp 
	ORDER BY	SSN


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
