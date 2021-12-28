if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetCurrentCovForBenManage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetCurrentCovForBenManage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		This Store procedure is to get current coverage effective today
		or first coverage which is going to be effective in future.
		This function is used in Beneficiary Management Feature.
CAMPUS VERSION: [5.0]
DATE CREATED:	10/15/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
Date		Modified by	Description
________________________________________________________________________________
09/14/2004	Subhash		Modified to return add'l info

********************************************************************************/

CREATE PROCEDURE dbo.Stp_GetCurrentCovForBenManage
(
@intPersonsID int,
@intProductsID int,
@intEmployersID int
)

AS


if (Select count(*) from PersonCoverage where personsid = @intPersonsID and Productsid = @intProductsID) > 0
	Begin
	SELECT 	PersonCoverage.*, OptionsCoverageLevels.*,  Options.*, 1 as eeApprovalFlagID, Products.eeProductTypeID, 1 As TableFlag, -1 As AppPersonRecordID  
	FROM 	PersonCoverage 
		INNER JOIN Products ON 	PersonCoverage.ProductsID = Products.ProductsID 
					AND PersonCoverage.EmployersID = Products.EmployersID 
		INNER JOIN Options ON  	PersonCoverage.OptionsID = Options.OptionsID 
					AND PersonCoverage.ProductsID = Options.ProductsID 
					AND PersonCoverage.EmployersID = Options.EmployersID 
		LEFT OUTER JOIN OptionsCoverageLevels ON	PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
								AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID 
	WHERE 	PersonCoverage.Personsid = @intPersonsID
		AND PersonCoverage.ProductsID = @intProductsID 
		and PersonCoverage.EmployersID = @intEmployersID
	End
Else
	Begin
	SELECT 	Top 1 AppPersonCoverage.*, OptionsCoverageLevels.*,  Options.*, Products.eeProductTypeID, 2 As TableFlag 
	FROM 	AppPersonCoverage 
		INNER JOIN Products ON 	AppPersonCoverage.ProductsID = Products.ProductsID 
					AND AppPersonCoverage.EmployersID = Products.EmployersID 
		INNER JOIN Options ON  	AppPersonCoverage.OptionsID = Options.OptionsID 
					AND AppPersonCoverage.ProductsID = Options.ProductsID 
					AND AppPersonCoverage.EmployersID = Options.EmployersID 
		LEFT OUTER JOIN OptionsCoverageLevels ON	AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
						     	AND AppPersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID 
	WHERE 	AppPersonCoverage.Personsid = @intPersonsID
		AND AppPersonCoverage.ProductsID = @intProductsID and AppPersonCoverage.EmployersID = @intEmployersid 
	ORDER BY AppPersonCoverage.CoverageChangeDate, AppPersonCoverage.SaveOrder Asc
	End


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
