--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MovePendingPersCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_MovePendingPersCoverage]
--GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				PendingPersCoverage

Authors	:	Bobby Viall			11/28/2007

Modification History:  
  
	02/14/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178
	03/31/2009		Bobby Viall		Added ErrorLogMsg for INSERT from temp table

*******************************************************************/

-- EXEC dba.StageToDBO


CREATE PROCEDURE STAGE.RollOver_BulkMove_MovePendingPersCoverage (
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
			@PendingPersRecordID int,
			@EndID int,
			@intCount int
			

    SET NOCOUNT ON

    SET @bError = 0

	SET @AEDataChangeDate = GetDate()

	/*** PendingPersCoverage ***/
	SET		@varErrorLogMsg = 'Insert NextYearPendingPersCoverage into tmpPendingPersCoverage'		
	PRINT	@varErrorLogMsg
	
	SELECT	@intCount = Count(*)
	FROM 	NextYearPendingPersCoverage ny
	INNER JOIN NextYearProducts nyp
		ON	ny.ProductsID 			= nyp.ProductsID
	INNER JOIN NextYearPersonCoverage nypc 
		ON	ny.PersonsCoverageID	= nypc.PersonsCoverageID
	WHERE	ny.EmployersID 				= @EmployersID
		AND nyp.ProductPlanStartDate 	= @PlanStartDate
	
	IF (@intCount > 0)
		BEGIN
			EXEC stp_s_newid 4, @intCount, 0, 0, @EmployersID, 0, 0, -178, @PendingPersRecordID OUTPUT, @EndID OUTPUT
	
			SELECT 	DISTINCT @PendingPersRecordID AS PendingPersRecordID,
					CASE IsNull(pc.PersonsCoverageID,'')
						WHEN '' THEN apc.PersonsCoverageID
						ELSE pc.PersonsCoverageID
					END AS PersonsCoverageID, 
					ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, ny.CoverageBeginDate, 
					ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, ny.CarrierTerminationDate, 
					ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, 
					ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, ny.PayPeriodCostPre, ny.PayPeriodCostPost,
					ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost, ny.MonthlyPremium, ny.Volume, ny.EmployerKey, ny.eeApprovalFlagID, 
					ny.ApprovedBy, ny.ApprovalDate, ny.RejectionReason, ny.ProofDocument, ny.ProofSubmissionDate, ny.ProofRequiredDate, 
					ny.Rate, 1 AS ProcessFlag, ny.TaxFlag, ny.PriorCoverageMonth, ny.ReasonID, ny.ReasonText, ny.BillingCode, 
					(SELECT MAX(AppPersonRecordID) FROM AppPersonCoverage WHERE PersonsID = ny.PersonsID AND ProductsID = ny.ProductsID 
					AND CoverageChangeDate = ny.CoverageChangeDate) AS AppPersonRecordID, 
					@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, IDENTITY(int, 0,1) AS RecordID
			INTO	#tmpPendingPersCoverage  
			FROM 	NextYearPendingPersCoverage ny
			INNER JOIN NextYearProducts nyp
				ON	ny.ProductsID 			= nyp.ProductsID
			INNER JOIN NextYearPersonCoverage nypc 
				ON	ny.PersonsCoverageID	= nypc.PersonsCoverageID
			LEFT OUTER JOIN PersonCoverage pc
				ON	nypc.EmployersID		= pc.EmployersID
				AND nypc.PersonsID			= pc.PersonsID
				AND nypc.ProductsID			= pc.ProductsID
			LEFT OUTER JOIN AppPersonCoverage apc
				ON	ny.EmployersID			= apc.EmployersID
				AND ny.PersonsID			= apc.PersonsID
				AND ny.ProductsID			= apc.ProductsID
				AND ny.eeElectionTypeID		= apc.eeElectionTypeID
			WHERE	ny.EmployersID 				= @EmployersID
				AND nyp.ProductPlanStartDate 	= @PlanStartDate
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			UPDATE #tmpPendingPersCoverage SET PendingPersRecordID = PendingPersRecordID + RecordID
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			SET		@varErrorLogMsg = 'Insert tmpPendingPersCoverage into PendingPersCoverage'		
			PRINT	@varErrorLogMsg
			
			INSERT INTO PendingPersCoverage (
					PendingPersRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate,
					CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,
					CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient,
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, 
					EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate,
					Rate, ProcessFlag, TaxFlag, PriorCoverageMonth, ReasonID, ReasonText, BillingCode, AppPersonRecordID, 
					DataChangeDate, AuditLogonID)  
			SELECT 	PendingPersRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate,
					CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,
					CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient,
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume,
					EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate,
					Rate, ProcessFlag, TaxFlag, PriorCoverageMonth, ReasonID, ReasonText, BillingCode, AppPersonRecordID, DataChangeDate, AuditLogonID
			FROM	#tmpPendingPersCoverage
			WHERE	PersonsCoverageID IS NOT NULL
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
			
			DROP TABLE #tmpPendingPersCoverage
		END
		
	/*** Update PendingPersCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update PendingPersCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT

	INSERT INTO PendingPersCoverageHistory 
		SELECT	*, @UpdateNumber, GetDate() 
		FROM	PendingPersCoverage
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
