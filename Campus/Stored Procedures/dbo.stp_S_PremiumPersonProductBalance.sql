IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumPersonProductBalance]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumPersonProductBalance]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumPersonProductBalance
	@PersonsID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumPersonProductBalance
	-- Purpose	: Used on web Premium Payment Summary page and by Allocation Engine
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int
--Set @PersonsID = 1
--End Test Code

BEGIN
	SET NOCOUNT ON

	SELECT 	ProductName,pc.ProductsID,CoverageBeginDate,MonthlyCostPost AS MonthlyPremium,PaidThroughDate,Balance,CoverageEndDate
	FROM	PersonCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
		LEFT OUTER JOIN PremiumPersonProductBalance b on pc.PersonsID = b.PersonsID
			AND pc.ProductsID = b.ProductsID
	WHERE 	pc.PersonsID = @PersonsID AND p.PremiumProcessingOrder > 0

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
