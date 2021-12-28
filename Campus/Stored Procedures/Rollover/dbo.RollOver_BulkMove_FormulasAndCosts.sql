if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_FormulasAndCosts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_FormulasAndCosts]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				Formula
				FormulaValues
				FormulaValuesCosts

Authors	:	Bobby Viall			06/11/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_FormulasAndCosts (
    @EmployersID int, 
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT
)

AS


    DECLARE @varSPName varchar(70),
    		@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
			@UpdateNumber money,
			@AEDataChangeDate smalldatetime
	
	SET NOCOUNT ON

	SET @bError = 0


    /*  Delete all information from Current year formulas/costs to simplify move  */

    SET @varErrorLogMsg = 'Delete from FormulaValues'

    DELETE fv
	FROM FormulaValues fv
	INNER JOIN NextYearProducts nyp
		ON 	fv.EmployersID	= nyp.EmployersID
		AND fv.ProductsID 	= nyp.ProductsID
	WHERE fv.EmployersID 				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
        

    SET @varErrorLogMsg = 'Delete from FormulaValuesCosts'

    DELETE fvc
	FROM FormulaValuesCosts fvc
	LEFT OUTER JOIN FormulaValues fv
		ON 	fvc.EmployersID		= fv.EmployersID
		AND fvc.FormulaValuesID = fv.FormulaValuesID
	WHERE fvc.EmployersID 		= @EmployersID
		AND fv.FormulaValuesID	IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	


	SET @varErrorLogMsg = 'Delete from Formula'

    DELETE f
	FROM Formula f
	INNER JOIN NextYearProducts nyp
		ON 	f.EmployersID	= nyp.EmployersID
		AND f.ProductsID 	= nyp.ProductsID
	WHERE f.EmployersID 				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
        

    /*  Insert all information into formulas/costs from nextyear tables */

    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearFormula to Formula'

    INSERT INTO Formula
    	(ProductsID, KeyCombinationID, EmployersID, DataChangeDate, AuditLogonID)
    SELECT nyf.ProductsID, nyf.KeyCombinationID, nyf.EmployersID, @AEDataChangeDate, nyf.AuditLogonID
    FROM NextYearFormula nyf
    INNER JOIN NextYearProducts nyp
		ON 	nyf.EmployersID	= nyp.EmployersID
		AND nyf.ProductsID 	= nyp.ProductsID
	WHERE 	nyf.EmployersID 			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO FormulaHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM Formula
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
        

	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Insert NextYearFormulaValCosts to FormulaValuesCosts'

    INSERT INTO FormulaValuesCosts 
		(FormulaValuesID, Premium, EmployeeCost, COBRA, AnnualFactor, RatePer, EmployersID, DataChangeDate, AuditLogonID, Credits)
	SELECT FormulaValuesID, Premium, EmployeeCost, COBRA, AnnualFactor, RatePer, EmployersID, @AEDataChangeDate, AuditLogonID, Credits
	FROM NextYearFormulaValCosts
	WHERE FormulaValuesID IN (
		SELECT DISTINCT FormulaValuesID
		FROM NextYearFormulaValues ny
		INNER JOIN NextYearProducts p
			ON ny.EmployersID = p.EmployersID
			AND ny.ProductsID = p.ProductsID
		WHERE ny.EmployersID = @EmployersID
			AND p.ProductPlanStartDate = @PlanStartDate)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO FormulaValuesCostsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM FormulaValuesCosts
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	


	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Insert NextYearFormulaValues to FormulaValues'

    INSERT INTO FormulaValues 
		(FormulaValuesID, ProductsID, KeyCombinationID, eeTableKeysID, KeyValue, EmployersID, DataChangeDate, AuditLogonID)
	SELECT FormulaValuesID, ProductsID, KeyCombinationID, eeTableKeysID, KeyValue, EmployersID, @AEDataChangeDate, AuditLogonID
	FROM NextYearFormulaValues
	WHERE FormulaValuesID IN (
		SELECT DISTINCT FormulaValuesID
		FROM NextYearFormulaValues ny
		INNER JOIN NextYearProducts p
			ON ny.EmployersID = p.EmployersID
			AND ny.ProductsID = p.ProductsID
		WHERE ny.EmployersID = @EmployersID
			AND p.ProductPlanStartDate = @PlanStartDate)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO FormulaValuesHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM FormulaValues
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
		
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