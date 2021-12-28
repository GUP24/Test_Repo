SET QUOTED_IDENTIFIER OFF 
SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_UpdatePersonCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_UpdatePersonCoverage]
GO
CREATE PROCEDURE [dbo].[stp_UpdatePersonCoverage]
(
	@intPersonsID			INT,
	@intProductsID			INT,
	@intEmployersID			INT,
	@intEventsID			INT,
	@datEventDate			SMALLDATETIME,
	@intOptionsID			INT,
	@SameOptionFlag1		TINYINT,
	@SameCovFlag1			TINYINT,
	@datEffectiveDate		SMALLDATETIME,
	@datProductStartDate_APC	SMALLDATETIME OUTPUT,
	@datCarrierStartDate_APC 	SMALLDATETIME OUTPUT,
	@datCoverageBeginDate_APC	SMALLDATETIME OUTPUT,
	@datCoverageChangeDate_APC	SMALLDATETIME OUTPUT,
	@datCoverageCostChangeDate_APC	SMALLDATETIME OUTPUT
)

/******************************************************************************************
PROCEDURE NAME:	stp_UpdatePersonCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	07/15/2002
DESCRIPTION:	Gets all dates for Updating AppPersonCoverage table
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
WITH ENCRYPTION
AS

SET NOCOUNT ON

DECLARE @intOptionsID_APC		INT,
	@intExtCarrierID		INT,
	@intNewCarrierID		INT,	
	@intSameCarrierFlag		INT,
	@datCarrierTerminationDate	SMALLDATETIME,
	@datCoverageEndDate		SMALLDATETIME,
	@datProdOPtCovTermDate		SMALLDATETIME

SELECT 	@intOptionsID_APC = OptionsID,
	@datProductStartDate_APC = ProductStartDate,
	@datCarrierStartDate_APC = CarrierStartDate,
	@datCoverageBeginDate_APC = CoverageBeginDate,
	@datCoverageChangeDate_APC = CoverageChangeDate,
	@datCoverageCostChangeDate_APC = CoverageCostChangeDate
FROM AppPersonCoverage 
WHERE PersonsID = @intPersonsId 
AND ProductsID = @intProductsID 
AND EmployersID = @intEmployersID 
AND eeApprovalFlagID = 1 
AND DATEDIFF(DAY,CoverageChangeDate, @datEffectiveDate) >= 0 
AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @datEffectiveDate, CoverageEndDate ) > 0 ) 
AND eeEventID <> @intEventsID 
AND DATEDIFF(DAY, Eventdate, @datEventDate) <> 0

SELECT @intExtCarrierID = CarriersID FROM Options WHERE OptionsID = @intOptionsID_APC
SELECT @intNewCarrierId = CarriersID FROM Options WHERE OptionsID = @intOptionsID

IF @intExtCarrierID = @intNewCarrierId
	SELECT @intSameCarrierFlag = 0
ELSE
	SELECT @intSameCarrierFlag = 1

IF @datCarrierStartDate_APC IS NOT NULL
BEGIN
	IF @intSameCarrierFlag = 0  
	BEGIN
		IF @SameOptionFlag1 = 0 
		BEGIN
			IF @SameCovFlag1 = 0
			BEGIN
				SELECT 	@datCarrierTerminationDate = NULL,
					@datCoverageEndDate = NULL,
					@datProdOPtCovTermDate = NULL
					
			END
			ELSE
			BEGIN
				SELECT 	@datCarrierTerminationDate = NULL,
					@datCoverageEndDate = NULL,
					@datProdOPtCovTermDate = @datEffectiveDate -1,
					@datCoverageChangeDate_APC = @datEffectiveDate,
					@datCoverageCostChangeDate_APC = @datEffectiveDate
			END		
		END
		ELSE
		BEGIN
			SELECT 	@datCarrierTerminationDate = NULL,
				@datCoverageEndDate = @datEffectiveDate -1,
				@datProdOPtCovTermDate = @datEffectiveDate -1,
				@datCoverageBeginDate_APC = @datEffectiveDate,
				@datCoverageChangeDate_APC = @datEffectiveDate,
				@datCoverageCostChangeDate_APC = @datEffectiveDate
		END
	END
	ELSE
	BEGIN
		IF @SameOptionFlag1 = 1
		BEGIN
		
			SELECT 	@datCarrierTerminationDate = @datEffectiveDate -1,
				@datCoverageEndDate = @datEffectiveDate -1,
				@datProdOPtCovTermDate = @datEffectiveDate -1,
				@datCarrierStartDate_APC = @datEffectiveDate,
				@datCoverageBeginDate_APC = @datEffectiveDate,
				@datCoverageChangeDate_APC = @datEffectiveDate,
				@datCoverageCostChangeDate_APC = @datEffectiveDate
		END
	END

	UPDATE AppPersonCoverage
	SET CarrierTerminationDate = @datCarrierTerminationDate,
	    CoverageEndDate = @datCoverageEndDate,
	    ProdOptCovTerminationDate = @datProdOPtCovTermDate
	WHERE PersonsID = @intPersonsId 
	AND ProductsID = @intProductsID 
	AND EmployersID = @intEmployersID 
	AND eeApprovalFlagID = 1 
	AND DATEDIFF(DAY,CoverageChangeDate, @datEffectiveDate) >= 0 
	AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @datEffectiveDate, CoverageEndDate ) > 0 ) 
	AND eeEventID <> @intEventsID 
	AND DATEDIFF(DAY, Eventdate, @datEventDate) <> 0	
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_UpdatePersonCoverage]  TO [eeCampus]
GO