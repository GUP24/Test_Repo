
CREATE PROCEDURE stage.sp_utl_Copy_mapDataSet
			(
				@intSourceDataSetID		int,
				@intDestDataSetID 		int,
				@intPrintSQLOnly		int = 0
			)


AS


/******************************************************************
Purpose :	This Procedure will copy a dataset from one mapDataSetID to another mapDataSetID
		in all mapDataSet tables (mapTableTypeID = 16)
		

Inputs  :   	intSourceDataSetID  	mapDataSetID to copy data from
		intDestDataSetID	mapDataSetID to copy data into
			    	
		
Returns :   	none

Authors	:	Richard W Collins	2/13/2014
		New SP documented in QC #189419

History:	

Notes:

DECLARE	@intSourceDataSetID	int
DECLARE	@intDestDataSetID	int
DECLARE	@intPrintSQLOnly	int

SET 	@intSourceDataSetID	= 1
SET	@intDestDataSetID	= 2
SET	@intPrintSQLOnly	= 1

EXEC sp_utl_Copy_mapDataSet @intSourceDataSetID, @intDestDataSetID, @intPrintSQLOnly


*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)

/*
	DECLARE	@intSourceDataSetID	int
	DECLARE	@intDestDataSetID	int
	DECLARE	@intPrintSQLOnly	int

	SET 	@intSourceDataSetID	= 1
	SET	@intDestDataSetID	= 2
	SET	@intPrintSQLOnly	= 1
*/



DECLARE @intRecordCount as int
DECLARE @intRecordMax as int
DECLARE @varTableName as varchar(50)
DECLARE @varTableColumnList as varchar(MAX)

DECLARE @varTableColumnListNoDataSetID as varchar(MAX)
DECLARE @intID as int
DECLARE @varSQL as varchar(MAX)
DECLARE @varSQLInsert as varchar(MAX)
DECLARE @varSQLSelect as varchar(MAX)
DECLARE @varSQLFrom as varchar(MAX)

SET NOCOUNT ON

-- Create a temp table to hold all ds table names
CREATE TABLE #dsTables
(
	RecordID int identity(1,1),
	TableName varchar(50)
)
-- Load all ds tables into temp table
INSERT INTO #dsTables
SELECT TableName from mapTables where mapTableTypeID = 16

-- determine the maximum record ID 
SELECT @intRecordMax = MAX(RecordID) from #dsTables

-- init record counter
SET @intRecordCount = 1
	
-- Loop through all records in temp table and create
-- dynamic SQL to copy from the Source mapDataSetID into the
-- new destination mapDataSetID

WHILE(@intRecordCount <= @intRecordMax)
BEGIN
	-- Save dsTableName
	SELECT @varTableName = TableName FROM #dsTables
	WHERE RecordID = @intRecordCount

	IF(@varTablename != 'dsVolDmCaseCustomizationChange' AND @varTablename != 'dsVolDmPolicyCurrent' AND @varTablename != 'dsDataIOMember')
	BEGIN

	  -- Retrieve ID from sysObjects for the table
	  SELECT @intID = ID from sysobjects WHERE name = @varTableName
	
	  -- Build Column List from Table ID into varTableColumnList
	  -- Use STUFF and XML Path to create list and replace extra XML
	  -- with commas while also removing last xml tag with empty string
	  SELECT @varTableColumnList = REPLACE(REPLACE(STUFF(
		(
			SELECT name from syscolumns Where id = @intID And Name <> 'mapRecordID' FOR XML PATH('')
		),1,6,''),'</name><name>',','),'</name>','')

	  -- Build Column List from Table ID into varTableColumnListNoDataSetID
	  -- This column list will omit mapDataSetID from the output
	  -- Use STUFF and XML Path to create list and replace extra XML
	  -- with commas while also removing last xml tag with empty string		
	  SELECT @varTableColumnListNoDataSetID = REPLACE(REPLACE(STUFF(
		(
			SELECT name from syscolumns Where id = @intID And Name Not IN ('mapRecordID','mapDataSetID') FOR XML PATH('')
		),1,6,''),'</name><name>',','),'</name>','')
		
	  -- REPLACE FIELD NAMED GROUP WITH [GROUP] in DataIOClientBenefitPlan
          IF(@varTableName = 'dsDataIOClientBenefitPlan')
  	  BEGIN
  	    SELECT @varTableColumnList = REPLACE(@varTableColumnList,',GROUP,',',[GROUP],')
	    SELECT @varTableColumnListNoDataSetID = REPLACE(@varTableColumnListNoDataSetID,',GROUP,',',[GROUP],')
	  END
	
	  -- Build INSERT
	  SELECT @varSQLInsert = 'INSERT INTO ' + @varTableName + '(' + @varTableColumnList+ ') ' 
	  -- Build SELECT
	  SELECT @varSQLSELECT = ' SELECT ' + @varTableColumnListNoDataSetID + ', ' + cast(@intDestDataSetID as varchar)
	  -- Build From (and Where)
	  SELECT @varSQLFrom = ' FROM ' + @varTableName + ' WHERE mapDataSetID = ' + CAST(@intSourceDataSetID as varchar)
	  
	END
	
	ELSE
	
	BEGIN

	  IF(@varTablename = 'dsVolDmCaseCustomizationChange')
	  BEGIN
	    SELECT @varSQLInsert = 'INSERT INTO dsVolDmCaseCustomizationChange(mapClientID,mapJobID,mapJobRunLogID,SourcePolicyID,ChangeTypeCode,TaxPayerID,EmployerAssignedEmployeeID,OwnerName,InsuredName,BillPremiumAmount,MonthlyPremiumAmount,AnnualPremiumAmount,BillFrequencyCode,BusinessLineCode,SourceProductID,PolicyChangeCode,AssigningSourceSystemCode,PolicyStatusCode,OriginalPolicyIssueDate,OriginalPolicyEffectiveDate,SourceGroupID,SourceDivisionID,BillDivisionSectionCode,PolicyRelationshipCode,PolicyBenefitAmount,ChilderTermRiderIndicator,ChilderTermBenefitAmount,SpouseIndicator,SpouseBenefitAmount,OwnerFirstLineAddress,OwnerSecondLineAddress,OwnerThirdLineAddress,OwnerCityName,OwnerJurisdictionCode,OwnerPostalCode,PremiumCollectionCode,InsuredBirthDate,InsuredGenderCode,OriginalSourcePolicyID,OriginalAssigningSourceSystemCode,OriginalSourceGroupID,OriginalSourceDivisionID,ConversionIndicator,SourceProductShortName,SubProductCode,AlternameSubProductCode,mapDataSetID,mapErrorCode) '
	    SELECT @varSQLSELECT = 'SELECT mapClientID,mapJobID,mapJobRunLogID,SourcePolicyID,ChangeTypeCode,TaxPayerID,EmployerAssignedEmployeeID,OwnerName,InsuredName,BillPremiumAmount,MonthlyPremiumAmount,AnnualPremiumAmount,BillFrequencyCode,BusinessLineCode,SourceProductID,PolicyChangeCode,AssigningSourceSystemCode,PolicyStatusCode,OriginalPolicyIssueDate,OriginalPolicyEffectiveDate,SourceGroupID,SourceDivisionID,BillDivisionSectionCode,PolicyRelationshipCode,PolicyBenefitAmount,ChilderTermRiderIndicator,ChilderTermBenefitAmount,SpouseIndicator,SpouseBenefitAmount,OwnerFirstLineAddress,OwnerSecondLineAddress,OwnerThirdLineAddress,OwnerCityName,OwnerJurisdictionCode,OwnerPostalCode,PremiumCollectionCode,InsuredBirthDate,InsuredGenderCode,OriginalSourcePolicyID,OriginalAssigningSourceSystemCode,OriginalSourceGroupID,OriginalSourceDivisionID,ConversionIndicator,SourceProductShortName,SubProductCode,AlternameSubProductCode,' + CAST(@intDestDataSetID as varchar) + ', mapErrorCode '
	    SELECT @varSQLFrom = 'FROM dsVolDmCaseCustomizationChange WHERE mapDataSetID = ' + Cast(@intSourceDataSetID as varchar)
	  END
	  IF(@varTablename = 'dsVolDmPolicyCurrent')
	  BEGIN
	    SELECT @varSQLInsert = 'INSERT INTO dsVolDmPolicyCurrent(mapClientID,mapJobID,mapJobRunLogID,SourcePolicyID,AssigningSourceSystemCode,SourceGroupID,SourceDivisionID,BusinessLineCode,EnrollmentTypeCode,SaleTypeCode,FirstPremiumPaidDate,PremiumPaidToDate,PolicyApplicationSignedDate,OriginalPolicyIssueDate,OriginalPolicyEffectiveDate,ReinstatementDate,TerminationEffectiveDate,TerminationReasonCode,PolicyStatusEffectiveDate,PolicyStatusGroupingCode,PolicyStatusCode,AnnualPremiumAmount,CumulativeGrossPaymentAmount,PolicyBenefitAmount,PolicyFeeAmount,PayrollDeductionSuspenseAmount,BillPremiumAmount,BillFrequencyCode,PremiumModeCode,TaxPayerID,InsuredName,InsuredFirstLineAddress,InsuredSecondLineAddress,InsuredThirdLineAddress,InsuredCityName,InsuredJurisdictionCode,InsuredPostalCode,InsuredGenderCode,InsuredBirthDate,OwnerName,OwnerFirstLineAddress,OwnerSecondLineAddress,OwnerThirdLineAddress,OwnerCityName,OwnerJurisdictionCode,OwnerPostalCode,RiderIndicator,ReinsuranceIndicator,ReplacementPolicyIndicator,PolicyTypeCode,PolicyRelationshipCode,GeneralLedgerCompanyCode,UnderwritingIssueCode,OriginalInsuredIssueAge,OriginalIssueJurisdictionCode,PremiumCollectionCode,UnderwritingRiskClassCode,TobaccoUseCode,SourceProductID,SourceProductShortName,SubProductCode,AlternameSubProductCode,IdemnityModeCode,ProductPhaseCode,GeneralLedgerProductCode,IncreasedChangeMonthCode,RemainingIncreaseOptionQuantity,AccidentEliminationPeriodDurationQuantity,AccidentEliminationPeriodModeCode,SicknessEliminationPeriodDurationQuantity,SicknessEliminationPeriodModeCode,AccidentBenefitPeriodDurationQuantity,AccidentBenefitPeriodModeCode,SicknessBenefitPeriodDurationQuantity,SicknessBenefitPeriodModeCode,BillDivisionSectionCode,EmployerAssignedEmployeeID,BusinessProcessSoldTypeCode,ReportDate,AuditID,OriginalSourcePolicyID,OriginalAssigningSourceSystemCode,OriginalSourceGroupID,OriginalSourceDivisionID,PrimaryKeyConversionDate,EligibleClassText,PortabilityIndicator,EmployerPaidIndicator,mapDataSetID,mapErrorCode) '
	    SELECT @varSQLSELECT = 'SELECT mapClientID,mapJobID,mapJobRunLogID,SourcePolicyID,AssigningSourceSystemCode,SourceGroupID,SourceDivisionID,BusinessLineCode,EnrollmentTypeCode,SaleTypeCode,FirstPremiumPaidDate,PremiumPaidToDate,PolicyApplicationSignedDate,OriginalPolicyIssueDate,OriginalPolicyEffectiveDate,ReinstatementDate,TerminationEffectiveDate,TerminationReasonCode,PolicyStatusEffectiveDate,PolicyStatusGroupingCode,PolicyStatusCode,AnnualPremiumAmount,CumulativeGrossPaymentAmount,PolicyBenefitAmount,PolicyFeeAmount,PayrollDeductionSuspenseAmount,BillPremiumAmount,BillFrequencyCode,PremiumModeCode,TaxPayerID,InsuredName,InsuredFirstLineAddress,InsuredSecondLineAddress,InsuredThirdLineAddress,InsuredCityName,InsuredJurisdictionCode,InsuredPostalCode,InsuredGenderCode,InsuredBirthDate,OwnerName,OwnerFirstLineAddress,OwnerSecondLineAddress,OwnerThirdLineAddress,OwnerCityName,OwnerJurisdictionCode,OwnerPostalCode,RiderIndicator,ReinsuranceIndicator,ReplacementPolicyIndicator,PolicyTypeCode,PolicyRelationshipCode,GeneralLedgerCompanyCode,UnderwritingIssueCode,OriginalInsuredIssueAge,OriginalIssueJurisdictionCode,PremiumCollectionCode,UnderwritingRiskClassCode,TobaccoUseCode,SourceProductID,SourceProductShortName,SubProductCode,AlternameSubProductCode,IdemnityModeCode,ProductPhaseCode,GeneralLedgerProductCode,IncreasedChangeMonthCode,RemainingIncreaseOptionQuantity,AccidentEliminationPeriodDurationQuantity,AccidentEliminationPeriodModeCode,SicknessEliminationPeriodDurationQuantity,SicknessEliminationPeriodModeCode,AccidentBenefitPeriodDurationQuantity,AccidentBenefitPeriodModeCode,SicknessBenefitPeriodDurationQuantity,SicknessBenefitPeriodModeCode,BillDivisionSectionCode,EmployerAssignedEmployeeID,BusinessProcessSoldTypeCode,ReportDate,AuditID,OriginalSourcePolicyID,OriginalAssigningSourceSystemCode,OriginalSourceGroupID,OriginalSourceDivisionID,PrimaryKeyConversionDate,EligibleClassText,PortabilityIndicator,EmployerPaidIndicator,' + CAST(@intDestDataSetID as varchar) + ', mapErrorCode '
	    SELECT @varSQLFrom = 'FROM dsVolDmPolicyCurrent WHERE mapDataSetID = ' + Cast(@intSourceDataSetID as varchar)
	  END
	  IF(@varTablename = 'dsDataIOMember')
	  BEGIN
	    SELECT @varSQLInsert = 'INSERT INTO dsDataIOMember(mapDataChangeDate,mapJobID,mapJobRunLogID,mapDirectionFlag,mapSystemID,mapClientID,mapRecordType,mapActionCode,mapErrorCode,ClientGroupID,ClientKey,SubscriberID,MemberID,MemberGUID,TestFlag,RelationCode,SSN,DependentOrder,BeneficiaryCode,VerificationFlag,VerificationEffectiveDate,EmploymentStatusCode,EmploymentStatusEffectiveDate,MemberStatusCode,MemberStatusEffectiveDate,ClassCode,ClassEffectiveDate,LocationCode,LocationEffectiveDate,DepartmentCode,DepartmentEffectiveDate,JobTitleCode,JobTitleEffectiveDate,OccupationCode,HoursWorkedPerWeek,PayCycleCode,PayStatusCode,PayCheckFreq,BirthDate,BirthState,HireDate,RehireDate,AdjustedHireDate,TerminationDate,RetirementDate,LOABeginDate,LOAEndDate,LOAStatusCode,LOAPayStatusCode,LTDBeginDate,LTDEndDate,DeathDate,DisabledFlag,LoginUserName,LoginPassword,GenderCode,MaritalStatusCode,NamePrefix,NameFirst,NameMiddle,NameLast,NameSuffix,Address1,Address2,City,State,Zip,County,Country,AddressEffectiveDate,OverrideEligibilityFlag,OverrideZip,OverrideState,HomePhone,CellPhone,WorkPhone,WorkPhoneExt,Fax,Email,LocationCode2,DivisionCode,DivisionEffectiveDate,Address3,mapDataSetID,DependentStatusCode,DependentStatusDescription) '
	    SELECT @varSQLSELECT = 'SELECT mapDataChangeDate,mapJobID,mapJobRunLogID,mapDirectionFlag,mapSystemID,mapClientID,mapRecordType,mapActionCode,mapErrorCode,ClientGroupID,ClientKey,SubscriberID,MemberID,MemberGUID,TestFlag,RelationCode,SSN,DependentOrder,BeneficiaryCode,VerificationFlag,VerificationEffectiveDate,EmploymentStatusCode,EmploymentStatusEffectiveDate,MemberStatusCode,MemberStatusEffectiveDate,ClassCode,ClassEffectiveDate,LocationCode,LocationEffectiveDate,DepartmentCode,DepartmentEffectiveDate,JobTitleCode,JobTitleEffectiveDate,OccupationCode,HoursWorkedPerWeek,PayCycleCode,PayStatusCode,PayCheckFreq,BirthDate,BirthState,HireDate,RehireDate,AdjustedHireDate,TerminationDate,RetirementDate,LOABeginDate,LOAEndDate,LOAStatusCode,LOAPayStatusCode,LTDBeginDate,LTDEndDate,DeathDate,DisabledFlag,LoginUserName,LoginPassword,GenderCode,MaritalStatusCode,NamePrefix,NameFirst,NameMiddle,NameLast,NameSuffix,Address1,Address2,City,State,Zip,County,Country,AddressEffectiveDate,OverrideEligibilityFlag,OverrideZip,OverrideState,HomePhone,CellPhone,WorkPhone,WorkPhoneExt,Fax,Email,LocationCode2,DivisionCode,DivisionEffectiveDate,Address3,' + CAST(@intDestDataSetID as varchar) + ', DependentStatusCode,DependentStatusDescription '
	    SELECT @varSQLFrom = 'FROM dsDataIOMember WHERE mapDataSetID = ' + Cast(@intSourceDataSetID as varchar)
	  END
	END
	
	IF(@intPrintSQLOnly = 1)
	BEGIN
	-- DEBUG PRINT
	  PRINT (@varSQLInsert)
	  PRINT (@varSQLSELECT)
	  PRINT (@varSQLFrom)
	END
	ELSE
	BEGIN
	-- EXECUTE Dynamic SQL
		EXEC (@varSQLInsert + @varSQLSELECT + @varSQLFrom)
	END
	
	-- Increment Record Count
	SET @intRecordCount = @intRecordCount + 1
END

DROP TABLE #dsTables

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOFML to DataIOFML tables'
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO