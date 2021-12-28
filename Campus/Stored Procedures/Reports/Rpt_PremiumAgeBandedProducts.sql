
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		Process For Age Products
CAMPUS VERSION:	4.5 
DATE CREATED:	[11/1/02] 
AUTHOR: 	[]
DESCRIPTION:	Process For Age Products
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
11/1/2002	JChospail	Include processing for Next Year. For this added the @WhichYear parameter . As Per new spec version 4.5.01
11/7/2002	JChospail	Exclude records for Next Year that are not active
12/10/2002	JChospail	Fix for ttweb 3311. The Next Year part was using the alias  'PC' for the coverage tables 
				and these tables didnt have this alias causing an error. Used the full table name instead of alias to fix this.
4/12/2003	sdarisipudi	Modified for Ver5.0 
7/8/2004	cknight		TD #755 - Fixed age calculation to use carrier age rules
7/23/2004	cknight		TD #1225 - First Age Band not showing on report
7/22/2008	Subhash		QC #9074 - Changes done to the queries to work with SQL 2005
***************************************************************************************************/

CREATE PROCEDURE STAGE.Rpt_PremiumAgeBandedProducts 
(@ProductsID int, @RunDate DateTime, @AdminID int, @EmployersID int,  @eeCarriersID int, @WhichYear int)

AS

--Test Data
--Declare @ProductsID int, @RunDate DateTime, @AdminID int, @EmployersID int,  @eeCarriersID int, @WhichYear int
--select @ProductsID = 1206, @RunDate = '7/21/2004', @AdminID = 769, @EmployersID = 75,  
--	@eeCarriersID = 6, @WhichYear = 1

SET NOCOUNT ON

DECLARE @PersonsCoverageID int,
	@PersonsID int,
	@dateofbirth smalldatetime,
	@ProductStartDate smalldatetime,
	@CostAgeReduceRuleID int,
	@Age int,
	@AgeRange varchar(50),
	@intAgeMaxConfigured int,
	@intAgeMinConfigured int,
	@TempRundate Smalldatetime,
	@rate float,
	@OptionsID int,
	@eeCoverageLevelsID int,
	@BaseDate smalldatetime,
	@AgeFieldID int	,
	@EventDate smalldatetime,
	@CoverageChangeDate smalldatetime,
	@ProductPlanStartDate smalldatetime,
	@NextYearFlag tinyint

SET @TempRunDate = DateAdd(d, 1, @Rundate)

IF @WhichYear = 1 -- Current Year

	BEGIN
		SET @NextYearFlag = 0

		CREATE TABLE #tmp1 
		(EmployersID int not null , 
		EmployerName varchar(150) not null , 
		eeCarriersID int not null , 
		CarriersName varchar(150) not null , 
		PersonsCoverageID int not null , 
		ProductsID int not null , 
		ProductName varchar(50), 
		eeProductTypeID int not null, 
		OptionsID int not null ,
		OptionName varchar(255) not null , 
		eeCoverageLevelsID int , 
		CoverageName varchar(150) , 
		CoverageBeginDate smalldatetime , 
		CoverageChangeDate smalldatetime , 
		CoverageEndDate smalldatetime , 
		MonthlyPremium float(8) , 
		Rate float(8) , 
		Volume float , 
		CostAgeReduceRuleID int , 
		PersonsID int not null , 
		DateOfBirth smalldatetime , 
		ProductPlanStartDate smalldatetime , 
		eeClassID int , 
		ClassName varchar(150) , 
		Age int , 
		AgeRange varchar(150),  
		AgeFieldID int, 
		EventDate smalldatetime)

		SELECT	personCoverage.PersonsCoverageID,
			personCoverage.PersonsID,
			personCoverage.ProductsID,
			personCoverage.OptionsID,
			personCoverage.EmployersID,
			personCoverage.eeCoverageLevelsID,
			personCoverage.CoverageBeginDate,
			personCoverage.CoverageChangeDate,
			personCoverage.CoverageEndDate,
			personCoverage.TerminationAssignmentDate,
			personCoverage.ProductStartDate,
			personCoverage.CarrierStartDate,
			personCoverage.CarrierTerminationDate,
			personCoverage.ProdOptCovTerminationDate,
			personCoverage.CoverageCostChangeDate,
			personCoverage.PseudoSSN,
			personCoverage.eeElectionTypeID,
			personCoverage.eeEventID,
			personCoverage.EventDate,
			personCoverage.PCPName1,
			personCoverage.PCPName2,
			personCoverage.EstPCP1Patient,
			personCoverage.EstPCP2Patient,
			personCoverage.AssignmentDate,
			personCoverage.PayPeriodCostPre,
			personCoverage.PayPeriodCostPost,
			personCoverage.GoalAmount,
			personCoverage.MonthlyCostPre,
			personCoverage.MonthlyCostPost,
			personCoverage.MonthlyPremium,
			personCoverage.Volume,
			personCoverage.EmployerKey,
			personCoverage.Rate,
			personCoverage.RatePer,
			personCoverage.TaxFlag,
			personCoverage.BillingCode,
			personCoverage.ReasonID,
			personCoverage.ReasonText,
			personCoverage.PriorCoverageMonth,
			personCoverage.DataChangeDate,
			personCoverage.AuditLogonID
		INTO	#Coverage1 
		FROM	PersonCoverage 
		WHERE	0=1

		INSERT INTO   #Coverage1 
		SELECT 	personCoverage.PersonsCoverageID,
			personCoverage.PersonsID,
			personCoverage.ProductsID,
			personCoverage.OptionsID,
			personCoverage.EmployersID,
			personCoverage.eeCoverageLevelsID,
			personCoverage.CoverageBeginDate,
			personCoverage.CoverageChangeDate,
			personCoverage.CoverageEndDate,
			personCoverage.TerminationAssignmentDate,
			personCoverage.ProductStartDate,
			personCoverage.CarrierStartDate,
			personCoverage.CarrierTerminationDate,
			personCoverage.ProdOptCovTerminationDate,
			personCoverage.CoverageCostChangeDate,
			personCoverage.PseudoSSN,
			personCoverage.eeElectionTypeID,
			personCoverage.eeEventID,
			personCoverage.EventDate,
			personCoverage.PCPName1,
			personCoverage.PCPName2,
			personCoverage.EstPCP1Patient,
			personCoverage.EstPCP2Patient,
			personCoverage.AssignmentDate,
			personCoverage.PayPeriodCostPre,
			personCoverage.PayPeriodCostPost,
			personCoverage.GoalAmount,
			personCoverage.MonthlyCostPre,
			personCoverage.MonthlyCostPost,
			personCoverage.MonthlyPremium,
			personCoverage.Volume,
			personCoverage.EmployerKey,
			personCoverage.Rate,
			personCoverage.RatePer,
			personCoverage.TaxFlag,
			personCoverage.BillingCode,
			personCoverage.ReasonID,
			personCoverage.ReasonText,
			personCoverage.PriorCoverageMonth,
			personCoverage.DataChangeDate,
			personCoverage.AuditLogonID
 
		FROM	PersonCoverage 
				INNER JOIN Persons ON Persons.PersonsID = PersonCoverage.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = Persons.EmployersLocationID
		WHERE	PersonCoverage.EmployersID = @EmployersID 
				AND CoverageChangeDate <@temprundate 
           			AND (CoverageEndDate is null or CoverageEndDate >= @Rundate)	--jchospail  modified on 4/23/02 ttweb 1443
				AND EA.AdministrationID = @AdminID
				AND PersonCoverage.ProductsID = @ProductsID -- Added on 7/24/2002 by Jchospail

		CREATE TABLE #TempAppPersonCoverageDistinctTable 
				(PersonsCoverageID int, 
				SaveOrder int)
 
		INSERT INTO 	#TempAppPersonCoverageDistinctTable
		SELECT  AppPersonCoverage.PersonsCoverageID, MAX(AppPersonCoverage.SaveOrder)
		FROM   	AppPersonCoverage
		WHERE   AppPersonCoverage.EmployersID = @EmployersID
				AND AppPersonCoverage.eeApprovalFlagID = 1
				AND AppPersonCoverage.CoverageChangeDate < @temprundate
				AND SaveOrder IS NOT NULL
				AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail on 7/24/2002
		GROUP BY AppPersonCoverage.PersonsCoverageID
	
		INSERT INTO 	#TempAppPersonCoverageDistinctTable
		SELECT  AppPersonCoverage.PersonsCoverageID, AppPersonCoverage.SaveOrder
		FROM   	AppPersonCoverage
		WHERE   AppPersonCoverage.eeApprovalFlagID = 1
				AND AppPersonCoverage.CoverageChangeDate < @temprundate
				AND AppPersonCoverage.SaveOrder IS NULL
				AND AppPersonCoverage.PersonsCoverageID NOT IN (
					SELECT 	#TempAppPersonCoverageDistinctTable.PersonsCoverageID
					FROM 	#TempAppPersonCoverageDistinctTable)
				AND AppPersonCoverage.ProductsID = @ProductsID -- jchospail on 7/24/2002
		GROUP BY AppPersonCoverage.PersonsCoverageID,AppPersonCoverage.SaveOrder

		SELECT	appPersonCoverage.AppPersonRecordID,
			appPersonCoverage.PersonsCoverageID,
			appPersonCoverage.PersonsID,
			appPersonCoverage.ProductsID,
			appPersonCoverage.OptionsID,
			appPersonCoverage.EmployersID,
			appPersonCoverage.eeCoverageLevelsID,
			appPersonCoverage.CoverageBeginDate,
			appPersonCoverage.CoverageChangeDate,
			appPersonCoverage.CoverageEndDate,
			appPersonCoverage.TerminationAssignmentDate,
			appPersonCoverage.ProductStartDate,
			appPersonCoverage.CarrierStartDate,
			appPersonCoverage.CarrierTerminationDate,
			appPersonCoverage.ProdOptCovTerminationDate,
			appPersonCoverage.CoverageCostChangeDate,
			appPersonCoverage.PseudoSSN,
			appPersonCoverage.eeElectionTypeID,
			appPersonCoverage.eeEventID,
			appPersonCoverage.EventDate,
			appPersonCoverage.PCPName1,
			appPersonCoverage.PCPName2,
			appPersonCoverage.EstPCP1Patient,
			appPersonCoverage.EstPCP2Patient,
			appPersonCoverage.AssignmentDate,
			appPersonCoverage.GoalAmount,
			appPersonCoverage.PayPeriodCostPre,
			appPersonCoverage.PayPeriodCostPost,
			appPersonCoverage.MonthlyCostPre,
			appPersonCoverage.MonthlyCostPost,
			appPersonCoverage.MonthlyPremium,
			appPersonCoverage.Volume,
			appPersonCoverage.EmployerKey,
			appPersonCoverage.eeApprovalFlagID,
			appPersonCoverage.ApprovedBy,
			appPersonCoverage.ApprovalDate,
			appPersonCoverage.RejectionReason,
			appPersonCoverage.ProofDocument,
			appPersonCoverage.ProofSubmissionDate,
			appPersonCoverage.ProofRequiredDate,
			appPersonCoverage.Rate,
			appPersonCoverage.RatePer,
			appPersonCoverage.PendingFlag,
			appPersonCoverage.SaveOrder,
			appPersonCoverage.TaxFlag,
			appPersonCoverage.BillingCode,
			appPersonCoverage.ReasonID,
			appPersonCoverage.ReasonText,
			appPersonCoverage.PriorCoverageMonth,
			appPersonCoverage.DataChangeDate,
			appPersonCoverage.AuditLogonID
 
		INTO 	#TmpConsolidated
		FROM   	AppPersonCoverage 
				INNER JOIN #TempAppPersonCoverageDistinctTable 
					ON AppPersonCoverage.PersonsCoverageID = #TempAppPersonCoverageDistinctTable.PersonsCoverageID 
					AND AppPersonCoverage.SaveOrder = #TempAppPersonCoverageDistinctTable.SaveOrder
				INNER JOIN Persons P ON P.PersonsID = AppPersonCoverage.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE  AppPersonCoverage.EmployersID = @EmployersID 
			  	AND AppPersonCoverage.eeApprovalFlagID = 1 
  				AND AppPersonCoverage.CoverageChangeDate < @temprundate
			      	AND (CoverageEndDate is null or CoverageEndDate >= @Rundate)	--jchospail  modified on 4/23/02 ttweb 1443	
	          		AND AppPersonCoverage.ProductsID = @ProductsID -- Added on 7/24/2002 by Jchospail
				AND EA.AdministrationID = @AdminID
		

		DELETE FROM #Coverage1 
		WHERE	PersonsCoverageID in (Select PersonsCoverageID from #TmpConsolidated)


		INSERT INTO	#Coverage1 
		SELECT 	PersonsCoverageID,
			PersonsID,
			ProductsID,
			OptionsID,
			EmployersID,
			eeCoverageLevelsID,
			CoverageBeginDate,
			CoverageChangeDate,
			CoverageEndDate,
			TerminationAssignmentDate,
			ProductStartDate,
			CarrierStartDate,
			CarrierTerminationDate,
			ProdOptCovTerminationDate,
			CoverageCostChangeDate,
			PseudoSSN,
			eeElectionTypeID,
			eeEventID,
			EventDate,
			PCPName1,
			PCPName2,
			EstPCP1Patient,
			EstPCP2Patient,
			AssignmentDate,
			PayPeriodCostPre,
			PayPeriodCostPost,
			GoalAmount,
			MonthlyCostPre,
			MonthlyCostPost,
			MonthlyPremium,
			Volume,
			EmployerKey,
			Rate,
			RatePer,
			TaxFlag,
			BillingCode,
			ReasonID,
			ReasonText,
			PriorCoverageMonth,
			DataChangeDate,
			AuditLogonID

		FROM	#TmpConsolidated

		INSERT INTO 	#tmp1 
		SELECT	#Coverage1.EmployersID , 
			Employers.Name, 
			Options.CarriersID, 
			Carriers.Name , 
			#Coverage1.PersonsCoverageID, 
			#Coverage1.ProductsID , 
			Products.ProductName,
			Products.eeProductTypeID, 
	    		#Coverage1.OptionsID,
			Options.OptionName, 
			#Coverage1.eeCoverageLevelsID, 
			OptionsCoverageLevels.CoverageName , 
			#Coverage1.CoverageBeginDate, 
			#Coverage1.CoverageChangeDate, 
			#Coverage1.CoverageEndDate, 
			#Coverage1.MonthlyPremium, 
			#Coverage1.Rate , 
			#Coverage1.Volume, 
	    		Options.CostAgeReduceRuleID, 
			#Coverage1.PersonsID, 
			Persons.DateOfBirth, 
			Products.ProductPlanStartDate, 
			Persons.eeClassID, 
			Classes.ClassName , 
			NULL, 
			NULL,
			Products.BaseDateForCostAgeCalculationID,
			EventDate

		FROM 	#Coverage1 
				INNER JOIN  Employers ON #Coverage1.EmployersID = Employers.EmployersID 
				INNER  JOIN  Options ON  #Coverage1.OptionsID = Options.OptionsID AND #Coverage1.EmployersID = Options.EmployersID 
				INNER JOIN Carriers ON Options.CarriersID = Carriers.CarriersID 
				INNER JOIN  Products ON #Coverage1.ProductsID = Products.ProductsID AND #Coverage1.EmployersID = Products.EmployersID 
					AND Options.ProductsID = Products. ProductsID
				INNER JOIN Persons ON #Coverage1.PersonsID = Persons.PersonsID 
				INNER JOIN Classes ON Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
				LEFT OUTER JOIN OptionsCoverageLevels ON #Coverage1.OptionsID = OptionsCoverageLevels.OptionsID AND 
		    		#Coverage1.EmployersID = OptionsCoverageLevels.EmployersID AND #Coverage1.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID
		WHERE	Options.optoutflag <> 1 
				AND Carriers.CarriersID = @eeCarriersID 
				AND Products.ProductsID = @ProductsID -- jchospail 6/4/2002

		DECLARE  PREMIUM_CUR  CURSOR Fast_Forward FOR 

		SELECT 	PersonsCoverageID, 
			EmployersID, 
			ProductsID, 
			OptionsID , 
			EventDate, 
			CoverageChangeDate,  
			PersonsID , 
			AgeFieldID, 
			ProductPlanStartDate, 
			CostAgeReduceRuleID  
		FROM	#tmp1 
		WHERE	CostAgeReduceRuleID IS NOT NULL

		OPEN PREMIUM_CUR

		FETCH NEXT FROM	PREMIUM_CUR 
			INTO 	@PersonsCoverageID, 
				@EmployersID, 
				@ProductsID, 
				@OptionsID , 
				@EventDate, 
				@CoverageChangeDate,  
				@PersonsID , 
				@AgeFieldID, 
				@ProductPlanStartDate, 
				@CostAgeReduceRuleID

		WHILE @@fetch_status = 0
			BEGIN		
		
				SET @Age = 0
				SET @AgeRange = ""

				SELECT 	@intAgeMaxConfigured = max(Age), @intAgeMinConfigured = min(Age)
				FROM	ageReduceValues
				WHERE	ageReduceRulesID = @CostAgeReduceRuleID

				EXEC	Util_AgeCalculate @EmployersID,@PersonsID,@ProductsID,@OptionsID,@EventDate,@CoverageChangeDate,@NextYearFlag,0,@Age Output
						
				IF (@Age < @intAgeMinConfigured)
					SET @AgeRange = '1-' + cast(@intAgeMinConfigured - 1 AS varchar)
				ELSE IF (@Age >= @intAgeMaxConfigured)
					SET @AgeRange = cast(@intAgeMaxConfigured as varchar) + ' And Above'
				ELSE
					SELECT	@AgeRange = (convert(varchar, Ag1.Age) + '-' + convert(varchar, Ag2.Age-1)) 
					FROM 	AgeReduceValues Ag1, AgeReduceValues Ag2 
					WHERE 	Ag1.AgeReduceRulesID = @CostAgeReduceRuleID 
							AND Ag2.AgeReduceRulesID = @CostAgeReduceRuleID and Ag1.Age = ( select max( AgeReduceValues.Age) from AgeReduceValues where AgeReduceValues.Age <= @Age 
							AND AgeReduceValues.AgeReduceRulesID = @CostAgeReduceRuleID) and Ag2.Age = ( select min( AgeReduceValues.Age) from AgeReduceValues where AgeReduceValues.Age > @Age 
							AND AgeReduceValues.AgeReduceRulesID = @CostAgeReduceRuleID) 

				UPDATE 	#tmp1 
				SET 	age = @age , AgeRange = @AgeRange 
				WHERE 	PersonsCoverageID = @PersonsCoverageID
		
				FETCH NEXT FROM PREMIUM_CUR 
					INTO 	@PersonsCoverageID, 
						@EmployersID, 
						@ProductsID, 
						@OptionsID , 
						@EventDate, 
						@CoverageChangeDate,  
						@PersonsID , 
						@AgeFieldID, 
						@ProductPlanStartDate, 
						@CostAgeReduceRuleID
		
			END

		UPDATE  #tmp1 
		SET  	AgeRange = 'All Range'  
		WHERE 	AgeRange IS NULL

		SET NOCOUNT OFF

		SELECT 	ProductName,
			OptionName,
			CoverageName,	 
			COUNT(PersonsCoverageID) AS Num, 
			SUM(MonthlyPremium) AS TotalPremium,  
			SUM(Volume) TotalVolume, 
			AgeRange 
		FROM	#tmp1
		GROUP BY ProductName,OptionName,CoverageName,AgeRange 

		DROP TABLE	#tmp1
		DROP TABLE 	#Coverage1
		DROP TABLE 	#TmpConsolidated
		DEALLOCATE	PREMIUM_CUR 

	END 

ELSE
	
	BEGIN	
		SET @NextYearFlag = 1

		CREATE TABLE #Nexttmp1 
				(EmployersID int not null , 
				EmployerName varchar(150) not null , 
				eeCarriersID int not null , 
				CarriersName varchar(150) not null , 
				PersonsCoverageID int not null , 
				ProductsID int not null , 
				ProductName varchar(50), 
				eeProductTypeID int not null, 
				OptionsID int not null ,
				OptionName varchar(255) not null , 
				eeCoverageLevelsID int , 
				CoverageName varchar(150) , 
				CoverageBeginDate smalldatetime , 
				CoverageChangeDate smalldatetime , 
				CoverageEndDate smalldatetime , 
				MonthlyPremium float(8) , 
				Rate float(8) , 
				Volume float , 
				CostAgeReduceRuleID int , 
				PersonsID int not null , 
				DateOfBirth smalldatetime , 
				ProductPlanStartDate smalldatetime , 
				eeClassID int , 
				ClassName varchar(150) , 
				Age int , 
				AgeRange varchar(150),  
				AgeFieldID int, 
				EventDate smalldatetime)
		
		SELECT	NextYearPersonCoverage.PersonsCoverageID,
			NextYearPersonCoverage.PersonsID,
			NextYearPersonCoverage.ProductsID,
			NextYearPersonCoverage.OptionsID,
			NextYearPersonCoverage.EmployersID,
			NextYearPersonCoverage.eeCoverageLevelsID,
			NextYearPersonCoverage.CoverageBeginDate,
			NextYearPersonCoverage.CoverageChangeDate,
			NextYearPersonCoverage.CoverageEndDate,
			NextYearPersonCoverage.TerminationAssignmentDate,
			NextYearPersonCoverage.ProductStartDate,
			NextYearPersonCoverage.CarrierStartDate,
			NextYearPersonCoverage.CarrierTerminationDate,
			NextYearPersonCoverage.ProdOptCovTerminationDate,
			NextYearPersonCoverage.CoverageCostChangeDate,
			NextYearPersonCoverage.PseudoSSN,
			NextYearPersonCoverage.eeElectionTypeID,
			NextYearPersonCoverage.eeEventID,
			NextYearPersonCoverage.EventDate,
			NextYearPersonCoverage.PCPName1,
			NextYearPersonCoverage.PCPName2,
			NextYearPersonCoverage.EstPCP1Patient,
			NextYearPersonCoverage.EstPCP2Patient,
			NextYearPersonCoverage.AssignmentDate,
			NextYearPersonCoverage.PayPeriodCostPre,
			NextYearPersonCoverage.PayPeriodCostPost,
			NextYearPersonCoverage.GoalAmount,
			NextYearPersonCoverage.MonthlyCostPre,
			NextYearPersonCoverage.MonthlyCostPost,
			NextYearPersonCoverage.MonthlyPremium,
			NextYearPersonCoverage.Volume,
			NextYearPersonCoverage.EmployerKey,
			NextYearPersonCoverage.Rate,
			NextYearPersonCoverage.RatePer,
			NextYearPersonCoverage.TaxFlag,
			NextYearPersonCoverage.BillingCode,
			NextYearPersonCoverage.ConfirmationFlag,
			NextYearPersonCoverage.ConfirmationDateTime,
			NextYearPersonCoverage.ReasonID,
			NextYearPersonCoverage.ReasonText,
			NextYearPersonCoverage.PriorCoverageMonth,
			NextYearPersonCoverage.DataChangeDate,
			NextYearPersonCoverage.AuditLogonID
		INTO	#NextCoverage1 
		FROM	NextYearPersonCoverage 
		WHERE	0=1

		INSERT INTO   #NextCoverage1 
		SELECT 	NextYearPersonCoverage.PersonsCoverageID,
			NextYearPersonCoverage.PersonsID,
			NextYearPersonCoverage.ProductsID,
			NextYearPersonCoverage.OptionsID,
			NextYearPersonCoverage.EmployersID,
			NextYearPersonCoverage.eeCoverageLevelsID,
			NextYearPersonCoverage.CoverageBeginDate,
			NextYearPersonCoverage.CoverageChangeDate,
			NextYearPersonCoverage.CoverageEndDate,
			NextYearPersonCoverage.TerminationAssignmentDate,
			NextYearPersonCoverage.ProductStartDate,
			NextYearPersonCoverage.CarrierStartDate,
			NextYearPersonCoverage.CarrierTerminationDate,
			NextYearPersonCoverage.ProdOptCovTerminationDate,
			NextYearPersonCoverage.CoverageCostChangeDate,
			NextYearPersonCoverage.PseudoSSN,
			NextYearPersonCoverage.eeElectionTypeID,
			NextYearPersonCoverage.eeEventID,
			NextYearPersonCoverage.EventDate,
			NextYearPersonCoverage.PCPName1,
			NextYearPersonCoverage.PCPName2,
			NextYearPersonCoverage.EstPCP1Patient,
			NextYearPersonCoverage.EstPCP2Patient,
			NextYearPersonCoverage.AssignmentDate,
			NextYearPersonCoverage.PayPeriodCostPre,
			NextYearPersonCoverage.PayPeriodCostPost,
			NextYearPersonCoverage.GoalAmount,
			NextYearPersonCoverage.MonthlyCostPre,
			NextYearPersonCoverage.MonthlyCostPost,
			NextYearPersonCoverage.MonthlyPremium,
			NextYearPersonCoverage.Volume,
			NextYearPersonCoverage.EmployerKey,
			NextYearPersonCoverage.Rate,
			NextYearPersonCoverage.RatePer,
			NextYearPersonCoverage.TaxFlag,
			NextYearPersonCoverage.BillingCode,
			NextYearPersonCoverage.ConfirmationFlag,
			NextYearPersonCoverage.ConfirmationDateTime,
			NextYearPersonCoverage.ReasonID,
			NextYearPersonCoverage.ReasonText,
			NextYearPersonCoverage.PriorCoverageMonth,
			NextYearPersonCoverage.DataChangeDate,
			NextYearPersonCoverage.AuditLogonID
		FROM	NextYearPersonCoverage 
				INNER JOIN NextYearProducts ON NextYearPersonCoverage.ProductsID = NextYearProducts.ProductsID
				INNER JOIN Persons ON Persons.PersonsID = NextYearPersonCoverage.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = Persons.EmployersLocationID
		WHERE	NextYearPersonCoverage.EmployersID = @EmployersID 
				AND EA.AdministrationID = @AdminID
				AND NextYearPersonCoverage.ProductsID = @ProductsID 
				AND ((NextYearPersonCoverage.CoverageEndDate > NextYearPersonCoverage.CoverageChangeDate  AND NextYearPersonCoverage.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR NextYearPersonCoverage.CoverageEndDate IS NULL) -- 11/7/2002
		
		DELETE FROM #NextCoverage1 
		WHERE	#NextCoverage1.PersonsCoverageID IN (
				SELECT 	PersonsCoverageID 
				FROM	NextYearPendingPersCoverage NP
				WHERE 	NP.eeApprovalFlagID = 1)
				
		INSERT INTO #NextCoverage1
		SELECT 	PersonsCoverageID,
			NextYearPendingPersCoverage.PersonsID,
			NextYearPendingPersCoverage.ProductsID,
			NextYearPendingPersCoverage.OptionsID,
			NextYearPendingPersCoverage.EmployersID,
			NextYearPendingPersCoverage.eeCoverageLevelsID,
			NextYearPendingPersCoverage.CoverageBeginDate,
			NextYearPendingPersCoverage.CoverageChangeDate,
			NextYearPendingPersCoverage.CoverageEndDate,
			NextYearPendingPersCoverage.TerminationAssignmentDate,
			NextYearPendingPersCoverage.ProductStartDate,
			NextYearPendingPersCoverage.CarrierStartDate,
			NextYearPendingPersCoverage.CarrierTerminationDate,
			NextYearPendingPersCoverage.ProdOptCovTerminationDate,
			NextYearPendingPersCoverage.CoverageCostChangeDate,
			NextYearPendingPersCoverage.PseudoSSN,
			NextYearPendingPersCoverage.eeElectionTypeID,
			NextYearPendingPersCoverage.eeEventID,
			NextYearPendingPersCoverage.EventDate,
			NextYearPendingPersCoverage.PCPName1,
			NextYearPendingPersCoverage.PCPName2,
			NextYearPendingPersCoverage.EstPCP1Patient,
			NextYearPendingPersCoverage.EstPCP2Patient,
			NextYearPendingPersCoverage.AssignmentDate,
			NextYearPendingPersCoverage.PayPeriodCostPre,
			NextYearPendingPersCoverage.PayPeriodCostPost,
			NextYearPendingPersCoverage.GoalAmount,
			NextYearPendingPersCoverage.MonthlyCostPre,
			NextYearPendingPersCoverage.MonthlyCostPost,
			NextYearPendingPersCoverage.MonthlyPremium,
			NextYearPendingPersCoverage.Volume,
			NextYearPendingPersCoverage.EmployerKey,
			NextYearPendingPersCoverage.Rate,
			NextYearPendingPersCoverage.RatePer,
			NextYearPendingPersCoverage.TaxFlag,
			NextYearPendingPersCoverage.BillingCode,
			NextYearPendingPersCoverage.ConfirmationFlag,
			NextYearPendingPersCoverage.ConfirmationDateTime,
			NextYearPendingPersCoverage.ReasonID,
			NextYearPendingPersCoverage.ReasonText,
			NextYearPendingPersCoverage.PriorCoverageMonth,
			NextYearPendingPersCoverage.DataChangeDate,
			NextYearPendingPersCoverage.AuditLogonID 
		FROM	NextYearPendingPersCoverage 
				INNER JOIN NextYearProducts ON NextYearPendingPersCoverage.ProductsID = NextYearProducts.ProductsID
				INNER JOIN Persons P ON P.PersonsID = NextYearPendingPersCoverage.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		WHERE  	NextYearPendingPersCoverage.EmployersID = @EmployersID 
			  	AND NextYearPendingPersCoverage.eeApprovalFlagID = 1 
				AND NextYearPendingPersCoverage.ProductsID = @ProductsID -- Added on 7/24/2002 by Jchospail
				AND EA.AdministrationID = @AdminID
				AND ((NextYearPendingPersCoverage.CoverageEndDate > NextYearPendingPersCoverage.CoverageChangeDate  AND NextYearPendingPersCoverage.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR NextYearPendingPersCoverage.CoverageEndDate IS NULL) -- 11/7/2002
					
		INSERT INTO 	#Nexttmp1 
		SELECT	#NextCoverage1.EmployersID , 
			Employers.Name, 
			NextYearOptions.CarriersID, 
			Carriers.Name , 
			#NextCoverage1.PersonsCoverageID, 
			#NextCoverage1.ProductsID , 
			NextYearProducts.ProductName,
			NextYearProducts.eeProductTypeID, 
	    		#NextCoverage1.OptionsID,
			NextYearOptions.OptionName, 
			#NextCoverage1.eeCoverageLevelsID, 
			NextYearOptionsCvgLevels.CoverageName , 
			#NextCoverage1.CoverageBeginDate, 
	    		#NextCoverage1.CoverageChangeDate, 
			#NextCoverage1.CoverageEndDate, 
			#NextCoverage1.MonthlyPremium, 
			#NextCoverage1.Rate , 
			#NextCoverage1.Volume, 
			NextYearOptions.CostAgeReduceRuleID, 
			#NextCoverage1.PersonsID, 
			Persons.DateOfBirth, 
			NextYearProducts.ProductPlanStartDate, 
			Persons.eeClassID, 
			Classes.ClassName , 
			NULL, 
			NULL,
			NextYearProducts.BaseDateForCostAgeCalculationID,
			EventDate
		FROM 	#NextCoverage1 
				INNER JOIN  Employers ON #NextCoverage1.EmployersID = Employers.EmployersID 
				INNER  JOIN  NextYearOptions ON  #NextCoverage1.OptionsID = NextYearOptions.OptionsID AND #NextCoverage1.EmployersID = NextYearOptions.EmployersID 
				INNER JOIN Carriers ON NextYearOptions.CarriersID = Carriers.CarriersID 
				INNER JOIN  NextYearProducts ON #NextCoverage1.ProductsID = NextYearProducts.ProductsID AND #NextCoverage1.EmployersID = NextYearProducts.EmployersID 
					AND NextYearOptions.ProductsID = NextYearProducts. ProductsID
				INNER JOIN Persons ON #NextCoverage1.PersonsID = Persons.PersonsID 
				INNER JOIN Classes ON Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
				LEFT OUTER JOIN NextYearOptionsCvgLevels ON #NextCoverage1.OptionsID = NextYearOptionsCvgLevels.OptionsID 
					AND #NextCoverage1.EmployersID = NextYearOptionsCvgLevels.EmployersID AND #NextCoverage1.eeCoverageLevelsID = NextYearOptionsCvgLevels.eeCoverageLevelsID
		WHERE	NextYearOptions.optoutflag <> 1 
				AND Carriers.CarriersID = @eeCarriersID 
				AND NextYearProducts.ProductsID = @ProductsID 
				AND ( DATEDIFF(DD,Persons.TerminationDate,GetDate()) < 0 OR DATEDIFF(DD,Persons.TerminationDate,GetDate()) = 0 OR Persons.TerminationDate IS NULL)
				AND ((#NextCoverage1.CoverageEndDate > #NextCoverage1.CoverageChangeDate  AND #NextCoverage1.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR #NextCoverage1.CoverageEndDate IS NULL) -- 11/7/2002
	
		DECLARE  PREMIUM_CUR  CURSOR Fast_Forward FOR 
			SELECT 	PersonsCoverageID, 
				EmployersID, 
				ProductsID, 
				OptionsID , 
				EventDate, 
				CoverageChangeDate,  
				PersonsID , 
				AgeFieldID, 
				ProductPlanStartDate, 
				CostAgeReduceRuleID  
			FROM	#Nexttmp1 
			WHERE	CostAgeReduceRuleID IS NOT NULL
	
		OPEN PREMIUM_CUR
			
		FETCH NEXT FROM PREMIUM_CUR 
			INTO 	@PersonsCoverageID, 
				@EmployersID, 
				@ProductsID, 
				@OptionsID , 
				@EventDate, 
				@CoverageChangeDate,  
				@PersonsID , 
				@AgeFieldID, 
				@ProductPlanStartDate, 
				@CostAgeReduceRuleID
	
		WHILE @@fetch_status = 0
			BEGIN		
				SET @Age = 0
				SET @AgeRange = ""
		
				SELECT 	@intAgeMaxConfigured = max(Age), @intAgeMinConfigured = min(Age)
				FROM	ageReduceValues
				WHERE	ageReduceRulesID = @CostAgeReduceRuleID
		
				EXEC	Util_AgeCalculate @EmployersID,@PersonsID,@ProductsID,@OptionsID,@EventDate,@CoverageChangeDate,@NextYearFlag,0,@Age Output
						
				IF (@Age < @intAgeMinConfigured)
					SET @AgeRange = '1-' + cast(@intAgeMinConfigured - 1 AS varchar)
				ELSE IF (@Age >= @intAgeMaxConfigured)
					SET @AgeRange = cast(@intAgeMaxConfigured as varchar) + ' And Above'
				ELSE
					SELECT	@AgeRange = (convert(varchar, Ag1.Age) + '-' + convert(varchar, Ag2.Age-1)) 
					FROM 	AgeReduceValues Ag1, AgeReduceValues Ag2 
					WHERE 	Ag1.AgeReduceRulesID = @CostAgeReduceRuleID 
							AND Ag2.AgeReduceRulesID = @CostAgeReduceRuleID and Ag1.Age = ( select max( AgeReduceValues.Age) from AgeReduceValues where AgeReduceValues.Age <= @Age 
							AND AgeReduceValues.AgeReduceRulesID = @CostAgeReduceRuleID) and Ag2.Age = ( select min( AgeReduceValues.Age) from AgeReduceValues where AgeReduceValues.Age > @Age 
							AND AgeReduceValues.AgeReduceRulesID = @CostAgeReduceRuleID) 
		
		
				UPDATE 	#Nexttmp1 
				SET 	age = @age , AgeRange = @AgeRange 
				WHERE 	PersonsCoverageID = @PersonsCoverageID
		
				FETCH NEXT FROM PREMIUM_CUR 
					INTO 	@PersonsCoverageID, 
						@EmployersID, 
						@ProductsID, 
						@OptionsID , 
						@EventDate, 
						@CoverageChangeDate,  
						@PersonsID , 
						@AgeFieldID, 
						@ProductPlanStartDate, 
						@CostAgeReduceRuleID
		
			END
	
		UPDATE  #Nexttmp1 
		SET  	AgeRange = 'All Range'  
		WHERE 	AgeRange IS NULL
	
		SET NOCOUNT OFF
	
		SELECT 	ProductName,
			OptionName,
			CoverageName,	 
			COUNT(PersonsCoverageID) AS Num, 
			SUM(MonthlyPremium) AS TotalPremium,  
			SUM(Volume) TotalVolume, 
			AgeRange 
		FROM	#Nexttmp1
		GROUP BY ProductName,OptionName,CoverageName,AgeRange 
	
		DEALLOCATE	PREMIUM_CUR 
		DROP TABLE	#Nexttmp1
		DROP TABLE 	#NextCoverage1
	END
		
GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


