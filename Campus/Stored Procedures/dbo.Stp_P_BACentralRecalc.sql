if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_BACentralRecalc]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_BACentralRecalc]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_P_BACentralRecalc]
	(
		@intBACentralRecalcID 		int,
		@intEmployersID 			int,
		@intPlanYear				int,
		@intProductsID				int,
		@intOptionsID				int,
		@inteeCoverageLevelsID		int,
		@inteeClassID				int,
		@intEmployersLocationID		int,
		@intTotalElections			int,
		@intDebugPrint				int = 0
	)
AS

/********************************************************************************
FOR:		BACentral
CAMPUS VERSION: 7.48655
DATE CREATED:	[3/6/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY			DESCRIPTION
1/24/2008	Richard W Collins	Added -1 minute / +1 minute to WHERE Clause on Start / End
								date checks for counting # of recalced elections
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON
DECLARE @dteStartTime as datetime
DECLARE @dteEndTime as datetime
DECLARE @intAuditLogonID as int
DECLARE @intRecalcElections as int
DECLARE @intRecalcsTotal as int
DECLARE @intRecalcsCount as int
DECLARE @intCurrentProduct as int
DECLARE @intCurrentPerson as int
DECLARE @varSQL as varchar(8000) 

SET @intRecalcsTotal = 0
SET @intRecalcsCount = 0
SET @intCurrentProduct = 0
SET @intCurrentPerson = 0
SET @intRecalcElections = 0
SET @intAuditLogonID = -90
SET @varSQL = ''

/* Start Test Code--

*/ -- End Test Code --



/*********************************
	Scenario #1
	One product, All Persons
**********************************/

IF(@intProductsID > 0 AND @intOptionsID = 0 AND @inteeCoverageLevelsID = 0 AND @inteeClassID = 0 AND @intEmployersLocationID = 0)
BEGIN

	-- Record Starting time
	SET @dteStartTime = getdate()

	-- RECALC
	IF(@intDebugPrint = 0)
	BEGIN
		EXEC Stp_p_ReCalculateCost	0, -- All Persons
									@intProductsID, -- Current product
									@intPlanYear, -- 1 = Current Year, 2 = Next Year
									0, -- Display Flag
									@intAuditLogonID -- AuditLogonID
	END
	ELSE
	BEGIN
		PRINT 'Scenario #1'
		PRINT 'ProductsID = ' + Cast(@intProductsID as varchar)
		PRINT 'PlanYear = ' + Cast(@intPlanYear as varchar)
	END

	-- Record Ending Time								
	SET @dteEndTime = getdate()							
	
	/**** RECORD ACTUAL RECORDS RECALCED ****/
	
	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	PersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)
	
	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	AppPersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	PendingPersCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)
	
	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	NextYearPersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	NextYearPendingPersCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)	

	-- Log Recalc Results
	GOTO RecordResults
END


/*********************************
	Scenario #2
	All Products, All Persons
**********************************/

IF(@intProductsID = 0 AND @intOptionsID = 0 AND @inteeCoverageLevelsID = 0 AND @inteeClassID = 0 AND @intEmployersLocationID = 0)
BEGIN

	CREATE TABLE #Prod
	(
		RecordID int Identity(1,1),
		ProductsID int
	)

	IF(@intPlanYear = 1)
	BEGIN
		INSERT INTO #Prod (ProductsID)
		SELECT ProductsID FROM Products WHERE EmployersID = @intEmployersID
	END
	ELSE
	BEGIN
		INSERT INTO #Prod (ProductsID)
		SELECT ProductsID FROM NextYearProducts WHERE EmployersID = @intEmployersID
	END
	
	SELECT @intRecalcsTotal = COUNT(*)
	FROM #Prod
	
	IF(@intDebugPrint != 0)
		PRINT 'Scenario #2'
		
	-- Record Starting time
	SET @dteStartTime = getdate()
	
	WHILE(@intRecalcsCount < @intRecalcsTotal)
	BEGIN
	
		SET @intRecalcsCount = @intRecalcsCount + 1
		
		SELECT 	@intCurrentProduct = ProductsID
		FROM	#Prod t
		WHERE	t.RecordID = @intRecalcsCount
		
		
	-- RECALC
		IF(@intDebugPrint = 0)
		BEGIN
			EXEC Stp_p_ReCalculateCost	0, -- All Persons
										@intCurrentProduct, -- Current product
										@intPlanYear, -- 1 = Current Year, 2 = Next Year
										0, -- Display Flag
										@intAuditLogonID -- AuditLogonID
		END
		ELSE
		BEGIN
			PRINT '---------------'
			PRINT 'ProductsID = ' + Cast(@intCurrentProduct as varchar)
			PRINT 'PlanYear = ' + Cast(@intPlanYear as varchar)
		
		END

		
	
	END

	-- Record Ending Time								
	SET @dteEndTime = getdate()		
	
	DROP TABLE #Prod
	
	/**** RECORD ACTUAL RECORDS RECALCED ****/

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	PersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)	

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	AppPersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)	
	
	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	PendingPersCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	NextYearPersonCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)	

	SELECT 	@intRecalcElections = COUNT(*) + @intRecalcElections
	FROM	NextYearPendingPersCoverage
	WHERE	AuditLogonID = @intAuditLogonID
	AND		DataChangeDate >= dateadd(n,-1,@dteStartTime)
	AND		DataChangeDate <= dateadd(n,1,@dteEndTime)	
	
	
		-- Log Recalc Results
	GOTO RecordResults
	
END



/*********************************
	Scenario #3
	Specific PersonsIDs depending on request
**********************************/

IF(@intProductsID > 0)
BEGIN

	CREATE TABLE #ProdPer
	(
		RecordID int Identity(1,1),
		ProductsID int,
		PersonsID int,
		OptionsID int
	)
	
	IF(@intPlanYear = 1)
	BEGIN
		SET @varSQL  = '
		INSERT 	INTO #ProdPer (ProductsID, PersonsID, OptionsID)
		SELECT 	PC.ProductsID, PC.PersonsID, PC.OptionsID
		FROM	AppPersonCoverage PC
				INNER JOIN Persons P
					ON P.[EmployersID] = PC.[EmployersID]
					AND P.[PersonsID] = PC.[PersonsID]
				LEFT JOIN #ProdPer t
					ON 	t.[PersonsID] = PC.[PersonsID]
					AND	t.[ProductsID] = PC.[ProductsID]
		WHERE	t.[PersonsID] IS NULL
		AND		t.[ProductsID] IS NULL
		AND		PC.ProductsID = ' +  cast(@intProductsID as varchar)
		
		IF(@intOptionsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
		END
		
		IF(@inteeCoverageLevelsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
		END
		
		IF(@intEmployersLocationID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
		END
		
		IF(@inteeClassID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
		END
		
		EXEC (@varSQL)

		if(@intDebugPrint != 0)
			PRINT (@varSQL)		
		
		
		SET @varSQL  = '
		INSERT 	INTO #ProdPer (ProductsID, PersonsID, OptionsID)
		SELECT 	PC.ProductsID, PC.PersonsID, PC.OptionsID
		FROM	PersonCoverage PC
				INNER JOIN Persons P
					ON P.[EmployersID] = PC.[EmployersID]
					AND P.[PersonsID] = PC.[PersonsID]
				LEFT JOIN #ProdPer t
					ON 	t.[PersonsID] = PC.[PersonsID]
					AND	t.[ProductsID] = PC.[ProductsID]
		WHERE	t.[PersonsID] IS NULL
		AND		t.[ProductsID] IS NULL
		AND		PC.ProductsID = ' +  cast(@intProductsID as varchar)

		IF(@intOptionsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
		END

		IF(@inteeCoverageLevelsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
		END

		IF(@intEmployersLocationID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
		END

		IF(@inteeClassID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
		END
				
		EXEC (@varSQL)
		
		if(@intDebugPrint != 0)
			PRINT (@varSQL)
		
		
		SET @varSQL  = '
		INSERT 	INTO #ProdPer (ProductsID, PersonsID, OptionsID)
		SELECT 	PC.ProductsID, PC.PersonsID, PC.OptionsID
		FROM	PendingPersCoverage PC
				INNER JOIN Persons P
					ON P.[EmployersID] = PC.[EmployersID]
					AND P.[PersonsID] = PC.[PersonsID]		
				LEFT JOIN #ProdPer t
					ON 	t.[PersonsID] = PC.[PersonsID]
					AND	t.[ProductsID] = PC.[ProductsID]
		WHERE	t.[PersonsID] IS NULL
		AND		t.[ProductsID] IS NULL
		AND		PC.ProductsID = ' +  cast(@intProductsID as varchar)

		IF(@intOptionsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
		END

		IF(@inteeCoverageLevelsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
		END

		IF(@intEmployersLocationID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
		END

		IF(@inteeClassID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
		END
				
		EXEC (@varSQL)
		
		if(@intDebugPrint != 0)
			PRINT (@varSQL)
			
				
		

	END
		
	IF(@intPlanYear = 2)
	BEGIN
		SET @varSQL  = '
		INSERT 	INTO #ProdPer (ProductsID, PersonsID, OptionsID)
		SELECT 	PC.ProductsID, PC.PersonsID, PC.OptionsID
		FROM	NextYearPersonCoverage PC
				INNER JOIN Persons P
					ON P.[EmployersID] = PC.[EmployersID]
					AND P.[PersonsID] = PC.[PersonsID]		
				LEFT JOIN #ProdPer t
					ON 	t.[PersonsID] = PC.[PersonsID]
					AND	t.[ProductsID] = PC.[ProductsID]
		WHERE	t.[PersonsID] IS NULL
		AND		t.[ProductsID] IS NULL
		AND		PC.ProductsID = ' +  cast(@intProductsID as varchar)
		
		IF(@intOptionsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
		END
		
		IF(@inteeCoverageLevelsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
		END
		
		IF(@intEmployersLocationID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
		END
		
		IF(@inteeClassID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
		END
		
		EXEC (@varSQL)
		
		if(@intDebugPrint != 0)
			PRINT (@varSQL)		
		
		SET @varSQL  = '
		INSERT 	INTO #ProdPer (ProductsID, PersonsID, OptionsID)
		SELECT 	PC.ProductsID, PC.PersonsID, PC.OptionsID
		FROM	NextYearPendingPersCoverage PC
				INNER JOIN Persons P
					ON P.[EmployersID] = PC.[EmployersID]
					AND P.[PersonsID] = PC.[PersonsID]		
				LEFT JOIN #ProdPer t
					ON 	t.[PersonsID] = PC.[PersonsID]
					AND	t.[ProductsID] = PC.[ProductsID]
		WHERE	t.[PersonsID] IS NULL
		AND		t.[ProductsID] IS NULL
		AND		PC.ProductsID = ' +  cast(@intProductsID as varchar)

		IF(@intOptionsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
		END

		IF(@inteeCoverageLevelsID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
		END

		IF(@intEmployersLocationID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
		END

		IF(@inteeClassID > 0)
		BEGIN
			SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
		END
				
		EXEC (@varSQL)

		if(@intDebugPrint != 0)
			PRINT (@varSQL)		
		
	END	
	
	if(@intDebugPrint != 0)
	BEGIN
		SELECT *
		FROM	#ProdPer t
	END
	
	SELECT @intRecalcsTotal = COUNT(*)
	FROM #ProdPer
	
	-- Remove unneeded records from Temp table - termed EEs with a term date in the past
	DELETE	t
	FROM	#ProdPer t
			INNER JOIN Persons P
				ON P.[PersonsID] = t.[PersonsID]
	WHERE 	P.[TerminationDate] < getdate()
	AND		P.[TerminationDate] IS NOT NULL
	
	
	-- Remove unneeded records from Temp table - Opt Out coverages
	DELETE	t
	FROM	#ProdPer t
			INNER JOIN Options O
				ON O.[ProductsID] = t.[ProductsID]
				AND O.[OptionsID] = t.[OptionsID]
	WHERE 	O.[OptOutFlag] = 1
	
	
	SET @intRecalcElections = 0
	SET @intRecalcsCount = 0
	
	IF(@intDebugPrint != 0)
		PRINT 'Scenario #3'
	
	-- Record Starting time
	SET @dteStartTime = getdate()
	

	
	IF(@intDebugPrint = 0)
	BEGIN
		PRINT '@intRecalcsCount = ' + Cast(@intRecalcsCount as varchar)
		PRINT '@intRecalcsTotal = ' + Cast(@intRecalcsTotal as varchar)
	END
	
	if(@intDebugPrint != 0)
	BEGIN
		SELECT *
		FROM	#ProdPer t
	END
	
	WHILE(@intRecalcsCount < @intRecalcsTotal)
	BEGIN
	
		SET @intRecalcsCount = @intRecalcsCount + 1
		SET @intCurrentProduct = 0
		SET @intCurrentPerson = 0
		
		SELECT 	@intCurrentProduct = t.ProductsID,
				@intCurrentPerson = t.PersonsID
		FROM	#ProdPer t
		WHERE	t.RecordID = @intRecalcsCount
		
		
		-- Check to see that we find a record for the given Product and Person
		IF(@intCurrentProduct > 0 and @intCurrentPerson > 0)
		BEGIN
			
			IF(@intDebugPrint = 0)
			BEGIN
				-- RECALC
				EXEC Stp_p_ReCalculateCost	@intCurrentPerson , -- All Persons
											@intCurrentProduct, -- Current product
											@intPlanYear, 		-- 1 = Current Year, 2 = Next Year
											0, 					-- Display Flag
											@intAuditLogonID 	-- AuditLogonID
			END
			ELSE
			BEGIN
				-- Debug Print
				PRINT '-------------'
				PRINT 'Recalc #' + CAST(@intRecalcsCount as varchar)
				PRINT 'PersonsID = ' + Cast(@intCurrentPerson  as varchar)
				PRINT 'ProductsID = ' + cast(@intCurrentProduct  as varchar)
				PRINT 'PlanYear = ' + cast(@intPlanYear as varchar)

			END
							
			SET @intRecalcElections = @intRecalcElections + 1
			
		END	
		
		
	END	
	
	-- Record Ending Time								
	SET @dteEndTime = getdate()		
		
	DROP TABLE #ProdPer
	
	
END



RecordResults:

IF(@intDebugPrint=0)
BEGIN
	UPDATE	B
	SET		RecalculatedElections = @intRecalcElections,
			StartDate = @dteStartTime,
			EndDate = @dteEndTime,
			ProcessFlag = 1
	FROM	BACentralRecalc B
	WHERE	BACentralRecalcID = @intBACentralRecalcID
END
ELSE
BEGIN
	PRINT '*********************'
	PRINT 'RecalculatedElections = ' + cast(@intRecalcElections as varchar)
	PRINT 'StartDate = ' + cast(@dteStartTime as varchar)
	PRINT 'EndDate = ' + cast( @dteEndTime as varchar)
	PRINT 'BACentralRecalcID = ' + cast(@intBACentralRecalcID as varchar)
	PRINT '*********************'
END



SET NOCOUNT ON




GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
