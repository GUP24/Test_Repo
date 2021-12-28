/******************************************************************************************
PROCEDURE NAME:	stp_S_CheckNextYearDependencyProducts
AUTHOR:			Carlis Knight
DATE CREATED:	3/23/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_CheckNextYearDependencyProducts
	@ProductsID int,
	@PersonsID int,
	@EffectiveDate smalldatetime

AS

DECLARE @DependencyProductsID int,@recordCount int,@recordPosition int,@Result tinyint

CREATE TABLE #temp(recordPosition int identity(1,1),ProductsID int)

INSERT INTO #temp(ProductsID)
	SELECT 	DISTINCT DependencyProductID 
	FROM 	NextYearDependencyProducts 
	WHERE 	PrimaryProductID = @ProductsID

SELECT	@recordCount = count(*), @recordPosition = 1 FROM #temp

WHILE (@recordPosition <= @recordCount)
	BEGIN
		SET @Result = 0

		SELECT	@DependencyProductsID = ProductsID 
		FROM	#temp
		WHERE	recordPosition = @recordPosition

		SELECT	@Result = COUNT(*)
		FROM	NextYearPersonCoverage pc
				INNER JOIN NextYearDependencyProducts dp
					ON	pc.OptionsID = dp.DependencyOptionsID 
		WHERE	pc.ProductsID = @DependencyProductsID
				AND pc.personsID = @PersonsID
				AND dp.PrimaryProductID = @ProductsID
				AND (CoverageEndDate IS NULL OR CoverageEndDate > @EffectiveDate)

		if (@Result <= 0)
			SELECT	@Result = COUNT(*)
			FROM	NextYearPendingPersCoverage pc
					INNER JOIN NextYearDependencyProducts dp
						ON	pc.OptionsID = dp.DependencyOptionsID 
			WHERE	pc.ProductsID = @DependencyProductsID
					AND pc.personsID = @PersonsID
					AND dp.PrimaryProductID = @ProductsID
					AND (CoverageEndDate IS NULL OR CoverageEndDate > @EffectiveDate)

		if (@Result <= 0)
			goto EndResult

		SET	@recordPosition = @recordPosition + 1
	END

EndResult:
	DROP TABLE #temp
	SELECT @Result
