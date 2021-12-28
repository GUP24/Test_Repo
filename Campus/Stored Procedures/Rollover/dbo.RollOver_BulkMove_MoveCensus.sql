if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MoveCensus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_MoveCensus]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				DependentCoverage
				Persons
				PersonSalaryValue
				DependentCoverageProductOption

Authors	:	Bobby Viall			08/01/2007

Modification History:  
  
	02/14/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE procedure dbo.RollOver_BulkMove_MoveCensus (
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
    		@AEDataChangeDate smalldatetime

    SET NOCOUNT ON

    SET @bError = 0
    --PRINT	'- Move Census -'

	SET @AEDataChangeDate = GetDate()
    
    /*** End DependentCoverage in CY when no DC exists in NY ***/
	SET @varErrorLogMsg = 'Update NextYearAgeEmpProductCarrier to AgeEmpProductCarrier'

    UPDATE dc
	SET	CoverageEndDate 			= dateadd(d,-1,prd.productplanstartdate),
		TerminationAssignmentDate 	= getdate(),
		CarrierTerminationDate 		= prd.productplanenddate,
		ProdOptCovTerminationDate	= prd.productplanenddate,
		reasontext 					= 'Rollover - Dependent not covered in next plan year',
		DataChangeDate 				= @AEDataChangeDate,
		AuditLogonID 				= -5
	FROM DependentCoverage dc
	INNER JOIN personcoverage pc 
		ON dc.personscoverageid 	= pc.personscoverageid
	INNER JOIN products prd 
		ON pc.productsid 			= prd.productsid
	INNER JOIN nextyearproducts nyprd 
		ON prd.productsid 			= nyprd.productsid
	INNER JOIN nextyearpersoncoverage nypc 
		ON pc.personsid 			= nypc.personsid 
		AND pc.productsid 			= nypc.productsid
	LEFT JOIN nextyeardependentcoverage nydc 
		ON nypc.personscoverageid 	= nydc.personscoverageid 
		AND dc.dependentsid 		= nydc.dependentsid
	WHERE dc.employersid 				= @EmployersID
		AND nydc.dependentsid 			IS NULL
		AND (dc.coverageenddate 		IS NULL 
			OR dc.coverageenddate 		> getdate())
		AND (pc.coverageenddate 		IS NULL 
			OR pc.coverageenddate 		> getdate())
		AND pc.coverageenddate 			IS NULL
		AND nyprd.productplanstartdate	= @PlanStartDate
				
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
				
	/*** Update DependentCoverageHistory ***/
	-- History updated below
	

    /*** Persons PayCycle  ***/
    /*** we need to do some translation due to PayCycleIDs not matching between years ***/
    SET @varErrorLogMsg = 'Update NextYearSalaries into Persons'
	
	UPDATE p
    SET PayCycleID 		= pc.PayCycleID,
    	DataChangeDate	= @AEDataChangeDate,
        AuditLogonID 	= nys.AuditLogonID
    FROM Persons p 
    INNER JOIN NextYearSalaries nys 
    	ON p.PersonsID 			= nys.PersonsID
    INNER JOIN NextYearPayCycle nypc 
    	ON nys.PayCycleID 		= nypc.PayCycleID
    INNER JOIN PayCycle pc 
    	ON nypc.EmployersID 	= pc.EmployersID 
    	AND nypc.EmployerKey	= pc.EmployerKey
    WHERE p.EmployersID 	= @EmployersID
				
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
				
	/*** Update PersonsHistory ***/
	SET 	@varErrorLogMsg = 'Update PersonsHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PersonsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM Persons
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

    /** Persons Salaries  **/
    SET @varErrorLogMsg = 'Update NextYearSalaries into PersonSalaryValue'
	
	UPDATE psv
    SET Salary1Value 	= nys.Salary1Value, 
        Salary2Value 	= nys.Salary2Value, 
        Salary3Value 	= nys.Salary3Value, 
        Salary4Value 	= nys.Salary4Value, 
        Salary5Value	= nys.Salary5Value, 
        Salary6Value 	= nys.Salary6Value, 
        Salary7Value 	= nys.Salary7Value,
        DataChangeDate	= @AEDataChangeDate,
        AuditLogonID 	= nys.AuditLogonID
    FROM PersonSalaryValue psv
    INNER JOIN NextYearSalaries nys 
        ON psv.PersonsID 	= nys.PersonsID
    INNER JOIN Persons p 
    	ON nys.PersonsID 	= p.PersonsID
    WHERE p.EmployersID 	= @EmployersID
					
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
				
	/*** Update PersonSalaryValueHistory ***/
	SET 	@varErrorLogMsg = 'Update PersonSalaryValueHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PersonSalaryValueHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM PersonSalaryValue
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

    /*** Coverages .... ***/
    
	/*** PersonCoverage ***/
	SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_MovePersonCoverage'
	--PRINT	@varErrorLogMsg
	EXEC 	@return = RollOver_BulkMove_MovePersonCoverage @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** PersonsLevelCoverage ***/
	SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_MovePersonsLevelCoverage'
	--PRINT	@varErrorLogMsg
	EXEC 	@return = RollOver_BulkMove_MovePersonsLevelCoverage @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** DependentCoverage & BenCvgPer ***/
	SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_MoveDependentCoverage'
	--PRINT	@varErrorLogMsg
	EXEC 	@return = RollOver_BulkMove_MoveDependentCoverage @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** PendingPersCoverage ***/
	SET 	@varErrorLogMsg = 'EXECUTE RollOver_BulkMove_MovePendingPersCoverage'
	--PRINT	@varErrorLogMsg
	EXEC 	@return = RollOver_BulkMove_MovePendingPersCoverage @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 OR @return != 0
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	/*** Set DC Product, Option, CoverageLevelsID = PC ***/
	SET @varErrorLogMsg = 'Update PersonCoverage into DependentCoverage'
	
	UPDATE dc
	SET	productsid 					= pc.productsid,
		optionsid 					= pc.optionsid,
		prodoptcovterminationdate	= pc.prodoptcovterminationdate,
		eeCoveragelevelsid 			= pc.eeCoveragelevelsid,
		DataChangeDate 				= @AEDataChangeDate,
		Auditlogonid 				= -5,
		ReasonText 					= 'Rollover - Set OptionsID for DC = OptionsID PC'
	FROM PersonCoverage pc
	INNER JOIN DependentCoverage dc
		ON pc.personscoverageid 	= dc.personscoverageid
	WHERE (
			IsNull(pc.productsid,0) 					!=	IsNull(dc.productsid,0)
			OR IsNull(pc.optionsid,0) 					!= 	IsNull(dc.optionsid,0)
			OR IsNull(pc.prodoptcovterminationdate,'')	!= 	IsNull(dc.prodoptcovterminationdate,'')
			OR IsNull(pc.eeCoveragelevelsid,0)			!= 	IsNull(dc.eeCoveragelevelsID,0)	)
		AND pc.EmployersID 		= @EmployersID
		AND dc.coverageenddate 	IS NULL
		
	/*** Update DependentCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update DependentCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DependentCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM DependentCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -177
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
	
	
	/*** DependentProductOptions ***/	
	DECLARE @dte1 AS datetime
	DECLARE @dte2 AS datetime
	
	SET @dte1 = dateadd(d,-1,getdate())
	SET @dte2 = dateadd(d,1,@dte1)

	CREATE table #t
	(
		RecordID int,
		DependentCoveragesID int,
		dcCoverageEndDate datetime,
		dcpoCoverageEndDate datetime,
		dcProductsID int,
		dcpoProductsID int,
		dcOptionsID int,
		dcpoOptionsID int
	)

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	

	SET @varErrorLogMsg = 'Insert DependentCoverage & DependentCoverageProductOption into #t'		
	
    INSERT INTO #t 
		(DependentCoveragesID,dcCoverageEndDate,dcpoCoverageEndDate,
		dcProductsID,dcpoProductsID,dcOptionsID,dcpoOptionsID)
	SELECT dc.DependentCoveragesID, dc.CoverageEndDate, dcpo.CoverageEndDate AS DCPOEndDate,
		dc.ProductsID,dcpo.ProductsID, dc.OptionsID, dcpo.OptionsID
	FROM DependentCoverage dc 
	INNER JOIN PersonCoverage pc 
		ON dc.PersonsCoverageID = pc.PersonsCoverageID
	INNER JOIN DependentCoverageProductOption dcpo 
		ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE ( 
			(datediff(day, @dte1, dc.DataChangeDate) >= 0 
			AND datediff(day,@dte2, dc.DataChangeDate) <= 0)
	    	OR (datediff(day, @dte1, pc.DataChangeDate) >= 0 
			AND datediff(day, @dte2, pc.DataChangeDate) <= 0) )
		AND	(ISNULL(dc.CoverageEndDate,@PlanStartDate) != ISNULL(dcpo.CoverageEndDate,@PlanStartDate)
		OR ISNULL(dc.ProductsID,0) != ISNULL(dcpo.ProductsID,0)
		OR ISNULL(dc.OptionsID,0) != ISNULL(dcpo.OptionsID,0) )
		AND	dc.[EmployersID] = @EmployersID

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	SET @varErrorLogMsg = 'Update #t into DependentCoverageProductOption'		
	
    UPDATE 	dcpo
	SET ProductsID = 
			CASE 
				WHEN ISNULL(t.dcProductsID,0) != ISNULL(t.dcpoProductsID,0) 
					THEN t.dcProductsID 
				ELSE t.dcpoProductsID 
			END,
		OptionsID = 
			CASE 
				WHEN ISNULL(t.dcOptionsID,0) != ISNULL(t.dcpoOptionsID,0) 
					THEN t.dcOptionsID 
				ELSE t.dcpoOptionsID 
			END,
		CoverageEndDate = 
			CASE 
				WHEN ISNULL(t.dcCoverageEndDate,@PlanStartDate) != ISNULL(t.dcpoCoverageEndDate,@PlanStartDate) 
					THEN t.dcCoverageEndDate 
				ELSE t.dcpoCoverageEndDate 
			END,
		DepCovDataChangeDate = dc.DataChangeDate, 
		DataChangeDate = @AEDataChangeDate
	FROM DependentCoverageProductOption dcpo
	INNER JOIN DependentCoverage dc
		ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
	INNER JOIN #t t
		ON t.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE dc.[EmployersID] = @EmployersID

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
		
	/*** Update DependentCoverageProductOptionHistory ***/
	SET 	@varErrorLogMsg = 'Update DependentCoverageProductOptionHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DependentCoverageProductOptionHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM DependentCoverageProductOption
		WHERE	DataChangeDate	= @AEDataChangeDate
		
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	DROP TABLE #t
	

PRINT	'Step 5/6 Complete'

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
