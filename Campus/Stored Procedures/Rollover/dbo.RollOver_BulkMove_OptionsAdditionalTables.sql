--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_OptionsAdditionalTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_OptionsAdditionalTables]
--GO


/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				OptionsLevels
				OptionsLevelsText
				ClassesOptions
				OptionsCoverageLevels
				EmployersNegativesOptions
				EmployersLocationOptions
				EmployersStateOptions
				EmployersZipCodesOptions
				Exg_Column_Map

Authors	:	Bobby Viall			06/13/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178
	03/27/2009		Bobby Viall		TD #8980	Added new columns for Products, Options, & OptionsCoverageLevels

*******************************************************************/

-- EXEC dba.StageToDBO


CREATE procedure STAGE.RollOver_BulkMove_OptionsAdditionalTables (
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

    /*** OptionsLevels ***/
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearOptionsLevels to OptionsLevels'

    UPDATE cy
	SET OptionsID 				= ny.OptionsID, 
		ProductsID 				= ny.ProductsID, 
		EmployersID 			= ny.EmployersID, 
		LevelFlag 				= ny.LevelFlag, 
		LevelName 				= ny.LevelName, 
		LevelDisplayOrder 		= ny.LevelDisplayOrder, 
		LevelProcessOrder 		= ny.LevelProcessOrder, 
		MinimumVolume 			= ny.MinimumVolume, 
		MaximumVolume 			= ny.MaximumVolume, 
		MaxVolSalMultiple 		= ny.MaxVolSalMultiple, 
		IncrementalAmount 		= ny.IncrementalAmount, 
		VolumeFlag 				= ny.VolumeFlag, 
		EmployerKey 			= ny.EmployerKey, 
		DataChangeDate 			= @AEDataChangeDate, 
		AuditLogonID 			= ny.AuditLogonID,
		NewHireMinimumVolume 	= ny.NewHireMinimumVolume,
		NewHireMaximumVolume 	= ny.NewHireMaximumVolume
	FROM OptionsLevels cy
	INNER JOIN NextYearOptionsLevels ny
		ON cy.OptionsLevelsID	= ny.OptionsLevelsID
		AND cy.EmployersID 		= ny.EmployersID
	INNER JOIN NextYearProducts P
		ON ny.EmployersID 		= p.EmployersID
		AND ny.ProductsID 		= p.ProductsID
	WHERE ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
	
	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	
	SET @varErrorLogMsg = 'Insert NextYearOptionsLevels to OptionsLevels'

    INSERT INTO OptionsLevels
		(OptionsLevelsID, OptionsID, ProductsID, EmployersID, LevelFlag, LevelName, LevelDisplayOrder, LevelProcessOrder, 
		MinimumVolume, MaximumVolume, MaxVolSalMultiple, IncrementalAmount, VolumeFlag, EmployerKey, DataChangeDate,
		AuditLogonID, NewHireMinimumVolume,NewHireMaximumVolume)
	SELECT ny.OptionsLevelsID, ny.OptionsID, ny.ProductsID, ny.EmployersID, ny.LevelFlag, ny.LevelName, ny.LevelDisplayOrder, ny.LevelProcessOrder, 
		ny.MinimumVolume, ny.MaximumVolume, ny.MaxVolSalMultiple, ny.IncrementalAmount, ny.VolumeFlag, ny.EmployerKey, @AEDataChangeDate,
		ny.AuditLogonID, ny.NewHireMinimumVolume, ny.NewHireMaximumVolume
	FROM NextYearOptionsLevels ny
	LEFT OUTER JOIN OptionsLevels cy
		ON cy.OptionsLevelsID	= ny.OptionsLevelsID
		AND cy.EmployersID 		= ny.EmployersID
	INNER JOIN NextYearProducts P
		ON ny.EmployersID 		= p.EmployersID
		AND ny.ProductsID 		= p.ProductsID
	WHERE ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
		AND cy.OptionsLevelsID 		IS NULL		

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO OptionsLevelsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM OptionsLevels
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
	END	
		

    /*** OptionsLevelsText ***/    
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearOptionsLevelsText to OptionsLevelsText'

    UPDATE cy
	SET ProductsID 					= ny.ProductsID, 
		EmployersID 				= ny.EmployersID, 
		LevelText 					= ny.LevelText, 
		LevelTypeFlag 				= ny.LevelTypeFlag, 
		EmployerKey 				= ny.EmployerKey, 
		DataChangeDate 				= @AEDataChangeDate, 
		AuditLogonID 				= ny.AuditLogonID,
		EOIProcessFlag 				= ny.EOIProcessFlag,
		EOIAmountFlag 				= ny.EOIAmountFlag,
		EOIPermittedAmount 			= ny.EOIPermittedAmount,
		NewHireEOIPermittedAmount	= ny.NewHireEOIPermittedAmount
	FROM OptionsLevelsText cy
	INNER JOIN NextYearOptionsLevelsText ny
		ON cy.OptionsID 	= ny.OptionsID
		AND cy.LevelFlag 	= ny.LevelFlag
		AND cy.EmployersID 	= ny.EmployersID
	INNER JOIN NextYearProducts P
		ON ny.EmployersID 	= p.EmployersID
		AND ny.ProductsID 	= p.ProductsID
	WHERE ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	

	
	SET @varErrorLogMsg = 'Insert NextYearOptionsLevelsText to OptionsLevelsText'

    INSERT INTO OptionsLevelsText
		(OptionsID, ProductsID, EmployersID, LevelFlag, LevelText, LevelTypeFlag, EmployerKey, DataChangeDate,
		AuditLogonID, EOIProcessFlag,EOIAmountFlag,EOIPermittedAmount,NewHireEOIPermittedAmount)
	SELECT ny.OptionsID, ny.ProductsID, ny.EmployersID, ny.LevelFlag, ny.LevelText, ny.LevelTypeFlag, ny.EmployerKey, @AEDataChangeDate,
		ny.AuditLogonID, ny.EOIProcessFlag, ny.EOIAmountFlag, ny.EOIPermittedAmount, ny.NewHireEOIPermittedAmount
	FROM NextYearOptionsLevelsText ny
	LEFT OUTER JOIN OptionsLevelsText cy
		ON ny.OptionsID 	= cy.OptionsID
		AND ny.LevelFlag 	= cy.LevelFlag
		AND ny.EmployersID	= cy.EmployersID
	INNER JOIN NextYearProducts P
		ON ny.EmployersID 	= p.EmployersID
		AND ny.ProductsID 	= p.ProductsID
	WHERE ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
		AND (cy.OptionsID 			IS NULL
			OR cy.LevelFlag 		IS NULL)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO OptionsLevelsTextHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM OptionsLevelsText
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


    /*** ClassesOptions ***/    
    SET @varErrorLogMsg = 'Delete from ClassesOptions'

    DELETE co
    FROM ClassesOptions co
	INNER JOIN NextYearOptions nyo
		ON	co.EmployersID	= nyo.EmployersID
		AND co.OptionsID	= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID = nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	LEFT OUTER JOIN NextYearClassesOptions nyco
		ON	co.EmployersID	= nyco.EmployersID
		AND co.OptionsID	= nyco.OptionsID
		AND co.eeClassID	= nyco.eeClassID
	WHERE	co.EmployersID 				= @EmployersID
		AND nyp.ProductPlanStartDate 	= @PlanStartDate
		AND nyco.eeClassID				IS NULL
                          
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
        

    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearClassesOptions to ClassesOptions'

    UPDATE cy
	SET EmployerKey 	= ny.EmployerKey, 
		DataChangeDate	= @AEDataChangeDate,
		AuditLogonID 	= ny.AuditLogonID
	FROM ClassesOptions cy
	INNER JOIN NextYearClassesOptions ny
		ON 	cy.OptionsID 	= ny.OptionsID
		AND cy.eeClassID 	= ny.eeClassID
		AND cy.EmployersID	= ny.EmployersID
	INNER JOIN NextYearProducts p
		ON 	ny.EmployersID	= p.EmployersID
		AND ny.ProductsID 	= p.ProductsID
	WHERE 	ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
                
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	

	
	SET @varErrorLogMsg = 'Insert NextYearClassesOptions to ClassesOptions'

    INSERT INTO ClassesOptions
		(eeClassID, EmployersID, ProductsID, OptionsID, EmployerKey, DataChangeDate, AuditLogonID)
	SELECT nyco.eeClassID, nyco.EmployersID, nyco.ProductsID, nyco.OptionsID, nyco.EmployerKey, @AEDataChangeDate, nyco.AuditLogonID
	FROM NextYearClassesOptions nyco
	LEFT OUTER JOIN ClassesOptions co
		ON	nyco.EmployersID	= co.EmployersID
		AND nyco.OptionsID		= co.OptionsID
		AND nyco.eeClassID		= co.eeClassID
	INNER JOIN NextYearOptions nyo
		ON	nyco.EmployersID	= nyo.EmployersID
		AND nyco.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyco.EmployersID 			= @EmployersID
		AND nyp.ProductPlanStartDate 	= @PlanStartDate
		AND co.eeClassID				IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO ClassesOptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM ClassesOptions
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
	END
		

    /*** OptionsCoverageLevels -  delete the ones that aren't continued, update the ones that are, insert the new ones ***/
    
    SET @varErrorLogMsg = 'Delete from OptionsCoverageLevels'

    DELETE	ocl
    FROM	OptionsCoverageLevels ocl
	INNER JOIN NextYearOptions nyo
		ON	ocl.EmployersID = nyo.EmployersID
		AND ocl.OptionsID	= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID = nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	LEFT OUTER JOIN NextYearOptionsCvgLevels nyocl
		ON	ocl.EmployersID			= nyocl.EmployersID
		AND ocl.OptionsID			= nyocl.OptionsID
		AND ocl.eeCoverageLevelsID	= nyocl.eeCoverageLevelsID
	WHERE	ocl.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyocl.eeCoverageLevelsID	IS NULL

    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END   


    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearOptionsCvgLevels to OptionsCoverageLevels'
	
	UPDATE ocl
	SET EmployersID 			= nyocl.EmployersID,
		CoverageName 			= nyocl.CoverageName,
		CoverageDisplayOrder	= nyocl.CoverageDisplayOrder,
		EmployerKey 			= nyocl.EmployerKey,
		DataChangeDate 			= @AEDataChangeDate, 
		AuditLogonID 			= nyocl.AuditLogonID,
		MinMonthHSAAmount 		= nyocl.MinMonthHSAAmount,
		MaxMonthHSAAmount		= nyocl.MaxMonthHSAAmount,
		EmployerHSAContribution = nyocl.EmployerHSAContribution
	FROM NextYearOptionsCvgLevels nyocl
	INNER JOIN OptionsCoverageLevels ocl
		ON	nyocl.EmployersID			= ocl.EmployersID
		AND nyocl.OptionsID				= ocl.OptionsID
		AND nyocl.eeCoverageLevelsID	= ocl.eeCoverageLevelsID
	INNER JOIN NextYearOptions nyo
		ON	ocl.EmployersID = nyo.EmployersID
		AND ocl.OptionsID	= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID = nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	WHERE	ocl.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
	
	
	SET @varErrorLogMsg = 'Insert NextYearOptionsCvgLevels to OptionsCoverageLevels'
	
	INSERT INTO OptionsCoverageLevels 
			(eeCoverageLevelsID, OptionsID, EmployersID, CoverageName, 
			CoverageDisplayOrder, EmployerKey, DataChangeDate, AuditLogonID,
			MinMonthHSAAmount, MaxMonthHSAAmount, EmployerHSAContribution)
	SELECT 	nyocl.eeCoverageLevelsID, nyocl.OptionsID, nyocl.EmployersID, nyocl.CoverageName, 
			nyocl.CoverageDisplayOrder, nyocl.EmployerKey, @AEDataChangeDate, nyocl.AuditLogonID,
			nyocl.MinMonthHSAAmount, nyocl.MaxMonthHSAAmount, nyocl.EmployerHSAContribution
	FROM NextYearOptionsCvgLevels nyocl
	LEFT OUTER JOIN OptionsCoverageLevels ocl
		ON	nyocl.EmployersID			= ocl.EmployersID
		AND nyocl.OptionsID				= ocl.OptionsID
		AND nyocl.eeCoverageLevelsID	= ocl.eeCoverageLevelsID
	INNER JOIN NextYearOptions nyo
		ON	nyocl.EmployersID	= nyo.EmployersID
		AND nyocl.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyocl.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND ocl.eeCoverageLevelsID		IS NULL
	
	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO OptionsCoverageLevelsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM OptionsCoverageLevels
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
                    	

    /***  EmpNegOptions ***/
    SET @varErrorLogMsg = 'Delete from EmployersNegativesOptions'
	
	DELETE eno
	FROM EmployersNegativesOptions eno
	LEFT OUTER JOIN NextYearEmpNegOptions nyeno
		ON	eno.EmployersID	= nyeno.EmployersID
		AND eno.OptionsID	= nyeno.OptionsID
	INNER JOIN NextYearOptions nyo
		ON	eno.EmployersID = nyo.EmployersID
		AND eno.OptionsID	= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID	= nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	WHERE	eno.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyeno.OptionsID				IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END 
		
	
    SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearEmpNegOptions to EmployersNegativesOptions'
	
	UPDATE eno
	SET NegativeOptionsID	= nyeno.NegativeOptionsID,
		DataChangeDate 		= @AEDataChangeDate, 
		AuditLogonID 		= nyeno.AuditLogonID
	FROM NextYearEmpNegOptions nyeno
	INNER JOIN EmployersNegativesOptions eno
		ON	nyeno.EmployersID	= eno.EmployersID
		AND nyeno.OptionsID		= eno.OptionsID
	INNER JOIN NextYearOptions nyo
		ON	nyeno.EmployersID	= nyo.EmployersID
		AND nyeno.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyeno.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
	
	
	SET @varErrorLogMsg = 'Insert NextYearEmpNegOptions to EmployersNegativesOptions'

	INSERT INTO EmployersNegativesOptions 
		(EmployersID, ProductsID, OptionsID, NegativeOptionsID, DataChangeDate, AuditLogonID)
    SELECT nyeno.EmployersID, nyeno.ProductsID, nyeno.OptionsID, nyeno.NegativeOptionsID, @AEDataChangeDate, nyeno.AuditLogonID
	FROM NextYearEmpNegOptions nyeno
	LEFT OUTER JOIN EmployersNegativesOptions eno
		ON	nyeno.EmployersID	= eno.EmployersID
		AND nyeno.OptionsID		= eno.OptionsID
	INNER JOIN NextYearOptions nyo
		ON	nyeno.EmployersID	= nyo.EmployersID
		AND nyeno.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyeno.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND eno.OptionsID				IS NULL

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersNegativesOptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM EmployersNegativesOptions
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		

    /*** NextYearEmpLocationOptions ***/
    SET @varErrorLogMsg = 'Delete from EmployersLocationOptions'
	
	DELETE elo
	FROM EmployersLocationOptions elo
	LEFT OUTER JOIN NextYearEmpLocationOptions nyelo 
		ON	elo.EmployersID			= nyelo.EmployersID
		AND elo.OptionsID			= nyelo.OptionsID 
		AND elo.EmployersLocationID	= nyelo.EmployersLocationID
	INNER JOIN NextYearOptions nyo
		ON	elo.EmployersID			= nyo.EmployersID
		AND elo.OptionsID			= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID 		= nyp.EmployersID
		AND nyo.ProductsID			= nyp.ProductsID
	WHERE	elo.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyelo.EmployersLocationID	IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END 

    
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearEmpLocationOptions to EmployersLocationOptions'

	UPDATE elo
	SET EmployersLocationID	= nyelo.EmployersLocationID, 
		EmployersID 		= nyelo.EmployersID, 
		OptionsID 			= nyelo.OptionsID, 
		EmployerKey 		= nyelo.EmployerKey,
		DataChangeDate 		= @AEDataChangeDate, 
		AuditLogonID 		= nyelo.AuditLogonID
	FROM NextYearEmpLocationOptions nyelo
	INNER JOIN EmployersLocationOptions elo
		ON	nyelo.EmployersID			= elo.EmployersID
		AND nyelo.OptionsID				= elo.OptionsID 
		AND nyelo.EmployersLocationID	= elo.EmployersLocationID
	INNER JOIN NextYearOptions nyo
		ON	nyelo.EmployersID			= nyo.EmployersID
		AND nyelo.OptionsID				= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID				= nyp.EmployersID
		AND nyo.ProductsID				= nyp.ProductsID
	WHERE	nyelo.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	
	SET @varErrorLogMsg = 'Insert NextYearEmpLocationOptions to EmployersLocationOptions'

	INSERT INTO EmployersLocationOptions 
		(EmployersLocationID, EmployersID, OptionsID, EmployerKey, DataChangeDate, AuditLogonID)
	SELECT nyelo.EmployersLocationID, nyelo.EmployersID, nyelo.OptionsID, nyelo.EmployerKey, @AEDataChangeDate, nyelo.AuditLogonID
	FROM NextYearEmpLocationOptions nyelo
	LEFT OUTER JOIN EmployersLocationOptions elo
		ON	nyelo.EmployersID			= elo.EmployersID
		AND nyelo.OptionsID				= elo.OptionsID 
		AND nyelo.EmployersLocationID	= elo.EmployersLocationID
	INNER JOIN NextYearOptions nyo
		ON	nyelo.EmployersID			= nyo.EmployersID
		AND nyelo.OptionsID				= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID				= nyp.EmployersID
		AND nyo.ProductsID				= nyp.ProductsID
	WHERE	nyelo.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND elo.EmployersLocationID		IS NULL

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersLocationOptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM EmployersLocationOptions
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


    /*** NextYearEmpStateOpts ***/
    SET @varErrorLogMsg = 'Delete from EmployersStateOptions'
	
	DELETE eso
	FROM EmployersStateOptions eso
	LEFT OUTER JOIN NextYearEmpStateOpts nyeso 
		ON	eso.OptionsID	= nyeso.OptionsID 
		AND eso.eeStatesID	= nyeso.eeStatesID
	INNER JOIN NextYearOptions nyo
		ON	eso.EmployersID = nyo.EmployersID
		AND eso.OptionsID	= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID	= nyp.EmployersID
		AND nyo.ProductsID	= nyp.ProductsID
	WHERE	eso.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyeso.eeStatesID			IS NULL
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END 

    
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearEmpStateOpts to EmployersStateOptions'

	UPDATE eso
	SET EmployersStatesOptionsID	= nyeso.EmployersStatesOptionsID, 
		eeStatesID 					= nyeso.eeStatesID, 
		OptionsID 					= nyeso.OptionsID, 
		HomeWorkFlag 				= nyeso.HomeWorkFlag, 
		EmployerKey 				= nyeso.EmployerKey,
		DataChangeDate 				= @AEDataChangeDate, 
		AuditLogonID 				= nyeso.AuditLogonID
	FROM NextYearEmpStateOpts nyeso
	INNER JOIN EmployersStateOptions eso
		ON	nyeso.OptionsID		= eso.OptionsID 
		AND nyeso.eeStatesID	= eso.eeStatesID
	INNER JOIN NextYearOptions nyo
		ON	nyeso.EmployersID	= nyo.EmployersID
		AND nyeso.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyeso.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	
	SET @varErrorLogMsg = 'Insert NextYearEmpStateOpts to EmployersStateOptions'

	INSERT INTO EmployersStateOptions 
			(EmployersStatesOptionsID, EmployersID, eeStatesID, OptionsID, 
			HomeWorkFlag, EmployerKey, DataChangeDate, AuditLogonID)
	SELECT 	nyeso.EmployersStatesOptionsID, nyeso.EmployersID, nyeso.eeStatesID, nyeso.OptionsID, 
			nyeso.HomeWorkFlag, nyeso.EmployerKey, @AEDataChangeDate, nyeso.AuditLogonID
	FROM NextYearEmpStateOpts nyeso
	LEFT OUTER JOIN EmployersStateOptions eso
		ON	nyeso.OptionsID		= eso.OptionsID 
		AND nyeso.eeStatesID	= eso.eeStatesID
	INNER JOIN NextYearOptions nyo
		ON	nyeso.EmployersID	= nyo.EmployersID
		AND nyeso.OptionsID		= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID		= nyp.EmployersID
		AND nyo.ProductsID		= nyp.ProductsID
	WHERE	nyeso.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND eso.eeStatesID				IS NULL

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersStateOptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM EmployersStateOptions
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


    /*** NextYearEmpZipCodesOpts ***/
    SET @varErrorLogMsg = 'Delete from EmployersZipCodesOptions'
	
	DELETE ezco
	FROM EmployersZipCodesOptions ezco 
	LEFT OUTER JOIN NextYearEmpZipCodesOpts nyezco 
		ON	ezco.OptionsID			= nyezco.OptionsID 
		AND ezco.EmployersZipCodes	= nyezco.EmployersZipCodes
	INNER JOIN NextYearOptions nyo
		ON	ezco.EmployersID		= nyo.EmployersID
		AND ezco.OptionsID			= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID			= nyp.EmployersID
		AND nyo.ProductsID			= nyp.ProductsID
	WHERE	ezco.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND nyezco.EmployersZipCodes	IS NULL
        
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END 

    
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update NextYearEmpZipCodesOpts to EmployersZipCodesOptions'

	UPDATE ezco
	SET EmployersID 		= nyezco.EmployersID, 
		EmployersZipCodes	= nyezco.EmployersZipCodes, 
		OptionsID 			= nyezco.OptionsID, 
		HomeWorkFlag 		= nyezco.HomeWorkFlag, 
		EmployerKey 		= nyezco.EmployerKey, 
		DataChangeDate 		= @AEDataChangeDate, 
		AuditLogonID 		= nyezco.AuditLogonID
	FROM NextYearEmpZipCodesOpts nyezco 
	INNER JOIN EmployersZipCodesOptions ezco
		ON	nyezco.OptionsID			= ezco.OptionsID 
		AND nyezco.EmployersZipCodes	= ezco.EmployersZipCodes
	INNER JOIN NextYearOptions nyo
		ON	nyezco.EmployersID			= nyo.EmployersID
		AND nyezco.OptionsID			= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID				= nyp.EmployersID
		AND nyo.ProductsID				= nyp.ProductsID
	WHERE	nyezco.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	
	SET @varErrorLogMsg = 'Insert NextYearEmpZipCodesOpts to EmployersZipCodesOptions'

	INSERT INTO EmployersZipCodesOptions 
			(EmployersID, EmployersZipCodes, OptionsID, 
			HomeWorkFlag, EmployerKey, DataChangeDate, AuditLogonID)
	SELECT 	nyezco.EmployersID, nyezco.EmployersZipCodes, nyezco.OptionsID, 
			nyezco.HomeWorkFlag, nyezco.EmployerKey, @AEDataChangeDate, nyezco.AuditLogonID
	FROM NextYearEmpZipCodesOpts nyezco 
	LEFT OUTER JOIN EmployersZipCodesOptions ezco
		ON	nyezco.OptionsID			= ezco.OptionsID 
		AND nyezco.EmployersZipCodes	= ezco.EmployersZipCodes
	INNER JOIN NextYearOptions nyo
		ON	nyezco.EmployersID			= nyo.EmployersID
		AND nyezco.OptionsID			= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID				= nyp.EmployersID
		AND nyo.ProductsID				= nyp.ProductsID
	WHERE	nyezco.EmployersID			= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND ezco.EmployersZipCodes		IS NULL

	/*** Update History ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO EmployersZipCodesOptionsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM EmployersZipCodesOptions
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	/**** Exchange Table update for column mapping for Options. See the EE_TABLE and EE_COLUMN tables to understand the mappings  ***/
	DECLARE @PIColumnMapID int, @MaxColumnMapID int

	SET @varErrorLogMsg = 'Delete from Exg_Column_Map'

    DELETE ecm
	FROM Exg_Column_Map ecm
	INNER JOIN NextYearOptions nyo
		ON	ecm.PI_Campus_Employers_ID	= nyo.EmployersID
		AND	ecm.PI_Campus_Value			= nyo.OptionsID
	INNER JOIN NextYearProducts nyp
		ON	nyo.EmployersID				= nyp.EmployersID
		AND	nyo.ProductsID				= nyp.ProductsID
	WHERE	ecm.PI_Campus_Employers_ID	= @EmployersID
		AND ecm.EE_Column_ID			= 5
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	
	/**** Exg_Column_Map ****/	
	SELECT @MaxColumnMapID = Max(PI_Column_Map_ID)
	FROM Exg_Column_Map
	
	CREATE TABLE #tmpExgOptions(recordPosition int identity(1,1),PI_Column_Map_ID int)

	INSERT INTO #tmpExgOptions(PI_Column_Map_ID)
		SELECT PI_Column_Map_ID
		FROM Exg_Column_Map ecm
			INNER JOIN NextYearOptions nyo
				ON	ecm.PI_Campus_Employers_ID	= nyo.EmployersID
				AND	ecm.PI_Campus_Value			= nyo.OptionsID
			INNER JOIN NextYearProducts nyp
				ON	nyo.EmployersID				= nyp.EmployersID
				AND	nyo.ProductsID				= nyp.ProductsID
			WHERE	ecm.PI_Campus_Employers_ID	= @EmployersID
				AND ecm.EE_Column_ID			= 6
				AND nyp.ProductPlanStartDate	= @PlanStartDate

	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmpExgOptions

	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@PIColumnMapID = PI_Column_Map_ID 
			FROM	#tmpExgOptions
			WHERE	recordPosition = @recordPosition

			SET @MaxColumnMapID = @MaxColumnMapID +1
				
			INSERT INTO Exg_Column_Map(PI_Column_Map_ID,EE_Column_ID,PI_Campus_Employers_ID,
				PI_Campus_Value,PI_Third_Party_Application_ID,PI_Third_Party_Value,PI_Data_Change_Date,
				PI_Audit_Logon_ID)
			SELECT @MaxColumnMapID,5,PI_Campus_Employers_ID,PI_Campus_Value,PI_Third_Party_Application_ID,
				PI_Third_Party_Value,getdate(),PI_Audit_Logon_ID
			FROM Exg_Column_Map 
			WHERE PI_Column_Map_ID = @PIColumnMapID

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END

			SET	@recordPosition = @recordPosition + 1
		END

	DROP TABLE #tmpExgOptions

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

