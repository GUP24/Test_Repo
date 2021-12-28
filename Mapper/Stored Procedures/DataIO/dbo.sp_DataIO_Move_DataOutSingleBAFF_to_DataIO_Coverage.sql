CREATE PROCEDURE [stage].[sp_DataIO_Move_DataOutSingleBAFF_to_DataIO_Coverage]
							(
								@intClientID		int,
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intDirectionFlag	int
							)


AS


/******************************************************************
Purpose :	This Proc will populate the member coverage DataIO table(s).
			Table(s): DataIOMemberCoverage

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag
		
Returns :   None

Authors	:	Bobby Viall			01/27/2011

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Move_DataOutSingleBAFF_to_DataIO_Coverage'


SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOMemberCoverage table '

INSERT INTO	DataIOMemberCoverage
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[EnrollID]
		,[NextYearCoverageFlag]
		,[PendingCoverageFlag]
		,[EnrollmentStatusCode]
		,[BenefitID]
		,[PlanID]
		,[TierID]
		,[SignatureDate]
		,[CoverageBeginDate]
		,[CoverageChangeDate]
		,[CoverageCostChangeDate]
		,[CoverageEndDate]
		,[AssignmentDate]
		,[TerminationAssignmentDate]
		,[EventDate]
		,[EventName]
		,[ElectionTypeCode]
		,[TaxFlag]
		,[PayPeriodCost1]
		,[PayPeriodCost2]
		,[SubscriberCost]
		,[EmployerCost]
		,[MonthlyPremium]
		,[CoverageAmount1]
		,[CoverageAmount2]
		,[VolumeAge]
		,[GoalAmount]
		,[Credits]
		,[PaidThroughDate]
		,[PriorMonthCoverage]
		,[BillingCode]
		,[CoverageCOBRAFlag]
		,[ProductStartDate]
		,[CarrierStartDate]
		,[CarrierTerminationDate]
		,[ProdOptCovTerminationDate]
		,[PCP1Name]
		,[PCP2Name]
		,[EstablishedPCP1Patient]
		,[EstablishedPCP2Patient]
		,[TerminationDate])
SELECT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID				-- [mapJobRunLogID]
		,@intDirectionFlag				-- [mapDirectionFlag]
		,@intSystemID					-- [mapSystemID]
		,@intClientID					-- [mapClientID]
		,'MC'							-- [mapRecordType]
		,NULL							-- [mapActionCode]
		,NULL							-- [mapErrorCode]
		,Mem.[mapEmployersID]			-- [ClientGroupID]
		,Cov.[EmployerKey]				-- [ClientKey]
		,Mem.[PersonsID]				-- [SubscriberID]
		,Mem.[PersonsID]				-- [MemberID]
		,NULL							-- [EnrollID]
		,0								-- [NextYearCoverageFlag]
		,0								-- [PendingCoverageFlag]
		,NULL							-- [EnrollmentStatusCode]
		,Cov.[ProductsID]				-- [BenefitID]
		,Cov.[OptionsID]				-- [PlanID]
		,Cov.[CoverageLevelsID]			-- [TierID]
		,NULL							-- [SignatureDate]
		,Cov.[CoverageBeginDate]		-- [CoverageBeginDate]
		,Cov.[CoverageChangeDate]		-- [CoverageChangeDate]
		,Cov.[CoverageCostChangeDate]	-- [CoverageCostChangeDate]
		,Cov.[CoverageEndDate]			-- [CoverageEndDate]
		,Cov.[AssignmentDate]			-- [AssignmentDate]
		,Cov.[TerminationAssignmentDate]-- [TerminationAssignmentDate]
		,Cov.[EventDate]				-- [EventDate]
		,Cov.[EventName]				-- [EventName]
		,NULL							-- [ElectionTypeCode]
		,Cov.[TaxFlag]					-- [TaxFlag]
		,Cov.[PayPeriodCost]			-- [PayPeriodCost1]
		,Cov.[PayPeriodCostPostTax]		-- [PayPeriodCost2]
		,NULL							-- [SubscriberCost]
		,NULL							-- [EmployerCost]
		,Cov.[MonthlyPremium]			-- [MonthlyPremium]
		,NULL							-- [CoverageAmount1]
		,NULL							-- [CoverageAmount2]
		,Cov.[VolumeAge]				-- [VolumeAge]
		,Cov.[GoalAmount]				-- [GoalAmount]
		,Cov.[Credits]					-- [Credits]
		,Cov.[PaidThroughDate]			-- [PaidThroughDate]
		,Cov.[PriorMonthCoverage]		-- [PriorMonthCoverage]
		,Cov.[BillingCode]				-- [BillingCode]
		,Cov.[CoverageCOBRAFlag]		-- [CoverageCOBRAFlag]
		,Cov.[ProductStartDate]			-- [ProductStartDate]
		,Cov.[CarrierStartDate]			-- [CarrierStartDate]
		,Cov.[CarrierTerminationDate]	-- [CarrierTerminationDate]
		,Cov.[ProdOptCovTerminationDate]-- [ProdOptCovTerminationDate]
		,Cov.[PCPName1]					-- [PCP1Name]
		,Cov.[PCPName2]					-- [PCP2Name]
		,Cov.[EstPCP1Patient]			-- [EstablishedPCP1Patient]
		,Cov.[EstPCP2Patient]			-- [EstablishedPCP2Patient]
		,NULL							-- [TerminationDate]
FROM	DataOutSingleBAFFEmployees Mem
INNER JOIN DataOutSingleBAFFEmployeeCoverage Cov
	ON	Mem.PersonsID	= Cov.PersonsID
WHERE	Mem.mapEmployersID	= @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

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
			WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO