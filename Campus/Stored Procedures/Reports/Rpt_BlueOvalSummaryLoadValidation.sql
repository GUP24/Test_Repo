if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_BlueOvalSummaryLoadValidation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BlueOvalSummaryLoadValidation]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_BlueOvalSummaryLoadValidation
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[7/26/02] 
AUTHOR: 	[Jchospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/28/2002	Jchospail	Coverage Levels should be ordered according to level order in eeCoverageLevels table. ttweb #2381
4/23/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_BlueOvalSummaryLoadValidation 
(@RunDate DateTime, @LocationID int, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS


SET NOCOUNT ON


IF (DATEDIFF(DD,@RunDate,GetDate()) = 0 OR DATEDIFF(DD,@RunDate,GetDate()) > 0 )  -- If run date is less than or equal to  the current date select active records
BEGIN

	SELECT 
		EL.Name AS Location,
		Products.ProductName AS Product,
		Options.OptionName AS [Option],
		OptionsCoverageLevels.CoverageName  AS [Coverage Level],
		COUNT(PC.PersonsCoverageID) AS NumberEnrolled,
		CASE Products.eeProductTypeID -- show volume only for volume based products
			WHEN	'3' 	THEN	SUM(ISNULL(PC.Volume,0)) 
			WHEN	'4' 	THEN	SUM(ISNULL(PC.Volume,0))
			ELSE NULL
		END
			 AS Volume,
		SUM(ISNULL(CASE PC.TaxFlag WHEN '1'THEN PC.PayPeriodCostPre ELSE PC.PayPeriodCostPost END,0)) AS [Payroll Deduction Amount],
		eeCoverageLevelOrder
	FROM
		Personcoverage PC
		INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT JOIN eeCoverageLevels ON eeCoverageLevels.eeCoverageLevelsID = PC.eeCoverageLevelsID
	WHERE 
		EmpLocationAdmin.AdministrationID = @AdminID
		AND EL.EmployersLocationID = @LocationID
		AND PC.CoverageChangeDate <= @RunDate
		AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	GROUP BY
		EL.Name,
		Products.ProductName,
		Products.eeProductTypeID,
		Options.Optionname,
		eeCoverageLevelOrder,
		OptionsCoverageLevels.CoverageName
		
	ORDER BY
		EL.Name,
		Products.ProductName,
		Options.Optionname,
		eeCoverageLevelOrder,
		OptionsCoverageLevels.CoverageName

END
ELSE -- future effective records + active records
BEGIN

	CREATE TABLE #TmpConsolidated
		(
		PersonsID int,
		PersonsCoverageID int,
		ProductsID int,
		OptionsID int,
		eeCoverageLevelsID int,
		MonthlyPremium float,
		PayPeriodCostPre float,
		PayPeriodCostPost float,
		Volume float,
		TaxFlag int,
		CoverageChangeDate DateTime,
		CoverageEndDate DateTime	
		)

	SELECT	 *
	INTO 	#TEMP
	FROM 	AppPersonCoverage	AP
	WHERE	AP.SaveOrder = (SELECT MAX(SaveOrder) 
				FROM 	AppPersonCoverage 
				WHERE PersonsCoverageID = AP.PersonsCoverageID 
				AND AP.CoverageChangeDate <= @RunDate 
				AND eeapprovalflagid = 1
				AND EmployersID = @EmployersID
				)
		AND AP.EmployersID =  @EmployersID
		

		INSERT INTO #TmpConsolidated 
		SELECT 	
			PersonsID ,
			PersonsCoverageID ,
			PC.ProductsID,
			PC.OptionsID ,
			PC.eeCoverageLevelsID ,
			MonthlyPremium,
			PayPeriodCostPre ,
			PayPeriodCostPost,
			Volume,
			TaxFlag,
			CoverageChangeDate ,
			CoverageEndDate

		FROM		
			PersonCoverage PC
			INNER JOIN Products ON Products.ProductsID = PC.ProductsID
			INNER JOIN Options ON Options.OptionsID = PC.OptionsID
			LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
				AND OC.OptionsID = Options.OptionsID	
			LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 
			PC.EmployersID = @EmployersID
			AND(DATEDIFF(DD,PC.CoverageChangeDate, @RunDate)  = 0 OR DATEDIFF(DD, PC.CoverageChangeDate,@RunDate) > 0 )  -- 9/11/2002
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
			PayPeriodCostPre ,
			PayPeriodCostPost,
			Volume,
			TaxFlag ,
			CoverageChangeDate ,
			CoverageEndDate 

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
		

	SELECT 
		EL.Name AS Location,
		Products.ProductName AS Product,
		Options.OptionName AS [Option],
		OptionsCoverageLevels.CoverageName  AS [Coverage Level],
		COUNT(PC.PersonsCoverageID) AS NumberEnrolled,
		CASE Products.eeProductTypeID -- show volume only for volume based products
			WHEN	'3' 	THEN	SUM(ISNULL(PC.Volume,0)) 
			WHEN	'4' 	THEN	SUM(ISNULL(PC.Volume,0))
			ELSE NULL
		END
			 AS Volume,
		SUM(ISNULL(CASE PC.TaxFlag WHEN '1'THEN PC.PayPeriodCostPre ELSE PC.PayPeriodCostPost END,0)) AS [Payroll Deduction Amount],
		eeCoverageLevelOrder
	FROM
		#TmpConsolidated PC
		INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT JOIN OptionsCoverageLevels ON PC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PC.OptionsID = OptionsCoverageLevels.OptionsID
		LEFT JOIN eeCoverageLevels ON eeCoverageLevels.eeCoverageLevelsID = PC.eeCoverageLevelsID
	WHERE 
		EmpLocationAdmin.AdministrationID = @AdminID
		AND EL.EmployersLocationID = @LocationID
		AND PC.CoverageChangeDate <= @RunDate
		AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
	GROUP BY
		EL.Name,
		Products.ProductName,
		Products.eeProductTypeID,
		Options.Optionname,
		eeCoverageLevelOrder,
		OptionsCoverageLevels.CoverageName
		
	ORDER BY
		EL.Name,
		Products.ProductName,
		Options.Optionname,
		eeCoverageLevelOrder,
		OptionsCoverageLevels.CoverageName


	DROP TABLE 	#TEMP
	DROP TABLE 	#TmpConsolidated
END	




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalSummaryLoadValidation]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalSummaryLoadValidation]  TO [Campus_Reports]
GO

