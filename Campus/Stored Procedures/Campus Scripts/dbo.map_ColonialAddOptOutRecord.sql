   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_ColonialAddOptOutRecord]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_ColonialAddOptOutRecord]
GO



CREATE PROCEDURE dbo.map_ColonialAddOptOutRecord
								(
								@intTestMode			int,
								@intPersonsID			int,
								@intPersonsCoverageID	int,
								@intProductsID			int,
								@dteCoverageEndDate		smalldatetime,
								@varBillingCode			varchar(50),
								@intAddOptOut			int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intOptOutOptionsID		int
DECLARE	@intAppPersonRecordID	int
DECLARE	@intEmployersID			int
DECLARE	@dteProductStartDate	smalldatetime
DECLARE	@varEmployerKey			varchar(50)

DECLARE	@intSaveOrder			int

IF	@intTestMode = 1
	RETURN
	
select	@intTestMode
IF	@intAddOptOut = 1
	BEGIN
	
		--Get the Opt Out OptionsID
		SELECT	@intOptOutOptionsID = OptionsID
		FROM	Options
		WHERE	ProductsID = @intProductsID
		AND		OptOutFlag = 1
		
		SELECT	@intEmployersID	= EmployersID,
				@dteProductStartDate = ProductStartDate,
				@varEmployerKey = EmployerKey
		FROM	PersonCoverage
		WHERE	PersonsCoverageID = @intPersonsCoverageID
		
		--Get the Next AppPersonREcordID
		SELECT	@intAppPersonRecordID = ISNULL(MAX(AppPersonRecordID), 0) + 1 
		FROM	AppPersonCoverage
		
		SELECT	@intSaveOrder = ISNULL(MAX(SaveOrder), 0) + 1 
		FROM	AppPersonCoverage 
		WHERE	PersonsCoverageID = @intPersonsCoverageID
		
		INSERT INTO AppPersonCoverage
			(
				[AppPersonRecordID] ,
				[PersonsCoverageID] ,
				[PersonsID] ,
				[ProductsID] ,
				[OptionsID] ,
				[EmployersID] ,
				[eeCoverageLevelsID] ,
				[CoverageBeginDate] ,
				[CoverageChangeDate] ,
				[CoverageEndDate] ,
				[TerminationAssignmentDate] ,
				[ProductStartDate] ,
				[CarrierStartDate] ,
				[CarrierTerminationDate] ,
				[ProdOptCovTerminationDate] ,
				[CoverageCostChangeDate] ,
				[PseudoSSN] ,
				[eeElectionTypeID] ,
				[eeEventID] ,
				[EventDate] ,
				[PCPName1] ,
				[PCPName2] ,
				[EstPCP1Patient] ,
				[EstPCP2Patient] ,
				[AssignmentDate] ,
				[GoalAmount] ,
				[PayPeriodCostPre] ,
				[PayPeriodCostPost] ,
				[MonthlyCostPre] ,
				[MonthlyCostPost] ,
				[MonthlyPremium] ,
				[Volume] ,
				[EmployerKey] ,
				[eeApprovalFlagID] ,
				[ApprovedBy] ,
				[ApprovalDate] ,
				[RejectionReason] ,
				[ProofDocument] ,
				[ProofSubmissionDate] ,
				[ProofRequiredDate] ,
				[Rate] ,
				[RatePer] ,
				[PendingFlag] ,
				[SaveOrder] ,
				[TaxFlag] ,
				[BillingCode] ,
				[ReasonID] ,
				[ReasonText] ,
				[PriorCoverageMonth] ,
				[DataChangeDate] ,
				[AuditLogonID]
			)
		VALUES
			(
				@intAppPersonRecordID,		--[AppPersonRecordID] ,
				@intPersonsCoverageID,		--[PersonsCoverageID] ,
				@intPersonsID,				--[PersonsID] ,
				@intProductsID,				--[ProductsID] ,
				@intOptOutOptionsID,		--[OptionsID] ,
				@intEmployersID,			--[EmployersID] ,
				0,							--[eeCoverageLevelsID] ,
				@dteCoverageEndDate,		--[CoverageBeginDate] ,
				@dteCoverageEndDate,		--[CoverageChangeDate] ,
				NULL,						--[CoverageEndDate] ,
				NULL,						--[TerminationAssignmentDate] ,
				@dteProductStartDate,		--[ProductStartDate] ,
				GETDATE(),					--[CarrierStartDate] ,
				NULL,						--[CarrierTerminationDate] ,
				NULL,						--[ProdOptCovTerminationDate] ,
				@dteCoverageEndDate,		--[CoverageCostChangeDate] ,
				NULL,						--[PseudoSSN] ,
				2,							--[eeElectionTypeID] ,
				35,							--[eeEventID] ,
				GETDATE(),					--[EventDate] ,
				NULL,						--[PCPName1] ,
				NULL,						--[PCPName2] ,
				0,							--[EstPCP1Patient] ,
				0,							--[EstPCP2Patient] ,
				GETDATE(),					--[AssignmentDate] ,
				0,							--[GoalAmount] ,
				0,							--[PayPeriodCostPre] ,
				0,							--[PayPeriodCostPost] ,
				0,							--[MonthlyCostPre] ,
				0,							--[MonthlyCostPost] ,
				0,							--[MonthlyPremium] ,
				0,							--[Volume] ,
				@varEmployerKey,			--[EmployerKey] ,
				1,							--[eeApprovalFlagID] ,
				-99,						--[ApprovedBy] ,
				GETDATE(),					--[ApprovalDate] ,
				NULL,						--[RejectionReason] ,
				NULL,						--[ProofDocument] ,
				NULL,						--[ProofSubmissionDate] ,
				NULL,						--[ProofRequiredDate] ,
				0,							--[Rate] ,
				0,							--[RatePer] ,
				0,							--[PendingFlag] ,
				@intSaveOrder,				--[SaveOrder] ,
				1,							--[TaxFlag] ,
				@varBillingCode,			--[BillingCode] ,
				NULL,						--[ReasonID] ,
				NULL,						--[ReasonText] ,
				NULL,						--[PriorCoverageMonth] ,
				GETDATE(),					--[DataChangeDate] ,
				-99							--[AuditLogonID]
			)
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT  EXECUTE  ON [dbo].[map_ColonialAddOptOutRecord]  TO [eemapper]
GRANT  EXECUTE  ON [dbo].[map_ColonialAddOptOutRecord]  TO [eecampus]

GO

