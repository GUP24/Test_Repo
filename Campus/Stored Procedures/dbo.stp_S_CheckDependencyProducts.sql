/******************************************************************************************
PROCEDURE NAME:	stp_S_CheckDependencyProducts
AUTHOR:			Carlis Knight
DATE CREATED:	3/23/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_CheckDependencyProducts
	@ProductsID int,
	@PersonsID int,
	@EffectiveDate smalldatetime

AS

DECLARE @DependencyProductsID int,@recordCount int,@recordPosition int,@Result tinyint

CREATE TABLE #temp(recordPosition int identity(1,1),ProductsID int)

INSERT INTO #temp(ProductsID)
	SELECT 	DISTINCT DependencyProductID 
	FROM 	DependencyProducts 
	WHERE 	PrimaryProductID = @ProductsID

SELECT	@recordCount = count(*), @recordPosition = 1 FROM #temp

WHILE (@recordPosition <= @recordCount)
	BEGIN
		SET @Result = 0

		SELECT	@DependencyProductsID = ProductsID 
		FROM	#temp
		WHERE	recordPosition = @recordPosition

		SELECT	@Result = COUNT(*)
		FROM	PersonCoverage pc
				INNER JOIN DependencyProducts dp
					ON	pc.OptionsID = dp.DependencyOptionsID 
		WHERE	pc.ProductsID = @DependencyProductsID
				AND pc.PersonsID = @PersonsID
				AND PrimaryProductID = @ProductsID
				AND (CoverageEndDate IS NULL OR CoverageEndDate > @EffectiveDate)

		if (@Result <= 0)
			SELECT	@Result = COUNT(*)
			FROM	AppPersonCoverage pc
					INNER JOIN DependencyProducts dp
						ON	pc.OptionsID = dp.DependencyOptionsID 
			WHERE	pc.ProductsID = @DependencyProductsID
					AND pc.PersonsID = @PersonsID
					AND PrimaryProductID = @ProductsID
					AND (CoverageEndDate IS NULL OR CoverageEndDate > @EffectiveDate)

		if (@Result <= 0)
			SELECT	@Result = COUNT(*)
			FROM	PendingPersCoverage pc
					INNER JOIN DependencyProducts dp
						ON	pc.OptionsID = dp.DependencyOptionsID 
			WHERE	pc.ProductsID = @DependencyProductsID
					AND pc.PersonsID = @PersonsID
					AND PrimaryProductID = @ProductsID
					AND (CoverageEndDate IS NULL OR CoverageEndDate > @EffectiveDate)

		if (@Result <= 0)
			goto EndResult

		SET	@recordPosition = @recordPosition + 1
	END

EndResult:
	DROP TABLE #temp
	SELECT @Result
