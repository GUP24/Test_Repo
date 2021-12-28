--if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_ProductsAdditionalTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_ProductsAdditionalTables]
--GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				AgeEmpProductCarrier
				DependencyProducts
				SegmentedCoverageAmount
				EventsProductsConfig
				EmployersWaitingRule
				Options
				DefaultProductCoverage
				Exg_Column_Map

Authors	:	Bobby Viall			06/11/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178
	03/27/2009		Bobby Viall		TD #8980	Added new columns for Products, Options, & OptionsCoverageLevels

*******************************************************************/

-- EXEC dba.StageToDBO


CREATE PROCEDURE STAGE.RollOver_BulkMove_ProductsAdditionalTables (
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
			@recordCount int,
			@recordPosition int

    SET NOCOUNT ON

    SET @bError = 0
    
	SET @AEDataChangeDate = GetDate()
	
	/*** AgeEmpProductCarrier 
        Delete from current year ones that are in next year, before updating/inserting from nextyear
        when moving/updating take care of the eeAgeFieldID 5 -> 9   18 -> 17   14 -> 13   16 -> 15
    ***/

    SET @varErrorLogMsg = 'Delete from AgeEmpProductCarrier'

    DELETE	aepc
    FROM	AgeEmpProductCarrier aepc
	INNER JOIN NextYearProducts P
		ON	aepc.ProductsID		= P.ProductsID
		AND aepc.EmployersID	= P.EmployersID
	WHERE	aepc.EmployersID = @EmployersID
		AND P.ProductPlanStartDate = @PlanStartDate
			
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
        

    SET @varErrorLogMsg = 'Insert NextYearAgeEmpProductCarrier to AgeEmpProductCarrier'

    INSERT INTO AgeEmpProductCarrier 
    	(AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID,
    	AgeField3ID, LaterOfFlag, BeforeFlag, DataChangeDate, AuditLogonID, AgeCalculationFlag
    	)
	SELECT nyaepc.AgeEmpProdID, nyaepc.EmployersID, nyaepc.ProductsID, nyaepc.CarriersID, 
		(CASE WHEN nyaepc.AgeField1ID = 5 THEN 9
			  WHEN nyaepc.AgeField1ID = 18 THEN 17
			  WHEN nyaepc.AgeField1ID = 14 THEN 13
			  WHEN nyaepc.AgeField1ID = 16 THEN 15
			  ELSE nyaepc.AgeField1ID
		 END), 
		(CASE WHEN nyaepc.AgeField2ID = 5 THEN 9
			  WHEN nyaepc.AgeField2ID = 18 THEN 17
			  WHEN nyaepc.AgeField2ID = 14 THEN 13
			  WHEN nyaepc.AgeField2ID = 16 THEN 15
			  ELSE nyaepc.AgeField2ID
		 END), 
		(CASE WHEN nyaepc.AgeField3ID = 5 THEN 9
			  WHEN nyaepc.AgeField3ID = 18 THEN 17
			  WHEN nyaepc.AgeField3ID = 14 THEN 13
			  WHEN nyaepc.AgeField3ID = 16 THEN 15
			  ELSE nyaepc.AgeField3ID
		 END),
		nyaepc.LaterOfFlag, nyaepc.BeforeFlag, @AEDataChangeDate, nyaepc.AuditLogonID, nyaepc.AgeCalculationFlag
	FROM	NextYearAgeEmpProductCarrier nyaepc
	INNER JOIN NextYearProducts nyp
		ON	nyaepc.ProductsID	= nyp.ProductsID
		AND nyaepc.EmployersID	= nyp.EmployersID
	WHERE	nyaepc.EmployersID 			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO AgeEmpProductCarrierHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	AgeEmpProductCarrier
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
			
    
    -- Delete if in current & not next (based on PrimaryProductsID = @ProductsID)
    /**** 
    	There is no unique key on the DependencyProducts table, and NYDepProductsID <> DepProductsID, so to simplify ...
        	1.  Delete all rows for this product
        	2.  Insert all rows from NY for this product
    ****/

    SET @varErrorLogMsg = 'Delete from DependencyProducts'

    DELETE	dp
	FROM	DependencyProducts dp
	INNER JOIN NextYearDependencyProducts nydp
		ON	dp.PrimaryProductID = nydp.PrimaryProductID
	INNER JOIN NextYearProducts P
		ON	nydp.PrimaryProductID = P.ProductsID
		AND nydp.EmployersID = P.EmployersID
	WHERE	nydp.EmployersID = @EmployersID
		AND P.ProductPlanStartDate = @PlanStartDate

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		

    SET @varErrorLogMsg = 'Insert NextYearDependencyProducts to DependencyProducts'

    INSERT INTO DependencyProducts
    	(DepProductsID, EmployersID, PrimaryProductID, DependencyProductID, PrimaryOptionsID, 
    	DependencyOptionsID, DependencyPercentage, EmployerKey, DataChangeDate, AuditLogonID )
	SELECT	NYDP.DepProductsID, NYDP.EmployersID, NYDP.PrimaryProductID, NYDP.DependencyProductID, NYDP.PrimaryOptionsID,
			NYDP.DependencyOptionsID, NYDP.DependencyPercentage, NYDP.EmployerKey, @AEDataChangeDate, NYDP.AuditLogonID
	FROM	NextYearDependencyProducts NYDP	
	INNER JOIN NextYearProducts P
		ON	NYDP.PrimaryProductID	= P.ProductsID
		AND NYDP.EmployersID		= P.EmployersID
	WHERE	NYDP.EmployersID		= @EmployersID
		AND P.ProductPlanStartDate	= @PlanStartDate
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DependencyProductsHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	DependencyProducts
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		

    /*** Segmented Coverages ***/
    -- delete any from current year that are not in next year    
    SET @varErrorLogMsg = 'Delete from SegmentedCoverageAmount'

    DELETE	sca
	FROM	SegmentedCoverageAmount sca		
	LEFT OUTER JOIN NextYearSegmentedCoverageAmount nysca
		ON	sca.SegmentedCoverageRecordID = nysca.SegmentedCoverageRecordID
	INNER JOIN NextYearProducts nyp
		ON	sca.ProductsID		= nyp.ProductsID
		AND	nysca.ProductsID	= nyp.ProductsID
	WHERE	sca.EmployersID					= @EmployersID
		AND nyp.ProductPlanStartDate		= @PlanStartDate
		AND nysca.SegmentedCoverageRecordID	IS NULL
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

    
    SET @varErrorLogMsg = 'Update NextYearSegmentedCoverageAmount into SegmentedCoverageAmount'
	
	UPDATE sca
	SET SegmentedCoverageAmountID 	= nysca.SegmentedCoverageAmountID, 
		EmployersID 				= nysca.EmployersID, 
		ProductsID 					= nysca.ProductsID, 
		SegmentedCoverageName 		= nysca.SegmentedCoverageName,
		SegmentedCoverageAmount 	= nysca.SegmentedCoverageAmount,
		SalaryMultiple 				= nysca.SalaryMultiple,
		CostAgeCoverageReduceRuleID	= nysca.CostAgeCoverageReduceRuleID,
		ProcessOrder 				= nysca.ProcessOrder,
		EmployerKey 				= nysca.EmployerKey, 
		DataChangeDate 				= @AEDataChangeDate,
		AuditLogonID 				= nysca.AuditLogonID
	FROM	NextYearSegmentedCoverageAmount nysca
	INNER JOIN SegmentedCoverageAmount sca
		ON	nysca.EmployersID				= sca.EmployersID
		AND nysca.SegmentedCoverageRecordID	= sca.SegmentedCoverageRecordID
	INNER JOIN NextYearProducts P
		ON	nysca.ProductsID	= P.ProductsID
		AND nysca.EmployersID	= P.EmployersID
	WHERE	nysca.EmployersID		= @EmployersID
		AND P.ProductPlanStartDate	= @PlanStartDate
				
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
				
	
	SET @varErrorLogMsg = 'Insert NextYearSegmentedCoverageAmount into SegmentedCoverageAmount'
	
	INSERT INTO SegmentedCoverageAmount 
			(SegmentedCoverageRecordID, SegmentedCoverageAmountID, EmployersID, ProductsID, 
			SegmentedCoverageName, SegmentedCoverageAmount, SalaryMultiple, CostAgeCoverageReduceRuleID, 
			ProcessOrder, EmployerKey, DataChangeDate, AuditLogonID)
	SELECT 	nysca.SegmentedCoverageRecordID, nysca.SegmentedCoverageAmountID, nysca.EmployersID, nysca.ProductsID, 
			nysca.SegmentedCoverageName, nysca.SegmentedCoverageAmount, nysca.SalaryMultiple, nysca.CostAgeCoverageReduceRuleID, 
			nysca.ProcessOrder, nysca.EmployerKey, @AEDataChangeDate, nysca.AuditLogonID
	FROM	NextYearSegmentedCoverageAmount nysca
	LEFT OUTER JOIN SegmentedCoverageAmount sca
		ON	nysca.EmployersID				= sca.EmployersID
		AND nysca.SegmentedCoverageRecordID	= sca.SegmentedCoverageRecordID
	INNER JOIN NextYearProducts P
		ON	nysca.ProductsID	= P.ProductsID
		AND nysca.EmployersID	= P.EmployersID
	WHERE	nysca.EmployersID				= @EmployersID
		AND P.ProductPlanStartDate			= @PlanStartDate
		AND sca.SegmentedCoverageRecordID	IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO SegmentedCoverageAmountHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	SegmentedCoverageAmount
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
    
    /*** NextYearEventsProductsConfig ***/
  	-- 06/11/2002 ... they don't need to do all in these ny tables. only changes. so no deletes
    SET @varErrorLogMsg = 'Update NextYearEventsProductsConfig into EventsProductsConfig'
	
	UPDATE epc 
	SET eeEventsID 			= nyepc.eeEventsID, 
		ProductsID 			= nyepc.ProductsID, 
		EmployersID 		= nyepc.EmployersID, 
		ChangeAll 			= nyepc.ChangeAll, 
		ToOptOut 			= nyepc.ToOptOut, 
		FromOptOut 			= nyepc.FromOptOut, 
		IncreaseOption 		= nyepc.IncreaseOption, 
		DecreaseOption 		= nyepc.DecreaseOption, 
		IncreaseCoverage 	= nyepc.IncreaseCoverage, 
		DecreaseCoverage	= nyepc.DecreaseCoverage, 
		EmployerKey 		= nyepc.EmployerKey, 
		DataChangeDate 		= @AEDataChangeDate,
		AuditLogonID 		= nyepc.AuditLogonID
	FROM	EventsProductsConfig epc 
	INNER JOIN NextYearEventsProductsConfig nyepc 
		ON	epc.EmployersID	= nyepc.EmployersID 
		AND epc.eeEventsID	= nyepc.eeEventsID 
		AND epc.ProductsID	= nyepc.ProductsID
	INNER JOIN NextYearProducts nyp
		ON	nyepc.EmployersID	= nyp.EmployersID 
		AND nyepc.ProductsID	= nyp.ProductsID
	WHERE	epc.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
		
	SET @varErrorLogMsg = 'Insert NextYearEventsProductsConfig into EventsProductsConfig'
	
	INSERT INTO EventsProductsConfig 
    		(eeEventsID, ProductsID, EmployersID, ChangeAll, ToOptOut, 
    		FromOptOut, IncreaseOption, DecreaseOption, IncreaseCoverage, 
    		DecreaseCoverage, EmployerKey, DataChangeDate, AuditLogonID)
    SELECT 	nyepc.eeEventsID, nyepc.ProductsID, nyepc.EmployersID, nyepc.ChangeAll, nyepc.ToOptOut,
			nyepc.FromOptOut, nyepc.IncreaseOption, nyepc.DecreaseOption, nyepc.IncreaseCoverage,
			nyepc.DecreaseCoverage, nyepc.EmployerKey, @AEDataChangeDate, nyepc.AuditLogonID
	FROM	NextYearEventsProductsConfig nyepc
	LEFT OUTER JOIN EventsProductsConfig epc 
		ON	nyepc.EmployersID	= epc.EmployersID 
		AND nyepc.eeEventsID	= epc.eeEventsID 
		AND nyepc.ProductsID	= epc.ProductsID
	INNER JOIN NextYearProducts nyp
		ON	nyepc.EmployersID	= nyp.EmployersID 
		AND nyepc.ProductsID	= nyp.ProductsID
	WHERE	nyepc.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND epc.eeEventsID				IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END   

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EventsProductsConfigHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	EventsProductsConfig
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
    /*** NextYearEmployersWaitingRule ***/
    SET @varErrorLogMsg = 'Delete from EmployersWaitingRule'

    DELETE	ewr
    FROM	EmployersWaitingRule ewr
	LEFT OUTER JOIN NextYearEmployersWaitingRule nyewr
		ON	ewr.ProductID			= nyewr.ProductID 
		AND ewr.eeEventID			= nyewr.eeEventID
		AND ewr.RangeClassIDFrom	= nyewr.RangeClassIDFrom
		AND ewr.RangeClassIDTo		= nyewr.RangeClassIDTo
	INNER JOIN NextYearProducts nyp
		ON	ewr.EmployersID	= nyp.EmployersID
		AND ewr.ProductID	= nyp.ProductsID
	WHERE	ewr.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyewr.ProductID				IS NULL
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
			

    SET @varErrorLogMsg = 'Update NextYearEmployersWaitingRule into EmployersWaitingRule'
	
	UPDATE ewr 
	SET eeEventID 				= nyewr.eeEventID, 
		ProductID 				= nyewr.ProductID, 
		EmployersID 			= nyewr.EmployersID, 
		RangeClassIDFrom 		= nyewr.RangeClassIDFrom, 
		RangeClassIDTo 			= nyewr.RangeClassIDTo, 
		EffectiveWaitingRuleID 	= nyewr.EffectiveWaitingRuleID, 
		TerminateFlag 			= nyewr.TerminateFlag, 
		TerminateWaitingRuleID	= nyewr.TerminateWaitingRuleID, 
		EmployerKey 			= nyewr.EmployerKey, 
		DataChangeDate 			= @AEDataChangeDate,
		AuditLogonID 			= nyewr.AuditLogonID
	FROM	EmployersWaitingRule ewr
	INNER JOIN NextYearEmployersWaitingRule nyewr
		ON	ewr.ProductID			= nyewr.ProductID 
		AND ewr.eeEventID			= nyewr.eeEventID
		AND ewr.RangeClassIDFrom	= nyewr.RangeClassIDFrom
		AND ewr.RangeClassIDTo		= nyewr.RangeClassIDTo
	INNER JOIN NextYearProducts nyp
		ON	ewr.EmployersID	= nyp.EmployersID
		AND ewr.ProductID	= nyp.ProductsID
	WHERE	ewr.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
    
	SET @varErrorLogMsg = 'Insert NextYearEmployersWaitingRule into EmployersWaitingRule'		
	
    INSERT INTO EmployersWaitingRule 
    		(EmployerWaitingRuleID, eeEventID, ProductID, EmployersID, RangeClassIDFrom, 
    		RangeClassIDTo, EffectiveWaitingRuleID,	TerminateFlag, TerminateWaitingRuleID, 
    		EmployerKey, DataChangeDate, AuditLogonID)
	SELECT 	nyewr.EmployerWaitingRuleID, nyewr.eeEventID, nyewr.ProductID, nyewr.EmployersID, nyewr.RangeClassIDFrom, 
			nyewr.RangeClassIDTo, nyewr.EffectiveWaitingRuleID, nyewr.TerminateFlag, nyewr.TerminateWaitingRuleID, 
			nyewr.EmployerKey, @AEDataChangeDate, nyewr.AuditLogonID
	FROM	NextYearEmployersWaitingRule nyewr
	LEFT OUTER JOIN EmployersWaitingRule ewr
		ON	nyewr.ProductID			= ewr.ProductID 
		AND nyewr.eeEventID			= ewr.eeEventID
		AND nyewr.RangeClassIDFrom	= ewr.RangeClassIDFrom
		AND nyewr.RangeClassIDTo	= ewr.RangeClassIDTo
	INNER JOIN NextYearProducts nyp
		ON	nyewr.EmployersID		= nyp.EmployersID
		AND nyewr.ProductID			= nyp.ProductsID
	WHERE	nyewr.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND ewr.eeEventID				IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END   

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersWaitingRuleHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	EmployersWaitingRule
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	
    /*** Options and Option related tables ...  ***/
    SET @varErrorLogMsg = 'Update NextYearOptions into Options'		
	
    UPDATE o
	SET	OptionName 						= nyo.OptionName,
		OptionDisplayOrder 				= nyo.OptionDisplayOrder, 
		OptionProcessOrder 				= nyo.OptionProcessOrder, 
		CarriersID 						= nyo.CarriersID,
		HomeZipEligibiltyType 			= nyo.HomeZipEligibiltyType,
		WorkZipEligibilityType 			= nyo.WorkZipEligibilityType,
		LocationZipEligibilityType 		= nyo.LocationZipEligibilityType,
		DependencyProductFlag 			= nyo.DependencyProductFlag,
		LockInMonths 					= nyo.LockInMonths,
		LockOutMonths 					= nyo.LockOutMonths,
		SalaryMultiple 					= nyo.SalaryMultiple, 
		FlatAmount 						= nyo.FlatAmount,
		EOI_Step_Limit 					= nyo.EOI_Step_Limit,
		MaximumStep 					= nyo.MaximumStep,
		OptOutFlag 						= nyo.OptOutFlag,
		GrandFatherOptionFlag 			= nyo.GrandFatherOptionFlag, 
		PCP1Flag 						= nyo.PCP1Flag,
		PCP2Flag 						= nyo.PCP2Flag,
		CarrierLink 					= nyo.CarrierLink,
		CarrierLinkDescription 			= nyo.CarrierLinkDescription,
		PhysicianFindLink 				= nyo.PhysicianFindLink,
		EmployerKey 					= nyo.EmployerKey,
		SalaryFreezeFlag 				= nyo.SalaryFreezeFlag,
		CreditCostFlag 					= nyo.CreditCostFlag,
		AgeReduceRuleID 				= nyo.AgeReduceRuleID,
		CostAgeReduceRuleID 			= nyo.CostAgeReduceRuleID,
		SegmentedCoverageAmountRuleID 	= nyo.SegmentedCoverageAmountRuleID,    -- hmmm, be careful of the translation here
		SegmentedCoverageAmountFlag 	= nyo.SegmentedCoverageAmountFlag,
		StudentAge 						= nyo.StudentAge, 
		NonStudentAge 					= nyo.NonStudentAge, 
		OptionStartAppFlag 				= nyo.OptionStartAppFlag,
		OptionStartDate 				= nyo.OptionStartDate,
		OptionTerminationAppFlag 		= nyo.OptionTerminationAppFlag,
		OptionTerminationDate 			= nyo.OptionTerminationDate,
		PolicyNumber 					= nyo.PolicyNumber, 
		GroupNumber 					= nyo.GroupNumber, 
		SalaryEligibilityFlag 			= nyo.SalaryEligibilityFlag, 
		SalaryMinCheckFlag 				= nyo.SalaryMinCheckFlag, 
		SalaryEligibilityMinAmount 		= nyo.SalaryEligibilityMinAmount, 
		SalaryEligibilityMinProcessFlag	= nyo.SalaryEligibilityMinProcessFlag, 
		SalaryMaxCheckFlag 				= nyo.SalaryMaxCheckFlag, 
		SalaryEligibilityMaxAmount 		= nyo.SalaryEligibilityMaxAmount, 
		SalaryEligibilityMaxProcessFlag = nyo.SalaryEligibilityMaxProcessFlag, 
		GeneralPurposeFlag 				= nyo.GeneralPurposeFlag, 
		GeneralPurposeDate 				= nyo.GeneralPurposeDate, 
		GeneralPurposeID 				= nyo.GeneralPurposeID, 
		GeneralPurposeString 			= nyo.GeneralPurposeString, 
		DataChangeDate 					= @AEDataChangeDate, 
		AuditLogonID 					= nyo.AuditLogonID,
		HIPAAPlanName 					= nyo.HIPAAPlanName,
		PolicyNumber2 					= nyo.PolicyNumber2,
		HighDeductibleFlag 				= nyo.HighDeductibleFlag
	FROM	NextYearOptions nyo
	INNER JOIN Options o
		ON	o.EmployersID	= nyo.EmployersID
		AND o.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID = nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	WHERE 	nyo.EmployersID 			= @EmployersID
		AND nyp.ProductPlanStartDate 	= @PlanStartDate
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
                    	
	
	SET @varErrorLogMsg = 'Insert NextYearOptions into Options'		
	
    INSERT INTO Options
		(OptionsID, ProductsID, EmployersID, OptionName, OptionDisplayOrder, OptionProcessOrder, CarriersID, 
		HomeZipEligibiltyType, WorkZipEligibilityType, LocationZipEligibilityType, DependencyProductFlag, LockInMonths, 
		LockOutMonths, SalaryMultiple, FlatAmount, EOI_Step_Limit, MaximumStep, OptOutFlag, GrandFatherOptionFlag, 
		PCP1Flag, PCP2Flag, CarrierLink, CarrierLinkDescription, PhysicianFindLink, EmployerKey, SalaryFreezeFlag, 
		CreditCostFlag, AgeReduceRuleID, CostAgeReduceRuleID, SegmentedCoverageAmountRuleID, SegmentedCoverageAmountFlag, 
		StudentAge, NonStudentAge, OptionStartAppFlag, OptionStartDate, OptionTerminationAppFlag, OptionTerminationDate, 
		PolicyNumber, GroupNumber, SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, 
		SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, 
		GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, DataChangeDate, AuditLogonID, 
		HIPAAPlanName, PolicyNumber2, HighDeductibleFlag)
	SELECT nyo.OptionsID, nyo.ProductsID, nyo.EmployersID, nyo.OptionName, nyo.OptionDisplayOrder, nyo.OptionProcessOrder, nyo.CarriersID,
		nyo.HomeZipEligibiltyType, nyo.WorkZipEligibilityType, nyo.LocationZipEligibilityType, nyo.DependencyProductFlag, nyo.LockInMonths,
		nyo.LockOutMonths, nyo.SalaryMultiple, nyo.FlatAmount, nyo.EOI_Step_Limit, nyo.MaximumStep, nyo.OptOutFlag, nyo.GrandFatherOptionFlag,
		nyo.PCP1Flag, nyo.PCP2Flag, nyo.CarrierLink, nyo.CarrierLinkDescription, nyo.PhysicianFindLink, nyo.EmployerKey, nyo.SalaryFreezeFlag, 
		nyo.CreditCostFlag, nyo.AgeReduceRuleID, nyo.CostAgeReduceRuleID, nyo.SegmentedCoverageAmountRuleID, nyo.SegmentedCoverageAmountFlag,
		nyo.StudentAge, nyo.NonStudentAge, nyo.OptionStartAppFlag, nyo.OptionStartDate, nyo.OptionTerminationAppFlag, nyo.OptionTerminationDate,
		nyo.PolicyNumber, nyo.GroupNumber, nyo.SalaryEligibilityFlag, nyo.SalaryMinCheckFlag, nyo.SalaryEligibilityMinAmount,
		nyo.SalaryEligibilityMinProcessFlag, nyo.SalaryMaxCheckFlag, nyo.SalaryEligibilityMaxAmount, nyo.SalaryEligibilityMaxProcessFlag,
		nyo.GeneralPurposeFlag, nyo.GeneralPurposeDate, nyo.GeneralPurposeID, nyo.GeneralPurposeString, @AEDataChangeDate, nyo.AuditLogonID, 
		nyo.HIPAAPlanName, nyo.PolicyNumber2, nyo.HighDeductibleFlag
	FROM	NextYearOptions nyo
	LEFT OUTER JOIN Options o
		ON	o.EmployersID	= nyo.EmployersID
		AND o.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID = nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	WHERE	nyo.EmployersID = @EmployersID
		AND nyp.ProductPlanStartDate = @PlanStartDate
		AND o.OptionsID IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO OptionsHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	Options
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
		
	SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_OptionsAdditionalTables'
    --PRINT	'EXECUTE RollOver_BulkMove_OptionsAdditionalTables'
    EXEC 	@return = RollOver_BulkMove_OptionsAdditionalTables @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

    

    /** DefaultProductCoverage **/    
    SET @varErrorLogMsg = 'Delete from DefaultProductCoverage'

    DELETE	dpc
    FROM	DefaultProductCoverage dpc
	INNER JOIN NextYearProducts nyp
		ON	dpc.EmployersID	= nyp.EmployersID
		AND dpc.ProductsID	= nyp.ProductsID
	WHERE	dpc.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
        

    SET @varErrorLogMsg = 'Insert NextYearDefaultProductCoverage into DefaultProductCoverage'		
	
    INSERT INTO DefaultProductCoverage 
    		(ProductsID, EmployersID, ProcessOrder, DefaultOptionsID, DefaultCoverageLevelsID, 
    		DefaultCoverageAmount, EmployerKey, DataChangeDate, AuditLogonID)
    SELECT 	ny.ProductsID, ny.EmployersID, ny.ProcessOrder, ny.DefaultOptionsID, ny.DefaultCoverageLevelsID,
    		ny.DefaultCoverageAmount, ny.EmployerKey, @AEDataChangeDate, ny.AuditLogonID
    FROM	NextYearDefaultProductCoverage ny
	LEFT OUTER JOIN DefaultProductCoverage cy
		ON 	cy.EmployersID 	= ny.EmployersID
		AND cy.ProductsID 	= ny.ProductsID
	INNER JOIN NextYearProducts nyp
		ON 	ny.EmployersID 	= nyp.EmployersID
		AND ny.ProductsID 	= nyp.ProductsID
	WHERE 	ny.EmployersID 				= @EmployersID
		AND nyp.ProductPlanStartDate 	= @PlanStartDate
		AND cy.ProductsID 				IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DefaultProductCoverageHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	DefaultProductCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	/**** Exchange Table update for column mapping for Products. See the EE_TABLE and EE_COLUMN tables to understand the mappings  ***/
	
	DECLARE @PIColumnMapID int, @MaxColumnMapID int

	-- Select @EmployersID = EmployersID from NextYearProducts Where ProductsID = @ProductsID

	SET @varErrorLogMsg = 'Delete from Exg_Column_Map'

    DELETE	ecm
	FROM	Exg_Column_Map ecm
	INNER JOIN NextYearProducts nyp
		ON	ecm.PI_Campus_Employers_ID	= nyp.EmployersID
		AND	ecm.PI_Campus_Value			= nyp.ProductsID
	WHERE	ecm.PI_Campus_Employers_ID	= @EmployersID
		AND ecm.EE_Column_ID			= 4
		AND nyp.ProductPlanStartDate	= @PlanStartDate
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	SELECT	@MaxColumnMapID = Max(PI_Column_Map_ID)
	FROM	Exg_Column_Map
	
	CREATE TABLE #tempExgProducts(recordPosition int identity(1,1),PI_Column_Map_ID int)
	
	INSERT INTO #tempExgProducts(PI_Column_Map_ID)
		SELECT	PI_Column_Map_ID
		FROM	Exg_Column_Map ecm
		INNER JOIN NextYearProducts nyp
			ON	ecm.PI_Campus_Employers_ID 	= nyp.EmployersID
			AND	ecm.PI_Campus_Value 		= nyp.ProductsID
		WHERE 	ecm.PI_Campus_Employers_ID 	= @EmployersID
			AND ecm.EE_Column_ID 			= 7
			AND nyp.ProductPlanStartDate 	= @PlanStartDate
	
	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tempExgProducts
	
	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@PIColumnMapID = PI_Column_Map_ID 
			FROM	#tempExgProducts
			WHERE	recordPosition = @recordPosition
	
			SET @MaxColumnMapID = @MaxColumnMapID +1
				
			INSERT INTO Exg_Column_Map
				(PI_Column_Map_ID,EE_Column_ID,PI_Campus_Employers_ID, PI_Campus_Value,PI_Third_Party_Application_ID,
				PI_Third_Party_Value,PI_Data_Change_Date, PI_Audit_Logon_ID)
			SELECT @MaxColumnMapID,4,PI_Campus_Employers_ID,PI_Campus_Value,PI_Third_Party_Application_ID,
					PI_Third_Party_Value,getdate(),PI_Audit_Logon_ID
			FROM	Exg_Column_Map 
			WHERE	PI_Column_Map_ID = @PIColumnMapID
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET	@recordPosition = @recordPosition + 1
		END
	
	DROP TABLE #tempExgProducts
	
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
