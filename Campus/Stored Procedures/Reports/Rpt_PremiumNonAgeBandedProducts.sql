if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PremiumNonAgeBandedProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PremiumNonAgeBandedProducts]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		Process For Non Age Products
CAMPUS VERSION:	4.5 
DATE CREATED:	[11/1/02] 
AUTHOR: 	[]
DESCRIPTION:	Process For Age Products
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
11/1/2002	JChospail	Include processing for Next Year. For this added the @WhichYear parameter . As Per new spec version 4.5.01
11/6/2002	JChospail	Increased the OptionName and Coverage Name fields characters to allow very long values
11/7/2002	JChospail	Exclude records for Next Year that are not active
4/12/2003	sdarisipudi	Modified for Ver5.0 
5/9/2005	Steven		TD 3905 - Grouping did not work correctly when null coverage levels existed
***************************************************************************************************/

CREATE PROCEDURE Rpt_PremiumNonAgeBandedProducts 
(@ProductsID int, @RunDate DateTime, @AdminID int, @EmployersID int,@eeCarriersID int, @WhichYear int )

AS

SET NOCOUNT ON

IF @WhichYear = 1  -- Current Year

	BEGIN
		CREATE TABLE #TmpConsolidated
				(
				ProductName varchar(50),
				--OptionName varchar(50),
				OptionName varchar(255),
				OptionsID int,
				--CoverageName varchar(50),
				CoverageName varchar(150),
				PersonsCoverageID int,
				Volume float,
				MonthlyPremium float,
				PersonsID int,
				eeCoverageLevelOrder int		
				)

		SELECT	 *
		INTO 		#TEMP
		FROM 		AppPersonCoverage	AP
		WHERE	AP.SaveOrder = (SELECT MAX(SaveOrder) 
						FROM 	AppPersonCoverage 
						WHERE PersonsCoverageID = AP.PersonsCoverageID 
						AND AP.CoverageChangeDate <= @RunDate 
						AND eeapprovalflagid = 1
						AND EmployersID = @EmployersID
						)
				AND AP.EmployersID =  @EmployersID

		IF CONVERT(char,@RunDate,101) <= CONVERT(char,GetDate() ,101)

			BEGIN

				--Changed to sub query so null coverage levels will not cause grouping to not work as expected (TD 3905)
				SELECT 	ProductName,
						OptionName,
						CoverageName,
						COUNT(PersonsCoverageID) AS Num,
						SUM(Volume) AS Volume,
						SUM(MonthlyPremium) AS Premium
				from
				(
					SELECT 	Products.ProductName,
							Options.OptionName,
							OC.CoverageName,
							PersonsCoverageID,
							Volume,
							MonthlyPremium,
							case when eeCoverageLevelOrder is null then 7 else eeCoverageLevelOrder end eeCoverageLevelOrder
					FROM		
							PersonCoverage PC
							INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
							INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
							INNER JOIN Products ON Products.ProductsID = PC.ProductsID
							INNER JOIN Options ON Options.OptionsID = PC.OptionsID
							INNER JOIN Carriers ON Carriers.CarriersID = Options.CarriersID
							LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
								AND OC.OptionsID = Options.OptionsID	
							LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					WHERE 
							Products.ProductsID = @ProductsID
							AND PC.EmployersID = @EmployersID
							AND EA.AdministrationID = @AdminID
							AND PC.CoverageChangeDate <=@RunDate
							AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
							AND Options.OptOutFlag <> 1
							AND Options.CarriersID = @eeCarriersID
				) sub
				GROUP BY	
						ProductName,
						OptionName,
						eeCoverageLevelOrder,
						CoverageName
				ORDER BY	
						ProductName,
						OptionName,
						eeCoverageLevelOrder,
						CoverageName	
			END		
	
		ELSE

			BEGIN
		
				SET NOCOUNT ON
		
				INSERT INTO #TmpConsolidated 
				SELECT 	Products.ProductName,
						Options.OptionName,
						PC.OptionsID,
						OC.CoverageName,
						PC.PersonsCoverageID,
						Volume,
						MonthlyPremium  ,
						PersonsID,
						eeCoverageLevelOrder 
				FROM		
						PersonCoverage PC
						INNER JOIN Products ON Products.ProductsID = PC.ProductsID
						INNER JOIN Options ON Options.OptionsID = PC.OptionsID
						LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID	
						LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
				WHERE	 
						Products.ProductsID = @ProductsID
						AND PC.EmployersID = @EmployersID
						AND PC.CoverageChangeDate <=@RunDate
						AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
							
				DELETE 
				FROM #TmpConsolidated
				WHERE PersonsCoverageID IN (SELECT PersonsCoverageID FROM #TEMP)

				INSERT INTO #TmpConsolidated 
				SELECT 	
						Products.ProductName,
						Options.OptionName,
						PC.OptionsID,
						OC.CoverageName,
						PC.PersonsCoverageID,
						Volume,
						MonthlyPremium,
						PersonsID,
						eeCoverageLevelOrder
				FROM		
						#TEMP  PC
						INNER JOIN Products ON Products.ProductsID = PC.ProductsID
						INNER JOIN Options ON Options.OptionsID = PC.OptionsID
						LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
							AND OC.OptionsID = Options.OptionsID	
						LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
				WHERE 
						Products.ProductsID = @ProductsID
						AND PC.EmployersID = @EmployersID
						AND PC.CoverageChangeDate <=@RunDate
						AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
						AND PC.eeApprovalFlagID =1

				--Deal with null coverage levels so grouping will work as expected (TD 3905)
				update		#TmpConsolidated
				set		eeCoverageLevelOrder = 7
				where		eeCoverageLevelOrder is null

				SET NOCOUNT OFF
		
				SELECT 	PC.ProductName,
						PC.OptionName,
						CoverageName,
						COUNT(PersonsCoverageID) AS Num,
						SUM(Volume) AS Volume,
						SUM(MonthlyPremium) AS Premium
				FROM				
						#TmpConsolidated	PC 
						INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
						INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
						INNER JOIN Options ON Options.OptionsID = PC.OptionsID
				WHERE	
						EA.AdministrationID = @AdminID
						AND Options.OptOutFlag <> 1
						AND Options.CarriersID = @eeCarriersID	
				GROUP BY	
						PC.ProductName,
						PC.OptionName,
						eeCoveragelevelOrder,
						CoverageName
				ORDER	 BY
						PC.ProductName,
						PC.OptionName,
						eeCoveragelevelOrder,
						CoverageName
		
		END


		DROP TABLE 	#TEMP
		DROP TABLE 	#TmpConsolidated	

	END

ELSE
	BEGIN
		CREATE TABLE #NextTmpConsolidated
				(
				ProductName varchar(50),
				--OptionName varchar(50),
				OptionName varchar(200),
				OptionsID int,
				--CoverageName varchar(50),
				CoverageName varchar(150),	
				PersonsCoverageID int,
				Volume float,
				MonthlyPremium float,
				PersonsID int,
				eeCoverageLevelOrder int		
				)

		
		
		SET NOCOUNT ON
		
		INSERT INTO 	#NextTmpConsolidated 
		SELECT 	NextYearProducts.ProductName,
				NextYearOptions.OptionName,
				PC.OptionsID,
				OC.CoverageName,
				PC.PersonsCoverageID,
				Volume,
				MonthlyPremium  ,
				PersonsID,
				eeCoverageLevelOrder 
		FROM		
				NextYearPersonCoverage PC
				INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				LEFT JOIN NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = NextYearOptions.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE	 
				NextYearProducts.ProductsID = @ProductsID
				AND PC.EmployersID = @EmployersID
				--AND (PC.CoverageEndDate > PC.CoverageChangeDate OR PC.CoverageEndDate IS NULL) -- 11/6/2002
				AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002
		
						
		DELETE 
		FROM		 #NextTmpConsolidated
		WHERE	 PersonsCoverageID IN 	(
								SELECT 	PersonsCoverageID 
								FROM 		NextYearPendingPersCoverage
								WHERE	eeApprovalFlagID = 1
							)

		INSERT INTO 	#NextTmpConsolidated 
		SELECT 	
				NextYearProducts.ProductName,
				NextYearOptions.OptionName,
				PC.OptionsID,
				OC.CoverageName,
				PC.PersonsCoverageID,
				Volume,
				MonthlyPremium,
				PersonsID,
				eeCoverageLevelOrder
		FROM		
				NextYearPendingPersCoverage  PC
				INNER JOIN NextYearProducts ON NextYearProducts.ProductsID = PC.ProductsID
				INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
				LEFT JOIN NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
					AND OC.OptionsID = NextYearOptions.OptionsID	
				LEFT JOIN eeCoverageLevels EC ON EC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		WHERE 
				NextYearProducts.ProductsID = @ProductsID
				AND PC.EmployersID = @EmployersID
				AND PC.eeApprovalFlagID =1
				--AND (PC.CoverageEndDate > PC.CoverageChangeDate OR PC.CoverageEndDate IS NULL) -- 11/6/2002
				AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002

		--Deal with null coverage levels so grouping will work as expected (TD 3905)
		update		#NextTmpConsolidated
		set		eeCoverageLevelOrder = 7
		where		eeCoverageLevelOrder is null

		SET NOCOUNT OFF
		
		SELECT 	PC.ProductName,
				PC.OptionName,
				CoverageName,
				COUNT(PersonsCoverageID) AS Num,
				SUM(Volume) AS Volume,
				SUM(MonthlyPremium) AS Premium
		FROM				

				#NextTmpConsolidated	PC 
				INNER JOIN Persons P ON PC.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
		WHERE	
				EA.AdministrationID = @AdminID
				AND NextYearOptions.OptOutFlag <> 1
				AND NextYearOptions.CarriersID = @eeCarriersID	
				AND ( DATEDIFF(DD,P.TerminationDate,GetDate()) < 0 OR DATEDIFF(DD,P.TerminationDate,GetDate()) = 0 OR P.TerminationDate IS NULL)
		GROUP BY	
				PC.ProductName,
				PC.OptionName,
				eeCoveragelevelOrder,
				CoverageName
		ORDER	 BY
				PC.ProductName,
				PC.OptionName,
				eeCoveragelevelOrder,
				CoverageName
		

		DROP TABLE 	#NextTmpConsolidated	

	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

