if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_DiscontinuedOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_DiscontinuedOptions]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				Options

Authors	:	Bobby Viall			08/03/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_DiscontinuedOptions (  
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
    		@FormulaValuesID int

    SET NOCOUNT ON

    SET @bError = 0
    
	SET @DiscontinuedDate = dateadd(day, -1, @PlanStartDate)
    

	SET @AEDataChangeDate = GetDate()
	
	/*** Discontinued Products ***/
	SET @varErrorLogMsg = 'Discontinued Options for Discontinued Products'		
	
    UPDATE o  
	SET OptionTerminationAppFlag	= 1,   
		OptionTerminationDate		= @DiscontinuedDate,
		DataChangeDate				= @AEDataChangeDate
		--AuditLogonID				= -177  
	FROM Products cy
	INNER JOIN Options o
		ON	cy.EmployersID	= o.EmployersID
		AND cy.ProductsID	= o.ProductsID
	LEFT OUTER JOIN NextYearProducts ny
		ON	cy.EmployersID	= ny.EmployersID
		AND cy.ProductsID	= ny.ProductsID
	WHERE cy.EmployersID					= @EmployersID  
		AND cy.ProductPlanEndDate			= @DiscontinuedDate  
		AND cy.ProductTerminationAppFlag	= 0  
		AND ny.ProductsID					IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	/*** Discontinued Options ***/
	SET @varErrorLogMsg = 'Discontinued Options'		
	
    UPDATE cy  
	SET OptionTerminationAppFlag	= 1,   
		OptionTerminationDate		= @DiscontinuedDate,
		DataChangeDate				= @AEDataChangeDate
		--AuditLogonID				= -177  
	FROM Options cy
	LEFT OUTER JOIN NextYearOptions ny
		ON	cy.EmployersID	= ny.EmployersID
		AND cy.ProductsID	= ny.ProductsID
		AND cy.OptionsID	= ny.OptionsID
	INNER JOIN Products p
		ON cy.ProductsID = p.ProductsID
	WHERE cy.EmployersID				= @EmployersID 
		AND p.ProductPlanEndDate		= @DiscontinuedDate  
	    AND cy.OptionTerminationAppFlag = 0
		AND ny.OptionsID				IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO OptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM Options
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		

	/*** Remove Eligibility ***/
	SET @varErrorLogMsg = 'Delete from LockOutOptions'

	DELETE
    FROM LockOutOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM LockOutOptions
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		

	SET @varErrorLogMsg = 'Delete from EmployersStateOptions'

    DELETE
    FROM EmployersStateOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM EmployersStateOptions 
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from EmployersZipCodesOptions'

    DELETE
    FROM EmployersZipCodesOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM EmployersZipCodesOptions 
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from DefaultProductCoverage'

    DELETE
    FROM DefaultProductCoverage
    WHERE DefaultOptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM DefaultProductCoverage 
    WHERE DefaultOptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from EmployersNegativesOptions'

    DELETE
    FROM EmployersNegativesOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM EmployersNegativesOptions 
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from EmployersLocationOptions'

    DELETE
    FROM EmployersLocationOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM EmployersLocationOptions 
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from ClassesOptions'

    DELETE
    FROM ClassesOptions
    WHERE OptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM ClassesOptions 
    WHERE OptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	
	SET @varErrorLogMsg = 'Delete from DependencyProducts'

    DELETE
    FROM DependencyProducts 
    WHERE PrimaryOptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
		LEFT OUTER JOIN NextYearProducts ny
			ON	cy.EmployersID	= ny.EmployersID
			AND cy.ProductsID	= ny.ProductsID
		WHERE cy.EmployersID					= @EmployersID  
			AND cy.ProductPlanEndDate			= @DiscontinuedDate  
			AND cy.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID					IS NULL)
    OR DependencyOptionsID IN (
    	SELECT o.OptionsID
		FROM Products cy
		INNER JOIN Options o
			ON	cy.EmployersID	= o.EmployersID
			AND cy.ProductsID	= o.ProductsID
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

    DELETE
    FROM DependencyProducts 
    WHERE PrimaryOptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    OR DependencyOptionsID IN (
    	SELECT cy.OptionsID
		FROM Options cy
		LEFT OUTER JOIN NextYearOptions ny
			ON cy.EmployersID = ny.EmployersID
			AND cy.ProductsID = ny.ProductsID
			AND cy.OptionsID = ny.OptionsID
		INNER JOIN Products p
			ON cy.ProductsID = p.ProductsID
		WHERE cy.EmployersID = @EmployersID 
			AND p.ProductPlanEndDate = @DiscontinuedDate  
		    AND cy.OptionTerminationAppFlag = 0
			AND ny.OptionsID IS NULL)
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	/*** Remove Costs ***/
	SET @varErrorLogMsg = 'Delete from FormulaValues'

	DELETE
	FROM FormulaValues 
	WHERE FormulaValuesID IN (
		SELECT FormulaValuesID 
		FROM FormulaValues fv
		INNER JOIN Options o
			ON	fv.KeyValue		= o.OptionsID
		INNER JOIN Products p
			ON	o.ProductsID	= p.ProductsID
		LEFT OUTER JOIN NextYearProducts ny
			ON	p.EmployersID	= ny.EmployersID
			AND p.ProductsID	= ny.ProductsID
		WHERE p.EmployersID					= @EmployersID  
			AND p.ProductPlanEndDate		= @DiscontinuedDate  
			AND p.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID				IS NULL
			AND eeTableKeysID				= 2)

	IF @@ERROR != 0 
		BEGIN  
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	DELETE
	FROM FormulaValues 
	WHERE FormulaValuesID IN (
		SELECT FormulaValuesID 
		FROM FormulaValues fv
		INNER JOIN Options o
			ON	fv.KeyValue = o.OptionsID
		INNER JOIN Products p
			ON	o.ProductsID = p.ProductsID
		LEFT OUTER JOIN NextYearOptions ny
			ON	o.EmployersID	= ny.EmployersID
			AND o.ProductsID	= ny.ProductsID
			AND o.OptionsID		= ny.OptionsID
		WHERE o.EmployersID					= @EmployersID 
			AND p.ProductPlanEndDate		= @DiscontinuedDate  
			AND o.OptionTerminationAppFlag	= 0
			AND ny.OptionsID				IS NULL
			AND eeTableKeysID				= 2)

	IF @@ERROR != 0 
		BEGIN  
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	SET @varErrorLogMsg = 'Delete from FormulaValuesCosts'

	DELETE
	FROM FormulaValuesCosts 
	WHERE FormulaValuesID IN (
		SELECT FormulaValuesID 
		FROM FormulaValues fv
		INNER JOIN Options o
			ON	fv.KeyValue		= o.OptionsID
		INNER JOIN Products p
			ON	o.ProductsID	= p.ProductsID
		LEFT OUTER JOIN NextYearProducts ny
			ON	p.EmployersID	= ny.EmployersID
			AND p.ProductsID	= ny.ProductsID
		WHERE p.EmployersID					= @EmployersID  
			AND p.ProductPlanEndDate		= @DiscontinuedDate  
			AND p.ProductTerminationAppFlag	= 0  
			AND ny.ProductsID				IS NULL
			AND eeTableKeysID				= 2)

	IF @@ERROR != 0 
		BEGIN  
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	DELETE
	FROM FormulaValuesCosts 
	WHERE FormulaValuesID IN (
		SELECT FormulaValuesID 
		FROM FormulaValues fv
		INNER JOIN Options o
			ON	fv.KeyValue = o.OptionsID
		INNER JOIN Products p
			ON	o.ProductsID = p.ProductsID
		LEFT OUTER JOIN NextYearOptions ny
			ON	o.EmployersID	= ny.EmployersID
			AND o.ProductsID	= ny.ProductsID
			AND o.OptionsID		= ny.OptionsID
		WHERE o.EmployersID					= @EmployersID 
			AND p.ProductPlanEndDate		= @DiscontinuedDate  
			AND o.OptionTerminationAppFlag	= 0
			AND ny.OptionsID				IS NULL
			AND eeTableKeysID				= 2)

	IF @@ERROR != 0 
		BEGIN  
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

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
