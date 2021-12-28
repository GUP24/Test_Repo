if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PremiumGenericMain]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PremiumGenericMain]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Premium Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[11/1/02] 
AUTHOR: 	[]
DESCRIPTION:	Finds whether the product has  associated Age rules
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
11/1/2002	JChospail	Include processing for Next Year. For this added the @WhichYear parameter . As Per new spec version 4.5.01
4/12/2003	sdarisipudi	Modified for Ver5.0 
9/8/2004	CKnight		Added a join to the options table to the "WHEN EXISTS" section to make sure the options
				are cost age banded.
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_PremiumGenericMain 
(@ProductsID int, @EmployersID int ,@CarriersID int , @WhichYear int)

AS

--Begin Test Data
--Declare @ProductsID int, @EmployersID int ,@CarriersID int , @WhichYear int
--Select @ProductsID =1206, @EmployersID =75 ,@CarriersID =6 , @WhichYear =0
--End Test Data
SET NOCOUNT ON

IF @WhichYear = 1  -- Current Year

	BEGIN

		SELECT	Products.ProductsID, 
				Products.eeProductTypeID, 
				CASE 
					WHEN EXISTS(	SELECT DISTINCT a.ProductsID 
							FROM AgeReduceRules a
								INNER JOIN options o 
									ON a.ageReduceRulesID = o.costAgeReduceRuleID
							WHERE a.ProductsID = @ProductsID 
								AND o.CarriersID = @CarriersID) 
					THEN '1' 
					ELSE '0' 
				END 
				AS AgeFlag,
				ProductName,
				(SELECT Name FROM Employers WHERE EmployersID = @EmployersID) AS EmployerName,
				(SELECT Carriers.Name FROM Carriers WHERE CarriersID = @CarriersID)  AS CarrierName,
				CASE WHEN exists (
							SELECT	* 
							FROM	 	PersonCoverage PC
									INNER JOIN Products ON PC.ProductsID = Products.ProductsID
									INNER JOIN Options ON Options.OptionsID = PC.OptionsID
									INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID 
							WHERE    PC.ProductsID = @ProductsID AND Carriers.CarriersID = @CarriersID  ) 
				
					THEN '1' 
					ELSE  '0'
				END AS CoverageFlag
		FROM		
				Products 
		WHERE	Products.Employersid = @EmployersID
				AND Products.ProductsID = @ProductsID

	END

ELSE
	
	BEGIN

		SELECT	NextYearProducts.ProductsID, 
				NextYearProducts.eeProductTypeID, 
				CASE
					WHEN EXISTS(	SELECT DISTINCT a.ProductsID 
							FROM AgeReduceRules a
								INNER JOIN nextYearOptions o 
									ON a.ageReduceRulesID = o.costAgeReduceRuleID
							WHERE a.ProductsID = @ProductsID 
								AND o.CarriersID = @CarriersID) 
					THEN '1' 
					ELSE '0' 
				END 
				AS AgeFlag,
				ProductName,
				(SELECT Name FROM Employers WHERE EmployersID = @EmployersID) AS EmployerName,
				(SELECT Carriers.Name FROM Carriers WHERE CarriersID = @CarriersID)  AS CarrierName,
				CASE WHEN exists (
							SELECT	* 
							FROM	 	NextYearPersonCoverage PC
									INNER JOIN NextYearProducts ON PC.ProductsID = NextYearProducts.ProductsID
									INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
									INNER JOIN Carriers ON Carriers.CarriersID = NextYearOptions.CarriersID 
							WHERE    PC.ProductsID = @ProductsID AND Carriers.CarriersID = @CarriersID  ) 
				
					THEN '1' 
					ELSE  '0'
				END AS CoverageFlag
		FROM		
				NextYearProducts 
		WHERE	NextYearProducts.Employersid = @EmployersID
				AND NextYearProducts.ProductsID = @ProductsID

	END









GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
