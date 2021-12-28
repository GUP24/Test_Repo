IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_CYActivePendingEnrollment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_CYActivePendingEnrollment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_CYActivePendingEnrollment
	@personsID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_CYActivePendingEnrollment
	-- Purpose	: Selects the active and pending enrollments for an individual
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:

Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @personsID int
--Select @personsID = 1
--End Test Code

--Begin Variable Declaration
DECLARE @Enrollments table(
	ProductsID int,
	ProductName varchar(50))
--End Variable Declaration
BEGIN
	SET NOCOUNT ON
	
	INSERT INTO @Enrollments
	SELECT 	p.ProductsID, p.ProductName
	FROM	personCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
	WHERE 	pc.PersonsID = @PersonsID
		AND (CoverageEndDate IS Null OR CoverageEndDate > getdate())
		AND PremiumProcessingOrder > 0

	INSERT INTO @Enrollments
	SELECT 	p.ProductsID, p.ProductName
	FROM	AppPersonCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
	WHERE 	pc.PersonsID = @PersonsID
		AND (CoverageEndDate IS Null OR CoverageEndDate > getdate())
		AND PremiumProcessingOrder > 0

	INSERT INTO @Enrollments
	SELECT 	p.ProductsID, p.ProductName
	FROM	PendingPersCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
	WHERE 	pc.PersonsID = @PersonsID
		AND (CoverageEndDate IS Null OR CoverageEndDate > getdate())
		AND PremiumProcessingOrder > 0

	SELECT 	Distinct ProductsID, ProductName
	FROM 	@Enrollments
	ORDER BY ProductName
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
