if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_BlueOvalEZBillingExtraction]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BlueOvalEZBillingExtraction]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		Rpt_BlueOvalEZBillingExtraction
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[7/26/02] 
AUTHOR: 	[Jchospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/9/02		Jchospail	Filter out OptOut records
4/22/2003	sdarisipudi	Changed to V5.0
5/12/2003	sdarisipudi	Changed for modified specification to include future effective date 
				and selection based on carrier(ID=39) than products
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_BlueOvalEZBillingExtraction
(@RunDate DateTime, @LocationID int, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SET NOCOUNT ON


IF (DATEDIFF(DD,@RunDate,GetDate()) = 0 OR DATEDIFF(DD,@RunDate,GetDate()) > 0 )  -- If run date is less than or equal to  the current date select active records
BEGIN
	SELECT 	SUBSTRING(LTRIM(PC.BillingCode),1,8) AS BCN,
		SUBSTRING(LTRIM(PC.BillingCode),10,4) AS [Section Number],
		SUBSTRING(P.SSN,1,3)+SUBSTRING(P.SSN,5,2) + SUBSTRING(P.SSN,8,4) AS SSN,
		P.LastName + ', ' + P.FirstName AS Name,
		CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost End AS [Payroll Deduction Amount],
		CONVERT(char,@RunDate,101) AS [PayRoll Deduction Date],
		Products.TaxBasis AS [Deduction Flag],
		CONVERT(char,P.TerminationDate,101) AS [Termination Information]		

	FROM 	Persons P
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID

	WHERE
		EmpLocationAdmin.AdministrationID = @AdminID
		AND PC.CoverageChangeDate <=@RunDate
		AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
		AND P.EmployersLocationID = @LocationID
		AND Options.CarriersID = 39 -- For Colonial products as per specification version ID: 1.6; Revised Date: 05/09/03 --SD
		AND Options.OptOutFlag <> 1 -- jchospail 8/9/02	
		AND P.EmployersID = @EmployersID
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
		MonthlyCostPre float,
		MonthlyCostPost float,
		TaxFlag int,
		CoverageChangeDate DateTime,
		CoverageEndDate DateTime,
		BillingCode varchar(50)			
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
			MonthlyCostPre ,
			MonthlyCostPost,
			TaxFlag ,
			CoverageChangeDate ,
			CoverageEndDate,
			BillingCode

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
			MonthlyCostPre ,
			MonthlyCostPost,
			Volume ,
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
		

		SELECT 	SUBSTRING(LTRIM(PC.BillingCode),1,8) AS BCN,
			SUBSTRING(LTRIM(PC.BillingCode),10,4) AS [Section Number],
			SUBSTRING(P.SSN,1,3)+SUBSTRING(P.SSN,5,2) + SUBSTRING(P.SSN,8,4) AS SSN,
			P.LastName + ', ' + P.FirstName AS Name,
			CASE PC.TaxFlag WHEN '1' THEN MonthlyCostPre ELSE MonthlyCostPost End AS [Payroll Deduction Amount],
			CONVERT(char,@RunDate,101) AS [PayRoll Deduction Date],
			Products.TaxBasis AS [Deduction Flag],
			CONVERT(char,P.TerminationDate,101) AS [Termination Information]		

		FROM 	#TmpConsolidated  PC
			INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
			INNER JOIN Products ON Products.ProductsID = PC.ProductsID
			INNER JOIN Options ON Options.OptionsID = PC.OptionsID
			INNER JOIN eePersonStatus ON P.eePersonStatusID = eePersonStatus.eePersonStatusID
		WHERE
			EmpLocationAdmin.AdministrationID = @AdminID
			AND PC.CoverageChangeDate <=@RunDate
			AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
			AND P.EmployersLocationID = @LocationID
			AND Options.CarriersID = 39 -- For Colonial products as per specification version ID: 1.6; Revised Date: 05/09/03 --SD
			AND Options.OptOutFlag <> 1 -- jchospail 8/9/02	
			AND P.EmployersID = @EmployersID


	DROP TABLE 	#TEMP
	DROP TABLE 	#TmpConsolidated
END	

	

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalEZBillingExtraction]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalEZBillingExtraction]  TO [Campus_Reports]
GO

