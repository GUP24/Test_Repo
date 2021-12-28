IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumProcessingEmployer]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumProcessingEmployer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumProcessingEmployer
	@EmployersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumProcessingEmployer
	-- Purpose	: Used by Engine for a list of persons to process
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/13/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @EmployersID int
--Select @EmployersID = 1
--End Test Code

--Begin Variable Declaration
Create Table #Persons(
	PersonsID int)
--End Variable Declaration

BEGIN
	SET NOCOUNT ON

	INSERT INTO #Persons
	SELECT 	DISTINCT pc.PersonsID 
	FROM 	PersonCoverage pc
		INNER JOIN Products p ON pc.ProductsID = p.ProductsID
		LEFT OUTER JOIN PremiumPayment pay ON pc.PersonsID = pay.PersonsID
		LEFT OUTER JOIN PremiumPersonProductBalance bal ON pc.PersonsID = bal.PersonsID
	WHERE	pc.EmployersID = @EmployersID
		AND PremiumProcessingOrder > 0
		AND IsNull(PaymentAmount,0) + IsNull(Balance,0) > 0
		AND MonthlyCostPost > 0
		AND PaidThroughDate < getDate()
		AND (CoverageEndDate IS NULL OR CoverageEndDate > PaidThroughDate)

	INSERT INTO #Persons
	SELECT 	DISTINCT pc.PersonsID 
	FROM 	AppPersonCoverage pc
		INNER JOIN Products p ON pc.ProductsID = p.ProductsID
		LEFT OUTER JOIN PremiumPayment pay ON pc.PersonsID = pay.PersonsID
		LEFT OUTER JOIN PremiumPersonProductBalance bal ON pc.PersonsID = bal.PersonsID
	WHERE	pc.EmployersID = @EmployersID
		AND PremiumProcessingOrder > 0
		AND IsNull(PaymentAmount,0) + IsNull(Balance,0) > 0
		AND MonthlyCostPost > 0
		AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())

	INSERT INTO #Persons
	SELECT	DISTINCT pp.PersonsID
	FROM	PremiumPayment pp 
		INNER JOIN Persons p on pp.PersonsID = p.PersonsID
	WHERE	EmployersID = @EmployersID
		AND pp.PersonsID NOT IN (SELECT PersonsID FROM #Persons)

	SELECT 	DISTINCT PersonsID
	FROM	#Persons

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
