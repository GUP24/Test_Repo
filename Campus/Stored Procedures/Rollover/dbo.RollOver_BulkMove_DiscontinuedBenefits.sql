--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_DiscontinuedBenefits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_DiscontinuedBenefits]
--GO


/******************************************************************
Purpose :	This Proc will update the following tables for AE:

Authors	:	Bobby Viall			08/03/2007

*******************************************************************/

--	EXEC dba.StageToDBO


CREATE PROCEDURE Stage.RollOver_BulkMove_DiscontinuedBenefits (  
    @EmployersID int,   
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT
)

AS


    DECLARE @return int,
    		@varSPName varchar(70),
			@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
    		@UpdateNumber money,
    		@AEDataChangeDate smalldatetime, 
        	@DiscontinuedDate smalldatetime,
    		@OptionsID int,
    		@ProductsID int,
    		@recordCount int,
    		@recordPosition int

    SET NOCOUNT ON

    SET @bError = 0
    --PRINT	'- Move Discontinued Benefits -'
    
	SET @DiscontinuedDate = dateadd(day, -1, @PlanStartDate)
  
  
    /*** identify all products where being terminated ***/
    CREATE TABLE #tempProducts(recordPosition int identity(1,1),ProductsID int)
	
	INSERT INTO #tempProducts(ProductsID)
		SELECT ProductsID   
		FROM Products  
		WHERE EmployersID					= @EmployersID  
			AND ProductPlanEndDate			= @DiscontinuedDate  
			AND ProductTerminationAppFlag	= 1 
			AND ProductTerminationDate		= ProductPlanEndDate  
			AND GrandfatherProductFlag		= 0 
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempProducts
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@ProductsID = ProductsID 
			FROM	#tempProducts
			WHERE	recordPosition = @recordPosition
			      
			SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_TerminateBenefits'
			PRINT	'Terminate Benefits for Product #' + CAST(@ProductsID as varchar(5))
			EXEC 	@return = RollOver_BulkMove_TerminateBenefits @EmployersID, @ProductsID, -1, @DiscontinuedDate, 0  
	
			IF @@ERROR != 0 OR @return != 0
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempProducts
      
      
    /*** identify all options where being terminated, where Product is not ***/
	
	CREATE TABLE #tempProductsOptions(recordPosition int identity(1,1),ProductsID int, OptionsID int)
	
	INSERT INTO #tempProductsOptions(ProductsID, OptionsID)
		SELECT o.ProductsID, o.OptionsID   
		FROM Products p 
		INNER JOIN Options o 
			ON p.ProductsID = o.ProductsID  
		WHERE p.EmployersID					= @EmployersID  
			AND p.ProductTerminationAppFlag	= 0   
			AND o.OptionTerminationAppFlag	= 1 
			AND o.OptionTerminationDate		= @DiscontinuedDate  
			AND o.GrandfatherOptionFlag		= 0 
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempProductsOptions
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@ProductsID = ProductsID,
					@OptionsID  = OptionsID
			FROM	#tempProductsOptions
			WHERE	recordPosition = @recordPosition
			      
			SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_TerminateBenefits'
			PRINT	'Terminate Benefits for Product #' + CAST(@ProductsID as varchar(5)) + ', Option #' + CAST(@OptionsID as varchar(5))
			EXEC 	@return = RollOver_BulkMove_TerminateBenefits @EmployersID, @ProductsID, @OptionsID, @DiscontinuedDate, 0  
	
			IF @@ERROR != 0 OR @return != 0
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempProductsOptions    
	

PRINT	'Step 2/6 Complete'

RETURN (@bError)


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = @varErrorLogMsg
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')
	PRINT (@varMessage)

	RETURN (@bError)
	

GO
