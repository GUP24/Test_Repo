if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MoveDependentCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_MoveDependentCoverage]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				DependentCoverage
				AppDependentCoverage
				BeneficiaryCoveragePercents

Authors	:	Bobby Viall			11/28/2007

Modification History:  
  
	02/14/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_MoveDependentCoverage (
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
			@DependentCoveragesID int,
			@AppDepRecordID int,
			@EndID int,
			@intCount int,
			@PersonsCoverageID int

    SET NOCOUNT ON

    SET @bError = 0

	SET @AEDataChangeDate = GetDate()

	/*** DependentCoverage ***/
	SET @varErrorLogMsg = 'Update NextYearDependentCoverage into DependentCoverage where NY coverage was termed as of plan start'		
	PRINT @varErrorLogMsg
	
	UPDATE cy
	SET	CoverageEndDate 			= cyp.ProductPlanEndDate, 
		eeElectionTypeID 			= 6, 
		eeEventID 					= 33, 
		EventDate 					= GetDate(), 
		TerminationAssignmentDate 	= GetDate(),
		AssignmentDate 				= GetDate(), 
		ReasonText 					= 'Rollover - NY coverage was termed as of plan start', 
		DataChangeDate 				= @AEDataChangeDate, 
		AuditLogonID 				= -5
	FROM NextYearDependentCoverage ny
	INNER JOIN Dependents de
		ON	ny.EmployersID			= de.EmployersID
		AND ny.DependentsID 		= de.DependentsID
	INNER JOIN PersonCoverage pc
		ON	ny.EmployersID			= pc.EmployersID
		AND de.PersonsID			= pc.PersonsID
		AND ny.ProductsID			= pc.ProductsID
	INNER JOIN DependentCoverage cy
		ON	pc.PersonsCoverageID	= cy.PersonsCoverageID
		AND de.DependentsID			= cy.DependentsID
	INNER JOIN NextYearProducts nyp
		ON	ny.ProductsID 			= nyp.ProductsID
	INNER JOIN Products cyp
		ON	cy.ProductsID 			= cyp.ProductsID
	WHERE 	ny.EmployersID 					= @EmployersID
		AND nyp.ProductPlanStartDate 		= @PlanStartDate
		AND ny.CoverageBeginDate 			= IsNull(ny.CoverageEndDate, '')
		AND IsNull(ny.CoverageEndDate, '') 	= @PlanStartDate
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
		AND cy.CoverageEndDate 				IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** History updated below ***/
									
	/*** DependentCoverage ***/
	SET @varErrorLogMsg = 'Update NextYearDependentCoverage into DependentCoverage'		
	PRINT @varErrorLogMsg		

	UPDATE 	DependentCoverage
	SET		DependentsID 				= ny.DependentsID, 
			PersonsCoverageID 			= cy.PersonsCoverageID,		-- existing ID or newly assigned ID from RollOver_BulkMove_MovePersonCoverage, 
			EmployersID 				= ny.EmployersID, 
			ProductStartDate 			= ny.ProductStartDate, 
			CoverageBeginDate 			= ny.CoverageBeginDate, 
			CoverageChangeDate 			= ny.CoverageChangeDate, 
			CoverageEndDate 			= ny.CoverageEndDate, 
			PseudoSSN 					= ny.PseudoSSN, 
			eeElectionTypeID 			= ny.eeElectionTypeID, 
			eeEventID 					= ny.eeEventID, 
			EventDate 					= ny.EventDate, 
			PCPName1 					= ny.PCPName1, 
			PCPName2 					= ny.PCPName2, 
			EstPCP1Patient 				= ny.EstPCP1Patient,
			EstPCP2Patient 				= ny.EstPCP2Patient, 
			AssignmentDate 				= ny.AssignmentDate, 
			OverAgeCoverageFlag 		= ny.OverAgeCoverageFlag, 
			PriorCoverageMonth 			= ny.PriorCoverageMonth, 
			ReasonID 					= ny.ReasonID, 
			ReasonText 					= ny.ReasonText, 
			EmployerKey 				= ny.EmployerKey, 
			DataChangeDate 				= @AEDataChangeDate, 
			AuditLogonID 				= ny.AuditLogonID,
			ProductsID 					= ny.ProductsID,
			OptionsID 					= ny.OptionsID,
			eeCoverageLevelsID 			= ny.eeCoverageLevelsID,
			CarrierStartDate 			= ny.CarrierStartDate,
			CarrierTerminationDate 		= ny.CarrierTerminationDate,
			ProdOptCovTerminationDate	= ny.ProdOptCovTerminationDate
	FROM 	NextYearDependentCoverage ny
	INNER JOIN NextYearProducts nyp
		ON	ny.ProductsID 			= nyp.ProductsID
	INNER JOIN Dependents de
		ON	ny.EmployersID			= de.EmployersID
		AND ny.DependentsID 		= de.DependentsID
	INNER JOIN PersonCoverage pc
		ON	ny.EmployersID			= pc.EmployersID
		AND de.PersonsID			= pc.PersonsID
		AND ny.ProductsID			= pc.ProductsID
	INNER JOIN DependentCoverage cy
		ON	pc.PersonsCoverageID	= cy.PersonsCoverageID
		AND de.DependentsID			= cy.DependentsID
	WHERE  	ny.EmployersID 					= @EmployersID
		AND nyp.ProductPlanStartDate 		= @PlanStartDate
		AND (ny.CoverageBeginDate 			!= IsNull(ny.CoverageEndDate, '')
		OR 	IsNull(ny.CoverageEndDate, '')	!= @PlanStartDate)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

	/*** History updated below ***/
	
	
	SET @varErrorLogMsg = 'Insert NextYearDependentCoverage into DependentCoverage where App record exists and DC record does not'		
	PRINT @varErrorLogMsg
	
	INSERT INTO DependentCoverage (
			DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, 
			ProductStartDate, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, 
			eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
			AssignmentDate, OverAgeCoverageFlag, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, 
			DataChangeDate, AuditLogonID, ProductsID, OptionsID, eeCoverageLevelsID, 
			CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
	SELECT	adc.DependentCoveragesID, ny.DependentsID, pc.PersonsCoverageID AS PersonsCoverageID, ny.EmployersID, 
			ny.ProductStartDate, ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, ny.EmployerKey, 
			@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.ProductsID, ny.OptionsID, ny.eeCoverageLevelsID, 
			ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate
	FROM	NextYearDependentCoverage ny
	INNER JOIN NextYearProducts p 
		ON	ny.EmployersID	= p.EmployersID
		AND ny.ProductsID	= p.ProductsID
	INNER JOIN Dependents de
		ON	ny.EmployersID	= de.EmployersID
		AND ny.DependentsID = de.DependentsID
	INNER JOIN PersonCoverage pc
		ON	ny.EmployersID	= pc.EmployersID
		AND de.PersonsID	= pc.PersonsID
		AND ny.ProductsID	= pc.ProductsID
	INNER JOIN AppDependentCoverage adc
		ON	pc.PersonsCoverageID	= adc.PersonsCoverageID
		AND de.DependentsID			= adc.DependentsID
	LEFT OUTER JOIN DependentCoverage cy
		ON	pc.PersonsCoverageID	= cy.PersonsCoverageID
		AND de.DependentsID			= cy.DependentsID
	WHERE	ny.EmployersID						= @EmployersID
		AND p.ProductPlanStartDate				= @PlanStartDate
		AND (IsNull(adc.CoverageEndDate, '')	> @PlanStartDate	
			OR adc.CoverageEndDate				IS NULL)
		AND (IsNull(ny.CoverageEndDate, '')		!= @PlanStartDate	
			OR ny.CoverageEndDate				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
		AND cy.DependentCoveragesID 			IS NULL
	GROUP BY adc.DependentCoveragesID, ny.DependentsID, pc.PersonsCoverageID, ny.EmployersID, 
			ny.ProductStartDate, ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, ny.EmployerKey, ny.AuditLogonID, 
			ny.ProductsID, ny.OptionsID, ny.eeCoverageLevelsID, ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	SET @varErrorLogMsg = 'Insert NextYearDependentCoverage into DependentCoverage'		
	PRINT @varErrorLogMsg

	SELECT	@intCount = Count(*)
	FROM 	NextYearDependentCoverage ny
	INNER JOIN NextYearProducts nyp
		ON	ny.ProductsID	= nyp.ProductsID
	LEFT OUTER JOIN DependentCoverage cy
		ON	ny.DependentsID = cy.DependentsID
		AND ny.ProductsID	= cy.ProductsID
	WHERE  	ny.EmployersID 					= @EmployersID
		AND nyp.ProductPlanStartDate 		= @PlanStartDate
		AND ((ny.CoverageBeginDate 			!= IsNull(ny.CoverageEndDate, '')
		AND	IsNull(ny.CoverageEndDate, '') 	!= @PlanStartDate)
		OR	ny.CoverageEndDate 				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
		AND cy.DependentCoveragesID 		IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
					
	IF (@intCount > 0)
		BEGIN
			EXEC 	stp_s_newid 7, @intCount, 0, 0, @EmployersID, 0, 0, -178, @DependentCoveragesID OUTPUT, @EndID OUTPUT

			SELECT	@DependentCoveragesID AS DependentCoveragesID, ny.DependentsID, pc.PersonsCoverageID AS PersonsCoverageID, ny.EmployersID, 
					ny.ProductStartDate, ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, ny.eeElectionTypeID, 
					ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, 
					ny.OverAgeCoverageFlag, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, ny.EmployerKey, @AEDataChangeDate AS DataChangeDate, 
					ny.AuditLogonID, ny.ProductsID, ny.OptionsID, ny.eeCoverageLevelsID, ny.CarrierStartDate, ny.CarrierTerminationDate, 
					ny.ProdOptCovTerminationDate, IDENTITY(int, 0,1) AS RecordID
			INTO	#tmpDependentCoverage
			FROM 	NextYearDependentCoverage ny
			INNER JOIN NextYearProducts nyp
				ON	ny.EmployersID	= nyp.EmployersID
				AND ny.ProductsID	= nyp.ProductsID
			INNER JOIN Dependents de
				ON	ny.EmployersID	= de.EmployersID
				AND ny.DependentsID = de.DependentsID
			INNER JOIN PersonCoverage pc
				ON	ny.EmployersID	= pc.EmployersID
				AND de.PersonsID	= pc.PersonsID
				AND ny.ProductsID	= pc.ProductsID
			LEFT OUTER JOIN DependentCoverage cy
				ON	pc.PersonsCoverageID	= cy.PersonsCoverageID
				AND de.DependentsID			= cy.DependentsID
			WHERE  	ny.EmployersID					= @EmployersID
				AND nyp.ProductPlanStartDate		= @PlanStartDate
				AND ((ny.CoverageBeginDate			!= IsNull(ny.CoverageEndDate, '')
				AND	IsNull(ny.CoverageEndDate, '')	!= @PlanStartDate)
					OR	ny.CoverageEndDate 			IS NULL)
				AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
				AND cy.DependentCoveragesID			IS NULL

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END

			UPDATE #tmpDependentCoverage SET DependentCoveragesID = DependentCoveragesID + RecordID

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END

			INSERT INTO DependentCoverage (
					DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, 
					EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, 
					PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, DataChangeDate, AuditLogonID, ProductsID, 
					OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
			SELECT	DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, 
					EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, 
					PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, DataChangeDate, AuditLogonID, ProductsID,
					OptionsID, eeCoverageLevelsID,CarrierStartDate,	CarrierTerminationDate,	ProdOptCovTerminationDate
			FROM 	#tmpDependentCoverage

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
		END

		/*** History updated below ***/
				
	/*** AppDependentCoverage ***/				
	SET @varErrorLogMsg = 'Insert NextYearDependentCoverage into AppDependentCoverage'		
	PRINT @varErrorLogMsg

	-- Join to AppDependentCoverage for correct DC ID
	SELECT 	NULL AS AppDepRecordID, adc.DependentCoveragesID, ny.DependentsID, adc.PersonsCoverageID, ny.EmployersID, ny.ProductStartDate, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, 
			ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.EmployerKey,
			1 AS eeApprovalFlagID, -20 AS ApprovedBy, ny.EventDate AS ApprovalDate, NULL AS RejectionReason, NULL AS ProofDocument,
			NULL AS ProofSubmissionDate, IsNULL(max(adc.SaveOrder), 0) + 1 AS SaveOrder, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, 
			apc.AppPersonRecordID, @AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.ProductsID, ny.OptionsID, 
			ny.eeCoverageLevelsID, ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, IDENTITY(int, 0,1) AS RecordID  
	INTO	#tmpAppDependentCoverage	
	FROM	NextYearDependentCoverage ny	
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	INNER JOIN Dependents de
		ON	ny.EmployersID	= de.EmployersID
		AND ny.DependentsID = de.DependentsID
	INNER JOIN PersonCoverage pc
		ON	ny.EmployersID	= pc.EmployersID
		AND de.PersonsID	= pc.PersonsID
		AND ny.ProductsID	= pc.ProductsID
	INNER JOIN AppDependentCoverage adc
		ON	pc.PersonsCoverageID	= adc.PersonsCoverageID
		AND de.DependentsID			= adc.DependentsID
		AND ny.CoverageChangeDate	= adc.CoverageChangeDate
	LEFT OUTER JOIN AppPersonCoverage apc
		ON 	pc.PersonsCoverageID	= apc.PersonsCoverageID
		AND ny.CoverageChangeDate	= apc.CoverageChangeDate
	WHERE	ny.EmployersID			= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
		AND (ny.CoverageEndDate		!= @PlanStartDate 
		OR ny.CoverageEndDate IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
	GROUP BY
		adc.DependentCoveragesID, ny.DependentsID, adc.PersonsCoverageID, ny.EmployersID, ny.ProductStartDate, 
		ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, 
		ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.EmployerKey,
		ny.EventDate, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, apc.AppPersonRecordID, ny.AuditLogonID, ny.ProductsID, ny.OptionsID, 
		ny.eeCoverageLevelsID, ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END						

	-- Join to DependentCoverage for correct DC ID
	INSERT INTO #tmpAppDependentCoverage (
			AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
			CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
			PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
			eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
			SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
			ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
	SELECT	NULL AS AppDepRecordID, dc.DependentCoveragesID, ny.DependentsID, dc.PersonsCoverageID, ny.EmployersID, ny.ProductStartDate, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, 
			ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.EmployerKey, 
			1 AS eeApprovalFlagID, -20 AS ApprovedBy, ny.EventDate AS ApprovalDate, NULL AS RejectionReason, NULL AS ProofDocument, 
			NULL AS ProofSubmissionDate, 1 AS SaveOrder, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, apc.AppPersonRecordID, 
			@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.ProductsID, ny.OptionsID, ny.eeCoverageLevelsID, 
			ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate
	FROM	NextYearDependentCoverage ny	
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID	= p.ProductsID
	INNER JOIN DependentCoverage dc 
		ON 	ny.DependentsID = dc.DependentsID 
		AND ny.ProductsID	= dc.ProductsID
	INNER JOIN Dependents de
		ON	ny.EmployersID	= de.EmployersID
		AND ny.DependentsID = de.DependentsID
	INNER JOIN PersonCoverage pc
		ON	ny.EmployersID	= pc.EmployersID
		AND de.PersonsID	= pc.PersonsID
		AND ny.ProductsID	= pc.ProductsID
	LEFT OUTER JOIN AppPersonCoverage apc
		ON 	pc.PersonsCoverageID	= apc.PersonsCoverageID
		AND ny.CoverageChangeDate	= apc.CoverageChangeDate
	LEFT OUTER JOIN #tmpAppDependentCoverage t 
		ON 	ny.DependentsID = t.DependentsID 
		AND ny.ProductsID	= t.ProductsID
	WHERE	ny.EmployersID	= @EmployersID
		AND p.ProductPlanStartDate	= @PlanStartDate
		AND (ny.CoverageEndDate		!= @PlanStartDate 
			OR ny.CoverageEndDate 	IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
		AND t.DependentsID			IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END						

	-- Count of records that don't have a corresponding CY record
	SELECT	@intCount = Count(*)
	FROM	NextYearDependentCoverage ny	
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	LEFT OUTER JOIN #tmpAppDependentCoverage t 
		ON 	ny.DependentsID = t.DependentsID 
		AND ny.ProductsID 	= t.ProductsID
	INNER JOIN Dependents de
		ON	ny.EmployersID	= de.EmployersID
		AND ny.DependentsID = de.DependentsID
	WHERE	ny.EmployersID 			= @EmployersID
		AND p.ProductPlanStartDate 	= @PlanStartDate
		AND (ny.CoverageEndDate 	!= @PlanStartDate 
			OR 	ny.CoverageEndDate 	IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
		AND t.DependentsID 			IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END						

	IF (@intCount > 0)
		BEGIN
			EXEC 	stp_s_newid 7, @intCount, 0, 0, @EmployersID, 0, 0, -178, @DependentCoveragesID OUTPUT, @EndID OUTPUT

			SELECT	DISTINCT NULL AS AppDepRecordID, @DependentCoveragesID AS DependentCoveragesID, ny.DependentsID, 
					CASE IsNull(pc.PersonsCoverageID,'')
						WHEN '' THEN apc.PersonsCoverageID
						ELSE pc.PersonsCoverageID
					END AS PersonsCoverageID,
					ny.EmployersID, ny.ProductStartDate, ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.PseudoSSN, 
					ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
					ny.AssignmentDate, ny.OverAgeCoverageFlag, ny.EmployerKey, 1 AS eeApprovalFlagID, -20 AS ApprovedBy, 
					ny.EventDate AS ApprovalDate, NULL AS RejectionReason, NULL AS ProofDocument, NULL AS ProofSubmissionDate, 
					1 AS SaveOrder, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, 
					(SELECT MAX(AppPersonRecordID) FROM AppPersonCoverage WHERE PersonsID = de.PersonsID AND ProductsID = ny.ProductsID 
					AND CoverageChangeDate = ny.CoverageChangeDate) AS AppPersonRecordID, 
					@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.ProductsID, ny.OptionsID, ny.eeCoverageLevelsID, 
					ny.CarrierStartDate, ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, IDENTITY(int, 0,1) AS RecordID  
			INTO	#tmpAppDependentCoverage2
			FROM	NextYearDependentCoverage ny	
			INNER JOIN NextYearProducts p 
				ON 	ny.ProductsID 	= p.ProductsID
			LEFT OUTER JOIN #tmpAppDependentCoverage t 
				ON 	ny.DependentsID = t.DependentsID 
				AND ny.ProductsID 	= t.ProductsID
			INNER JOIN Dependents de
				ON	ny.EmployersID	= de.EmployersID
				AND ny.DependentsID = de.DependentsID
			LEFT OUTER JOIN PersonCoverage pc
				ON	ny.EmployersID	= pc.EmployersID
				AND de.PersonsID	= pc.PersonsID
				AND ny.ProductsID	= pc.ProductsID
			LEFT OUTER JOIN AppPersonCoverage apc
				ON 	ny.EmployersID	= apc.EmployersID
				AND de.PersonsID	= apc.PersonsID
				AND ny.ProductsID	= apc.ProductsID
			WHERE	ny.EmployersID 			= @EmployersID
				AND p.ProductPlanStartDate 	= @PlanStartDate
				AND (ny.CoverageEndDate 	!= @PlanStartDate 
					OR ny.CoverageEndDate 	IS NULL)
				AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
				AND t.DependentsID 			IS NULL

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END						

			UPDATE	#tmpAppDependentCoverage2 SET DependentCoveragesID = DependentCoveragesID + RecordID

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END						

			INSERT INTO #tmpAppDependentCoverage (
					AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
					eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
					SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
					ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
			SELECT	AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
					eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
					SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
					ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate
			FROM	#tmpAppDependentCoverage2

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END						
		END

	SELECT	@intCount = Count(*) FROM #tmpAppDependentCoverage

	IF (@intCount > 0)
		BEGIN
			EXEC stp_s_newid 8, @intCount, 0, 0, @EmployersID, 0, 0, -178, @AppDepRecordID OUTPUT, @EndID OUTPUT

			UPDATE #tmpAppDependentCoverage SET AppDepRecordID = @AppDepRecordID + RecordID

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END						

			INSERT INTO	AppDependentCoverage (
					AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
					eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
					SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
					ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate)
			SELECT	AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverAgeCoverageFlag, EmployerKey, 
					eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, 
					SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, AppPersonRecordID, DataChangeDate, AuditLogonID,
					ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate 
			FROM	#tmpAppDependentCoverage

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
		END					

	/*** History updated below ***/


	/*** Update DependentCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update DependentCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO DependentCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM DependentCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	IN (-177, -178)
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
					
	/*** Update AppDependentCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update AppDependentCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO AppDependentCoverageHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM AppDependentCoverage
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		

    /**  Beneficiary Coverages **/
    -- First update Percentage to 0 and IsPrimary to 2 in current year for those not in next year
    SET @varErrorLogMsg = 'Update BeneficiaryCoveragePercents'		

	UPDATE bcp
    SET IsPrimary 		= 2,
        Percentage 		= 0, 
        AssignmentDate	= GetDate(),
        DataChangeDate 	= @AEDataChangeDate
        --AuditLogonID 	= -177
    FROM BeneficiaryCoveragePercents bcp
	INNER JOIN NextYearProducts nyp 
		ON 	bcp.ProductsID 		= nyp.ProductsID
	LEFT OUTER JOIN NextYearBenCvgPer ny
		ON	bcp.PersonsID		= ny.PersonsID
		AND bcp.DependentsID	= ny.DependentsID
		AND bcp.ProductsID		= ny.ProductsID
	WHERE 	bcp.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND ny.PersonsID IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

    -- Then insert/update new percentages
    UPDATE bcp
	SET PersonsID 		= ny.PersonsID, 
		ProductsID 		= ny.ProductsID, 
		EmployersID 	= ny.EmployersID, 
		IsPrimary 		= ny.IsPrimary, 
		Percentage 		= ny.Percentage, 
		AssignmentDate	= ny.AssignmentDate, 
		DataChangeDate 	= @AEDataChangeDate, 
		AuditLogonID 	= ny.AuditLogonID
	FROM NextYearBenCvgPer ny
	INNER JOIN BeneficiaryCoveragePercents bcp
		ON	ny.DependentsID	= bcp.DependentsID
		AND ny.PersonsID	= bcp.PersonsID
		AND ny.ProductsID	= bcp.ProductsID
	INNER JOIN NextYearProducts nyp 
		ON 	ny.ProductsID 	= nyp.ProductsID
	WHERE 	ny.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		
	INSERT INTO BeneficiaryCoveragePercents
		(DependentsID, PersonsID, ProductsID, EmployersID, IsPrimary, 
		Percentage, AssignmentDate, DataChangeDate, AuditLogonID)
	SELECT ny.DependentsID, ny.PersonsID, ny.ProductsID, ny.EmployersID, ny.IsPrimary,
		ny.Percentage, ny.AssignmentDate, @AEDataChangeDate, ny.AuditLogonID
	FROM NextYearBenCvgPer ny
	INNER JOIN NextYearProducts nyp 
		ON 	ny.ProductsID 	= nyp.ProductsID
	LEFT OUTER JOIN BeneficiaryCoveragePercents bcp
		ON	ny.PersonsID	= bcp.PersonsID
		AND ny.DependentsID	= bcp.DependentsID
		AND ny.ProductsID	= bcp.ProductsID
	WHERE 	ny.EmployersID				= @EmployersID
		AND nyp.ProductPlanStartDate	= @PlanStartDate
		AND bcp.PersonsID 				IS NULL

	/*** Update BeneficiaryCoveragePercentsHistory ***/
	SET 	@varErrorLogMsg = 'Update BeneficiaryCoveragePercentsHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO BeneficiaryCoveragePercentsHistory 
		SELECT *,@UpdateNumber, GetDate() 
		FROM BeneficiaryCoveragePercents
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	IN (-177, -178)
	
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