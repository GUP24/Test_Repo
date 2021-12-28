IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[map_UnderPaidContributions]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[map_UnderPaidContributions]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.map_UnderPaidContributions
	@intEmployersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: map_UnderPaidContributions
	-- Purpose	: Created for CoPERA - DE-02
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 2/25/2005

	-- Modifications:
	
	Date			Name			Description
	6/24/2005		Jason Carden	Changed heading of PaymentDate From: "Date PERA received payment"
	7/25/2005		Carlis Knight	Spec v4.0 - Exclude opt outs where PTD is prior to current PTD.		
	8/9/2005		Carlis Knight	Spec v6.0 - Don't include opt-outs with  Eff date 1 day past PTD.														   To: "Date Of Paycheck"
	1/4/2006		Carlis Knight	Spec v8.0 - Exclude terms with PTD 1 day prior to term date.
**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int
--SET @intEmployersID = 1
-- End Test Data

-- Begin Variable Declaration
CREATE Table #tblPremiumPayment(
	intLoop int,
	PremiumPaymentID int,
	PersonsID int)

CREATE Table #tblPersonCoverage(
	PersonsID int,
	OptionsID int,
	PaidThroughDate smalldatetime,
	MonthlyCostPost decimal(18,2),
	CoverageEndDate smalldatetime,
	Balance decimal(18,2))

DECLARE @i int, @dtCurrentPaidThroughDate smalldatetime
-- End Variable Declaration

-- Begin Variable Initilization
SET @i = 1

SELECT 	@dtCurrentPaidThroughDate = CurrentPaidThroughDate 
FROM 	PremiumProcessingSchedule 
WHERE 	EmployersID = @intEmployersID
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON

	INSERT INTO #tblPersonCoverage
	SELECT	pc.PersonsID, pc.OptionsID, PaidThroughDate, MonthlyCostPost, CoverageEndDate, Balance
	FROM	PersonCoverage pc 
		INNER JOIN PremiumPersonProductBalance pppb ON pc.PersonsID = pppb.PersonsID
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	WHERE	pc.EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		AND 	(	(	pc.PaidThroughDate < @dtCurrentPaidThroughDate
					AND (DATEDIFF(dd,pc.PaidThroughDate,pc.CoverageEndDate) > 1 OR pc.CoverageEndDate IS NULL)
					AND 	(	o.OptOutFlag = 0
							OR DATEDIFF(dd,pc.PaidThroughDate,pc.CoverageChangeDate) > 1
						)
				)
				OR pppb.Balance < 0
				OR (DATEDIFF(dd,pc.PaidThroughDate,pc.CoverageEndDate) > 1
					AND o.OptOutFlag = 0)
			)

	-- Get the 5 most recent payments
	While @i <= 5
		BEGIN
			INSERT INTO #tblPremiumPayment
			SELECT 	@i, MAX(PremiumPaymentID), ppp.PersonsID 
			FROM	PremiumPaymentProcessed ppp 
				INNER JOIN #tblPersonCoverage tp ON ppp.PersonsID = tp.PersonsID
			WHERE	PremiumPaymentID NOT IN (SELECT PremiumPaymentID FROM #tblPremiumPayment)
			GROUP BY ppp.PersonsID
	
			SET @i = @i + 1
		END
	
	SELECT	p.SSN AS [SSN],
		p.LastName AS [Last Name],
		p.FirstName AS [First Name],
		p.Address AS [Address Line 1],
		p.Address2 AS [Address Line 2],
		p.City AS [City],
		p.State AS [State],
		p.Zip AS [Zip],
		ee.Description AS [Status],
		convert(varchar,p.HireDate,101) AS [1st PERA Membership Contribution],
		convert(varchar,p.TerminationDate,101) AS [Terminated PERA Membership],
		convert(varchar,p.RetirementDate,101) AS [Retirement Date],
		el.Name AS [Location Name],
		convert(varchar,p.LocationChangeDate,101) AS [Location Change Date],
		c.ClassName AS [Class],
		convert(varchar,p.ClassDate,101) AS [Class Change Date],
		ofv.OrgFieldValue AS [Pay Type],
		convert(varchar,pc.PaidThroughDate,101) AS [Paid Through Date],
		pc.Balance AS [Premium Balance],
		pc.MonthlyCostPost AS [Monthly Amt Due],
		o.OptionName AS [Option],
		convert(varchar,pc.CoverageEndDate,101) AS [Option Term Date],
		ee1.PaymentType AS [1)Premium Payment Type],
		el1.Name AS [1)Premium Payment Location],
		ppp1.PaymentAmount AS [1)Premium Payment Amount],
		convert(varchar,ppp1.PaymentDate,101) AS [1)Date Of Paycheck],
		convert(varchar,ppp1.PaymentLoadDate,101) AS [1)Date UP Received Payment],
		ee2.PaymentType AS [2)Premium Payment Type],
		el2.Name AS [2)Premium Payment Location],
		ppp2.PaymentAmount AS [2)Premium Payment Amount],
		convert(varchar,ppp2.PaymentDate,101) AS [2)Date Of Paycheck],
		convert(varchar,ppp2.PaymentLoadDate,101) AS [2)Date UP Received Payment],
		ee3.PaymentType AS [3)Premium Payment Type],
		el3.Name AS [3)Premium Payment Location],
		ppp3.PaymentAmount AS [3)Premium Payment Amount],
		convert(varchar,ppp3.PaymentDate,101) AS [3)Date Of Paycheck],
		convert(varchar,ppp3.PaymentLoadDate,101) AS [3)Date UP Received Payment],
		ee4.PaymentType AS [4)Premium Payment Type],
		el4.Name AS [4)Premium Payment Location],
		ppp4.PaymentAmount AS [4)Premium Payment Amount],
		convert(varchar,ppp4.PaymentDate,101) AS [4)Date Of Paycheck],
		convert(varchar,ppp4.PaymentLoadDate,101) AS [4)Date UP Received Payment],
		ee5.PaymentType AS [5)Premium Payment Type],
		el5.Name AS [5)Premium Payment Location],
		ppp5.PaymentAmount AS [5)Premium Payment Amount],
		convert(varchar,ppp5.PaymentDate,101) AS [5)Date Of Paycheck],
		convert(varchar,ppp5.PaymentLoadDate,101) AS [5)Date UP Received Payment]
	FROM	Persons p
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN Classes c ON p.eeClassID = c.eeClassID AND p.EmployersID = c.EmployersID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (#tblPersonCoverage pc INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
			ON p.PersonsID = pc.PersonsID
		LEFT OUTER JOIN (PremiumPaymentProcessed ppp1
			INNER JOIN #tblPremiumPayment t1 ON ppp1.PremiumPaymentID = t1.PremiumPaymentID
			INNER JOIN EmployersLocation el1 ON ppp1.EmployersLocationID = el1.EmployersLocationID
			INNER JOIN eePaymentType ee1 ON ppp1.eePaymentTypeID = ee1.eePaymentTypeID)
			ON p.PersonsID = ppp1.PersonsID AND t1.intLoop = 1
		LEFT OUTER JOIN (PremiumPaymentProcessed ppp2
			INNER JOIN #tblPremiumPayment t2 ON ppp2.PremiumPaymentID = t2.PremiumPaymentID
			INNER JOIN EmployersLocation el2 ON ppp2.EmployersLocationID = el2.EmployersLocationID
			INNER JOIN eePaymentType ee2 ON ppp2.eePaymentTypeID = ee2.eePaymentTypeID)
			ON p.PersonsID = ppp2.PersonsID AND t2.intLoop = 2
		LEFT OUTER JOIN (PremiumPaymentProcessed ppp3
			INNER JOIN #tblPremiumPayment t3 ON ppp3.PremiumPaymentID = t3.PremiumPaymentID
			INNER JOIN EmployersLocation el3 ON ppp3.EmployersLocationID = el3.EmployersLocationID
			INNER JOIN eePaymentType ee3 ON ppp3.eePaymentTypeID = ee3.eePaymentTypeID)
			ON p.PersonsID = ppp3.PersonsID AND t3.intLoop = 3
		LEFT OUTER JOIN (PremiumPaymentProcessed ppp4
			INNER JOIN #tblPremiumPayment t4 ON ppp4.PremiumPaymentID = t4.PremiumPaymentID
			INNER JOIN EmployersLocation el4 ON ppp4.EmployersLocationID = el4.EmployersLocationID
			INNER JOIN eePaymentType ee4 ON ppp4.eePaymentTypeID = ee4.eePaymentTypeID)
			ON p.PersonsID = ppp4.PersonsID AND t4.intLoop = 4
		LEFT OUTER JOIN (PremiumPaymentProcessed ppp5
			INNER JOIN #tblPremiumPayment t5 ON ppp5.PremiumPaymentID = t5.PremiumPaymentID
			INNER JOIN EmployersLocation el5 ON ppp5.EmployersLocationID = el5.EmployersLocationID
			INNER JOIN eePaymentType ee5 ON ppp5.eePaymentTypeID = ee5.eePaymentTypeID)
			ON p.PersonsID = ppp5.PersonsID AND t5.intLoop = 5
	WHERE	p.EmployersID = @intEmployersID
		AND ofv.OrgFieldLabel = 'Pay Type'
	ORDER BY ee.Description,SSN
END

DROP TABLE #tblPremiumPayment
DROP TABLE #tblPersonCoverage

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
