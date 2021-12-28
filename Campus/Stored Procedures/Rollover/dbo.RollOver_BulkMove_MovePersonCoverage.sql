if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MovePersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_MovePersonCoverage]
GO



/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				PersonCoverage
				AppPersonCoverage

Authors	:	Bobby Viall	/ Carlis Knight		11/28/2007

Modification History:  
  
	02/14/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178

*******************************************************************/



CREATE PROCEDURE dbo.RollOver_BulkMove_MovePersonCoverage (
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
			@AppPersonRecordID int,
			@PersonsCoverageID int,
			@EndID int,
			@intCount int

    SET NOCOUNT ON

    SET @bError = 0

	SET @AEDataChangeDate = GetDate()
  
 	SET @PersonsCoverageID = NULL 
 	
 	/*** Delete AppPersonCoverage records that have a CoverageEndDate ***/
 	SET @varErrorLogMsg = 'Delete from AppPersonCoverage'
	PRINT @varErrorLogMsg
	
    DELETE	apc
	FROM	AppPersonCoverage apc
	INNER JOIN NextYearPersonCoverage pc 
		ON 	apc.PersonsID 	= pc.PersonsID  
		AND apc.ProductsID 	= pc.ProductsID  
	INNER JOIN NextYearProducts p
		ON 	pc.ProductsID 	= p.ProductsID
	WHERE	apc.EmployersID			= @EmployersID
		AND p.ProductPlanStartDate 	= @PlanStartDate
		AND apc.CoverageEndDate 	IS NOT NULL
    
    IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END

  	
 	/*** PersonCoverage ***/
	SET @varErrorLogMsg = 'Update NextYearPersonCoverage into PersonCoverage'	
	PRINT @varErrorLogMsg
	
	UPDATE	pc  
	SET		PersonsID					= ny.PersonsID,  
			ProductsID					= ny.ProductsID,  
			OptionsID					= ny.OptionsID,  
			EmployersID					= ny.EmployersID,  
			eeCoverageLevelsID			= ny.eeCoverageLevelsID,   
			CoverageBeginDate			= ny.CoverageBeginDate,   
			CoverageChangeDate			= ny.CoverageChangeDate,  
			CoverageEndDate				= ny.CoverageEndDate,
			TerminationAssignmentDate	= ny.TerminationAssignmentDate,  
			ProductStartDate			= ny.ProductStartDate,   
			CarrierStartDate			= ny.CarrierStartDate,   
			CarrierTerminationDate		= ny.CarrierTerminationDate,   
			ProdOptCovTerminationDate	= ny.ProdOptCovTerminationDate,   
			CoverageCostChangeDate		= ny.CoverageCostChangeDate,   
			PseudoSSN					= ny.PseudoSSN,   
			eeElectionTypeID			= ny.eeElectionTypeID,  
			eeEventID					= ny.eeEventID,  
			EventDate					= ny.EventDate,  
			PCPName1					= ny.PCPName1,  
			PCPName2					= ny.PCPName2,  
			EstPCP1Patient				= ny.EstPCP1Patient,  
			EstPCP2Patient				= ny.EstPCP2Patient,   
			AssignmentDate				= ny.AssignmentDate,   
			PayPeriodCostPre			= ny.PayPeriodCostPre,  
			PayPeriodCostPost			= ny.PayPeriodCostPost,   
			GoalAmount					= ny.GoalAmount,  
			MonthlyCostPre				= ny.MonthlyCostPre,   
			MonthlyCostPost				= ny.MonthlyCostPost,  
			MonthlyPremium				= ny.MonthlyPremium,  
			Volume						= ny.Volume,  
			EmployerKey					= ny.EmployerKey,  
			Rate						= ny.Rate,  
			RatePer						= isnull(ny.RatePer, 0),   
			TaxFlag						= ny.TaxFlag,   
			BillingCode					= ny.BillingCode,   
			ReasonID					= ny.ReasonID,  
			ReasonText					= ny.ReasonText,   
			PriorCoverageMonth			= ny.PriorCoverageMonth,   
			DataChangeDate				= @AEDataChangeDate,  
			AuditLogonID				= ny.AuditLogonID,   
			Credits						= ny.Credits,   
			OriginalVolume				= ny.OriginalVolume,   
			VolumeAge					= ny.VolumeAge  
	FROM	NextYearPersonCoverage ny  
	INNER JOIN PersonCoverage pc 
		ON 	ny.PersonsID 	= pc.PersonsID 
		AND ny.ProductsID 	= pc.ProductsID
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	WHERE	ny.EmployersID						= @EmployersID
		AND p.ProductPlanStartDate				= @PlanStartDate
		AND (IsNull(ny.CoverageEndDate, '')		!= @PlanStartDate 
			OR ny.CoverageEndDate 				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


	SET @varErrorLogMsg = 'Insert NextYearPersonCoverage into PersonCoverage where App record exists and PC record does not'		
	PRINT @varErrorLogMsg
	
	INSERT INTO PersonCoverage (
			PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
			CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
			CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
			eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
			AssignmentDate,  PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
			MonthlyPremium, Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, 
			PriorCoverageMonth, DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge)  
	SELECT	apc.PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
			ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate,  ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost,  
			ny.MonthlyPremium, ny.Volume, ny.EmployerKey, ny.Rate, isnull(ny.RatePer, 0) AS RatePer, ny.TaxFlag, ny.BillingCode, ny.ReasonID, 
			ny.ReasonText, ny.PriorCoverageMonth, @AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, 
			ny.VolumeAge
	FROM	NextYearPersonCoverage ny
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	INNER JOIN AppPersonCoverage apc 
		ON 	ny.PersonsID 	= apc.PersonsID 
		AND ny.ProductsID 	= apc.ProductsID
	LEFT OUTER JOIN PersonCoverage pc 
		ON 	ny.PersonsID 	= pc.PersonsID 
		AND ny.ProductsID 	= pc.ProductsID
	WHERE	ny.EmployersID 						= @EmployersID
		AND p.ProductPlanStartDate 				= @PlanStartDate
		AND (IsNull(apc.CoverageEndDate, '')	> @PlanStartDate 
			OR apc.CoverageEndDate 				IS NULL)
		AND (IsNull(ny.CoverageEndDate, '') 	!= @PlanStartDate 
			OR ny.CoverageEndDate 				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
		AND pc.PersonsCoverageID 				IS NULL
	GROUP BY apc.PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
			ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate,  ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost,  
			ny.MonthlyPremium, ny.Volume, ny.EmployerKey, ny.Rate, isnull(ny.RatePer, 0), ny.TaxFlag, ny.BillingCode, ny.ReasonID, 
			ny.ReasonText, ny.PriorCoverageMonth, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, ny.VolumeAge
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	SET @varErrorLogMsg = 'Insert NextYearPersonCoverage into PersonCoverage'		
	PRINT @varErrorLogMsg
	
	SELECT	@intCount = Count(*)
	FROM	NextYearPersonCoverage ny
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	LEFT OUTER JOIN PersonCoverage pc 
		ON 	ny.PersonsID 	= pc.PersonsID 
		AND ny.ProductsID 	= pc.ProductsID
	WHERE	ny.EmployersID 					= @EmployersID
		AND p.ProductPlanStartDate 			= @PlanStartDate
		AND (IsNull(ny.CoverageEndDate, '')	!= @PlanStartDate 
			OR ny.CoverageEndDate 			IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
		AND pc.PersonsCoverageID 			IS NULL

	IF (@intCount > 0)
		BEGIN
			EXEC stp_s_newid 2, @intCount, 0, 0, @EmployersID, 0, 0, -178, @PersonsCoverageID OUTPUT, @EndID OUTPUT

			SELECT	@PersonsCoverageID AS PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
					ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
					ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
					ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
					ny.AssignmentDate,  ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost,  
					ny.MonthlyPremium, ny.Volume, ny.EmployerKey, ny.Rate, isnull(ny.RatePer, 0) AS RatePer, ny.TaxFlag, ny.BillingCode, ny.ReasonID, 
					ny.ReasonText, ny.PriorCoverageMonth, @AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, 
					ny.VolumeAge,IDENTITY(int, 0,1) AS RecordID
			INTO	#tmpPersonCoverage
			FROM	NextYearPersonCoverage ny
			INNER JOIN NextYearProducts p 
				ON 	ny.ProductsID = p.ProductsID
			LEFT OUTER JOIN PersonCoverage pc 
				ON 	ny.EmployersID	= pc.EmployersID 
				AND	ny.PersonsID	= pc.PersonsID 
				AND ny.ProductsID	= pc.ProductsID
			WHERE	ny.EmployersID						= @EmployersID
				AND p.ProductPlanStartDate 				= @PlanStartDate
				AND (IsNull(ny.CoverageEndDate, '') 	!= @PlanStartDate 
					OR ny.CoverageEndDate 				IS NULL)
				AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) >= 0
				AND pc.PersonsCoverageID 				IS NULL
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END

			UPDATE #tmpPersonCoverage SET PersonsCoverageID = PersonsCoverageID + RecordID	

			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END

			INSERT INTO PersonCoverage (
					PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate,  PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
					MonthlyPremium, Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, 
					PriorCoverageMonth, DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge)  
			SELECT	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate,  PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,  
					MonthlyPremium, Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ReasonID, 
					ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge
			FROM	#tmpPersonCoverage
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
		END
 		
  	
	/*** Delete from PersonLevelCoverage here, and let Rollover_BulkMove_PersonLevelCoverage sp re-insert if needed ***/
	SET @varErrorLogMsg = 'Delete from PersonsLevelCoverage'		
	PRINT @varErrorLogMsg
	
	DELETE	plc
/*	FROM	PersonsLevelCoverage plc
	INNER JOIN PersonCoverage pc 
		ON	plc.EmployersID			= pc.EmployersID
		AND	plc.PersonsCoverageID	= pc.PersonsCoverageID
	INNER JOIN NextYearProducts nyp
		ON	pc.EmployersID			= nyp.EmployersID
		AND	pc.ProductsID			= nyp.ProductsID
	INNER JOIN NextYearPersonCoverage nypc 
		ON	pc.EmployersID			= nypc.EmployersID
		AND	pc.PersonsID			= nypc.PersonsID
		AND pc.ProductsID			= nypc.ProductsID
	WHERE	plc.EmployersID 			= @EmployersID
		AND	nyp.ProductPlanStartDate 	= @PlanStartDate
		AND datediff(day, nypc.CoverageChangeDate, @PlanStartDate) >= 0
*/
	FROM	PersonsLevelCoverage plc
	INNER JOIN PersonCoverage pc 
		ON 	plc.PersonsCoverageID	= pc.PersonsCoverageID
	WHERE	plc.EmployersID		= @EmployersID
		AND pc.DataChangeDate	= @AEDataChangeDate
		--AND pc.AuditLogonID		IN (-177, -178)
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	/*** Update PersonCoverageHistory ***/
	SET 	@varErrorLogMsg = 'Update PersonCoverageHistory'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT
	
	INSERT	INTO PersonCoverageHistory 
	SELECT	*,@UpdateNumber, GetDate() 
	FROM	PersonCoverage
	WHERE	EmployersID		= @EmployersID
		AND DataChangeDate	= @AEDataChangeDate
		--AND AuditLogonID	IN (-177, -178)
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END
	
	
	
	SET @varErrorLogMsg = 'Insert NextYearPersonCoverage into AppPersonCoverage'		
	PRINT @varErrorLogMsg
	
	-- Join to AppPersonCoverage for correct PC ID
	SELECT	NULL AS AppPersonRecordID, apc.PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
			ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, ny.eeElectionTypeID, 
			ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, ny.AssignmentDate, 
			ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost, ny.MonthlyPremium, 
			ny.Volume, ny.EmployerKey, 1 AS eeApprovalFlagID, -20 AS ApprovedBy, ny.EventDate AS ApprovalDate, ny.Rate, 
			IsNull(ny.RatePer, 0) AS RatePer, 0 AS PendingFlag, IsNULL(max(apc.SaveOrder), 0) + 1 AS SaveOrder, ny.TaxFlag, 
			ny.BillingCode, ny.ReasonID, ny.ReasonText, ny.PriorCoverageMonth, @AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, 
			ny.Credits, ny.OriginalVolume, ny.VolumeAge,IDENTITY(int, 0,1) AS RecordID
	INTO	#tmpAppPersonCoverage
	FROM	NextYearPersonCoverage  ny
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	INNER JOIN AppPersonCoverage apc 
		ON 	ny.PersonsID 	= apc.PersonsID 
		AND ny.ProductsID 	= apc.ProductsID
	WHERE	ny.EmployersID 					= @EmployersID
		AND p.ProductPlanStartDate 			= @PlanStartDate
		AND (IsNull(ny.CoverageEndDate, '') != @PlanStartDate OR ny.CoverageEndDate IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
	GROUP BY
			apc.PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
			ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate, ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost, 
			ny.MonthlyPremium, ny.Volume, ny.EmployerKey, ny.EventDate, ny.Rate, ny.RatePer,ny.TaxFlag, ny.BillingCode, ny.ReasonID, 
			ny.ReasonText, ny.PriorCoverageMonth, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, ny.VolumeAge, apc.AppPersonRecordID
	
	-- Join to PersonCoverage for correct PC ID
	INSERT INTO #tmpAppPersonCoverage (
			AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
			CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
			CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
			eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
			AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
			MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, Rate, RatePer, 
			PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, 
			DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge )  
	SELECT	NULL AS AppPersonRecordID, pc.PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, ny.eeCoverageLevelsID, 
			ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
			ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
			ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
			ny.AssignmentDate, ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost, 
			ny.MonthlyPremium, ny.Volume, ny.EmployerKey, 1 AS eeApprovalFlagID, -20 AS ApprovedBy,   
			ny.EventDate AS ApprovalDate, ny.Rate, isnull(ny.RatePer, 0) AS RatePer, 0 AS PendingFlag,    
			1 AS SaveOrder, ny.TaxFlag, ny.BillingCode, ny.ReasonID, ny.ReasonText, ny.PriorCoverageMonth, 
			@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, ny.VolumeAge  
	FROM	NextYearPersonCoverage  ny
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	INNER JOIN PersonCoverage pc 
		ON 	ny.PersonsID 	= pc.PersonsID 
		AND ny.ProductsID 	= pc.ProductsID
	LEFT OUTER JOIN #tmpAppPersonCoverage t 
		ON 	ny.PersonsID 	= t.PersonsID 
		AND ny.ProductsID 	= t.ProductsID
	WHERE	ny.EmployersID 						= @EmployersID
		AND p.ProductPlanStartDate 				= @PlanStartDate
		AND (IsNull(ny.CoverageEndDate, '') 	!= @PlanStartDate 
			OR ny.CoverageEndDate 				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
		AND t.PersonsID 						IS NULL
	
	-- Count of records that don't have a corresponding CY record
	SELECT	@intCount = Count(*)
	FROM	NextYearPersonCoverage ny
	INNER JOIN NextYearProducts p 
		ON 	ny.ProductsID 	= p.ProductsID
	LEFT OUTER JOIN #tmpAppPersonCoverage t
		ON 	ny.PersonsID 	= t.PersonsID 
		AND ny.ProductsID	= t.ProductsID
	WHERE	ny.EmployersID 						= @EmployersID
		AND p.ProductPlanStartDate 				= @PlanStartDate
		AND (IsNull(ny.CoverageEndDate, '') 	!= @PlanStartDate 
			OR ny.CoverageEndDate 				IS NULL)
		AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
		AND t.PersonsID 						IS NULL
	
	IF (@intCount > 0)
		BEGIN
			EXEC stp_s_newid 2, @intCount, 0, 0, @EmployersID, 0, 0, -178, @PersonsCoverageID OUTPUT, @EndID OUTPUT
	
			SELECT	NULL AS AppPersonRecordID, @PersonsCoverageID AS PersonsCoverageID, ny.PersonsID, ny.ProductsID, ny.OptionsID, ny.EmployersID, 
					ny.eeCoverageLevelsID, ny.CoverageBeginDate, ny.CoverageChangeDate, ny.CoverageEndDate, ny.ProductStartDate, ny.CarrierStartDate, 
					ny.CarrierTerminationDate, ny.ProdOptCovTerminationDate, ny.CoverageCostChangeDate, ny.PseudoSSN, 
					ny.eeElectionTypeID, ny.eeEventID, ny.EventDate, ny.PCPName1, ny.PCPName2, ny.EstPCP1Patient, ny.EstPCP2Patient, 
					ny.AssignmentDate, ny.PayPeriodCostPre, ny.PayPeriodCostPost, ny.GoalAmount, ny.MonthlyCostPre, ny.MonthlyCostPost, 
					ny.MonthlyPremium, ny.Volume, ny.EmployerKey, 1 AS eeApprovalFlagID, -20 AS ApprovedBy,   
					ny.EventDate AS ApprovalDate, ny.Rate, isnull(ny.RatePer, 0) AS RatePer, 0 AS PendingFlag,    
					1 AS SaveOrder, ny.TaxFlag, ny.BillingCode, ny.ReasonID, ny.ReasonText, ny.PriorCoverageMonth, 
					@AEDataChangeDate AS DataChangeDate, ny.AuditLogonID, ny.Credits, ny.OriginalVolume, ny.VolumeAge,
					IDENTITY(int, 0,1) AS RecordID  
			INTO	#tmpAppPersonCoverage2
			FROM	NextYearPersonCoverage ny
			INNER JOIN NextYearProducts p 
				ON 	ny.ProductsID 	= p.ProductsID
			LEFT OUTER JOIN #tmpAppPersonCoverage t 
				ON 	ny.PersonsID 	= t.PersonsID 
				AND ny.ProductsID 	= t.ProductsID
			WHERE	ny.EmployersID 					= @EmployersID
				AND p.ProductPlanStartDate 			= @PlanStartDate
				AND (IsNull(ny.CoverageEndDate, '')	!= @PlanStartDate 
					OR ny.CoverageEndDate 			IS NULL)
				AND datediff(day, ny.CoverageChangeDate, @PlanStartDate) < 0
				AND t.PersonsID 					IS NULL
	
			UPDATE	#tmpAppPersonCoverage2 SET PersonsCoverageID = PersonsCoverageID + RecordID
	
			INSERT INTO #tmpAppPersonCoverage (
					AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
					MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, Rate, RatePer, 
					PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, 
					DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge )  
			SELECT	AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
					MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, Rate, RatePer, 
					PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, 
					DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge 
			FROM	#tmpAppPersonCoverage2
		END
	
	SELECT	@intCount = Count(*) FROM #tmpAppPersonCoverage
	
	IF (@intCount > 0)
		BEGIN
			EXEC stp_s_newid 3, @intCount, 0, 0, @EmployersID, 0, 0, -178, @AppPersonRecordID OUTPUT, @EndID OUTPUT
	
			UPDATE #tmpAppPersonCoverage SET AppPersonRecordID = @AppPersonRecordID + RecordID
	
			INSERT INTO AppPersonCoverage (
					AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
					MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, Rate, RatePer, 
					PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, 
					DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge )  
			SELECT	AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, 
					CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, 
					MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, Rate, RatePer, 
					PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, 
					DataChangeDate, AuditLogonID, Credits, OriginalVolume, VolumeAge 
			FROM	#tmpAppPersonCoverage
	
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
	
			/*** Update AppPersonCoverageHistory ***/
			SET 	@varErrorLogMsg = 'Update AppPersonCoverageHistory'	
			EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT
	
			INSERT INTO AppPersonCoverageHistory 
			SELECT	*,@UpdateNumber, GetDate() 
			FROM	AppPersonCoverage
			WHERE	EmployersID		= @EmployersID
				AND DataChangeDate	= @AEDataChangeDate
				--AND AuditLogonID	= -178
					
			IF @@ERROR != 0 
				BEGIN
					SET @bError = 1
					GOTO ERRORHANDLER
				END
		END
	 		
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