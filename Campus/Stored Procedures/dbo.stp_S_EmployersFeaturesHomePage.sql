IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_EmployersFeaturesHomePage]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_EmployersFeaturesHomePage]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_EmployersFeaturesHomePage
			@EmployersID int,
			@CategoryID int

AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_EmployersFeaturesHomePage
	-- Purpose	: Get the configured features for the top Nav, Middle Container, and bottom Nav
	-- Notes	: Spec 60-03
	-- Created By	: Carlis Knight
	-- Created On	: 10/13/2004

	-- Modifications:
Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--DECLARE	@EmployersID int,@CategoryID int
--SELECT @EmployersID = 24,@CategoryID = 5
--End Test Code

BEGIN
	SET NOCOUNT ON

	SELECT 	ef.eeFeaturesID, ef.EmployersFeaturesName AS FeatureName, 
		ef.EmployersShortFeatureName AS FeatureShortName,
	       	ef.FeaturesDisplayOrder, ee.URLLink, ee.CategoryID, ee.RowNumber, ee.RowDisplayOrder
	FROM 	eeFeatures ee
		INNER JOIN EmployersFeatures ef ON ee.eeFeaturesID = ef.eeFeaturesID 
	WHERE 	ef.EmployersID = @EmployersID
		AND CategoryID = @CategoryID
	ORDER BY ef.FeaturesDisplayOrder
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO
