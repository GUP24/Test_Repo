create procedure stage.sp_DataIO_Move_DW_Coverage_to_DataIO_Coverage
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intJobRunLogID  int,
        @intDirectionFlag int
       )

AS

/******************************************************************
Purpose :	This Proc will populate the DataIOMemberCoverage table

Table(s):	DataIOMemberCoverage

Inputs  :	mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag

Returns :   None

Authors :	Jeremy Gannaway   10/27/2010

History	:	Jeremy Gannaway		04/02/2011
			 -Added ability to get changes only or full file			
			Jeremy Gannaway		
			 -Added distinct selection when inserting
			Jeremy Gannaway		02/07/2012		QC# 148536
			 -Added code to combine WLC product deductions
			

Notes:

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
DECLARE @varDWGroupID		varchar(20)
DECLARE @varClientGroupID	varchar(20)
DECLARE	@vcRegValue			varchar(255)
DECLARE @changesOnly		bit

SET  @varSPName = 'sp_DataIO_Move_DW_Coverage_to_DataIO_Coverage'

/*************************************************************************
 Get dwSrcGroupID and ClientGroupID
*************************************************************************/

SET  @varLogMsg = 'Get dwSrcGroupID and ClientGroupID'

SELECT @varDWGroupID = dwSrcGroupID, @varClientGroupID = ClientGroupID
FROM mapDWEmployers
WHERE mapClientID = @intClientID

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Get VBChangesOnly Registry Key
*************************************************************************/

SET  @varLogMsg = 'Get VBChangesOnly Registry Key'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'VBChangesOnly',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @changesOnly = 0
END
ELSE
BEGIN
	IF(CONVERT(int, @vcRegValue) > 0)
		SET @changesOnly = 1
	ELSE
		SET @changesOnly = 0	
END

SET @vcRegValue = NULL

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Update Product Codes for WL
*************************************************************************/

SET  @varLogMsg = 'Update Product Codes for Life'

UPDATE dwCoverage
SET ProductID =
	CASE
		WHEN ProductID = 'WL' AND PolicyRelationshipCode = 'E' THEN 'WLE'
		WHEN ProductID = 'WL' AND PolicyRelationshipCode = 'S' THEN 'WLS'
		WHEN ProductID = 'WL' AND PolicyRelationshipCode = 'C' THEN 'WLC'
		ELSE ProductID
	END					
WHERE GroupID = @varDWGroupID

UPDATE dwCoverage
SET PolicyRelationshipCode = 'E'
WHERE GroupID = @varDWGroupID
	AND ProductID IN ('WLS','WLC')

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF(@changesOnly = 1)
BEGIN
	/*************************************************************************
	 Move DW data into the DataIOMemberCoverage table (Changes Only)
	*************************************************************************/
	
	SET  @varLogMsg = 'Move DW data into the DataIOMemberCoverage table (Changes Only)'
	
	INSERT INTO DataIOMemberCoverage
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
	  ,[EstablishedPCP2Patient])
	SELECT DISTINCT
	   @intJobID															-- [mapJobID]
	  ,@intJobRunLogID														-- [mapJobRunLogID]
	  ,@intDirectionFlag													-- [mapDirectionFlag]
	  ,@intSystemID															-- [mapSystemID]
	  ,@intClientID															-- [mapClientID]
	  ,'MC'																	-- [mapRecordType]
	  ,CASE																	-- [mapActionCode]
		WHEN DW.[ChangeCode] = 'A' THEN 'N'
		WHEN DW.[ChangeCode] IN ('L','P','BI','I','G','V') THEN 'C'
		WHEN DW.[ChangeCode] IN ('D','T','W') THEN 'T'
	   END
	  ,NULL																	-- [mapErrorCode]
	  ,@varClientGroupID													-- [ClientGroupID]
	  ,NULL																	-- [ClientKey]
	  ,DW.[SSN]																-- [SubscriberID]
	  ,DW.[SSN]																-- [MemberID]
	  ,CASE																	-- [EnrollID]
		WHEN DW.ProductID = 'WLC' THEN (SELECT TOP 1 PolicyID
										FROM dwCoverage
										WHERE GroupID = @varDWGroupID
										ORDER BY PolicyID)
		ELSE DW.PolicyID
	  END
	  ,0																	-- [NextYearCoverageFlag]
	  ,0																	-- [PendingCoverageFlag]
	  ,NULL																	-- [EnrollmentStatusCode]
	  ,DW.[ProductID]														-- [BenefitID]
	  ,NULL																	-- [PlanID]
	  ,'1'																	-- [TierID]
	  ,NULL																	-- [SignatureDate]
	  ,DW.[PolicyEffectiveDate]												-- [CoverageBeginDate]
	  ,NULL																	-- [CoverageChangeDate]
	  ,NULL																	-- [CoverageCostChangeDate]
	  ,NULL																	-- [CoverageEndDate]
	  ,NULL																	-- [AssignmentDate]
	  ,CASE																	-- [TerminationAssignmentDate]
		WHEN DW.[ChangeCode] IN ('D','T','W') THEN GETDATE()
	   END
	  ,NULL																	-- [EventDate]
	  ,NULL																	-- [EventName]
	  ,NULL																	-- [ElectionTypeCode]
	  ,NULL																	-- [TaxFlag]
	  ,NULL																	-- [PayPeriodCost1]
	  ,NULL																	-- [PayPeriodCost2]
	  ,NULL																	-- [SubscriberCost]
	  ,NULL																	-- [EmployerCost]
	  ,NULL																	-- [MonthlyPremium]
	  ,NULL																	-- [CoverageAmount1]
	  ,NULL																	-- [CoverageAmount2]
	  ,NULL																	-- [VolumeAge]
	  ,NULL																	-- [GoalAmount]
	  ,NULL																	-- [Credits]
	  ,NULL																	-- [PaidThroughDate]
	  ,NULL																	-- [PriorMonthCoverage]
	  ,NULL																	-- [BillingCode]
	  ,NULL																	-- [CoverageCOBRAFlag]
	  ,NULL																	-- [ProductStartDate]
	  ,NULL																	-- [CarrierStartDate]
	  ,NULL																	-- [CarrierTerminationDate]
	  ,NULL																	-- [ProdOptCovTerminationDate]
	  ,NULL																	-- [PCP1Name]
	  ,NULL																	-- [PCP2Name]
	  ,NULL																	-- [EstablishedPCP1Patient]
	  ,NULL																	-- [EstablishedPCP2Patient]
	FROM dwCoverage DW
	WHERE DW.GroupID = @varDWGroupID
		AND	DW.PolicyRelationshipCode = 'E'		
		AND DW.ChangeCode IN ('A','L','P','BI','I','G','V','D','T','W')
		AND DW.ProductID IN
					(SELECT dwProductID
					 FROM mapDWProducts
					 WHERE mapClientID = @intClientID
						AND mapJobID = @intJobID)
						
	IF @@ERROR != 0
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END					

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
	
	/*************************************************************************
	 Calculate SubscriberCost and MonthlyPremium
	*************************************************************************/
	
	SET  @varLogMsg = 'Calculate SubscriberCost and MonthlyPremium'

	UPDATE COV
	SET SubscriberCost =
			(SELECT SUM(Convert(Decimal(12,2), BillPremiumAmount))
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID) -
			(SELECT ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00)
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID
				AND ChangeCode IN ('D','T','W')),
		MonthlyPremium =
			(SELECT SUM(Convert(Decimal(12,2), MonthlyPremiumAmount))
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID) -
			(SELECT ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00)
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID
				AND ChangeCode IN ('D','T','W'))
	FROM DataIOMemberCoverage COV
	WHERE COV.mapClientID = @intClientID
		AND COV.mapJobID = @intJobID
		
	IF @@ERROR != 0
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END	

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

END
ELSE
BEGIN
	/*************************************************************************
	 Move DW data into the DataIOMemberCoverage table (Full File)
	*************************************************************************/
	
	SET  @varLogMsg = 'Move DW data into the DataIOMemberCoverage table (Full File)'
	
	INSERT INTO DataIOMemberCoverage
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
	  ,[EstablishedPCP2Patient])
	SELECT DISTINCT
	   @intJobID															-- [mapJobID]
	  ,@intJobRunLogID														-- [mapJobRunLogID]
	  ,@intDirectionFlag													-- [mapDirectionFlag]
	  ,@intSystemID															-- [mapSystemID]
	  ,@intClientID															-- [mapClientID]
	  ,'MC'																	-- [mapRecordType]
	  ,CASE																	-- [mapActionCode]
		WHEN DW.[ChangeCode] IN ('A','0') THEN 'N'
		WHEN DW.[ChangeCode] IN ('L','P','BI','I','G','V') THEN 'C'		
	   END
	  ,NULL																	-- [mapErrorCode]
	  ,@varClientGroupID													-- [ClientGroupID]
	  ,NULL																	-- [ClientKey]
	  ,DW.[SSN]																-- [SubscriberID]
	  ,DW.[SSN]																-- [MemberID]
	  ,CASE																	-- [EnrollID]
		WHEN DW.ProductID = 'WLC' THEN (SELECT TOP 1 PolicyID
										FROM dwCoverage
										WHERE GroupID = @varDWGroupID
										ORDER BY PolicyID)
		ELSE DW.PolicyID
	  END
	  ,0																	-- [NextYearCoverageFlag]
	  ,0																	-- [PendingCoverageFlag]
	  ,NULL																	-- [EnrollmentStatusCode]
	  ,DW.[ProductID]														-- [BenefitID]
	  ,NULL																	-- [PlanID]
	  ,'1'																	-- [TierID]
	  ,NULL																	-- [SignatureDate]
	  ,DW.[PolicyEffectiveDate]												-- [CoverageBeginDate]
	  ,NULL																	-- [CoverageChangeDate]
	  ,NULL																	-- [CoverageCostChangeDate]
	  ,NULL																	-- [CoverageEndDate]
	  ,NULL																	-- [AssignmentDate]
	  ,NULL																	-- [TerminationAssignmentDate]  		
	  ,NULL																	-- [EventDate]
	  ,NULL																	-- [EventName]
	  ,NULL																	-- [ElectionTypeCode]
	  ,NULL																	-- [TaxFlag]
	  ,NULL																	-- [PayPeriodCost1]
	  ,NULL																	-- [PayPeriodCost2]
	  ,NULL																	-- [SubscriberCost]
	  ,NULL																	-- [EmployerCost]
	  ,NULL																	-- [MonthlyPremium]
	  ,NULL																	-- [CoverageAmount1]
	  ,NULL																	-- [CoverageAmount2]
	  ,NULL																	-- [VolumeAge]
	  ,NULL																	-- [GoalAmount]
	  ,NULL																	-- [Credits]
	  ,NULL																	-- [PaidThroughDate]
	  ,NULL																	-- [PriorMonthCoverage]
	  ,NULL																	-- [BillingCode]
	  ,NULL																	-- [CoverageCOBRAFlag]
	  ,NULL																	-- [ProductStartDate]
	  ,NULL																	-- [CarrierStartDate]
	  ,NULL																	-- [CarrierTerminationDate]
	  ,NULL																	-- [ProdOptCovTerminationDate]
	  ,NULL																	-- [PCP1Name]
	  ,NULL																	-- [PCP2Name]
	  ,NULL																	-- [EstablishedPCP1Patient]
	  ,NULL																	-- [EstablishedPCP2Patient]
	FROM dwCoverage DW
	WHERE DW.GroupID = @varDWGroupID
		AND	DW.PolicyRelationshipCode = 'E'		
		AND DW.ChangeCode IN ('A','L','P','BI','I','G','V','0')
		AND DW.ProductID IN
					(SELECT dwProductID
					 FROM mapDWProducts
					 WHERE mapClientID = @intClientID
						AND mapJobID = @intJobID)
						
	IF @@ERROR != 0
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END					

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
	
	/*************************************************************************
	 Calculate SubscriberCost and MonthlyPremium
	*************************************************************************/
	
	SET  @varLogMsg = 'Calculate SubscriberCost and MonthlyPremium'

	UPDATE COV
	SET SubscriberCost =
			(SELECT SUM(Convert(Decimal(12,2), BillPremiumAmount))
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID
				AND ChangeCode NOT IN ('D','T','W')),
		MonthlyPremium =
			(SELECT SUM(Convert(Decimal(12,2), MonthlyPremiumAmount))
			 FROM dwCoverage
			 WHERE GroupID = @varDWGroupID
				AND SSN = COV.SubscriberID
				AND ProductID = COV.BenefitID
				AND ChangeCode NOT IN ('D','T','W'))
	FROM DataIOMemberCoverage COV
	WHERE COV.mapClientID = @intClientID
		AND COV.mapJobID = @intJobID
		
	IF @@ERROR != 0
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END	

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

END

/*************************************************************************
 Convert BenefitID
*************************************************************************/

SET  @varLogMsg = 'Convert BenefitID'

UPDATE COV
SET BenefitID = PROD.BenefitID,
	PlanID = COV.EnrollID
FROM DataIOMemberCoverage COV
INNER JOIN mapDWProducts PROD
  ON PROD.mapClientID = @intClientID
  AND PROD.mapJobID = @intJobID
  AND PROD.dwProductID = COV.BenefitID
 WHERE COV.mapClientID = @intClientID
	AND COV.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

RETURN

ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '
  END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
