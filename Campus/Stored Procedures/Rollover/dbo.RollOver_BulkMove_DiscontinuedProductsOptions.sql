if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_DiscontinuedProductsOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_DiscontinuedProductsOptions]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				Products

Authors	:	Bobby Viall			08/03/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178  

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_DiscontinuedProductsOptions (  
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
    		@ProductsID int

    SET NOCOUNT ON

    SET @bError = 0
    --PRINT	'- Move Discontinued Products & Options -'
    
	SET @DiscontinuedDate = dateadd(day, -1, @PlanStartDate)
	    
    
	/*** Discontinued Products ***/  
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update Products'

	UPDATE cy   
	SET ProductTerminationAppFlag	= 1,   
		ProductTerminationDate		= @DiscontinuedDate,
		DataChangeDate				= @AEDataChangeDate
		--AuditLogonID				= -177
	FROM Products cy
	LEFT OUTER JOIN NextYearProducts ny
		ON	cy.EmployersID	= ny.EmployersID
		AND cy.ProductsID	= ny.ProductsID
	WHERE cy.EmployersID					= @EmployersID  
		AND cy.ProductPlanEndDate			= @DiscontinuedDate  
		AND cy.ProductTerminationAppFlag	= 0  
		AND ny.ProductsID					IS NULL

	IF @@ERROR != 0 
		BEGIN  
			CLOSE cProducts  
			DEALLOCATE cProducts
			SET @bError = 1
			GOTO ERRORHANDLER
		END
    		
			
	/*** Update ProductsHistory ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO ProductsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM Products
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
            
  
	SET @varErrorLogMsg = 'Delete from AgeEmpProductCarrier'

	DELETE
	FROM AgeEmpProductCarrier 
	WHERE ProductsID IN (
		SELECT cy.ProductsID 
		FROM Products cy
		LEFT OUTER JOIN NextYearProducts ny
			ON	cy.EmployersID	= ny.EmployersID
			AND cy.ProductsID	= ny.ProductsID
		WHERE cy.EmployersID					= @EmployersID  
			AND cy.ProductPlanEndDate			= @DiscontinuedDate  
			AND cy.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID					IS NULL)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	SET @varErrorLogMsg = 'Delete from EmployersWaitingRule'

	DELETE
	FROM EmployersWaitingRule
	WHERE ProductID IN (
		SELECT cy.ProductsID 
		FROM Products cy
		LEFT OUTER JOIN NextYearProducts ny
			ON	cy.EmployersID	= ny.EmployersID
			AND cy.ProductsID	= ny.ProductsID
		WHERE cy.EmployersID					= @EmployersID  
			AND cy.ProductPlanEndDate			= @DiscontinuedDate  
			AND cy.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID					IS NULL)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	SET @varErrorLogMsg = 'Delete from EventsProductsConfig'

	DELETE
	FROM EventsProductsConfig
	WHERE ProductsID IN (
		SELECT cy.ProductsID 
		FROM Products cy
		LEFT OUTER JOIN NextYearProducts ny
			ON	cy.EmployersID	= ny.EmployersID
			AND cy.ProductsID	= ny.ProductsID
		WHERE cy.EmployersID					= @EmployersID  
			AND cy.ProductPlanEndDate			= @DiscontinuedDate  
			AND cy.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID					IS NULL)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
  
    /*** Discontinued Options ***/
	SET 	@varErrorLogMsg = 'EXECUTE Rollover_BulkMove_DiscontinuedOptions'
	--PRINT	'EXECUTE Rollover_BulkMove_DiscontinuedOptions'
	EXEC 	@return = Rollover_BulkMove_DiscontinuedOptions @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	PRINT	'Step 1/6 Complete'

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

