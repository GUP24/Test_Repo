
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_P_AgeBandProcessing
	@intCoverageID int,
	@intEmployersID int,
	@intPersonsID int,
	@intProductsID int,
	@intOptionsID int,
	@intCoverageLevelsID int,
	@intAgeReduceRulesID int,
	@decVolume decimal(18,4),
	@intTableFlag tinyint,
	@intVolumeAge int,
	@intReeEventID int, 
	@dtREventDate smalldatetime
AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/24/2004
	Created By		: yogesh
	Description		: this scheduled job processes the costs for persons that have change their age band.

	Modification Date	: 7/19/2004
	Modified By		: yogesh
	Description		: products that have "Frozen Costs" set to yes should not be processed for cost\volume recalc

	Modification Date	: 5/16/2005
	Modified By		: yogesh
	Description		: Changed the New ID generation to the new code. Project 66-16
**/
SET NOCOUNT ON

DECLARE @decNewVolume decimal(18,4), @dtEventDate smalldatetime, @dtEffDate smalldatetime, @intEventID int, 
	@intAppPersonRecordID int, @intSaveOrder int, @intCalcAge int, @decCurrPayCost decimal(18,8),
	@decCurrMonCost decimal(18,8), @decCurrPremium decimal(18,8), @intEOIFlag tinyint, @decRate decimal(18,8),
	@decRatePer decimal(18,8), @intPreProductsID int, @intPreOptionsID int, @intNYFlag tinyint, 
	@intEmailRequestID int, @intPrePersonsID int
		
Set @dtEventDate  = convert(varchar,getdate(),101)
Set @intEventID = 82 -- System Event "System Change in Cost due to Age"
Set @intPreProductsID = 0
Set @intPreOptionsID = 0
Set @intPrePersonsID = 0
	
BEGIN
	Set @dtEffDate = NULL
	Set @intSaveOrder = 0

	if @intTableFlag  < 4
		BEGIN
			if exists (Select * from EmployersWaitingRule Where ProductID = @intProductsID and eeEventID = 82)
				BEGIN
					-- Get the EffectiveDate for the record
					exec dbo.stp_GetEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, Null, @dtEffDate OUTPUT, @intOptionsID
					-- Calculate Age
					exec Util_AgeCalculate @intEmployersID,@intPersonsID,@intProductsID,@intOptionsID,@dtEventDate,@dtEffDate,0,0,@intCalcAge Output
				END
			Else
				RETURN
		END
	Else
		BEGIN
			if exists (Select * from NextYearEmployersWaitingRule Where ProductID = @intProductsID and eeEventID = 82)
				BEGIN
					-- Get the EffectiveDate for the record
					exec dbo.stp_GetNextYearEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, Null, @dtEffDate OUTPUT, @intOptionsID

					-- Calculate Age
					exec Util_AgeCalculate @intEmployersID,@intPersonsID,@intProductsID,@intOptionsID,@dtEventDate,@dtEffDate,1,0,@intCalcAge Output
				END
			Else
				RETURN
		END

	-- if same as volume age or if does not change band.
	if (@intVolumeAge = @intCalcAge) OR (@intCalcAge = 0)
		OR 	((select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge - 1 Order by Age Desc) 
				=  (select top 1 AgeRecordID from AgeReduceValues Where AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge Order by Age Desc))
		OR 	((Select count(*) from AgeReduceValues where AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge - 1) = 0
			and (Select count(*) from AgeReduceValues where AgeReduceRulesID = @intAgeReduceRulesID and Age <= @intCalcAge) = 0)  
		OR	(@intReeEventID = 81 and @dtREventDate = @dtEventDate)

		RETURN
	
	if @intTableFlag = 1
		BEGIN
			if exists (Select * from AppPersonCoverage where personsid = @intPersonsID and productsid = @intProductsID and eeeventid = 81 and convert(varchar(10),eventdate,101) = convert(varchar(10),getdate(),101))
				RETURN
		END
		
	If @intTableFlag < 4					
		Exec stp_CalculateCosts	@intPersonsID ,@intEmployersID ,	@intProductsID ,@intOptionsID ,81,@dtEventDate ,
								@dtEffDate ,0,@intCoverageLevelsID ,4,@decVolume,@decCurrPayCost OUTPUT,
								@decCurrMonCost OUTPUT,@decCurrPremium OUTPUT,@decRate OUTPUT,@decRatePer OUTPUT,
								@decNewVolume OUTPUT,@intEOIFlag OutPut
	Else
		Exec stp_CalculateCosts	@intPersonsID ,@intEmployersID,	@intProductsID ,@intOptionsID ,81,@dtEventDate ,
								@dtEffDate ,1,@intCoverageLevelsID ,4,@decVolume,@decCurrPayCost OUTPUT,
								@decCurrMonCost OUTPUT,@decCurrPremium OUTPUT,@decRate OUTPUT,@decRatePer OUTPUT,
								@decNewVolume OUTPUT,@intEOIFlag OutPut

	if (@dtEffDate > getdate() and @intTableFlag = 1) OR (@intTableFlag = 2) -- Put in AppPersonCoverage table for approved Future Effective
		BEGIN
			if @intTableFlag = 1
				BEGIN
					--Select @intAppPersonRecordID = isnull(max(AppPersonRecordID),0) + 1 from AppPersonCoverage
					Exec stp_S_NewID 3,1,0,0,0,0,0,-9,@intAppPersonRecordID output
					
					Select @intSaveOrder  = isnull(max(SaveOrder),0) + 1 from AppPersonCoverage Where ProductsID = @intProductsID and PersonsID = @intPersonsID and 
					EmployersID = @intEmployersID
				END
				
			if not exists (Select * from AppPersonCoverage Where AppPersonRecordID = @intCoverageID)
				INSERT INTO AppPersonCoverage
					(AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, 
					CoverageCostChangeDate, PseudoSSN, eeElectionTypeID,eeEventID,EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, PayPeriodCostPre, PayPeriodCostPost, 
					MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
					RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, PendingFlag, SaveOrder, 
					TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,Credits,VolumeAge,OriginalVolume)
				SELECT 	@intAppPersonRecordID,PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate,CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, 
					@dtEffDate, PseudoSSN, eeElectionTypeID, @intEventID, @dtEventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, 
					Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End,
					Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End, 
					Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End,
					Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
					@decCurrPremium, @decVolume, 1, -9, convert(varchar,getdate(),101), 
					null,null, null,null, @decRate, @decRatePer, 0, @intSaveOrder, 
					TaxFlag,BillingCode, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,Credits,VolumeAge,OriginalVolume
				FROM 	PersonCoverage 
				Where 	PersonsCoverageID = @intCoverageID
			Else
				Update 	AppPersonCoverage
				Set 	eeEventID = @intEventID,
					EventDate = @dtEventDate,
					PayPeriodCostPre = Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End,
					PayPeriodCostPost = Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End,
					MonthlyCostPre = Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End, 
					MonthlyCostPost = Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
					MonthlyPremium =  @decCurrPremium,
					Rate = @decRate,
					RatePer = @decRatePer,
					CoverageCostChangeDate = @dtEffDate,
					AuditLogonID = -9
				Where 	AppPersonRecordID = @intCoverageID
		END
	-- Update Table
	Else if (@intTableFlag = 1 and @dtEffDate <= convert(varchar,getdate(),101))
		Update 	PersonCoverage 
		Set	eeEventID = @intEventID,
			EventDate = @dtEventDate,
			PayPeriodCostPre = Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End,
			PayPeriodCostPost = Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End, 
			MonthlyCostPre = Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End, 
			MonthlyCostPost = Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
			MonthlyPremium =  @decCurrPremium,
			Rate = @decRate,
			RatePer = @decRatePer,
			CoverageCostChangeDate = @dtEffDate,
			AuditLogonID = -9
		Where 	PersonsCoverageID = @intCoverageID
	Else If (@intTableFlag = 3)
		Update 	PendingPersCoverage
		Set 	eeEventID = @intEventID,
			EventDate = @dtEventDate,
			PayPeriodCostPre = Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End,
			PayPeriodCostPost = Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End,
			MonthlyCostPre = Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End, 
			MonthlyCostPost = Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
			MonthlyPremium =  @decCurrPremium,
			Rate = @decRate,
			RatePer = @decRatePer,
			CoverageCostChangeDate = @dtEffDate,
			AuditLogonID = -9
		Where 	PendingPersRecordID = @intCoverageID
	Else If (@intTableFlag = 4)
		Update 	NextYearPersonCoverage 
		Set	eeEventID = @intEventID,
			EventDate = @dtEventDate,
			PayPeriodCostPre = Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End,
			PayPeriodCostPost = Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End,
			MonthlyCostPre = Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End, 
			MonthlyCostPost = Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
			MonthlyPremium =  @decCurrPremium,
			Rate = @decRate,
			RatePer = @decRatePer,
			CoverageCostChangeDate = @dtEffDate,
			AuditLogonID = -9
		Where 	PersonsCoverageID = @intCoverageID
	Else if (@intTableFlag = 5)
		Update 	NextYearPendingPersCoverage
		Set 	eeEventID = @intEventID,
			EventDate = @dtEventDate,
			PayPeriodCostPre = Case When TaxFlag = 1 Then @decCurrPayCost Else 0 End, 
			PayPeriodCostPost = Case When TaxFlag = 0 Then @decCurrPayCost Else 0 End, 
			MonthlyCostPre = Case When TaxFlag = 1 Then @decCurrMonCost Else 0 End, 
			MonthlyCostPost = Case When TaxFlag = 0 Then @decCurrMonCost Else 0 End,
			MonthlyPremium =  @decCurrPremium,
			Rate = @decRate,
			RatePer = @decRatePer,
			CoverageCostChangeDate = @dtEffDate,
			AuditLogonID = -9
		Where 	PersonsCoverageID = @intCoverageID
	
		If (@intPreProductsID != @intProductsID) OR (@intPreOptionsID != @intOptionsID) OR (@intPrePersonsID != @intPersonsID)
			BEGIN
				Set @intPreProductsID = @intProductsID
				Set @intPreOptionsID = @intOptionsID
				Set @intPrePersonsID = @intPersonsID
				Set @intNYFlag = Case When @intTableFlag < 4 then 0  Else 1 End
				exec stp_email_insert_request 19, @intPersonsID,null,null, null, null, null ,-9, @intEmailRequestID output,null,@intProductsID ,@intOptionsID,@intNYFlag
			END
		
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
