   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_Get_Next_Year_EC_Flag_Values]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_Get_Next_Year_EC_Flag_Values]
GO



CREATE PROCEDURE dbo.map_Get_Next_Year_EC_Flag_Values
								(
								@intPersonsID 			as int, 
								@intProductsID 			as int,
								@intOptionsID 			as int,
								@inteeCoverageLevelsID 	as int,
								@intSameOptionFlag 		as int	OUTPUT,
								@intSameCovFlag 		as int	OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will retrieve values for SameOptionFlag and SameCovFlag

Inputs  :   @intPersonsID 			as int, 
			@intProductsID 			as int,
			@intOptionsID 			as int,
			@inteeCoverageLevelsID 	as int,

Returns :   @intSameOptionFlag 		as int	OUTPUT,
			@intSameCovFlag 		as int	OUTPUT

Authors	:	Hung Bui		02/21/2003

History:	Hung Bui		02/21/2003		Created
			Hung Bui		03/06/2003		Modified
											Added conditions to check CoverageEndDate
											and ProductPlanStartDate

Notes:		

Sample:

DECLARE	@intPersonsID	int
DECLARE	@intProductsID	int
DECLARE	@intOptionsID	int
DECLARE	@inteeCoverageLevelsID	int
DECLARE	@intSameOptionFlag	int
DECLARE	@intSameCovFlag	int

SET	@intPersonsID			= 96218
SET	@intProductsID			= 84
SET	@intOptionsID			= 657
SET	@inteeCoverageLevelsID	= 0
SET	@intSameOptionFlag		= 0
SET	@intSameCovFlag			= 0

exec 	map_Get_Next_Year_EC_Flag_Values 	@intPersonsID, 
											@intProductsID, 
											@intOptionsID, 
											@inteeCoverageLevelsID, 
											@intSameOptionFlag 		OUTPUT,
											@intSameCovFlag 		OUTPUT

SELECT	@intSameOptionFlag, @intSameCovFlag
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
DECLARE	@intPersonsID	int
DECLARE	@intProductsID	int
DECLARE	@intOptionsID	int
DECLARE	@inteeCoverageLevelsID	int
DECLARE	@intSameOptionFlag	int
DECLARE	@intSameCovFlag	int

SET	@intPersonsID			= 96218
SET	@intProductsID			= 84
SET	@intOptionsID			= 657
SET	@inteeCoverageLevelsID	= 0
SET	@intSameOptionFlag		= 0
SET	@intSameCovFlag			= 0
*/

IF EXISTS
	(
	SELECT	PC.[PersonsID]
	FROM	ConsolidatedPerCoverage AS PC
			INNER JOIN NextYearProducts AS PROD
				ON PROD.[ProductsID] = PC.[ProductsID]
	WHERE	PC.[PersonsID] = @intPersonsID
	AND		PC.[ProductsID] = @intProductsID
	AND		PC.[OptionsID] = @intOptionsID
	AND		PC.[eeCoverageLevelsID] = @inteeCoverageLevelsID
	AND 	(DATEDIFF(DAY, PC.[CoverageChangeDate], PROD.[ProductPlanStartDate]) >= 0)
	AND 	(
			PC.[CoverageEndDate] IS NULL OR 
			DATEDIFF(DAY, PROD.[ProductPlanStartDate], PC.[CoverageEndDate]) > 0
			)
	)
	BEGIN
		SET @intSameOptionFlag 	= 0
		SET @intSameCovFlag 	= 0
	END
ELSE
	BEGIN
		IF EXISTS
			(
			SELECT	PC.[PersonsID]
			FROM	ConsolidatedPerCoverage AS PC
					INNER JOIN NextYearProducts AS PROD
						ON PROD.[ProductsID] = PC.[ProductsID]
			WHERE	PC.[PersonsID] = @intPersonsID
			AND		PC.[ProductsID] = @intProductsID
			AND		PC.[OptionsID] = @intOptionsID
			AND 	(DATEDIFF(DAY, PC.[CoverageChangeDate], PROD.[ProductPlanStartDate]) >= 0)
			AND 	(
					PC.[CoverageEndDate] IS NULL OR 
					DATEDIFF(DAY, PROD.[ProductPlanStartDate], PC.[CoverageEndDate]) > 0
					)
			)
			BEGIN
				SET @intSameOptionFlag 	= 0
				SET @intSameCovFlag 	= 1
			END
		ELSE

			BEGIN
				SET @intSameOptionFlag 	= 1
				SET @intSameCovFlag 	= 1
			END
	END
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT EXECUTE ON [dbo].[map_Get_Next_Year_EC_Flag_Values] TO eemapper
GRANT EXECUTE ON [dbo].[map_Get_Next_Year_EC_Flag_Values] TO eecampus

GO