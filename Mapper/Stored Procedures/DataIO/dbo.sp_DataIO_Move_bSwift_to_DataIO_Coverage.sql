create procedure stage.sp_DataIO_Move_bSwift_to_DataIO_Coverage
(
	@intClientID  int,
	@intJobID    int,
	@intSystemID  int,
	@intJobRunLogID  int,
	@intDirectionFlag int
)

AS

/******************************************************************
Purpose : This Proc will populate the member coverage DataIO table(s).
   Table(s): DataIOMemberCoverage

Inputs  : mapClientID
   mapJobID
   mapSystemID
   mapJobRunLogID
   mapDirectionFlag

Returns :   None

Authors : Bobby Viall   07/22/2010

History : Bobby Viall   02/23/2011
    Added mapping for bSwiftPendingCoverage table
   G Finn    03/14/2011
    Added CoverageAmt1,CoverageAmt2 - QC#119109
   Bobby Viall   04/06/2011
    verified all mapping is correct per new spec from business
   Bobby Viall   04/22/2011
    added bSwift_IncludePendingCoverage registry key
   G Finn 11/09/2011
    Added value for Assignment Date Field - QC#124260
   G Finn 12/13/2011
    Allow for Exclusion of filter on RemoveDate ('bSwift_ExcludeCoverageRemoveDateFilter' Reg Key)
   Bobby Viall   01/18/2012
    verified all mapping is correct per the latest spec (updated 12/13/2011) as of 1/18/2012
   Patrick Killalea   04/11/2013
    Corrected TerminationDate to send NULL to DataIO if 12/31/9999 in bSwift as per Tony. QC# 175958
    Encountered Issue with Belcan, backing out change
   Jeremy Gannaway		09/16/2013		QC# 182810
    Added mapClientID to several joins	

Notes :

*******************************************************************/

DECLARE @intError   int
DECLARE @varMessage   varchar(2000)
DECLARE @varSPName   varchar(100)
DECLARE @varLogMsg   varchar(255)
DECLARE @vcRegValue   varchar(255)
DECLARE @bExcludeRemoveDateFilter BIT

SET  @varSPName = 'sp_DataIO_Move_bSwift_to_DataIO_Coverage'




EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'bSwift_ExcludeCoverageRemoveDateFilter',
       @vcRegValue OUTPUT

IF(ISNULL(@vcRegValue, '0') = '1')
 BEGIN
 SET @varLogMsg = 'Exclude Coverage RemoveDate Filter turned ON'
 SET @bExcludeRemoveDateFilter=1
END
ELSE
BEGIN
 SET @varLogMsg = 'Exclude Coverage RemoveDate Filter NOT turned on'
 SET @bExcludeRemoveDateFilter=0
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


SET  @varLogMsg = 'Move XML Non-Pending Coverage data into the DataIOMemberCoverage table '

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
  ,[EstablishedPCP2Patient]
  ,[TerminationDate]
  ,[ChoiceAmt1]
  ,[ChoiceAmt2]
  ,[ChoiceText1]
  ,[ChoiceText2]
  ,[ChoiceText3]
  ,[ChoiceText4]
  ,[ChoiceText5]
  ,[ChoiceText6]
  ,[ChoiceText7]
  ,[ChoiceText8])
SELECT  @intJobID       -- [mapJobID]
  ,@intJobRunLogID     -- [mapJobRunLogID]
  ,@intDirectionFlag     -- [mapDirectionFlag]
  ,@intSystemID      -- [mapSystemID]
  ,@intClientID      -- [mapClientID]
  ,'MC'        -- [mapRecordType]
  ,NULL        -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,Mem.[ClientID]      -- [ClientGroupID]
  ,NULL        -- [ClientKey]

  ,Mem.[PrimaryUserID]    -- [SubscriberID]
  ,Mem.[UserID]      -- [MemberID]
  ,Cov.[EnrollID]      -- [EnrollID]
  ,0         -- [NextYearCoverageFlag]
  ,0         -- [PendingCoverageFlag]
  ,Cov.[enrollchoicev]    -- [EnrollmentStatusCode]
  ,Cov.[benefitPlanTypeID]   -- [BenefitID]
  ,Cov.[planID]      -- [PlanID]
  ,Cov.[tierLV]      -- [TierID]
  ,LEFT(Cov.[eSignatureDate],19)  -- [SignatureDate]
  ,Cov.[coverageEffectiveDate]  -- [CoverageBeginDate]
  ,Cov.[effectiveDate]    -- [CoverageChangeDate]
  ,Cov.[effectiveDate]    -- [CoverageCostChangeDate]
  ,CASE        -- [CoverageEndDate]   -- updated per latest spec as of 1/18/2012
    WHEN CAST(Cov.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cov.[terminationDate]
   END
  ,Cov.[SavedDateTime]    -- [AssignmentDate]
  ,NULL        -- [TerminationAssignmentDate]
  ,NULL        -- [EventDate]
  ,NULL        -- [EventName]
  ,Cov.[enrollTypeLV]     -- [ElectionTypeCode]
  ,NULL        -- [TaxFlag]
  ,Cov.[perPayPeriod]     -- [PayPeriodCost1]
  ,Cov.[perPayPeriod2]    -- [PayPeriodCost2]
  ,Cov.[eeCost]      -- [SubscriberCost]
  ,Cov.[erCost]      -- [EmployerCost]
  ,NULL        -- [MonthlyPremium]
  ,Cov.[ChoiceAmt1]     -- [CoverageAmount1]
  ,Cov.[ChoiceAmt2]     -- [CoverageAmount2]
  ,NULL             -- [VolumeAge]
  ,NULL             -- [GoalAmount]
  ,NULL             -- [Credits]
  ,NULL             -- [PaidThroughDate]
  ,NULL             -- [PriorMonthCoverage]
  ,NULL             -- [BillingCode]
  ,NULL             -- [CoverageCOBRAFlag]
  ,NULL             -- [ProductStartDate]
  ,NULL             -- [CarrierStartDate]
  ,NULL             -- [CarrierTerminationDate]
  ,NULL             -- [ProdOptCovTerminationDate]
  ,NULL             -- [PCP1Name]
  ,NULL             -- [PCP2Name]
  ,NULL             -- [EstablishedPCP1Patient]
  ,NULL        -- [EstablishedPCP2Patient]
  ,Cov.[terminationDate] -- [CoverageEndDate]
  ,Cov.[ChoiceAmt1]     -- [ChoiceAmt1]
  ,Cov.[ChoiceAmt2]     -- [ChoiceAmt2]
  ,Cov.[ChoiceText1]     -- [ChoiceText1]
  ,Cov.[ChoiceText2]     -- [ChoiceText2]
  ,Cov.[ChoiceText3]     -- [ChoiceText3]
  ,Cov.[ChoiceText4]     -- [ChoiceText4]
  ,Cov.[ChoiceText5]     -- [ChoiceText5]
  ,Cov.[ChoiceText6]     -- [ChoiceText6]
  ,Cov.[ChoiceText7]     -- [ChoiceText7]
  ,Cov.[ChoiceText8]     -- [ChoiceText8]
FROM bSwiftMember Mem
INNER JOIN bSwiftBenefitCoverage Cov
 ON Mem.userID  = Cov.userID
 AND Mem.mapClientID = Cov.mapClientID
WHERE Mem.mapClientID = @intClientID
 AND Mem.UserID  IS NOT NULL
 AND Cov.PlanID  IS NOT NULL
 AND ( ( @bExcludeRemoveDateFilter = 0 AND CAST(IsNull(Cov.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
   OR @bExcludeRemoveDateFilter = 1
   )
  )

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END




EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'bSwift_IncludePendingCoverage',
       @vcRegValue OUTPUT

IF(ISNULL(@vcRegValue, '0') = '1')
 BEGIN
  SET  @varLogMsg = 'Move XML Pending Coverage data into the DataIOMemberCoverage table '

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
  ,[EstablishedPCP2Patient]
  ,[TerminationDate]
  ,[ChoiceAmt1]
  ,[ChoiceAmt2]
  ,[ChoiceText1]
  ,[ChoiceText2]
  ,[ChoiceText3]
  ,[ChoiceText4]
  ,[ChoiceText5]
  ,[ChoiceText6]
  ,[ChoiceText7]
  ,[ChoiceText8])
  SELECT  @intJobID       -- [mapJobID]
  ,@intJobRunLogID     -- [mapJobRunLogID]
  ,@intDirectionFlag     -- [mapDirectionFlag]
  ,@intSystemID      -- [mapSystemID]
  ,@intClientID      -- [mapClientID]
  ,'MC'     -- [mapRecordType]
  ,NULL        -- [mapActionCode]
  ,NULL        -- [mapErrorCode]
  ,Mem.[ClientID]      -- [ClientGroupID]
  ,NULL        -- [ClientKey]
  ,Mem.[PrimaryUserID]    -- [SubscriberID]
  ,Mem.[UserID]      -- [MemberID]
  ,Cov.[PendingEnrollID]    -- [EnrollID]
  ,0         -- [NextYearCoverageFlag]
  ,Cov.[PendingYN]     -- [PendingCoverageFlag]
  ,Cov.[enrollchoice]     -- [EnrollmentStatusCode]
  ,Cov.[benefitPlanTypeID]   -- [BenefitID]
  ,Cov.[planID]      -- [PlanID]
  ,Cov.[tierLV]      -- [TierID]
  ,LEFT(Cov.[eSignatureDate],19)  -- [SignatureDate]
  ,Cov.[coverageEffectiveDate]  -- [CoverageBeginDate]
  ,Cov.[effectiveDate]    -- [CoverageChangeDate]
  ,Cov.[effectiveDate]    -- [CoverageCostChangeDate]
  ,CASE        -- [CoverageEndDate]   -- updated per latest spec as of 1/18/2012
     WHEN CAST(Cov.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
     ELSE Cov.[terminationDate]
    END
  ,Cov.[SavedDateTime]    -- [AssignmentDate]
  ,NULL        -- [TerminationAssignmentDate]
  ,NULL        -- [EventDate]
  ,NULL        -- [EventName]
  ,Cov.[enrollTypeLV]     -- [ElectionTypeCode]
  ,NULL        -- [TaxFlag]
  ,Cov.[perPayPeriod]     -- [PayPeriodCost1]
  ,Cov.[perPayPeriod2]    -- [PayPeriodCost2]
  ,Cov.[eeCost]      -- [SubscriberCost]
  ,Cov.[erCost]      -- [EmployerCost]
  ,NULL        -- [MonthlyPremium]
  ,Cov.[ChoiceAmt1]     -- [CoverageAmount1]
  ,Cov.[ChoiceAmt2]     -- [CoverageAmount2]
  ,NULL        -- [VolumeAge]
  ,NULL        -- [GoalAmount]
  ,NULL        -- [Credits]
  ,NULL        -- [PaidThroughDate]
  ,NULL        -- [PriorMonthCoverage]
  ,NULL        -- [BillingCode]
  ,NULL        -- [CoverageCOBRAFlag]
  ,NULL        -- [ProductStartDate]
  ,NULL        -- [CarrierStartDate]
  ,NULL        -- [CarrierTerminationDate]
  ,NULL        -- [ProdOptCovTerminationDate]
  ,NULL        -- [PCP1Name]
  ,NULL        -- [PCP2Name]
  ,NULL        -- [EstablishedPCP1Patient]
  ,NULL        -- [EstablishedPCP2Patient]
  ,Cov.[terminationDate] -- [CoverageEndDate]
  ,Cov.[ChoiceAmt1]     -- [ChoiceAmt1]
  ,Cov.[ChoiceAmt2]     -- [ChoiceAmt2]
  ,Cov.[ChoiceText1]     -- [ChoiceText1]
  ,Cov.[ChoiceText2]     -- [ChoiceText2]
  ,Cov.[ChoiceText3]     -- [ChoiceText3]
  ,Cov.[ChoiceText4]     -- [ChoiceText4]
  ,Cov.[ChoiceText5]     -- [ChoiceText5]
  ,Cov.[ChoiceText6]     -- [ChoiceText6]
  ,Cov.[ChoiceText7]     -- [ChoiceText7]
  ,Cov.[ChoiceText8]     -- [ChoiceText8]
FROM bSwiftMember Mem
INNER JOIN bSwiftPendingCoverage Cov
 ON Mem.userID  = Cov.userID
 AND Mem.mapClientID = Cov.mapClientID
WHERE Mem.mapClientID = @intClientID
 AND Mem.UserID  IS NOT NULL
 AND Cov.PlanID  IS NOT NULL
 AND ( ( @bExcludeRemoveDateFilter = 0 AND CAST(IsNull(Cov.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
   OR @bExcludeRemoveDateFilter = 1
   )
  )

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

  IF @@ERROR != 0
   BEGIN
    SET @intError = 1
    GOTO ERRORHANDLER
   END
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
