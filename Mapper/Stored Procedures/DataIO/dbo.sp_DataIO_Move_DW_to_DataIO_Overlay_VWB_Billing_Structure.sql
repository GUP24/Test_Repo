create procedure stage.sp_DataIO_Move_DW_to_DataIO_Overlay_VWB_Billing_Structure
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )


AS


/******************************************************************
Purpose :	This Proc will populate the DataIOVwbBillingPolCur table using
			standard logic			

Table(s):	DataIOVwbBillingPolCur		
   			
Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :   None

Authors :	Ben Knox		11/9/2011

History:

Notes:

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 30002
SET @intJobID			= 1614
SET @intSystemID		= 3
SET @intDirectionFlag	= 1

EXEC sp_DataIO_Move_DW_to_DataIO_Overlay_VWB_Billing_Structure	@intClientID,
																@intJobID,
																@intSystemID,
																@intDirectionFlag

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
DECLARE @intJobRunLogID	    int
DECLARE @vcRegValue			varchar(255)
--DECLARE @varDWGroupID		varchar(20)
DECLARE @varClientGroupID	varchar(20)
DECLARE @varChangesOnly		varchar(255)
DECLARE @dteMaxCCPDate		datetime
DECLARE @dteMaxNonCCPDate	datetime
DECLARE @recordPosition		int
DECLARE @recordCount		int
DECLARE @sourceRecordPosition int
DECLARE @sourceGroupCount  int
DECLARE @varPremiumSQL		varchar(8000)

/******************************************************************
  Seed Max Dates
*******************************************************************/
SELECT @dteMaxCCPDate = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,GETDATE())+2,0))
SELECT @dteMaxNonCCPDate = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,GETDATE())+3,0))
/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
 Get dwSrcGroupID and ClientGroupID
*************************************************************************/

SET  @varLogMsg = 'Get dwSrcGroupID and ClientGroupID'

CREATE TABLE #tmpSourceIDs (SourceID varchar(255))
INSERT INTO #tmpSourceIDs
	SELECT dwSrcGroupID FROM mapDWEmployers
		WHERE mapClientID = @intClientID

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
 Get Product IDS
*************************************************************************/

SET  @varLogMsg = 'Get Product IDs'

CREATE TABLE #tmpProductIDs (ProductID varchar(255), BenefitID varchar(255))
INSERT INTO #tmpProductIDs
	SELECT dwProductID, BenefitID FROM mapDWProducts
		WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
 Convert BenefitID
*************************************************************************/

SET  @varLogMsg = 'Convert DW ProductID'

UPDATE VBO
SET AltSubProductCode = PROD.BenefitID
FROM DWCoveragePolCur VBO
INNER JOIN mapDWProducts PROD
  ON PROD.mapClientID = @intClientID
  AND PROD.mapJobID = @intJobID
 AND PROD.dwProductID = VBO.AltSubProductCode
 WHERE VBO.SourceGroupID in (SELECT SourceID FROM #tmpSourceIDs)


IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

SET @varPremiumSQL = 'UPDATE VBO
	SET TotalBillPremiumAmount =
			(SELECT SUM(Convert(Decimal(12,2), DPC.BillPremiumAmount))
			 FROM dwCoveragePolCur DPC
			 WHERE DPC.SourceGroupID in (SELECT SourceID FROM #tmpSourceIDs)
				AND DPC.TaxID = VBO.TaxID
				AND DPC.AltSubProductCode = VBO.AltSubProductCode
				AND DPC.PolicyStatusCode in (''PEND'', ''PRMPY'')
				AND ((CAST(DPC.OriginalPolicyIssuedDate as datetime) <= ''' + CAST(@dteMaxNonCCPDate as varchar(255)) + '''
				AND DPC.AssigningSourceSystemCode <> ''CLONE'')
				OR (CAST(DPC.OriginalPolicyIssuedDate as datetime) <= ''' + CAST(@dteMaxCCPDate as varchar(255)) + '''
				AND DPC.AssigningSourceSystemCode = ''CLONE''))
				AND DPC.PremiumCollectedCode in (''LIST''))
			FROM DataIOVWBBillingOverlay as VBO
			WHERE VBO.mapClientID =' + CAST(@intClientID as varchar(255)) + '	
			AND VBO.mapJobID =' + CAST(@intJobID as varchar(255))


/*************************************************************************
 Get unique SSNs and ProductIDs and cut a row into DataIOVWBBilling using
 the first row that is matched.  Standard files do not use unique information
 between rows, so the standard rows (owner name, policy number...etc) do not matter.
 The premimums are calculated, so values do not matter.  We then get all the unique change codes
 associated with the SSN and Product.  If all change Codes are 'D', 'T', or 'W' then we mark as a D.
 If all change codes are 'A' then we mark as A.  Otherwise it is a 'C'.
*************************************************************************/
CREATE TABLE #tmpDWCoverageTable
([RecordPosition] int identity(1,1),
[SSN] [nvarchar](20) ,
[ProductID] [nvarchar](6))

INSERT INTO #tmpDWCoverageTable SELECT DISTINCT TaxID, AltSubProductCode FROM dwCoveragePolCur DWPC
	WHERE DWPC.SourceGroupID in (SELECT SourceID FROM #tmpSourceIDs)
	AND DWPC.AltSubProductCode in (SELECT BenefitID FROM #tmpProductIDs)
	AND DWPC.PolicyStatusCode in ('PEND', 'PRMPY')
	AND ((CAST(DWPC.OriginalPolicyIssuedDate as datetime) <= @dteMaxNonCCPDate AND DWPC.AssigningSourceSystemCode <> 'CLONE')
	OR (CAST(DWPC.OriginalPolicyIssuedDate as datetime) <= @dteMaxCCPDate AND DWPC.AssigningSourceSystemCode = 'CLONE'))
	AND DWPC.PremiumCollectedCode in ('LIST')
	ORDER BY TaxID

SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpDWCoverageTable

while(@recordPosition <= @recordCount)
BEGIN
/*************************************************************************
 Insert Overlay Data into DataIOVWBBillingOverlay
*************************************************************************/
INSERT INTO DataIOVWBBillingOverlay
([mapJobID],
[mapJobRunLogID],
[mapDirectionFlag],
[mapSystemID],
[mapClientID],
[mapRecordType],
[mapActionCode],
[mapErrorCode],
[PolicyID],
[AssigningSourceSystemCode],
[SourceGroupID],
[SourceDivisionID],
[BusinessLineCode],
[EnrollTypeCode],
[SaleTypeCode],
[FirstPremiumPaidDate],
[PremimumPaidToDate],
[PolicySignedDate],
[OriginalPolicyIssuedDate],
[OriginalPolicyEffectiveDate],
[ReinstateDate],
[TerminationEffectiveDate],
[TerminationReasonCode],
[PolicyStatusEffectiveDate],
[PolicyStatusGroupCode],
[PolicyStatusCode],
[AnualizedPremiumAmount],
[CumulativeGrossPaymentAmount],
[PolicyBenefitAmount],
[PolicyFeeAmount],
[PayrollDeductionSpouseAmount],
[BillPremiumAmount],
[BillFrequencyCode],
[PremiumModeCode],
[TaxID],
[InsuredLastName],
[InsuredFirstName],
[InsuredAddress1],
[InsuredAddress2],
[InsuredAddress3],
[InsuredCity],
[InsuredJurisdictionCode],
[InsuredPostalCode],
[InsuredGender],
[InsuredBirthDate],
[OwnerLastName],
[OwnerFirstName],
[OwnerAddress1],
[OwnerAddress2],
[OwnerAddress3],
[OwnerCity],
[OwnerJurisdictionCode],
[OwnerPostalCode],
[RiderIndicator],
[ReinsureIndicator],
[ReplacePolicyIndicator],
[PolicyTypeCode],
[PolicyRelationshipCode],
[GLCOCode],
[UnderwriteIssueCode],
[OriginalInsuredIssueAge],
[OriginalIssueJurisdictionCode],
[PremiumCollectedCode],
[UnderwriteRiskClassCode],
[TobaccoUseCode],
[SourceProductID],
[SourceProductShortName],
[SubProductCode],
[AltSubProductCode],
[IDModeCode],
[ProductPhaseCode],
[GLProductCode],
[IncreaseChangeMonthCode],
[REMIncreaseOptionQuantity],
[AccidentElimProductQuantityCode],
[AccidentElimProductModeCode],
[SickElimProductQuantityCode],
[SickElimProductModeCode],
[AccidentBenifitProductQuantityCode],
[AccidentBenifitProductModeCode],
[SickBenifitProductQuantityCode],
[SickBenifitProductModeCode],
[BillDivisionSectionCode],
[ERAssignEEID],
[BusinessProductSoldTypeCode],
[ReportDate],
[AuditID],
[OriginalSourcePolicyID],
[OriginalAssignedSourceSystemCode],
[OriginalSourceGroupID],
[OriginalSourceDivisionID],
[PrimaryKeyConversionDate],
[EligibleClassText],
[PortableIndicator],
[ERPaidIndicator])
SELECT TOP 1
CAST(@intJobID as varchar(255)),				
CAST(@intJobRunLogID as varchar(255)),			
CAST(@intDirectionFlag as varchar(255)),			
CAST(@intSystemID as varchar(255)),				
CAST(@intClientID as varchar(255)),
NULL,
NULL,
NULL,
[PolicyID],
[AssigningSourceSystemCode],
[SourceGroupID],
[SourceDivisionID],
[BusinessLineCode],
[EnrollTypeCode],
[SaleTypeCode],
[FirstPremiumPaidDate],
[PremiumPaidToDate],
[PolicySignedDate],
[OriginalPolicyIssuedDate],
[OriginalPolicyEffectiveDate],
[ReinstateDate],
[TerminationEffectiveDate],
[TerminationReasonCode],
[PolicyStatusEffectiveDate],
[PolicyStatusGroupCode],
[PolicyStatusCode],
[AnualizedPremiumAmount],
[CumulativeGrossPaymentAmount],
[PolicyBenefitAmount],
[PolicyFeeAmount],
[PayrollDeductionSpouseAmount],
[BillPremiumAmount],
[BillFrequencyCode],
[PremiumModeCode],
[TaxID],
CASE																
  	WHEN RTRIM(InsuredName) = '' THEN ''
   	ELSE RTRIM(REPLACE(InsuredName, RTRIM(', ' + LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))), ''))
END,
CASE										
 	WHEN RTRIM(InsuredName) = '' THEN ''
   	ELSE LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))
END,
[InsuredAddress1],
[InsuredAddress2],
[InsuredAddress3],
[InsuredCity],
[InsuredJurisdictionCode],
[InsuredPostalCode],
[InsuredGender],
[InsuredBirthDate],
CASE																
  	WHEN RTRIM(OwnerName) = '' THEN ''
   	ELSE RTRIM(REPLACE(OwnerName, RTRIM(', ' + LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))), ''))
END,
CASE										
 	WHEN RTRIM(OwnerName) = '' THEN ''
   	ELSE LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))
END,
[OwnerAddress1],
[OwnerAddress2],
[OwnerAddress3],
[OwnerCity],
[OwnerJurisdictionCode],
[OwnerPostalCode],
[RiderIndicator],
[ReinsureIndicator],
[ReplacePolicyIndicator],
[PolicyTypeCode],
[PolicyRelationshipCode],
[GLCOCode],
[UnderwriteIssueCode],
[OriginalInsuredIssueAge],
[OriginalIssueJurisdictionCode],
[PremiumCollectedCode],
[UnderwriteRiskClassCode],
[TobaccoUseCode],
[SourceProductID],
[SourceProductShortName],
[SubProductCode],
[AltSubProductCode],
[IDModeCode],
[ProductPhaseCode],
[GLProductCode],
[IncreaseChangeMonthCode],
[REMIncreaseOptionQuantity],
[AccidentElimProductQuantityCode],
[AccidentElimProductModeCode],
[SickElimProductQuantityCode],
[SickElimProductModeCode],
[AccidentBenifitProductQuantityCode],
[AccidentBenifitProductModeCode],
[SickBenifitProductQuantityCode],
[SickBenifitProductModeCode],
[BillDivisionSectionCode],
[ERAssignEEID],
[BusinessProductSoldTypeCode],
[ReportDate],
[AuditID],
[OriginalSourcePolicyID],
[OriginalAssignedSourceSystemCode],
[OriginalSourceGroupID],
[OriginalSourceDivisionID],
[PrimaryKeyConversionDate],
[EligibleClassText],
[PortableIndicator],
[ERPaidIndicator] FROM dwCoveragePolCur DWPC
	WHERE DWPC.SourceGroupID in (SELECT SourceID FROM #tmpSourceIDs)
	AND DWPC.TaxID = (SELECT SSN from #tmpDWCoverageTable where RecordPosition = @recordPosition)
	AND DWPC.AltSubProductCode = (SELECT ProductID from #tmpDWCoverageTable where RecordPosition = @recordPosition)
	AND DWPC.PolicyStatusCode in ('PEND', 'PRMPY')
	AND ((CAST(DWPC.OriginalPolicyIssuedDate as datetime) <= @dteMaxNonCCPDate AND DWPC.AssigningSourceSystemCode <> 'CLONE')
	OR (CAST(DWPC.OriginalPolicyIssuedDate as datetime) <= @dteMaxCCPDate AND DWPC.AssigningSourceSystemCode = 'CLONE'))
	AND DWPC.PremiumCollectedCode in ('LIST')
SET @recordPosition = @recordPosition + 1
END

DROP TABLE #tmpDWCoverageTable

EXEC(@varPremiumSQL)

DROP TABLE #tmpSourceIDs
DROP TABLE #tmpProductIDs

RETURN
ERRORHANDLER:
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
