
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure stage.stp_P_AgeReductionProcessing
	@intCoverageID int,
	@intEmployersID int,
	@intPersonsID int,
	@intProductsID int,
	@intOptionsID int,
	@intCoverageLevelsID int,
	@intAgeReduceRulesID int,
	@intVolumeReductionFlag tinyint,
	@intRoundingRuleID int,
	@decOriginalVolume decimal(18,8), 
	@decVolume decimal(18,8),
	@intTableFlag tinyint,
	@intVolumeAge int
AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/3/2004
	Created By		: yogesh
	Description		: this scheduled job processes the Age Reduction for records, it will then log the original record for any auditing purposes.

	Modification Date	: 6/15/2004
	Modified By		: yogesh
	Description		: added the EventPersonCoverage table to the list

	Modification Date	: 7/19/2004
	Modified By		: yogesh
	Description		: products that have "Frozen Costs" SET to yes should not be processed for cost\volume recalc
	
	Modification Date	: 5/16/2005
	Modified By		: yogesh
	Description		: New ID generation code project -- Project 66.16
	
	
**/
SET NOCOUNT ON

DECLARE @decNewVolume decimal(18,4), @decReducedVolume decimal(18,8), @dtEventDate smalldatetime,
	@dtEffDate smalldatetime,@decAgeCost decimal(18,8), @intEventID int, @intAppPersonRecordID int, 
	@intSaveOrder int, @intCalcAge int, @decCurrPayCost decimal(18,8), @decCurrMonCost decimal(18,8),
	@decCurrPremium decimal(18,8), @intEOIFlag tinyint, @decRate decimal(18,8), @decRatePer decimal(18,8),
	@intPreProductsID int,@intPreOptionsID int,@intNYFlag tinyint,@intEmailRequestID int,
	@intFlatAmountFlag tinyint, @dtProductPlanStartDate smalldatetime, @intPrePersonsID int

SET @dtEventDate  = convert(varchar,getdate(),101)
SET @intEventID = 81 -- System Event "System Change in Volume due to Age"
SET @intPreProductsID = 0
SET @intPreOptionsID = 0
SET @intFlatAmountFlag = 0
SET @intPrePersonsID = 0

BEGIN
	SET @decReducedVolume = NULL
	SET @dtEffDate = NULL
	SET @intSaveOrder = 0
	SET @intFlatAmountFlag = 0


	
	-- Effective Date stuff needs to be added
	SET @decOriginalVolume = isnull(@decOriginalVolume,@decVolume)
	
	if @decOriginalVolume = 0
		SET @decOriginalVolume = @decVolume
	
	if @intTableFlag  < 4
		BEGIN
			-- Get the EffectiveDate for the record
			exec dbo.stp_GetEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, Null, @dtEffDate OUTPUT, @intOptionsID
	
			-- Calculate Age
			--SELECT @intEmployersID,@intPersonsID,@intProductsID,@intOptionsID,@dtEventDate,@dtEffDate
			exec Util_AgeCalculate @intEmployersID,@intPersonsID,@intProductsID,@intOptionsID,@dtEventDate,@dtEffDate,0,1,@intCalcAge OUTPUT
		END
	Else
		BEGIN
			-- Get the EffectiveDate for the record
			exec dbo.stp_GetNextYearEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, Null, @dtEffDate OUTPUT, @intOptionsID
	
			-- Calculate Age
			exec Util_AgeCalculate @intEmployersID,@intPersonsID,@intProductsID,@intOptionsID,@dtEventDate,@dtEffDate,1,1,@intCalcAge OUTPUT
		END

	-- if same as volume age or if does not change band.
	--SELECT @intVolumeAge,@intCalcAge
	if (@intVolumeAge = @intCalcAge)  OR (@intCalcAge = 0)
		OR 	((SELECT top 1 AgeRecordID FROM AgeReduceValues WHERE AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge - 1 Order by Age Desc) 
			=  (SELECT top 1 AgeRecordID FROM AgeReduceValues WHERE AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge Order by Age Desc)) 
		OR	((SELECT count(*) FROM AgeReduceValues WHERE AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge - 1) = 0
			and (SELECT count(*) FROM AgeReduceValues WHERE AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge) = 0)
	
		RETURN
		
	-- Calculate Age Cost
	exec stp_CalculateAgeCost @intAgeReduceRulesID,@intCalcAge, @intCoverageLevelsID ,@intEmployersID,2, @decAgeCost OUTPUT
	--SELECT 'Here',@decAgeCost,@decVolume,@decOriginalVolume
	-- Reduce Volume
	If @decAgeCost > 1
		BEGIN
			if @decVolume > @decAgeCost	-- if current volume is greater than the flat amount use flat amount else use current volume 					
				BEGIN
					SET @decReducedVolume = @decAgeCost
					SET @intFlatAmountFlag = 1
--									SELECT 'Flat Reduction', @intTableFlag,@decVolume,@decReducedVolume
					if (@intTableFlag in (3,5) and (@decVolume > @decReducedVolume)) OR  -- for future effective there should not be any record in the personcoverage table.
						(@intTableFlag = 2 and (SELECT count(*) FROM PersonCoverage WHERE PersonsID = @intPersonsID and productsID = @intProductsID) > 0)-- for fixed amounts the pending\future effective records should get rejected.
						GOTO RejectRecord
					
				END
			Else
				SET @decReducedVolume = @decVolume
		END
	Else
		BEGIN
			if @intVolumeReductionFlag = 1
				SET @decReducedVolume = (1-@decAgeCost) * @decVolume
			Else if @intVolumeReductionFlag = 2
				SET @decReducedVolume = (1-@decAgeCost) * @decOriginalVolume
		END
		
	-- Round the Volume
	Exec stp_RoundingValue @decReducedVolume,@intRoundingRuleID,@decReducedVolume OUTPUT
	
	-- Calculate Costs, if Opt Out and not a credit cost then skip processing 					
	If @intTableFlag < 4					
		BEGIN
			if exists (SELECT * FROM Options WHERE OptionsID  = @intOptionsID and OptOutFlag = 1 and CreditCostFlag = 0)
				BEGIN
					SET @decReducedVolume = 0
					SET @decCurrPayCost = 0
					SET @decCurrMonCost = 0
					SET @decCurrPremium = 0
					SET @decRate = 0
					SET @decRatePer = 0
				END
			Else
				Exec stp_CalculateCosts	@intPersonsID ,@intEmployersID,	@intProductsID ,@intOptionsID ,81,@dtEventDate ,
								@dtEffDate ,0,@intCoverageLevelsID ,5,@decReducedVolume,@decCurrPayCost OUTPUT,
								@decCurrMonCost OUTPUT,@decCurrPremium OUTPUT,@decRate OUTPUT,@decRatePer OUTPUT,
								@decNewVolume OUTPUT,@intEOIFlag OUTPUT
		END
	Else
		BEGIN
			if exists (SELECT * FROM NextYearOptions WHERE OptionsID  = @intOptionsID and OptOutFlag = 1 and CreditCostFlag = 0)
				BEGIN
					SET @decReducedVolume = 0
					SET @decCurrPayCost = 0
					SET @decCurrMonCost = 0
					SET @decCurrPremium = 0
					SET @decRate = 0
					SET @decRatePer = 0
				END
			Else
				Exec stp_CalculateCosts	@intPersonsID ,@intEmployersID,	@intProductsID ,@intOptionsID ,81,@dtEventDate ,
										@dtEffDate ,1,@intCoverageLevelsID ,5,@decReducedVolume,@decCurrPayCost OUTPUT,
										@decCurrMonCost OUTPUT,@decCurrPremium OUTPUT,@decRate OUTPUT,@decRatePer OUTPUT,
										@decNewVolume OUTPUT,@intEOIFlag OUTPUT
	
		END
	if (@dtEffDate > getdate() and @intTableFlag = 1) OR (@intTableFlag = 2) -- Put in AppPersonCoverage table for approved Future Effective
		BEGIN
			if @intTableFlag = 1
				BEGIN
					--SELECT @intAppPersonRecordID = isnull(max(AppPersonRecordID),0) + 1 FROM AppPersonCoverage
					Exec stp_S_NewID 3,1,0,0,0,0,0,-9,@intAppPersonRecordID OUTPUT
					
					SELECT 	@intSaveOrder  = isnull(max(SaveOrder),0) + 1 
					FROM 	AppPersonCoverage 
					WHERE 	ProductsID = @intProductsID 
						and PersonsID = @intPersonsID 
						and EmployersID = @intEmployersID
				END
				
			if not exists (SELECT * FROM AppPersonCoverage WHERE AppPersonRecordID = @intCoverageID)
				BEGIN
					INSERT INTO AppPersonCoverage (
						AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, 
						EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
						CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, 
						CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
						PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, 
						PayPeriodCostPre, 
						PayPeriodCostPost, 
						MonthlyCostPre, 
						MonthlyCostPost, 
						MonthlyPremium, Volume, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
						RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, 
						Rate, RatePer, PendingFlag, SaveOrder, TaxFlag, BillingCode, ReasonID, 
						ReasonText, PriorCoverageMonth, AuditLogonID,Credits,VolumeAge,
						OriginalVolume)
					SELECT 	@intAppPersonRecordID,PersonsCoverageID, PersonsID, ProductsID, OptionsID, 
						EmployersID, eeCoverageLevelsID, CoverageBeginDate, @dtEffDate, 
						CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, 
						@dtEffDate, PseudoSSN, eeElectionTypeID, @intEventID, @dtEventDate, 
						PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, getdate(), GoalAmount,
						Case TaxFlag When 1 Then @decCurrPayCost Else 0 End,
						Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
						Case TaxFlag When 1 Then @decCurrMonCost Else 0 End,
						Case TaxFlag When 0 Then @decCurrMonCost Else 0 End, 
						@decCurrPremium, @decReducedVolume, 1, -9, convert(varchar,getdate(),101), 
						null,null, null,null, 
						@decRate, @decRatePer, 0, @intSaveOrder, TaxFlag,BillingCode, ReasonID, 
						ReasonText, PriorCoverageMonth, -9,Credits,@intCalcAge,
						@decOriginalVolume
					FROM 	PersonCoverage 
					WHERE 	PersonsCoverageID = @intCoverageID
					
					UPDATE PersonCoverage
					SET 	VolumeAge = @intCalcAge,
						ProdOptCovTerminationDate = dateadd(dd,-1,@dtEffDate)
					WHERE PersonsCoverageID = @intCoverageID
				END
			Else
				UPDATE AppPersonCoverage
					SET  ProdOptCovTerminationDate = dateadd(dd,-1,@dtEffDate)
				WHERE AppPersonRecordID = @intCoverageID
				
				UPDATE 	AppPersonCoverage
				SET 	CoverageChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
					AssignmentDate = getdate(),
					eeEventID = @intEventID,
					EventDate = @dtEventDate,
					Volume = @decReducedVolume,
					OriginalVolume = @decOriginalVolume,
					VolumeAge = @intCalcAge,
					PayPeriodCostPre = Case TaxFlag When 1 Then @decCurrPayCost Else 0 End, 
					PayPeriodCostPost = Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
					MonthlyCostPre = Case TaxFlag When 1 Then @decCurrMonCost Else 0 End, 
					MonthlyCostPost = Case TaxFlag When 0 Then @decCurrMonCost Else 0 End,
					MonthlyPremium =  @decCurrPremium,
					Rate = @decRate,
					RatePer = @decRatePer,
					CoverageCostChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
					ProdOptCovTerminationDate = Null,
					AuditLogonID = -9
				WHERE 	AppPersonRecordID = @intCoverageID
		END
	-- UPDATE Table
	Else If (@intTableFlag = 1 and @dtEffDate <= convert(varchar,getdate(),101))
		BEGIN
			UPDATE 	PersonCoverage
			SET 	ProdOptCovTerminationDate = dateadd(dd,-1,@dtEffDate)
			WHERE 	PersonsCoverageID =  @intCoverageID

			UPDATE 	PersonCoverage 
			SET	Volume = @decReducedVolume,
				OriginalVolume = @decOriginalVolume,
				VolumeAge = @intCalcAge,
				eeEventID = @intEventID,
				EventDate = @dtEventDate,
				PayPeriodCostPre = Case TaxFlag When 1 Then @decCurrPayCost Else 0 End, 
				PayPeriodCostPost = Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
				MonthlyCostPre = Case TaxFlag When 1 Then @decCurrMonCost Else 0 End, 
				MonthlyCostPost = Case TaxFlag When 0 Then @decCurrMonCost Else 0 End,
				MonthlyPremium =  @decCurrPremium,
				Rate = @decRate,
				RatePer = @decRatePer,
				CoverageCostChangeDate = @dtEffDate,
				AuditLogonID = -9,
				CoverageChangeDate = convert(varchar,@dtEffDate,101),
				ProdOptCovTerminationDate = Null,
				AssignmentDate = getdate()
			WHERE 	PersonsCoverageID = @intCoverageID
		END
	Else If (@intTableFlag = 3)
			UPDATE 	PendingPersCoverage
			SET 	OriginalVolume = @decOriginalVolume,
				Volume = @decReducedVolume,
				VolumeAge = @intCalcAge,
				eeEventID = @intEventID,
				EventDate = @dtEventDate,
				PayPeriodCostPre = Case TaxFlag When 1 Then @decCurrPayCost Else 0 End, 
				PayPeriodCostPost = Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
				MonthlyCostPre = Case TaxFlag When 1 Then @decCurrMonCost Else 0 End, 
				MonthlyCostPost = Case TaxFlag When 0 Then @decCurrMonCost Else 0 End,
				MonthlyPremium =  @decCurrPremium,
				Rate = @decRate,
				RatePer = @decRatePer,
				CoverageCostChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
				CoverageChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
				AuditLogonID = -9
			WHERE 	PendingPersRecordID = @intCoverageID
	Else If (@intTableFlag = 4)
		BEGIN
			SELECT 	@dtProductPlanStartDate = ProductPlanStartDate 
			FROM 	NextYearProducts 
			WHERE 	productsID = @intProductsID						

			If @dtEffDate < @dtProductPlanStartDate
				SET @dtEffDate = @dtProductPlanStartDate
			
			UPDATE 	NextYearPersonCoverage 
			SET	Volume = @decReducedVolume,
				OriginalVolume = @decOriginalVolume,
				VolumeAge = @intCalcAge,
				eeEventID = @intEventID,
				EventDate = @dtEventDate,
				PayPeriodCostPre = Case TaxFlag When 1 Then @decCurrPayCost Else 0 End, 
				PayPeriodCostPost = Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
				MonthlyCostPre = Case TaxFlag When 1 Then @decCurrMonCost Else 0 End, 
				MonthlyCostPost = Case TaxFlag When 0 Then @decCurrMonCost Else 0 End,
				MonthlyPremium =  @decCurrPremium,
				Rate = @decRate,
				RatePer = @decRatePer,
				CoverageCostChangeDate = @dtEffDate,
				AuditLogonID = -9,
				CoverageChangeDate = @dtEffDate,
				AssignmentDate = getdate()
			WHERE 	PersonsCoverageID = @intCoverageID
		END
	Else if (@intTableFlag = 5)
		BEGIN
			SELECT 	@dtProductPlanStartDate = ProductPlanStartDate 
			FROM 	NextYearProducts 
			WHERE 	productsID = @intProductsID						

			If @dtEffDate < @dtProductPlanStartDate
				SET @dtEffDate = @dtProductPlanStartDate
		
				UPDATE 	NextYearPendingPersCoverage
				SET 	OriginalVolume = @decOriginalVolume,
					Volume = @decReducedVolume,
					VolumeAge = @intCalcAge,
					eeEventID = @intEventID,
					EventDate = @dtEventDate,
					PayPeriodCostPre = Case TaxFlag When 1 Then @decCurrPayCost Else 0 End, 
					PayPeriodCostPost = Case TaxFlag When 0 Then @decCurrPayCost Else 0 End, 
					MonthlyCostPre = Case TaxFlag When 1 Then @decCurrMonCost Else 0 End, 
					MonthlyCostPost = Case TaxFlag When 0 Then @decCurrMonCost Else 0 End,
					MonthlyPremium =  @decCurrPremium,
					Rate = @decRate,
					RatePer = @decRatePer,
					CoverageCostChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
					CoverageChangeDate = Case When  CoverageChangeDate > @dtEffDate Then CoverageChangeDate Else @dtEffDate End,
					AuditLogonID = -9
				WHERE 	PersonsCoverageID = @intCoverageID
		END
	
		If (@intPreProductsID != @intProductsID) OR (@intPreOptionsID != @intOptionsID) OR (@intPrePersonsID != @intPersonsID)
			BEGIN
				SET @intPreProductsID = @intProductsID
				SET @intPreOptionsID = @intOptionsID
				SET @intPrePersonsID = @intPersonsID
				SET @intNYFlag = Case @intTableFlag When 4 then 1 When 5 then 1 Else 0 End
				EXEC stp_email_insert_request 18, @intPersonsID,null,null, null, null, null ,-9, @intEmailRequestID OUTPUT,null,@intProductsID ,@intOptionsID,@intNYFlag
			END
		
		/** if the Age Reduction is flat amount based then all the pending and future effective records that are greater than the flat amount
				should be rejected **/
RejectRecord:								
		If @intFlatAmountFlag = 1
			BEGIN
				If @intTableFlag = 2 
					UPDATE AppPersonCoverage 
					SET 	eeApprovalFlagID = 4,
						ApprovedBy = -9,
						RejectionReason = 'System Change in Volume due to Age',
						AuditLogonID = -9
					WHERE personsID = @intPersonsID and ProductsID = @intProductsID and OptionsID = @intOptionsID and Volume > @decReducedVolume
				Else If @intTableFlag = 3
					UPDATE PendingPersCoverage
					SET 	eeApprovalFlagID = 4,
						ApprovedBy = -9,
						RejectionReason = 'System Change in Volume due to Age',
						AuditLogonID = -9
					WHERE personsID = @intPersonsID and ProductsID = @intProductsID and OptionsID = @intOptionsID and Volume > @decReducedVolume
				Else If @intTableFlag = 5
					UPDATE NextYearPendingPersCoverage
					SET 	eeApprovalFlagID = 4,
						ApprovedBy = -9,
						RejectionReason = 'System Change in Volume due to Age',
						AuditLogonID = -9
					WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID and OptionsID = @intOptionsID and Volume > @decReducedVolume
			END
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
