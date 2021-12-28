SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[Stp_GetCurrentYearPersonBenefit_ProdEligable]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_ProdEligable]
GO

CREATE PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_ProdEligable]
(
	@intPersonsID 	INT,
	@intProductsID 	INT,
	@intEmployersID INT,
	@datEffDate 	SMALLDATETIME,
	@intProdElg	TINYINT	OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	Stp_GetCurrentYearPersonBenefit_ProdEligable
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
06/24/2002	PK		Change the complete Logic
03/31/2004	Subhash		EventPersonCoverage Option evaluated, Removed Encryption
********************************************************************************************/
AS
SET NOCOUNT ON

DECLARE @OptionsID	INT


SELECT @OptionsID = (SELECT OptionsID	
			FROM EventPersonCoverage 
			WHERE PersonsID = @intPersonsID 
			AND ProductsID = @intProductsID 
			AND EmployersID = @intEmployersID 
			AND (CoverageEndDate IS NULL
				OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0))

IF @OptionsID IS NULL
	BEGIN
	SELECT @OptionsID = (SELECT Top 1 OptionsID
				FROM AppPersonCoverage 
				WHERE PersonsID = @intPersonsID 
				AND ProductsID = @intProductsID 
				AND EmployersID = @intEmployersID 
				AND eeApprovalFlagID = 1 
				AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0 
				AND (CoverageEndDate IS NULL
					OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0) Order By SaveOrder Desc )
				
	
	IF @OptionsID IS NULL
		BEGIN
		SELECT @OptionsID = (SELECT OptionsID	
					FROM PersonCoverage 
					WHERE PersonsID = @intPersonsID 
					AND ProductsID = @intProductsID 
					AND EmployersID = @intEmployersID 
					AND (CoverageEndDate IS NULL
						OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0))
		END
	END

IF @OptionsID IS NULL or @OptionsID = 0
	SELECT @intProdElg = 0 -- False
ELSE
	Begin
	if (Select OptOutFlag from Options where OptionsID = @OptionsID) = 1
		SELECT @intProdElg = 0 -- False
	ELSE
		SELECT @intProdElg = 1 -- True
	END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
