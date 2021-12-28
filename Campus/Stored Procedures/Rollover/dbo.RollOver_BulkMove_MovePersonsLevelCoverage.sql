if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MovePersonsLevelCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_MovePersonsLevelCoverage]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				PersonsLevelCoverage
				AppPersonsLevelCoverage

Authors	:	Bobby Viall			11/28/2007

Modification History:  
  
	02/14/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_MovePersonsLevelCoverage (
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
			@EndID int,
			@intCount int

    SET NOCOUNT ON

    SET @bError = 0

	SET @AEDataChangeDate = GetDate()
    
	/*** PersonsLevelCoverage ***/
	SET @varErrorLogMsg = 'Update NextYearPersonsLevelCoverage to PersonsLevelCoverage'
	PRINT @varErrorLogMsg

	UPDATE cy  
	SET EmployersID 	= ny.EmployersID,   
		PersonsID 		= ny.PersonsID,   
		OptionsLevelsID	= ny.OptionsLevelsID,   
		LevelFlag 		= ny.LevelFlag,   
		LevelAmount 	= ny.LevelAmount,   
		EmployerKey 	= ny.EmployerKey,   
		DataChangeDate 	= @AEDataChangeDate,   
		AuditLogonID 	= ny.AuditLogonID 
	FROM NextYearPersonsLevelCoverage ny
	INNER JOIN PersonsLevelCoverage cy   
		ON	ny.EmployersID	= cy.EmployersID
		AND ny.PersonsID 	= cy.PersonsID
		AND ny.LevelFlag 	= cy.LevelFlag 
	INNER JOIN NextYearPersonCoverage nypc 
		ON	ny.PersonsCoverageID 	= nypc.PersonsCoverageID
	INNER JOIN PersonCoverage pc
		ON	nypc.PersonsID			= pc.PersonsID
		AND	nypc.ProductsID			= pc.ProductsID
		AND cy.PersonsCoverageID	= pc.PersonsCoverageID
	INNER JOIN NextYearProducts nyp
		ON	nypc.ProductsID			= nyp.ProductsID
	WHERE	ny.EmployersID 				= @EmployersID
		AND	nyp.ProductPlanStartDate 	= @PlanStartDate
		AND datediff(day, nypc.CoverageChangeDate, @PlanStartDate) >= 0

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** History updated below ***/
	/*
	SET @varErrorLogMsg = 'Insert NextYearPersonsLevelCoverage into PersonsLevelCoverage where App record exists and PLC record does not'		
	print @varErrorLogMsg
	
	INSERT INTO PersonsLevelCoverage 
		(PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, 
		LevelFlag, LevelAmount, EmployerKey, DataChangeDate, AuditLogonID)  
	SELECT pc.PersonsCoverageID, ny.EmployersID, ny.PersonsID, ny.OptionsLevelsID,
		ny.LevelFlag, ny.LevelAmount, ny.EmployerKey, @AEDataChangeDate, -178  
	FROM NextYearPersonsLevelCoverage ny
	LEFT OUTER JOIN PersonsLevelCoverage cy   
		ON	ny.EmployersID	= cy.EmployersID
		AND ny.PersonsID	= cy.PersonsID
		AND ny.LevelFlag	= cy.LevelFlag
	INNER JOIN AppPersonsLevelCoverage aplc
		ON	ny.EmployersID	= aplc.EmployersID
		AND ny.PersonsID	= aplc.PersonsID
		AND ny.LevelFlag	= aplc.LevelFlag
	INNER JOIN NextYearPersonCoverage nypc 
		ON	ny.PersonsCoverageID	= nypc.PersonsCoverageID
	INNER JOIN PersonCoverage pc
		ON	nypc.PersonsID			= pc.PersonsID
		AND	nypc.ProductsID			= pc.ProductsID
		AND aplc.PersonsCoverageID	= pc.PersonsCoverageID 
	INNER JOIN NextYearProducts nyp
		ON	nypc.ProductsID		= nyp.ProductsID
	WHERE	ny.EmployersID 				= @EmployersID
		AND	nyp.ProductPlanStartDate 	= @PlanStartDate
		AND datediff(day, nypc.CoverageChangeDate, @PlanStartDate) >= 0
		AND cy.PersonsCoverageID 		IS NULL
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	*/
	/*** History updated below ***/
	
	SET @varErrorLogMsg = 'Insert NextYearPersonsLevelCoverage to PersonsLevelCoverage'
	PRINT @varErrorLogMsg

	INSERT INTO PersonsLevelCoverage 
		(PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, 
		LevelFlag, LevelAmount, EmployerKey, DataChangeDate, AuditLogonID)  
	SELECT pc.PersonsCoverageID, ny.EmployersID, ny.PersonsID, ny.OptionsLevelsID,
		ny.LevelFlag, ny.LevelAmount, ny.EmployerKey, @AEDataChangeDate, ny.AuditLogonID  
	FROM NextYearPersonsLevelCoverage ny
	LEFT OUTER JOIN PersonsLevelCoverage cy   
		ON	ny.EmployersID	= cy.EmployersID
		AND ny.PersonsID	= cy.PersonsID
		AND ny.LevelFlag	= cy.LevelFlag 
	INNER JOIN NextYearPersonCoverage nypc 
		ON	ny.PersonsCoverageID	= nypc.PersonsCoverageID
	INNER JOIN PersonCoverage pc
		ON	nypc.PersonsID			= pc.PersonsID
		AND	nypc.ProductsID			= pc.ProductsID
	INNER JOIN NextYearProducts nyp
		ON	nypc.ProductsID			= nyp.ProductsID
	WHERE	ny.EmployersID 						= @EmployersID
		AND	nyp.ProductPlanStartDate 			= @PlanStartDate
		AND datediff(day, nypc.CoverageChangeDate, @PlanStartDate) >= 0
		AND (IsNull(nypc.CoverageEndDate, '') 	!= @PlanStartDate 
			OR nypc.CoverageEndDate 			IS NULL)
		AND cy.PersonsCoverageID 				IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** History updated below ***/

	/*** AppPersonsLevelCoverage ***/
	SET @varErrorLogMsg = 'Insert NextYearPersonsLevelCoverage to AppPersonsLevelCoverage'		
	PRINT @varErrorLogMsg
		
	INSERT INTO AppPersonsLevelCoverage 
		(PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, OptionsLevelsID, 
		LevelFlag, LevelAmount, EmployerKey, DataChangeDate, AuditLogonID) 
	SELECT pc.PersonsCoverageID, apc.AppPersonRecordID, nyplc.EmployersID, nyplc.PersonsID, nyplc.OptionsLevelsID, 
		nyplc.LevelFlag, nyplc.LevelAmount, nyplc.EmployerKey, @AEDataChangeDate, nyplc.AuditLogonID  
	FROM NextYearPersonsLevelCoverage nyplc
	INNER JOIN NextYearPersonCoverage nypc 
		ON	nyplc.PersonsCoverageID = nypc.PersonsCoverageID
	INNER JOIN PersonCoverage pc
		ON	nypc.PersonsID			= pc.PersonsID
		AND	nypc.ProductsID			= pc.ProductsID
	INNER JOIN NextYearProducts nyp
		ON	nypc.ProductsID			= nyp.ProductsID
	LEFT OUTER JOIN AppPersonCoverage apc
		ON	pc.PersonsCoverageID	= apc.PersonsCoverageID
		AND	nypc.CoverageChangeDate	= apc.CoverageChangeDate
	WHERE	nyplc.EmployersID			= @EmployersID
		AND	nyp.ProductPlanStartDate	= @PlanStartDate
		AND datediff(day, nypc.CoverageChangeDate, @PlanStartDate) < 0
	 		
	 	IF @@ERROR != 0 
			BEGIN
				SET @bError = 1
				GOTO ERRORHANDLER
		END
	/*** History updated below ***/
		
		
	/*** Update PersonsLevelCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update PersonsLevelCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PersonsLevelCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM PersonsLevelCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	IN (-177, -178)
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update AppPersonsLevelCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update AppPersonsLevelCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO AppPersonsLevelCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM AppPersonsLevelCoverage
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