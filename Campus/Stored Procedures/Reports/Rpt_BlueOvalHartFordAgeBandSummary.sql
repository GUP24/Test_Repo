if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_BlueOvalHartFordAgeBandSummary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BlueOvalHartFordAgeBandSummary]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO




/**************************************************************************************************
FOR:		Rpt_BlueOvalHartFordAgeBandSummary
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[7/26/02] 
AUTHOR: 	[Jchospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/4/2002	Jchospail	Remove Age Band for Voluntray Life/Vol AD&D and Dep Life/Dep AD&D -- ttweb 2687
10/18/2002	Jchospail	Modified as per spec version Ver 1.7
10/24/2002	Jchospail	Modified to include future effective records as per ttweb #2863
11/13/2002	Jchospail	TTWEB #3068
04/23/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_BlueOvalHartFordAgeBandSummary 
(@RunDate DateTime , @AdminID int,@EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

DECLARE 	@PersonsCoverageID int, 
		@ProductsID int, 
		@OptionsID int, 
		@EventDate DateTime, 
		@CoverageChangeDate DateTime,  
		@PersonsID int, 
		@AgeFieldID int, 
		@ProductPlanStartDate DateTime, 
		@CostAgeReduceRuleID int,
		@Age int,
		@AgeRange varchar(150),
		@BaseDate DateTime
		
SET NOCOUNT ON

CREATE TABLE #TEMPCOVERAGE 
		(
		EmployerName varchar(50) , 
		PersonsCoverageID int  , 
		ProductsID int  , 
		ProductName varchar(50), 
		OptionsID int ,
		eeCoverageLevelsID int , 
		CoverageChangeDate smalldatetime , 
		CoverageEndDate smalldatetime , 
		MonthlyPremium float, 
		Volume float , 
		AgeFieldID int , 
		PersonsID int not null , 
		ProductPlanStartDate smalldatetime , 
		Age int , 
		AgeRange varchar(100),
		EventDate DateTime,
		Location varchar(50))

CREATE TABLE #TmpConsolidated
		(		
		PersonsID int,
		PersonsCoverageID int,
		ProductsID int,
		OptionsID int,
		eeCoverageLevelsID int	,
		MonthlyPremium float,
		MonthlyCostPre float,
		MonthlyCostPost float,
		Volume float,
		TaxFlag int,
		CoverageChangeDate DateTime,
		CoverageEndDate DateTime,
		EventDate DateTime	
		)

SELECT	 *
INTO 		#TEMP
FROM 		AppPersonCoverage	AP
WHERE	AP.SaveOrder = (SELECT MAX(SaveOrder) 
				FROM 	AppPersonCoverage 
				WHERE PersonsCoverageID = AP.PersonsCoverageID 
				AND AP.CoverageChangeDate <= @RunDate 
				AND eeapprovalflagid = 1
				AND EmployersID = @EmployersID
				)
		AND AP.EmployersID =  @EmployersID

IF (DATEDIFF(DD,@RunDate,GetDate()) = 0 OR DATEDIFF(DD,@RunDate,GetDate()) > 0 )  -- If run date is less than or equal to  the current date select active records

	BEGIN

		INSERT INTO 	#TEMPCOVERAGE
		SELECT	Employers.Name,
				PC.PersonsCoverageID,
				Products.ProductsID, 
				Products.ProductName , 
				Options.OptionsID ,
				PC.eeCoverageLevelsID , 
				PC.CoverageChangeDate  , 
				PC.CoverageEndDate , 
				PC.MonthlyPremium  , 
				PC.Volume , 
				Products.BaseDateForCostAgeCalculationID , 
				P.PersonsID , 
				Products.ProductPlanStartDate , 
				NULL , 
				NULL,
				EventDate,
				EL.Name
		FROM
				Persons P
				INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmployersLocation EL ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID	
				LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID	
				AND OC.OptionsID = Options.OptionsID
		WHERE
				EA.AdministrationID = @AdminID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND P.EmployersID = @EmployersID
				--AND Products.EmployerKey in ('14','13','5','6') -- Vol Life, Basic Life AD&D , LTD, STD
				AND Products.EmployerKey in ('14','5','6') -- Vol Life, LTD, STD -- 10/18/2002
				AND Options.OptOutFlag <> 1

	END		
ELSE -- select active +  future effective records

	BEGIN
		INSERT INTO #TmpConsolidated 
		SELECT 	
				PersonsID ,
				PersonsCoverageID ,
				PC.ProductsID,
				PC.OptionsID ,
				PC.eeCoverageLevelsID ,
				MonthlyPremium,
				MonthlyCostPre ,
				MonthlyCostPost,
				Volume ,
				TaxFlag ,
				CoverageChangeDate,
				CoverageEndDate,
				EventDate
		FROM		
				PersonCoverage PC
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = Options.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 
				PC.EmployersID = @EmployersID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
						
		DELETE FROM #TmpConsolidated
		WHERE PersonsCoverageID IN (SELECT PersonsCoverageID FROM #TEMP)

		INSERT INTO #TmpConsolidated 
		SELECT 	
				PersonsID ,
				PersonsCoverageID ,
				PC.ProductsID,
				PC.OptionsID ,
				PC.eeCoverageLevelsID ,
				MonthlyPremium,
				MonthlyCostPre ,
				MonthlyCostPost,
				Volume ,
				TaxFlag ,
				CoverageChangeDate,
				CoverageEndDate,
				EventDate
		FROM		
				#TEMP  PC
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = Options.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 
				PC.EmployersID = @EmployersID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND PC.eeApprovalFlagID =1
	
	
		INSERT INTO 	#TEMPCOVERAGE
		SELECT				
				Employers.Name,
				PC.PersonsCoverageID,
				Products.ProductsID, 
				Products.ProductName , 
				Options.OptionsID ,
				PC.eeCoverageLevelsID , 
				PC.CoverageChangeDate  , 
				PC.CoverageEndDate , 
				PC.MonthlyPremium  , 
				PC.Volume , 
				Products.BaseDateForCostAgeCalculationID , 
				P.PersonsID , 
				Products.ProductPlanStartDate , 
				NULL , 
				NULL,
				EventDate,
				EL.Name
		FROM
				Persons P
				INNER JOIN #TmpConsolidated PC ON P.PersonsID = PC.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmployersLocation EL ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID	
				LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID	
				AND OC.OptionsID = Options.OptionsID
		WHERE	
				EA.AdministrationID = @AdminID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND P.EmployersID = @EmployersID
				--AND Products.EmployerKey in ('14','13','5','6') -- Vol Life, Basic Life AD&D , LTD, STD
				AND Products.EmployerKey in ('14','5','6') -- Vol Life, LTD, STD -- 10/18/2002
				AND Options.OptOutFlag <> 1

	END

	
DECLARE  COVERAGE_CUR CURSOR FOR

SELECT 	PersonsCoverageID, 
		ProductsID, 
		OptionsID , 
		EventDate, 
		CoverageChangeDate,  
		PersonsID , 
		AgeFieldID, 
		ProductPlanStartDate, 
		AgeFieldID  
FROM		#TEMPCOVERAGE 
--WHERE	AgeFieldID IS NOT NULL

OPEN COVERAGE_CUR

FETCH NEXT FROM COVERAGE_CUR
INTO 		@PersonsCoverageID, 
		@ProductsID, 
		@OptionsID , 
		@EventDate, 
		@CoverageChangeDate,  
		@PersonsID , 
		@AgeFieldID, 
		@ProductPlanStartDate, 
		@CostAgeReduceRuleID

WHILE @@fetch_status = 0
		BEGIN		
			SET 	@Age = 0
			SET       @AgeRange = 0
		
			EXEC 	Stp_GetAgeDateByID @EmployersID , @PersonsID , @ProductsID , @OptionsID , @EventDate , @CoverageChangeDate , @AgeFieldID, @BaseDate Output 
			EXEC 	Stp_CalculateAge @BaseDate,@ProductPlanStartDate,@Age Output
						

			IF @Age < 55 
	
			BEGIN				
				UPDATE 	 #TEMPCOVERAGE 
				SET		 Age = @Age,
				 AgeRange =  	CASE WHEN @Age <25 THEN '<25'
						ELSE CASE WHEN @Age BETWEEN 25 AND 29 THEN '25-29'
						ELSE CASE WHEN @Age BETWEEN 30 AND 34 THEN '30-34'
						ELSE CASE WHEN @Age BETWEEN 35 AND 39 THEN '35-39'
						ELSE CASE WHEN @Age BETWEEN 40 AND 44 THEN '40-44'
						ELSE CASE WHEN @Age BETWEEN 45 AND 49 THEN '45-49'	
						ELSE CASE WHEN @Age BETWEEN 50 AND 54 THEN '50-54'
						END END END END END END END

				WHERE 	PersonsCoverageID = @PersonsCoverageID
			END
		
			ELSE
		
			BEGIN

				UPDATE	 #TEMPCOVERAGE 
				SET		 Age = @Age,	
				AgeRange = 
				CASE WHEN @Age BETWEEN 55 AND 59 THEN '55-59'
				ELSE CASE WHEN @Age BETWEEN 60 AND 64 THEN '60-64'
				ELSE CASE WHEN @Age BETWEEN 65 AND 69 THEN '65-69'
				ELSE CASE WHEN @Age BETWEEN 70 AND 74 THEN '70-74'
				ELSE CASE WHEN @Age > 74 THEN '75+'

				END END END END END

			WHERE 	PersonsCoverageID = @PersonsCoverageID

		END

FETCH NEXT FROM COVERAGE_CUR
INTO 		@PersonsCoverageID, 
		@ProductsID, 
		@OptionsID , 
		@EventDate, 
		@CoverageChangeDate,  
		@PersonsID , 
		@AgeFieldID, 
		@ProductPlanStartDate, 
		@CostAgeReduceRuleID
END

UPDATE	 #TEMPCOVERAGE 
SET 		AgeRange = 'All Range'
WHERE	AgeRange IS NULL


IF (DATEDIFF(DD,@RunDate,GetDate()) = 0 OR DATEDIFF(DD,@RunDate,GetDate()) > 0 )  -- If run date is less than or equal to  the current date select active records

	BEGIN

		INSERT INTO 	#TEMPCOVERAGE
		SELECT				
				Employers.Name,
				PC.PersonsCoverageID,
				Products.ProductsID, 
				Products.ProductName , 
				Options.OptionsID ,
				PC.eeCoverageLevelsID , 
				PC.CoverageChangeDate  , 
				PC.CoverageEndDate , 
				PC.MonthlyPremium  , 
				PC.Volume , 
				Products.BaseDateForCostAgeCalculationID , 
				P.PersonsID , 
				Products.ProductPlanStartDate , 
				NULL , 
				NULL,
				EventDate,
				EL.Name
		FROM
				Persons P
				INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmployersLocation EL ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID	
				LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID	
				AND OC.OptionsID = Options.OptionsID
		WHERE
				EA.AdministrationID = @AdminID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND P.EmployersID = @EmployersID
				--AND Products.EmployerKey in ('8','18','11') -- Vol Life AD&D and Dep Life/Dep AD&D
				AND Products.EmployerKey in ('8','18','11','13') -- Vol Life AD&D, Basic Life AD&D and Dep Life/Dep AD&D -- 10/18/2002
				AND Options.OptOutFlag <> 1
	
		SET NOCOUNT ON


		SELECT 	Location,
				ProductName,
				COUNT(PersonsCoverageID) AS Num,
				SUM(ISNULL(Volume,0)) AS [Total Volume],
				AgeRange,
				SUM(ISNULL(MonthlyPremium,0)) AS [Total Premium]
		FROM 		
				#TEMPCOVERAGE
		GROUP BY
				Location,
				ProductName,
				AgeRange		
		ORDER BY
				Location,
				ProductName,
				AgeRange		

	END

ELSE
	BEGIN
		DELETE FROM #TmpConsolidated -- 11/13/2002 Refresh the table as it will have some coverages for Non Age Products 

		INSERT INTO #TmpConsolidated 
		SELECT 	
				PersonsID ,
				PersonsCoverageID ,
				PC.ProductsID,
				PC.OptionsID ,
				PC.eeCoverageLevelsID ,
				MonthlyPremium,
				MonthlyCostPre ,
				MonthlyCostPost,
				Volume ,
				TaxFlag ,
				CoverageChangeDate,
				CoverageEndDate,
				EventDate
		FROM		
				PersonCoverage PC
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = Options.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 
				PC.EmployersID = @EmployersID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
						
		DELETE FROM #TmpConsolidated
		WHERE PersonsCoverageID IN (SELECT PersonsCoverageID FROM #TEMP)

		INSERT INTO #TmpConsolidated 
		SELECT 	
				PersonsID ,
				PersonsCoverageID ,
				PC.ProductsID,
				PC.OptionsID ,
				PC.eeCoverageLevelsID ,
				MonthlyPremium,
				MonthlyCostPre ,
				MonthlyCostPost,
				Volume ,	
				TaxFlag ,
				CoverageChangeDate,
				CoverageEndDate,
				EventDate
		FROM		
				#TEMP  PC
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = Options.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 	
				PC.EmployersID = @EmployersID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND PC.eeApprovalFlagID =1
	
	
		INSERT INTO 	#TEMPCOVERAGE
		SELECT				
				Employers.Name,
				PC.PersonsCoverageID,
				Products.ProductsID, 
				Products.ProductName , 
				Options.OptionsID ,
				PC.eeCoverageLevelsID , 
				PC.CoverageChangeDate  , 
				PC.CoverageEndDate , 
				PC.MonthlyPremium  , 
				PC.Volume , 
				Products.BaseDateForCostAgeCalculationID , 
				P.PersonsID , 
				Products.ProductPlanStartDate , 
				NULL , 
				NULL,
				EventDate,
				EL.Name
		FROM
				Persons P
				INNER JOIN #TmpConsolidated PC ON P.PersonsID = PC.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN EmployersLocation EL ON EA.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
				INNER JOIN Products ON Products.ProductsID = PC.ProductsID
				INNER JOIN Options ON Options.OptionsID = PC.OptionsID	
				LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID	
				AND OC.OptionsID = Options.OptionsID
		WHERE
				EA.AdministrationID = @AdminID
				AND (DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
				AND (DATEDIFF(DD,PC.CoverageEndDate, @RunDate)  = 0 OR DATEDIFF(DD, @RunDate,PC.CoverageEndDate) >0 OR PC.CoverageEndDate IS NULL) 
				AND P.EmployersID = @EmployersID
				--AND Products.EmployerKey in ('8','18','11') -- Vol Life AD&D and Dep Life/Dep AD&D
				AND Products.EmployerKey in ('8','18','11','13') -- Vol Life AD&D, Basic Life AD&D and Dep Life/Dep AD&D -- 10/18/2002
				AND Options.OptOutFlag <> 1

		SET NOCOUNT ON
	
		SELECT 	Location,
				ProductName,
				COUNT(PersonsCoverageID) AS Num,
				SUM(ISNULL(Volume,0)) AS [Total Volume],
				AgeRange,
				SUM(ISNULL(MonthlyPremium,0)) AS [Total Premium]
		FROM 		
				#TEMPCOVERAGE
		GROUP BY
				Location,
				ProductName,
				AgeRange		
		ORDER BY
				Location,
				ProductName,
				AgeRange		
	END

DROP TABLE 	#TEMPCOVERAGE
DROP TABLE 	#TEMP
DROP TABLE 	#TmpConsolidated	

CLOSE COVERAGE_CUR
DEALLOCATE COVERAGE_CUR

























































GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalHartFordAgeBandSummary]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalHartFordAgeBandSummary]  TO [Campus_Reports]
GO

