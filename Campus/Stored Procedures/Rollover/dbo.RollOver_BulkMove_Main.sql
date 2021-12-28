--if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_Main]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_Main]
--GO


/******************************************************************
Purpose :	This Proc is the main procedure driving YearEnd RollOver process.

Authors	:	Bobby Viall			07/17/2007

Modification History:  
  
	03/27/2009		Bobby Viall		TD #8980	Added @PlanStartDate to EXEC Rollover_BulkMove_MoveEmployer
	03/31/2009		Bobby Viall		Removed write to Mapper.RolloverLog

*******************************************************************/

-- EXEC RollOver_BulkMove_Main @EmployersID, @PlanStartDate, @bError OUTPUT


-- EXEC dba.StageToDBO

CREATE PROCEDURE STAGE.RollOver_BulkMove_Main (
    @EmployersID int, 
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT
)

AS


	DECLARE	@return int, 
    		@varSPName varchar(70),
    		@varMessage varchar(150),
    		@varErrorLogMsg varchar(150)

	SET NOCOUNT ON
	
	-- Start Write record to RollOverLog
	
	DECLARE @intTotalProducts 	as int
	DECLARE @intTotalElections	as int
	DECLARE @intRollOverLogID 	as int
	DECLARE @varMapperDB 		as varchar(20)
	DECLARE @varMapperSQL 		as varchar(2000)
	DECLARE @intMapperROLogID 	as int
	
	SET @intTotalProducts = 0
	SET @intTotalElections = 0
	
	/*
	-- Get Mapper DB Name
	SELECT 	@varMapperDB = SettingValue
	FROM   	MapperSettings
	WHERE	SettingName = 'RO_MapperDB'
	*/

	-- Get Products Count
	SELECT 	@intTotalProducts = COUNT(*)
	FROM   	NextYearProducts
	WHERE	EmployersID = @EmployersID
	AND 	ProductPlanStartDate = @PlanStartDate
	
	-- NY person Coverage Record Count
	SELECT 	@intTotalElections = @intTotalElections + COUNT(*)
	FROM	NextYearPersonCoverage NYPC
			INNER JOIN NextYearProducts PROD
				ON	PROD.[ProductsID] = NYPC.[ProductsID]
	WHERE 	NYPC.EmployersID = @EmployersID
	AND 	PROD.ProductPlanStartDate = @PlanStartDate
	
	-- NY Dependent Coverage Record Count
	SELECT 	@intTotalElections = @intTotalElections + COUNT(*)
	FROM	NextYearPersonCoverage NYPC
			INNER JOIN NextYearDependentCoverage NYDC 
				ON	NYDC.PersonsCoverageID = NYPC.PersonsCoverageID
			INNER JOIN NextYearProducts PROD
				ON	PROD.[ProductsID] = NYPC.[ProductsID]
	WHERE 	NYPC.EmployersID = @EmployersID
	AND 	PROD.ProductPlanStartDate = @PlanStartDate	
	
	-- NY NextYearPendingPersCoverage Record Count
	SELECT 	@intTotalElections = @intTotalElections + COUNT(*)
	FROM	NextYearPendingPersCoverage NYPC
			INNER JOIN NextYearProducts PROD
				ON	PROD.[ProductsID] = NYPC.[ProductsID]
	WHERE 	NYPC.EmployersID = @EmployersID
	AND 	PROD.ProductPlanStartDate = @PlanStartDate
	
	-- Write to CAMPUS.[RollOverLog]
	INSERT INTO RollOverLog (EmployersID, ProductPlanStartDate, StartDate, EndDate, ProcessFlag, TotalProducts, TotalElections)
	SELECT @EmployersID, @PlanStartDate, getdate(), NULL, 1, @intTotalProducts, @intTotalElections
	
	/*
	-- Write to MAPPER.[RollOverLog]
	SET @varMapperSQL = 'INSERT INTO [' + @varMapperDB + '].[dbo].[RollOverLog]' + char(13) +
		char(9) + '(EmployersID, ProductPlanStartDate, StartDate, EndDate, ProcessFlag, TotalProducts, TotalElections)' + char(13) +
		char(9) + 'SELECT ' + CONVERT(varchar(10), @EmployersID) + ', ''' + CONVERT(varchar(20), @PlanStartDate) + ''', ''' + 
		CONVERT(varchar(20), getdate()) + '''' + ', NULL, 1, ' + CONVERT(varchar(5), @intTotalProducts) + ', ' + 
		CONVERT(varchar(10), @intTotalElections)
	
	EXEC(@varMapperSQL)
	*/

	-- Save Campus ID for update
	SELECT @intRollOverLogID = MAX(LogID)
	FROM RollOverLog	
	
	-- End Write record to RollOverLog
	

	SET @bError = 0
	
    PRINT ' '
	PRINT '*** RollOver START   -   EmployersID = ' + Cast(@EmployersID as varchar(5)) + '   -   ' + Cast(GetDate() as varchar(20))  + ' ***'
	PRINT ' '
	PRINT '*** Main ***'

    SET		@varErrorLogMsg = 'Flush Products/Options Not Continued'
    PRINT	'Step 1/6 Begin - Discontinue Products & Options'
    EXEC 	@return = RollOver_BulkMove_DiscontinuedProductsOptions @EmployersID, @PlanStartDate, 0
    
    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	


    SET 	@varErrorLogMsg = 'Rollover Discontinued Benefits'
    PRINT	'Step 2/6 Begin - Discontinue Benefits'
    EXEC 	@return = RollOver_BulkMove_DiscontinuedBenefits @EmployersID, @PlanStartDate, 0
    
    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	


    SET 	@varErrorLogMsg = 'Move Next Year Employer Info'
    PRINT	'Step 3/6 Begin - Move Employer'
    EXEC 	@return = Rollover_BulkMove_MoveEmployer @EmployersID, @PlanStartDate, 0

    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


    SET 	@varErrorLogMsg = 'Move Next Year Config'
    PRINT	'Step 4/6 Begin - Move Config'
    EXEC 	@return = RollOver_BulkMove_MoveConfig @EmployersID, @PlanStartDate, 0

    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	

    
    SET 	@varErrorLogMsg = 'Move Next Year Census'
    PRINT	'Step 5/6 Begin - Move Census'
    EXEC 	@return = RollOver_BulkMove_MoveCensus @EmployersID, @PlanStartDate, 0

    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


    /*** Employer Customized Messages ***/
	SET 	@varErrorLogMsg = 'Move Employer Customized Messages'
    PRINT	'Step 6/6 Begin - Move Employer Customized Messages'
    EXEC	@return = RollOver_BulkMove_MoveEmployersCustomizeMessage @EmployersID, @PlanStartDate, 0

    IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END     

    

    IF	@bError = 0
		BEGIN
			PRINT '*** Rollover completed WITHOUT error ***'
			PRINT ' '
			PRINT '*** RollOver END   -   EmployersID = ' + Cast(@EmployersID as varchar(5)) + '   -   ' + Cast(GetDate() as varchar(20))  + ' ***'
			PRINT ' '
			PRINT ' '
		END
	
	-- Start Update to RollOverLog
    -- Write to CAMPUS.[RollOverLog]
	UPDATE 	RollOverLog
    SET		EndDate		= GetDate(),
    		ProcessFlag	= 0
    WHERE	LogID		= @intRollOverLogID
    
	/*
    -- Write to MAPPER.[RollOverLog]
	SET @varMapperSQL = 'UPDATE ROL' + char(13) +
	    char(9) + 'SET		EndDate = ''' + CONVERT(varchar(20), getdate()) + ''', ' + char(13) +
	    char(9) + '		ProcessFlag = 0' + char(13) +
	    char(9) + 'FROM	[' + @varMapperDB + '].[dbo].[RollOverLog] ROL' + char(13) +
    	char(9) + 'WHERE	LogID = (SELECT MAX(LogID) FROM [' + @varMapperDB + '].[dbo].[RollOverLog])'
	
	EXEC(@varMapperSQL)
	*/

    -- End Update to RollOverLog

RETURN (@bError)


ERRORHANDLER:
    --Get the SP Name from the SysObjects Table
	SELECT	@varSPName	= Name
	FROM	SysObjects
	WHERE	ID			= @@PROCID
	
	-- Start Error Log to RollOverLog	
	-- Write to CAMPUS.[RollOverLog]
	UPDATE 	RollOverLog
	SET		EndDate		= GetDate(),
	   		ProcessFlag	= 99
    WHERE	LogID		= @intRollOverLogID
    
	/*
    -- Write to MAPPER.[RollOverLog]
	SET @varMapperSQL = 'UPDATE ROL' + char(13) +
	    char(9) + 'SET	EndDate = ''' + CONVERT(varchar(20), getdate()) + ''', ' + char(13) +
	    char(9) + '		ProcessFlag = 99' + char(13) +
	    char(9) + 'FROM	[' + @varMapperDB + '].[dbo].[RollOverLog] ROL' + char(13) +
    	char(9) + 'WHERE	LogID = (SELECT MAX(LogID) FROM [' + @varMapperDB + '].[dbo].[RollOverLog])'
	
	EXEC(@varMapperSQL)
	*/
    -- End Error Log to RollOverLog
	
	-- Store the Error Message in the var
	SELECT @varMessage = @varErrorLogMsg
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')
	PRINT (@varMessage)
	PRINT '!!! Rollover has encountered an ERROR for EmployersID = ' + Cast(@EmployersID as varchar(5)) + ' !!!'
	PRINT ' '
	PRINT '*** RollOver END   -   EmployersID = ' + Cast(@EmployersID as varchar(5)) + '   -   ' + Cast(GetDate() as varchar(20))  + ' ***'
	PRINT ' '
	PRINT ' '
	
	RETURN (@bError)
	

GO
